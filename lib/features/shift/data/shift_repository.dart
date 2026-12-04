import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/database/app_database.dart';
import '../../../core/services/outlet_settings_service.dart';

class ShiftSummary {
  final double openingCash;
  final double cashSales;
  final double nonCashSales;
  final double totalSales;
  final double cashIn;
  final double cashOut;
  final double expectedCash;
  final Map<String, double> salesByPaymentMethod;

  ShiftSummary({
    required this.openingCash,
    required this.cashSales,
    required this.nonCashSales,
    required this.totalSales,
    required this.cashIn,
    required this.cashOut,
    required this.expectedCash,
    required this.salesByPaymentMethod,
  });
}

class ShiftRepository {
  final DioClient _dioClient;
  final AppDatabase _database;
  final OutletSettingsService? _outletSettingsService;
  final Uuid _uuid = const Uuid();

  ShiftRepository(
    this._dioClient,
    this._database, [
    this._outletSettingsService,
  ]);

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

    final companion = ShiftsCompanion.insert(
      id: shiftId,
      outletId: resolvedOutletId,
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

    await _database.into(_database.shifts).insert(companion);

    // Kirim event buka shift ke backend di background jika online
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.shiftsOpen,
        data: {
          'shift_id': shiftId,
          'user_id': userId,
          'opening_cash': openingCash,
          'previous_shift_id': ?previousShiftId,
          'expected_opening_cash': ?expectedOpeningCash,
          if (openingNote != null && openingNote.trim().isNotEmpty)
            'opening_note': openingNote.trim(),
          'opened_at': now.toIso8601String(),
        },
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final dynamic responseData = response.data is Map
            ? response.data['data']
            : null;
        final String? serverId = responseData is Map
            ? responseData['id']?.toString()
            : null;

        if (serverId != null &&
            serverId.isNotEmpty &&
            serverId != shiftId) {
          await (_database.update(_database.shifts)
                ..where((t) => t.id.equals(shiftId)))
              .write(
                ShiftsCompanion(
                  id: Value(serverId),
                  isOffline: const Value(false),
                ),
              );
        } else {
          await (_database.update(_database.shifts)
                ..where((t) => t.id.equals(shiftId)))
              .write(const ShiftsCompanion(isOffline: Value(false)));
        }
      }
    } catch (_) {
      // Abaikan error jaringan agar shift offline tetap berjalan mulus
    }

    return (await getActiveShift())!;
  }

  /// Menghitung ringkasan kalkulasi shift dari SQLite lokal
  Future<ShiftSummary> calculateShiftSummary(String shiftId) async {
    final shift = await (_database.select(
      _database.shifts,
    )..where((t) => t.id.equals(shiftId))).getSingleOrNull();
    final openingCash = shift?.openingCash ?? 0.0;

    // Ambil transaksi pada shift ini yang completed
    final transactions =
        await (_database.select(_database.transactions)..where(
              (t) => t.shiftId.equals(shiftId) & t.status.equals('completed'),
            ))
            .get();

    double totalSales = 0.0;
    double cashSales = 0.0;
    double nonCashSales = 0.0;
    Map<String, double> salesByPaymentMethod = {};

    for (final tx in transactions) {
      totalSales += tx.total;

      // Cek pembayaran transaksi
      final payments = await (_database.select(
        _database.transactionPayments,
      )..where((p) => p.transactionId.equals(tx.id))).get();

      if (payments.isEmpty) {
        // Default jika tanpa payment detail
        cashSales += tx.total;
        salesByPaymentMethod['Tunai'] =
            (salesByPaymentMethod['Tunai'] ?? 0) + tx.total;
      } else {
        for (final p in payments) {
          // Ambil tipe payment method
          if (p.paymentMethodId != null) {
            final pm = await (_database.select(
              _database.paymentMethods,
            )..where((m) => m.id.equals(p.paymentMethodId!))).getSingleOrNull();
            final methodName = pm?.name ?? 'Lainnya';
            salesByPaymentMethod[methodName] =
                (salesByPaymentMethod[methodName] ?? 0) + p.amount;

            if (pm?.type == 'cash' ||
                pm?.name.toLowerCase().contains('tunai') == true) {
              cashSales += p.amount;
            } else {
              nonCashSales += p.amount;
            }
          } else {
            cashSales += p.amount;
            salesByPaymentMethod['Tunai'] =
                (salesByPaymentMethod['Tunai'] ?? 0) + p.amount;
          }
        }
      }
    }

    // Ambil kas masuk / keluar
    final cashLogs = await (_database.select(
      _database.shiftCashLogs,
    )..where((l) => l.shiftId.equals(shiftId))).get();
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
        isOffline: const Value(true),
      ),
    );

    // Kirim penutupan shift ke backend jika online
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.shiftsClose,
        data: {
          'shift_id': shiftId,
          if (localShift != null) 'user_id': localShift.userId,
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
          'closed_at': now.toIso8601String(),
        },
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final dynamic responseData = response.data is Map
            ? response.data['data']
            : null;
        final String? serverId = responseData is Map
            ? responseData['id']?.toString()
            : null;

        if (serverId != null &&
            serverId.isNotEmpty &&
            serverId != shiftId) {
          await (_database.update(_database.shifts)
                ..where((t) => t.id.equals(shiftId)))
              .write(
                ShiftsCompanion(
                  id: Value(serverId),
                  isOffline: const Value(false),
                ),
              );
        } else {
          await (_database.update(_database.shifts)
                ..where((t) => t.id.equals(shiftId)))
              .write(const ShiftsCompanion(isOffline: Value(false)));
        }
      }
    } catch (_) {
      // Offline fallback
    }
  }

  /// Menambahkan log kas masuk/keluar ke database lokal
  Future<void> addCashLog({
    required String shiftId,
    required String type,
    required double amount,
    String? note,
  }) async {
    final logId = _uuid.v4();
    final now = DateTime.now();

    await _database
        .into(_database.shiftCashLogs)
        .insert(
          ShiftCashLogsCompanion.insert(
            id: logId,
            shiftId: shiftId,
            type: type,
            amount: amount,
            note: Value(note),
            createdAt: Value(now),
            isOffline: const Value(true),
          ),
        );

    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.shiftsCashLog,
        data: {
          'id': logId,
          'shift_id': shiftId,
          'type': type,
          'amount': amount,
          'note': note,
          'created_at': now.toIso8601String(),
        },
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        await (_database.update(_database.shiftCashLogs)
              ..where((t) => t.id.equals(logId)))
            .write(const ShiftCashLogsCompanion(isOffline: Value(false)));
      }
    } catch (_) {
      // Offline fallback
    }
  }

  /// Sinkronisasi shift dan cash log yang pending secara massal (bulk)
  Future<void> syncPendingShifts() async {
    final unsyncedShifts = await (_database.select(
      _database.shifts,
    )..where((t) => t.isOffline.equals(true))).get();
    final unsyncedLogs = await (_database.select(
      _database.shiftCashLogs,
    )..where((t) => t.isOffline.equals(true))).get();

    if (unsyncedShifts.isEmpty && unsyncedLogs.isEmpty) return;

    // Kumpulkan semua shift ID yang relevan (baik dari shift offline maupun dari cash log offline)
    final Set<String> relevantShiftIds = {};
    for (final s in unsyncedShifts) {
      relevantShiftIds.add(s.id);
    }
    for (final l in unsyncedLogs) {
      relevantShiftIds.add(l.shiftId);
    }

    final List<Map<String, dynamic>> payloadShifts = [];

    for (final shiftId in relevantShiftIds) {
      final shift = await (_database.select(
        _database.shifts,
      )..where((t) => t.id.equals(shiftId))).getSingleOrNull();
      if (shift == null) continue;

      // Ambil semua cash log untuk shift ini yang belum sinkron
      final logs =
          await (_database.select(_database.shiftCashLogs)..where(
                (t) => t.shiftId.equals(shiftId) & t.isOffline.equals(true),
              ))
              .get();

      final logsPayload = logs
          .map(
            (l) => {
              'id': l.id,
              'type': l.type,
              'amount': l.amount,
              'note': l.note,
              'created_at': l.createdAt.toIso8601String(),
            },
          )
          .toList();

      payloadShifts.add({
        'id': shift.id,
        'user_id': shift.userId,
        'previous_shift_id': shift.previousShiftId,
        'shift_number': shift.shiftNumber.toString(),
        'opening_cash': shift.openingCash,
        'expected_opening_cash': shift.expectedOpeningCash,
        'opening_discrepancy': shift.openingDiscrepancy,
        'closing_cash': shift.closingCash ?? 0,
        'retained_cash': shift.retainedCash,
        'deposited_cash': shift.depositedCash,
        'expected_cash': shift.expectedCash ?? 0,
        'total_sales': shift.totalSales ?? 0,
        'status': shift.status,
        'opening_note': shift.openingNote,
        'closing_note': shift.closingNote,
        'opened_at': shift.openedAt.toIso8601String(),
        'closed_at': shift.closedAt?.toIso8601String(),
        'cash_logs': logsPayload,
      });
    }

    if (payloadShifts.isEmpty) return;

    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.shiftsSync,
        data: {'shifts': payloadShifts},
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Update semua shift yang tersinkronisasi
        for (final shiftId in relevantShiftIds) {
          await (_database.update(_database.shifts)
                ..where((t) => t.id.equals(shiftId)))
              .write(const ShiftsCompanion(isOffline: Value(false)));

          await (_database.update(_database.shiftCashLogs)..where(
                (t) => t.shiftId.equals(shiftId) & t.isOffline.equals(true),
              ))
              .write(const ShiftCashLogsCompanion(isOffline: Value(false)));
        }
      }
    } catch (_) {
      // Biarkan gagal, akan dicoba lagi nanti
    }
  }

  /// (Deprecated) Fungsi ini dipertahankan agar tidak error di AutoSyncNotifier, namun tugasnya sudah diambil alih oleh syncPendingShifts.
  Future<void> syncPendingCashLogs() async {
    // Kosongkan karena sudah ditangani secara bulk di syncPendingShifts
  }
}
