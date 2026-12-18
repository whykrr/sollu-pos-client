import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/database/app_database.dart';
import '../../../core/services/outlet_settings_service.dart';
import '../../../core/services/secure_storage_service.dart';
import '../../../core/sync/data/sync_outbox_dao.dart';
import '../../../core/utils/supervisor_auth_proof_helper.dart';

class ShiftSummary {
  final double openingCash;
  final double cashSales;
  final double nonCashSales;
  final double totalSales;
  final double cashIn;
  final double cashOut;
  final double expectedCash;
  final Map<String, double> salesByPaymentMethod;
  final List<ShiftCashLog> cashLogs;

  ShiftSummary({
    required this.openingCash,
    required this.cashSales,
    required this.nonCashSales,
    required this.totalSales,
    required this.cashIn,
    required this.cashOut,
    required this.expectedCash,
    required this.salesByPaymentMethod,
    this.cashLogs = const [],
  });
}

class ShiftRepository {
  // ignore: unused_field
  final DioClient _dioClient;
  final AppDatabase _database;
  final OutletSettingsService? _outletSettingsService;
  final SyncOutboxDao _outboxDao;
  final void Function()? _onOutboxEnqueued;
  final SecureStorageService? _secureStorage;
  final Uuid _uuid = const Uuid();

  ShiftRepository(
    this._dioClient,
    this._database, [
    this._outletSettingsService,
    SyncOutboxDao? outboxDao,
    this._onOutboxEnqueued,
    this._secureStorage,
  ]) : _outboxDao = outboxDao ?? SyncOutboxDao(_database);

  String _resolveOutletId(String? outletId) {
    if (outletId != null && outletId.isNotEmpty && outletId != 'default-outlet') {
      return outletId;
    }
    return _outletSettingsService?.getOutletProfile()?['id']?.toString() ??
        'default-outlet';
  }

  /// Memantau shift yang sedang aktif secara real-time
  Stream<Shift?> watchActiveShift() {
    return (_database.select(_database.shifts)
          ..where((tbl) => tbl.status.equals('open'))
          ..orderBy([
            (tbl) =>
                OrderingTerm(expression: tbl.openedAt, mode: OrderingMode.desc),
          ])
          ..limit(1))
        .watchSingleOrNull();
  }

  /// Mendapatkan shift aktif saat ini (offline first)
  Future<Shift?> getActiveShift() async {
    return await (_database.select(_database.shifts)
          ..where((tbl) => tbl.status.equals('open'))
          ..orderBy([
            (tbl) =>
                OrderingTerm(expression: tbl.openedAt, mode: OrderingMode.desc),
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Mendapatkan shift terakhir yang sudah ditutup (untuk carry-over modal awal)
  Future<Shift?> getLastClosedShift({String? outletId}) async {
    final query = _database.select(_database.shifts)
      ..where((tbl) => tbl.status.equals('closed'));
    if (outletId != null &&
        outletId.isNotEmpty &&
        outletId != 'default-outlet') {
      query.where((tbl) => tbl.outletId.equals(outletId));
    }
    query
      ..orderBy([
        (tbl) =>
            OrderingTerm(expression: tbl.closedAt, mode: OrderingMode.desc),
        (tbl) =>
            OrderingTerm(expression: tbl.openedAt, mode: OrderingMode.desc),
      ])
      ..limit(1);

    final match = await query.getSingleOrNull();
    if (match != null || outletId == null || outletId == 'default-outlet') {
      return match;
    }

    // Fallback ke closed shift terbaru di perangkat jika sebelumnya memakai 'default-outlet'
    return await (_database.select(_database.shifts)
          ..where((tbl) => tbl.status.equals('closed'))
          ..orderBy([
            (tbl) =>
                OrderingTerm(expression: tbl.closedAt, mode: OrderingMode.desc),
            (tbl) =>
                OrderingTerm(expression: tbl.openedAt, mode: OrderingMode.desc),
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Membuka shift baru secara offline-first dan sinkron ke backend jika online
  Future<Shift> openShift({
    required double openingCash,
    required String userId,
    String? outletId,
    int shiftNumber = 1,
    String? previousShiftId,
    double? expectedOpeningCash,
    String? openingNote,
  }) async {
    final shiftId = _uuid.v4();
    final now = DateTime.now();
    final resolvedOutletId = _resolveOutletId(outletId);
    final double openingDiscrepancy = expectedOpeningCash != null
        ? (openingCash - expectedOpeningCash)
        : 0.0;

    final outletDeviceId = await _secureStorage?.getOutletDeviceId();
    final outletDeviceName = await _secureStorage?.getOutletDeviceName();

    final companion = ShiftsCompanion.insert(
      id: shiftId,
      outletId: resolvedOutletId,
      outletDeviceId: Value(outletDeviceId),
      outletDeviceName: Value(outletDeviceName),
      userId: userId,
      previousShiftId: Value(previousShiftId),
      shiftNumber: shiftNumber,
      openingCash: openingCash,
      expectedOpeningCash: Value(expectedOpeningCash),
      openingDiscrepancy: Value(openingDiscrepancy),
      openingNote: Value(openingNote),
      status: 'open',
      openedAt: Value(now),
      isOffline: const Value(true),
    );

    await _database.transaction(() async {
      await _database.into(_database.shifts).insert(companion);
      await _outboxDao.enqueueOperation(
        idempotencyKey: 'shift-open-$shiftId',
        operationType: 'shift.open',
        entityId: shiftId,
        occurredAt: now,
        payload: {
          'shift_id': shiftId,
          'user_id': userId,
          if (outletDeviceId != null && outletDeviceId.isNotEmpty)
            'outlet_device_id': outletDeviceId,
          'opening_cash': openingCash,
          'previous_shift_id': ?previousShiftId,
          'expected_opening_cash': ?expectedOpeningCash,
          if (openingNote != null && openingNote.trim().isNotEmpty)
            'opening_note': openingNote.trim(),
          'opened_at': now.toIso8601String(),
        },
      );
    });

    _onOutboxEnqueued?.call();

    return (await getActiveShift())!;
  }

  /// Menghitung ringkasan kalkulasi shift dari SQLite lokal
  Future<ShiftSummary> calculateShiftSummary(String shiftId) async {
    final shift = await (_database.select(
      _database.shifts,
    )..where((t) => t.id.equals(shiftId))).getSingleOrNull();
    final openingCash = shift?.openingCash ?? 0.0;

    // Ambil transaksi pada shift ini yang completed / paid (abaikan void, hold, cancel)
    final transactions =
        await (_database.select(_database.transactions)..where(
              (t) =>
                  t.shiftId.equals(shiftId) &
                  t.status.isIn(const ['completed', 'paid']),
            ))
            .get();

    // Preload seluruh PaymentMethods dalam 1 query (O(1) lookup, tanpa N+1)
    final allMethods = await _database.select(_database.paymentMethods).get();
    final methodById = <String, PaymentMethod>{
      for (final m in allMethods) m.id: m,
    };

    // Preload seluruh TransactionPayments untuk shift ini dalam 1 query (hindari N+1)
    final txIds = transactions.map((t) => t.id).toList();
    final paymentsByTxId = <String, List<TransactionPayment>>{};
    if (txIds.isNotEmpty) {
      final allPayments = await (_database.select(
        _database.transactionPayments,
      )..where((p) => p.transactionId.isIn(txIds))).get();
      for (final p in allPayments) {
        paymentsByTxId.putIfAbsent(p.transactionId, () => []).add(p);
      }
    }

    double totalSales = 0.0;
    double cashSales = 0.0;
    double nonCashSales = 0.0;
    final Map<String, double> rawSalesByMethod = {};
    final Map<String, PaymentMethod?> metaByMethodName = {};

    for (final tx in transactions) {
      totalSales += tx.total;

      final payments = paymentsByTxId[tx.id] ?? const <TransactionPayment>[];

      if (payments.isEmpty) {
        cashSales += tx.total;
        rawSalesByMethod['Tunai'] = (rawSalesByMethod['Tunai'] ?? 0) + tx.total;
      } else {
        for (final p in payments) {
          final netAmount = (p.amount - p.changeAmount).clamp(0.0, p.amount);
          if (p.paymentMethodId != null) {
            final pm = methodById[p.paymentMethodId!];
            final methodName = pm?.name ?? 'Lainnya';
            rawSalesByMethod[methodName] =
                (rawSalesByMethod[methodName] ?? 0) + netAmount;
            metaByMethodName[methodName] = pm;

            if (pm?.type.toLowerCase() == 'cash' ||
                pm?.name.toLowerCase().contains('tunai') == true) {
              cashSales += netAmount;
            } else {
              nonCashSales += netAmount;
            }
          } else {
            cashSales += netAmount;
            rawSalesByMethod['Tunai'] =
                (rawSalesByMethod['Tunai'] ?? 0) + netAmount;
          }
        }
      }
    }

    // Urutkan deterministik standar industri: CASH -> QRIS -> EDC -> EWALLET -> BANK_TRANSFER -> CUSTOM
    int priorityFor(String name, PaymentMethod? pm) {
      final type = pm?.type.toLowerCase() ??
          (name.toLowerCase().contains('tunai') ? 'cash' : 'custom');
      switch (type) {
        case 'cash':
          return 1;
        case 'qris':
          return 2;
        case 'edc':
        case 'debit':
        case 'credit':
          return 3;
        case 'ewallet':
          return 4;
        case 'bank_transfer':
        case 'transfer':
          return 5;
        default:
          return 6;
      }
    }

    final sortedEntries = rawSalesByMethod.entries.toList()
      ..sort((a, b) {
        final pmA = metaByMethodName[a.key];
        final pmB = metaByMethodName[b.key];
        final prioA = priorityFor(a.key, pmA);
        final prioB = priorityFor(b.key, pmB);
        if (prioA != prioB) return prioA.compareTo(prioB);
        final sysA = (pmA?.isSystem ?? false) ? 0 : 1;
        final sysB = (pmB?.isSystem ?? false) ? 0 : 1;
        if (sysA != sysB) return sysA.compareTo(sysB);
        return a.key.toLowerCase().compareTo(b.key.toLowerCase());
      });

    final Map<String, double> salesByPaymentMethod = {
      for (final e in sortedEntries) e.key: e.value,
    };

    // Ambil kas masuk / keluar secara kronologis
    final cashLogs = await (_database.select(_database.shiftCashLogs)
          ..where((l) => l.shiftId.equals(shiftId))
          ..orderBy([
            (l) => OrderingTerm(expression: l.createdAt, mode: OrderingMode.asc),
          ]))
        .get();
    double cashIn = 0.0;
    double cashOut = 0.0;

    for (final log in cashLogs) {
      if (log.type == 'cash_in') {
        cashIn += log.amount;
      } else if (log.type == 'cash_out') {
        cashOut += log.amount;
      }
    }

    final expectedCash = openingCash + cashSales + (cashIn - cashOut);

    return ShiftSummary(
      openingCash: openingCash,
      cashSales: cashSales,
      nonCashSales: nonCashSales,
      totalSales: totalSales,
      cashIn: cashIn,
      cashOut: cashOut,
      expectedCash: expectedCash,
      salesByPaymentMethod: salesByPaymentMethod,
      cashLogs: cashLogs,
    );
  }

  /// Menutup shift kasir secara offline-first beserta alokasi kas ditahan & disetor
  Future<void> closeShift({
    required String shiftId,
    required double closingCash,
    required double expectedCash,
    required double totalSales,
    double retainedCash = 0.0,
    double? depositedCash,
    String? closingNote,
    String? closedByUserId,
    bool isForceClosed = false,
    String? forceClosedReason,
    SupervisorAuthProof? supervisorProof,
  }) async {
    final now = DateTime.now();
    final double clampedRetained = retainedCash.clamp(0.0, closingCash);
    final double resolvedDeposited =
        (depositedCash ?? (closingCash - clampedRetained)).clamp(0.0, closingCash);
    final String? normalizedNote =
        (closingNote != null && closingNote.trim().isNotEmpty)
            ? closingNote.trim()
            : null;

    final localShift = await (_database.select(
      _database.shifts,
    )..where((t) => t.id.equals(shiftId))).getSingleOrNull();
    final resolvedClosedBy = closedByUserId ?? localShift?.userId;
    final resolvedOutletDeviceId =
        localShift?.outletDeviceId ?? await _secureStorage?.getOutletDeviceId();

    await (_database.update(
      _database.shifts,
    )..where((t) => t.id.equals(shiftId))).write(
      ShiftsCompanion(
        status: const Value('closed'),
        closingCash: Value(closingCash),
        retainedCash: Value(clampedRetained),
        depositedCash: Value(resolvedDeposited),
        expectedCash: Value(expectedCash),
        totalSales: Value(totalSales),
        closingNote: Value(normalizedNote),
        closedAt: Value(now),
        closedBy: Value(resolvedClosedBy),
        outletDeviceId: Value(resolvedOutletDeviceId),
        isOffline: const Value(true),
      ),
    );

      await _outboxDao.enqueueOperation(
        idempotencyKey: 'shift-close-$shiftId',
        operationType: 'shift.close',
        entityId: shiftId,
        occurredAt: now,
        payload: {
          'shift_id': shiftId,
          if (localShift != null) 'user_id': localShift.userId,
          if (resolvedClosedBy != null && resolvedClosedBy.isNotEmpty)
            'closed_by': resolvedClosedBy,
          if (resolvedOutletDeviceId != null &&
              resolvedOutletDeviceId.isNotEmpty)
            'outlet_device_id': resolvedOutletDeviceId,
          if (localShift != null) 'opening_cash': localShift.openingCash,
          if (localShift != null)
            'opened_at': localShift.openedAt.toIso8601String(),
          if (localShift?.previousShiftId != null)
            'previous_shift_id': localShift!.previousShiftId,
          if (localShift?.expectedOpeningCash != null)
            'expected_opening_cash': localShift!.expectedOpeningCash,
          if (localShift?.openingNote != null)
            'opening_note': localShift!.openingNote,
          'closing_cash': closingCash,
          'retained_cash': clampedRetained,
          'deposited_cash': resolvedDeposited,
          'expected_cash': expectedCash,
          'total_sales': totalSales,
          'closing_note': ?normalizedNote,
          if (isForceClosed) 'is_force_closed': true,
          if (forceClosedReason != null && forceClosedReason.trim().isNotEmpty)
            'force_closed_reason': forceClosedReason.trim(),
          if (supervisorProof != null) ...supervisorProof.toPayloadFields(),
          'closed_at': now.toIso8601String(),
        },
      );

    _onOutboxEnqueued?.call();
  }

  /// Menambahkan log kas masuk/keluar ke database lokal + enqueue outbox atomik
  Future<void> addCashLog({
    String? id,
    required String shiftId,
    required String type,
    required double amount,
    String? note,
    String? actorUserId,
    SupervisorAuthProof? supervisorProof,
  }) async {
    final logId = (id != null && id.isNotEmpty) ? id : _uuid.v4();
    final now = DateTime.now();

    await _database.transaction(() async {
      await _database
          .into(_database.shiftCashLogs)
          .insert(
            ShiftCashLogsCompanion.insert(
              id: logId,
              shiftId: shiftId,
              userId: Value(actorUserId),
              type: type,
              amount: amount,
              note: Value(note),
              createdAt: Value(now),
              isOffline: const Value(true),
            ),
          );

      await _outboxDao.enqueueOperation(
        idempotencyKey: 'shift-cashlog-$logId',
        operationType: 'shift.cash_log',
        entityId: logId,
        occurredAt: now,
        payload: {
          'id': logId,
          'shift_id': shiftId,
          if (actorUserId != null && actorUserId.isNotEmpty)
            'user_id': actorUserId,
          'type': type,
          'amount': amount,
          'note': note,
          if (supervisorProof != null) ...supervisorProof.toPayloadFields(),
          'created_at': now.toIso8601String(),
        },
      );
    });

    _onOutboxEnqueued?.call();
  }

  /// Memperbarui log kas masuk/keluar lokal + enqueue outbox atomik
  Future<void> updateCashLog({
    required String logId,
    required String shiftId,
    required String type,
    required double amount,
    String? note,
    String? actorUserId,
    SupervisorAuthProof? supervisorProof,
  }) async {
    final now = DateTime.now();

    await _database.transaction(() async {
      await (_database.update(_database.shiftCashLogs)
            ..where((t) => t.id.equals(logId)))
          .write(
        ShiftCashLogsCompanion(
          type: Value(type),
          amount: Value(amount),
          note: Value(note),
          isOffline: const Value(true),
        ),
      );

      await _outboxDao.enqueueOperation(
        idempotencyKey:
            'shift-cashlog-upd-$logId-${now.microsecondsSinceEpoch}',
        operationType: 'shift.cash_log.update',
        entityId: logId,
        occurredAt: now,
        payload: {
          'id': logId,
          'shift_id': shiftId,
          if (actorUserId != null && actorUserId.isNotEmpty)
            'user_id': actorUserId,
          'type': type,
          'amount': amount,
          'note': note,
          if (supervisorProof != null) ...supervisorProof.toPayloadFields(),
        },
      );
    });

    _onOutboxEnqueued?.call();
  }

  /// Menghapus log kas masuk/keluar lokal + enqueue outbox atomik
  Future<void> deleteCashLog({
    required String logId,
    required String shiftId,
    String? actorUserId,
    SupervisorAuthProof? supervisorProof,
  }) async {
    final now = DateTime.now();

    await _database.transaction(() async {
      await (_database.delete(_database.shiftCashLogs)
            ..where((t) => t.id.equals(logId)))
          .go();

      await _outboxDao.enqueueOperation(
        idempotencyKey: 'shift-cashlog-del-$logId',
        operationType: 'shift.cash_log.delete',
        entityId: logId,
        occurredAt: now,
        payload: {
          'id': logId,
          'shift_id': shiftId,
          if (actorUserId != null && actorUserId.isNotEmpty)
            'user_id': actorUserId,
          if (supervisorProof != null) ...supervisorProof.toPayloadFields(),
        },
      );
    });

    _onOutboxEnqueued?.call();
  }
}
