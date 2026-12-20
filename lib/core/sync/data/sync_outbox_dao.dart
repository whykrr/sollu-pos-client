import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';

class StockReservationInput {
  final String inventoryItemId;
  final double deltaQty; // negative for sale, positive for void

  const StockReservationInput({
    required this.inventoryItemId,
    required this.deltaQty,
  });
}

class SyncOutboxDao {
  static const String cursorKey = 'outlet_cursor';
  static const int maxActivityLogs = 30;

  final AppDatabase _db;
  final Uuid _uuid = const Uuid();

  SyncOutboxDao(this._db);

  /// Enqueues an operation into `sync_outbox` and optionally writes
  /// `local_stock_reservations` inside the caller's or its own DB transaction.
  Future<String> enqueueOperation({
    String? idempotencyKey,
    required String operationType,
    required String entityId,
    required Map<String, dynamic> payload,
    DateTime? occurredAt,
    List<StockReservationInput> stockReservations = const [],
  }) async {
    final key = idempotencyKey ?? _uuid.v4();
    final now = occurredAt ?? DateTime.now();

    await _db
        .into(_db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            idempotencyKey: key,
            operationType: operationType,
            entityId: entityId,
            payloadJson: jsonEncode(payload),
            occurredAt: now,
            status: const Value('pending'),
          ),
          mode: InsertMode.insertOrIgnore,
        );

    for (final res in stockReservations) {
      if (res.inventoryItemId.isEmpty || res.deltaQty == 0) continue;
      await _db
          .into(_db.localStockReservations)
          .insert(
            LocalStockReservationsCompanion.insert(
              id: _uuid.v4(),
              outboxKey: key,
              inventoryItemId: res.inventoryItemId,
              deltaQty: res.deltaQty,
            ),
            mode: InsertMode.insertOrReplace,
          );
    }

    return key;
  }

  /// Recovers rows stuck in `syncing` status after an abrupt app crash/kill.
  Future<int> recoverStuckSyncingRows() async {
    return (_db.update(
      _db.syncOutbox,
    )..where((t) => t.status.equals('syncing'))).write(
      const SyncOutboxCompanion(status: Value('pending')),
    );
  }

  /// Fetches the next FIFO batch of pending operations eligible for push.
  Future<List<SyncOutboxEntry>> getPendingBatch({
    int limit = 30,
    bool ignoreBackoff = false,
  }) async {
    final now = DateTime.now();
    final query = _db.select(_db.syncOutbox)
      ..where((t) {
        final isPending = t.status.equals('pending');
        if (ignoreBackoff) return isPending;
        return isPending &
            (t.nextRetryAt.isNull() | t.nextRetryAt.isSmallerOrEqualValue(now));
      })
      ..orderBy([(t) => OrderingTerm.asc(t.sequence)])
      ..limit(limit);

    return query.get();
  }

  Future<void> markAsSyncing(List<String> idempotencyKeys) async {
    if (idempotencyKeys.isEmpty) return;
    await (_db.update(
      _db.syncOutbox,
    )..where((t) => t.idempotencyKey.isIn(idempotencyKeys))).write(
      const SyncOutboxCompanion(status: Value('syncing')),
    );
  }

  Future<void> resetToPendingWithBackoff(
    List<String> idempotencyKeys, {
    required Duration backoff,
    String? errorMessage,
  }) async {
    if (idempotencyKeys.isEmpty) return;
    final nextRetry = DateTime.now().add(backoff);
    await (_db.update(
      _db.syncOutbox,
    )..where((t) => t.idempotencyKey.isIn(idempotencyKeys))).write(
      SyncOutboxCompanion(
        status: const Value('pending'),
        nextRetryAt: Value(nextRetry),
        lastErrorMessage: Value(errorMessage),
      ),
    );
  }

  /// Atomically marks an outbox entry as `synced`, deletes its local stock reservations,
  /// and synchronizes the legacy `isOffline` / `syncStatus` columns on domain tables.
  Future<void> markOperationSynced({
    required SyncOutboxEntry entry,
    Map<String, dynamic>? responseResult,
  }) async {
    final now = DateTime.now();
    await (_db.update(
      _db.syncOutbox,
    )..where((t) => t.idempotencyKey.equals(entry.idempotencyKey))).write(
      SyncOutboxCompanion(
        status: const Value('synced'),
        syncedAt: Value(now),
        lastErrorCode: const Value(null),
        lastErrorMessage: const Value(null),
      ),
    );

    await (_db.delete(
      _db.localStockReservations,
    )..where((t) => t.outboxKey.equals(entry.idempotencyKey))).go();

    // Keep legacy flags on domain tables accurate for existing UI badges/history
    if (entry.operationType == 'transaction.create' ||
        entry.operationType == 'transaction.void') {
      await (_db.update(
        _db.transactions,
      )..where((t) => t.id.equals(entry.entityId))).write(
        const TransactionsCompanion(
          isOffline: Value(false),
          syncStatus: Value('synced'),
          lastSyncError: Value(null),
        ),
      );
    } else if (entry.operationType == 'shift.open' ||
        entry.operationType == 'shift.close') {
      await (_db.update(
        _db.shifts,
      )..where((t) => t.id.equals(entry.entityId))).write(
        const ShiftsCompanion(isOffline: Value(false)),
      );
    } else if (entry.operationType == 'shift.cash_log' ||
        entry.operationType == 'shift.cash_log.update') {
      await (_db.update(
        _db.shiftCashLogs,
      )..where((t) => t.id.equals(entry.entityId))).write(
        const ShiftCashLogsCompanion(isOffline: Value(false)),
      );
    } else if (entry.operationType == 'shift.cash_log.delete') {
      // Baris lokal sudah dihapus saat mutasi; tidak perlu update tabel shiftCashLogs.
    } else if (entry.operationType == 'stock_adjustment.create' ||
        entry.operationType == 'stock_adjustment.update') {
      final serverNumber = responseResult?['adjustment_number']?.toString();
      final serverStatus = responseResult?['adjustment_status']?.toString();
      await (_db.update(
        _db.stockAdjustments,
      )..where((t) => t.id.equals(entry.entityId))).write(
        StockAdjustmentsCompanion(
          isOffline: const Value(false),
          syncStatus: const Value('synced'),
          lastSyncError: const Value(null),
          adjustmentNumber:
              serverNumber != null && serverNumber.isNotEmpty
                  ? Value(serverNumber)
                  : const Value.absent(),
          status:
              serverStatus != null && serverStatus.isNotEmpty
                  ? Value(serverStatus)
                  : const Value.absent(),
        ),
      );
    } else if (entry.operationType == 'stock_adjustment.delete') {
      await (_db.delete(
        _db.stockAdjustments,
      )..where((t) => t.id.equals(entry.entityId))).go();
    } else if (entry.operationType == 'stock_conversion.create' ||
        entry.operationType == 'stock_conversion.update') {
      final serverNumber = responseResult?['conversion_number']?.toString();
      final serverStatus = responseResult?['conversion_status']?.toString();
      await (_db.update(
        _db.stockConversions,
      )..where((t) => t.id.equals(entry.entityId))).write(
        StockConversionsCompanion(
          isOffline: const Value(false),
          syncStatus: const Value('synced'),
          lastSyncError: const Value(null),
          conversionNumber:
              serverNumber != null && serverNumber.isNotEmpty
                  ? Value(serverNumber)
                  : const Value.absent(),
          status:
              serverStatus != null && serverStatus.isNotEmpty
                  ? Value(serverStatus)
                  : const Value.absent(),
        ),
      );
    } else if (entry.operationType == 'stock_conversion.delete') {
      await (_db.delete(
        _db.stockConversions,
      )..where((t) => t.id.equals(entry.entityId))).go();
    } else if (entry.operationType == 'document_draft.upsert') {
      // Only mark synced if no newer pending/syncing upsert exists for this draft.
      final newerPending = await (_db.select(_db.syncOutbox)
            ..where(
              (t) =>
                  t.entityId.equals(entry.entityId) &
                  t.operationType.equals('document_draft.upsert') &
                  t.idempotencyKey.isNotValue(entry.idempotencyKey) &
                  t.status.isIn(const ['pending', 'syncing']),
            )
            ..limit(1))
          .getSingleOrNull();
      if (newerPending == null) {
        await (_db.update(
          _db.documentDrafts,
        )..where((t) => t.id.equals(entry.entityId))).write(
          const DocumentDraftsCompanion(
            isOffline: Value(false),
            syncStatus: Value('synced'),
            lastSyncError: Value(null),
          ),
        );
      }
    } else if (entry.operationType == 'document_draft.delete') {
      await (_db.delete(
        _db.documentDrafts,
      )..where((t) => t.id.equals(entry.entityId))).go();
    }
  }

  Future<void> markOperationRejected({
    required SyncOutboxEntry entry,
    required String errorCode,
    required String errorMessage,
    String? serverDeadLetterId,
    String? traceId,
    bool retryable = false,
  }) async {
    final nextAttempts = entry.attempts + 1;
    final isPermanent = retryable
        ? nextAttempts >= 8
        : (errorCode == 'VALIDATION_ERROR' ||
            errorCode == 'AUTHORIZATION_ERROR' ||
            nextAttempts >= 5);
    final status = isPermanent ? 'failed' : 'pending';
    final backoffSeconds = 15 * (1 << (nextAttempts.clamp(1, 5) - 1));

    await (_db.update(
      _db.syncOutbox,
    )..where((t) => t.idempotencyKey.equals(entry.idempotencyKey))).write(
      SyncOutboxCompanion(
        status: Value(status),
        attempts: Value(nextAttempts),
        nextRetryAt: isPermanent
            ? const Value(null)
            : Value(DateTime.now().add(Duration(seconds: backoffSeconds))),
        lastErrorCode: Value(errorCode),
        lastErrorMessage: Value(errorMessage),
        serverDeadLetterId: serverDeadLetterId != null
            ? Value(serverDeadLetterId)
            : const Value.absent(),
        lastTraceId:
            traceId != null ? Value(traceId) : const Value.absent(),
      ),
    );

    if (entry.operationType == 'transaction.create' ||
        entry.operationType == 'transaction.void') {
      await (_db.update(
        _db.transactions,
      )..where((t) => t.id.equals(entry.entityId))).write(
        TransactionsCompanion(
          syncStatus: Value(isPermanent ? 'failed' : 'pending'),
          syncAttempts: Value(nextAttempts),
          lastSyncError: Value(errorMessage),
          lastSyncAttemptAt: Value(DateTime.now()),
        ),
      );
    } else if (entry.operationType == 'stock_adjustment.create' ||
        entry.operationType == 'stock_adjustment.update' ||
        entry.operationType == 'stock_adjustment.delete') {
      await (_db.update(
        _db.stockAdjustments,
      )..where((t) => t.id.equals(entry.entityId))).write(
        StockAdjustmentsCompanion(
          syncStatus: Value(isPermanent ? 'failed' : 'pending'),
          lastSyncError: Value(errorMessage),
        ),
      );
    } else if (entry.operationType == 'stock_conversion.create' ||
        entry.operationType == 'stock_conversion.update' ||
        entry.operationType == 'stock_conversion.delete') {
      await (_db.update(
        _db.stockConversions,
      )..where((t) => t.id.equals(entry.entityId))).write(
        StockConversionsCompanion(
          syncStatus: Value(isPermanent ? 'failed' : 'pending'),
          lastSyncError: Value(errorMessage),
        ),
      );
    } else if (entry.operationType == 'document_draft.upsert' ||
        entry.operationType == 'document_draft.delete') {
      await (_db.update(
        _db.documentDrafts,
      )..where((t) => t.id.equals(entry.entityId))).write(
        DocumentDraftsCompanion(
          syncStatus: Value(isPermanent ? 'failed' : 'pending'),
          lastSyncError: Value(errorMessage),
        ),
      );
    }
  }

  /// Coalesces pending `document_draft.*` outbox entries for [draftId].
  /// Returns `true` if the server has previously seen or is currently syncing
  /// this draft (meaning callers removing it must enqueue `document_draft.delete`).
  Future<bool> coalescePendingDraftOps(
    String draftId, {
    required bool isDelete,
  }) async {
    final existing = await (_db.select(
      _db.syncOutbox,
    )..where(
          (t) =>
              t.entityId.equals(draftId) &
              t.operationType.isIn(const [
                'document_draft.upsert',
                'document_draft.delete',
              ]),
        ))
        .get();

    final hasSyncedOrInflightUpsert = existing.any(
      (e) =>
          e.operationType == 'document_draft.upsert' &&
          (e.status == 'synced' || e.status == 'syncing'),
    );

    // Drop superseded pending operations (never drop in-flight `syncing` entries).
    await (_db.delete(_db.syncOutbox)..where(
          (t) =>
              t.entityId.equals(draftId) &
              t.operationType.isIn(
                isDelete
                    ? const ['document_draft.upsert', 'document_draft.delete']
                    : const ['document_draft.upsert'],
              ) &
              t.status.equals('pending'),
        ))
        .go();

    return hasSyncedOrInflightUpsert;
  }

  /// Resets a single failed outbox item (by idempotencyKey or entityId) for immediate retry.
  Future<void> retryItem(String keyOrEntityId) async {
    await (_db.update(_db.syncOutbox)..where(
          (t) =>
              t.idempotencyKey.equals(keyOrEntityId) |
              t.entityId.equals(keyOrEntityId),
        ))
        .write(
          const SyncOutboxCompanion(
            status: Value('pending'),
            attempts: Value(0),
            nextRetryAt: Value(null),
            lastErrorCode: Value(null),
            lastErrorMessage: Value(null),
          ),
        );
  }

  /// Resets all failed outbox items to pending for immediate retry.
  Future<void> retryAllFailed() async {
    await (_db.update(
      _db.syncOutbox,
    )..where((t) => t.status.equals('failed'))).write(
      const SyncOutboxCompanion(
        status: Value('pending'),
        attempts: Value(0),
        nextRetryAt: Value(null),
        lastErrorCode: Value(null),
        lastErrorMessage: Value(null),
      ),
    );
  }

  /// Watches outbox entries for Developer Mode Inspector (supports optional status filter).
  Stream<List<SyncOutboxEntry>> watchAllManageableOutbox({
    String? statusFilter,
  }) {
    final query = _db.select(_db.syncOutbox);
    if (statusFilter != null && statusFilter.isNotEmpty) {
      query.where((t) => t.status.equals(statusFilter));
    } else {
      query.where(
        (t) => t.status.isIn(const ['pending', 'syncing', 'failed', 'quarantined']),
      );
    }
    query.orderBy([(t) => OrderingTerm.desc(t.sequence)]);
    return query.watch();
  }

  /// Watches quarantined outbox row count for Developer Mode badges.
  Stream<int> watchQuarantinedCount() {
    return (_db.select(_db.syncOutbox)
          ..where((t) => t.status.equals('quarantined')))
        .watch()
        .map((rows) => rows.length);
  }

  Future<int> getQuarantinedCount() async {
    final row = await _db
        .customSelect(
          "SELECT COUNT(*) AS cnt FROM sync_outbox WHERE status = 'quarantined'",
        )
        .getSingle();
    return row.read<int>('cnt');
  }

  /// Fetches local stock reservations owned by a specific outbox idempotency key.
  Future<List<LocalStockReservation>> getReservationsForOutboxKey(
    String idempotencyKey,
  ) {
    return (_db.select(_db.localStockReservations)
          ..where((t) => t.outboxKey.equals(idempotencyKey)))
        .get();
  }

  /// Atomically quarantines a failing/hanging outbox item:
  /// - marks `sync_outbox.status = 'quarantined'` with timestamp & note (preserves payload for audit/recovery)
  /// - releases its `local_stock_reservations` so cashier Effective Local Stock never drifts
  /// - updates linked domain row `syncStatus = 'quarantined'` so cashier error badges clear immediately
  Future<void> quarantineItem(
    String idempotencyKey, {
    required String note,
  }) async {
    await _db.transaction(() async {
      final entry = await (_db.select(_db.syncOutbox)
            ..where((t) => t.idempotencyKey.equals(idempotencyKey))
            ..limit(1))
          .getSingleOrNull();
      if (entry == null) return;

      final now = DateTime.now();
      await (_db.update(_db.syncOutbox)
            ..where((t) => t.idempotencyKey.equals(idempotencyKey)))
          .write(
            SyncOutboxCompanion(
              status: const Value('quarantined'),
              nextRetryAt: const Value(null),
              quarantinedAt: Value(now),
              quarantineNote: Value(note.trim().isEmpty ? null : note.trim()),
            ),
          );

      await (_db.delete(_db.localStockReservations)
            ..where((t) => t.outboxKey.equals(idempotencyKey)))
          .go();

      if (entry.operationType == 'transaction.create' ||
          entry.operationType == 'transaction.void' ||
          entry.operationType == 'transaction.payment_update') {
        await (_db.update(_db.transactions)
              ..where((t) => t.id.equals(entry.entityId)))
            .write(
              const TransactionsCompanion(syncStatus: Value('quarantined')),
            );
      } else if (entry.operationType.startsWith('stock_adjustment.')) {
        await (_db.update(_db.stockAdjustments)
              ..where((t) => t.id.equals(entry.entityId)))
            .write(
              const StockAdjustmentsCompanion(syncStatus: Value('quarantined')),
            );
      } else if (entry.operationType.startsWith('stock_conversion.')) {
        await (_db.update(_db.stockConversions)
              ..where((t) => t.id.equals(entry.entityId)))
            .write(
              const StockConversionsCompanion(syncStatus: Value('quarantined')),
            );
      } else if (entry.operationType.startsWith('document_draft.')) {
        await (_db.update(_db.documentDrafts)
              ..where((t) => t.id.equals(entry.entityId)))
            .write(
              const DocumentDraftsCompanion(syncStatus: Value('quarantined')),
            );
      }
    });
  }

  /// Restores a quarantined outbox item back to `pending` for immediate retry.
  Future<void> restoreFromQuarantine(String idempotencyKey) async {
    await _db.transaction(() async {
      final entry = await (_db.select(_db.syncOutbox)
            ..where((t) => t.idempotencyKey.equals(idempotencyKey))
            ..limit(1))
          .getSingleOrNull();
      if (entry == null) return;

      await (_db.update(_db.syncOutbox)
            ..where((t) => t.idempotencyKey.equals(idempotencyKey)))
          .write(
            const SyncOutboxCompanion(
              status: Value('pending'),
              attempts: Value(0),
              nextRetryAt: Value(null),
              quarantinedAt: Value(null),
              quarantineNote: Value(null),
            ),
          );

      if (entry.operationType == 'transaction.create' ||
          entry.operationType == 'transaction.void' ||
          entry.operationType == 'transaction.payment_update') {
        await (_db.update(_db.transactions)
              ..where((t) => t.id.equals(entry.entityId)))
            .write(const TransactionsCompanion(syncStatus: Value('pending')));
      } else if (entry.operationType.startsWith('stock_adjustment.')) {
        await (_db.update(_db.stockAdjustments)
              ..where((t) => t.id.equals(entry.entityId)))
            .write(
              const StockAdjustmentsCompanion(syncStatus: Value('pending')),
            );
      } else if (entry.operationType.startsWith('stock_conversion.')) {
        await (_db.update(_db.stockConversions)
              ..where((t) => t.id.equals(entry.entityId)))
            .write(
              const StockConversionsCompanion(syncStatus: Value('pending')),
            );
      } else if (entry.operationType.startsWith('document_draft.')) {
        await (_db.update(_db.documentDrafts)
              ..where((t) => t.id.equals(entry.entityId)))
            .write(const DocumentDraftsCompanion(syncStatus: Value('pending')));
      }
    });
  }

  /// Validates JSON payload, updates the outbox entry, and resets it to `pending` for immediate retry.
  Future<void> updatePayloadAndRetry(
    String idempotencyKey,
    String newPayloadJson,
  ) async {
    final decoded = jsonDecode(newPayloadJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Payload harus berupa objek JSON yang valid.');
    }

    await _db.transaction(() async {
      final entry = await (_db.select(_db.syncOutbox)
            ..where((t) => t.idempotencyKey.equals(idempotencyKey))
            ..limit(1))
          .getSingleOrNull();
      if (entry == null) return;

      await (_db.update(_db.syncOutbox)
            ..where((t) => t.idempotencyKey.equals(idempotencyKey)))
          .write(
            SyncOutboxCompanion(
              payloadJson: Value(jsonEncode(decoded)),
              status: const Value('pending'),
              attempts: const Value(0),
              nextRetryAt: const Value(null),
              lastErrorCode: const Value(null),
              lastErrorMessage: const Value(null),
              quarantinedAt: const Value(null),
              quarantineNote: const Value(null),
            ),
          );

      if (entry.operationType == 'transaction.create' ||
          entry.operationType == 'transaction.void' ||
          entry.operationType == 'transaction.payment_update') {
        await (_db.update(_db.transactions)
              ..where((t) => t.id.equals(entry.entityId)))
            .write(
              const TransactionsCompanion(
                syncStatus: Value('pending'),
                lastSyncError: Value(null),
              ),
            );
      }
    });
  }

  /// Permanently removes an outbox entry and its local stock reservations.
  Future<void> deleteOutboxItemPermanently(String idempotencyKey) async {
    await _db.transaction(() async {
      await (_db.delete(_db.localStockReservations)
            ..where((t) => t.outboxKey.equals(idempotencyKey)))
          .go();
      await (_db.delete(_db.syncOutbox)
            ..where((t) => t.idempotencyKey.equals(idempotencyKey)))
          .go();
    });
  }

  /// Applies authoritative server inventory balances returned by push V2.
  Future<void> applyAuthoritativeBalances(
    List<Map<String, dynamic>> balances,
  ) async {
    for (final b in balances) {
      final invId = b['inventory_item_id']?.toString();
      final stock = (b['current_stock'] as num?)?.toDouble();
      if (invId == null || invId.isEmpty || stock == null) continue;

      await (_db.update(_db.inventories)..where((t) => t.id.equals(invId)))
          .write(InventoriesCompanion(stock: Value(stock)));
    }
  }

  // --- Server-Only Cursor & SyncState ---

  Future<SyncStateEntry?> getSyncState() async {
    return (_db.select(_db.syncStates)
          ..where((t) => t.key.equals(cursorKey))
          ..limit(1))
        .getSingleOrNull();
  }

  Stream<SyncStateEntry?> watchSyncState() {
    return (_db.select(_db.syncStates)
          ..where((t) => t.key.equals(cursorKey))
          ..limit(1))
        .watchSingleOrNull();
  }

  Future<void> saveServerCursor({
    required String serverCursor,
    bool isFullSync = false,
  }) async {
    final existing = await getSyncState();
    final now = DateTime.now();
    await _db
        .into(_db.syncStates)
        .insertOnConflictUpdate(
          SyncStatesCompanion(
            key: const Value(cursorKey),
            serverCursor: Value(serverCursor),
            lastFullSyncAt: Value(isFullSync ? now : existing?.lastFullSyncAt),
            lastSuccessSyncAt: Value(now),
            lastError: const Value(null),
          ),
        );
  }

  /// Updates `lastSuccessSyncAt` without touching `serverCursor` or `lastFullSyncAt`
  /// (e.g. after a successful push-only cycle or pull without cursor change).
  Future<void> touchLastSuccessSyncAt() async {
    final existing = await getSyncState();
    final now = DateTime.now();
    await _db
        .into(_db.syncStates)
        .insertOnConflictUpdate(
          SyncStatesCompanion(
            key: const Value(cursorKey),
            serverCursor: Value(existing?.serverCursor),
            lastFullSyncAt: Value(existing?.lastFullSyncAt),
            lastSuccessSyncAt: Value(now),
            lastError: const Value(null),
          ),
        );
  }

  Future<void> recordSyncStateError(String errorMessage) async {
    final existing = await getSyncState();
    await _db
        .into(_db.syncStates)
        .insertOnConflictUpdate(
          SyncStatesCompanion(
            key: const Value(cursorKey),
            serverCursor: Value(existing?.serverCursor),
            lastFullSyncAt: Value(existing?.lastFullSyncAt),
            lastSuccessSyncAt: Value(existing?.lastSuccessSyncAt),
            lastError: Value(errorMessage),
          ),
        );
  }

  Future<void> clearSyncState() async {
    await (_db.delete(
      _db.syncStates,
    )..where((t) => t.key.equals(cursorKey))).go();
  }

  // --- Reactive Watchers for SyncStatusButton & Sync Center ---

  Stream<List<SyncOutboxEntry>> watchUnsyncedOutbox() {
    return (_db.select(_db.syncOutbox)
          ..where((t) => t.status.isIn(['pending', 'syncing', 'failed']))
          ..orderBy([(t) => OrderingTerm.asc(t.sequence)]))
        .watch();
  }

  Future<int> getUnsyncedCount() async {
    final row = await _db
        .customSelect(
          "SELECT COUNT(*) AS cnt FROM sync_outbox WHERE status IN ('pending', 'syncing', 'failed')",
        )
        .getSingle();
    return row.read<int>('cnt');
  }

  /// Returns true if an active open shift exists locally in Drift SQLite.
  Future<bool> hasOpenLocalShift() async {
    final existing = await (_db.select(_db.shifts)
          ..where((t) => t.status.equals('open'))
          ..limit(1))
        .getSingleOrNull();
    return existing != null;
  }

  /// Returns true when the local device already queued an unpushed `shift.close`
  /// for [shiftId], preventing server recovery from reopening a locally closed shift.
  Future<bool> hasPendingCloseForShift(String shiftId) async {
    final pending = await (_db.select(_db.syncOutbox)
          ..where(
            (t) =>
                t.entityId.equals(shiftId) &
                t.operationType.equals('shift.close') &
                t.status.isIn(const ['pending', 'syncing']),
          )
          ..limit(1))
        .getSingleOrNull();
    return pending != null;
  }

  /// Returns true if this shift has any unpushed `shift.open` or `shift.close` ops.
  Future<bool> hasPendingShiftOpsFor(String shiftId) async {
    final pending = await (_db.select(_db.syncOutbox)
          ..where(
            (t) =>
                t.entityId.equals(shiftId) &
                t.operationType.isIn(const ['shift.open', 'shift.close']) &
                t.status.isIn(const ['pending', 'syncing']),
          )
          ..limit(1))
        .getSingleOrNull();
    return pending != null;
  }

  // --- Ring-Buffered Activity Logs ---

  Future<void> recordActivityLog({
    required String triggerSource,
    required String status,
    required int pushedCount,
    required int failedCount,
    required String pulledSummary,
    required int durationMs,
    String? errorMessage,
  }) async {
    await _db
        .into(_db.syncActivityLogs)
        .insert(
          SyncActivityLogsCompanion.insert(
            triggerSource: triggerSource,
            status: status,
            pushedCount: Value(pushedCount),
            failedCount: Value(failedCount),
            pulledSummary: Value(pulledSummary),
            durationMs: Value(durationMs),
            errorMessage: Value(errorMessage),
          ),
        );

    // Prune older entries beyond maxActivityLogs
    await _db.customStatement(
      '''
      DELETE FROM sync_activity_logs
      WHERE id NOT IN (
        SELECT id FROM sync_activity_logs ORDER BY id DESC LIMIT ?
      )
      ''',
      [maxActivityLogs],
    );
  }

  Stream<List<SyncActivityLog>> watchRecentLogs({int limit = 20}) {
    return (_db.select(_db.syncActivityLogs)
          ..orderBy([(t) => OrderingTerm.desc(t.id)])
          ..limit(limit))
        .watch();
  }

  /// Non-destructive idempotent backfill for devices upgrading from Drift v15 → v16.
  /// Moves any legacy `isOffline == true` shifts, cash logs, and transactions into `sync_outbox`.
  Future<int> backfillLegacyOfflineData() async {
    int count = 0;

    await _db.transaction(() async {
      // 1. Legacy offline shifts
      final offlineShifts = await (_db.select(
        _db.shifts,
      )..where((t) => t.isOffline.equals(true))).get();

      for (final s in offlineShifts) {
        final opType = s.status == 'closed' ? 'shift.close' : 'shift.open';
        final key = 'legacy-$opType-${s.id}';
        final exists = await (_db.select(_db.syncOutbox)
              ..where((t) => t.idempotencyKey.equals(key))
              ..limit(1))
            .getSingleOrNull();
        if (exists != null) continue;

        await enqueueOperation(
          idempotencyKey: key,
          operationType: opType,
          entityId: s.id,
          occurredAt: s.closedAt ?? s.openedAt,
          payload: {
            'shift_id': s.id,
            'user_id': s.userId,
            'previous_shift_id': s.previousShiftId,
            'opening_cash': s.openingCash,
            'expected_opening_cash': s.expectedOpeningCash,
            'closing_cash': s.closingCash,
            'retained_cash': s.retainedCash,
            'deposited_cash': s.depositedCash,
            'expected_cash': s.expectedCash,
            'total_sales': s.totalSales,
            'opening_note': s.openingNote,
            'closing_note': s.closingNote,
            'opened_at': s.openedAt.toIso8601String(),
            'closed_at': s.closedAt?.toIso8601String(),
          },
        );
        count++;
      }

      // 2. Legacy offline cash logs
      final offlineLogs = await (_db.select(
        _db.shiftCashLogs,
      )..where((t) => t.isOffline.equals(true))).get();

      for (final log in offlineLogs) {
        final key = 'legacy-cashlog-${log.id}';
        final exists = await (_db.select(_db.syncOutbox)
              ..where((t) => t.idempotencyKey.equals(key))
              ..limit(1))
            .getSingleOrNull();
        if (exists != null) continue;

        await enqueueOperation(
          idempotencyKey: key,
          operationType: 'shift.cash_log',
          entityId: log.id,
          occurredAt: log.createdAt,
          payload: {
            'id': log.id,
            'shift_id': log.shiftId,
            'type': log.type,
            'amount': log.amount,
            'note': log.note,
            'created_at': log.createdAt.toIso8601String(),
          },
        );
        count++;
      }

      // 3. Legacy offline transactions
      final offlineTxs = await (_db.select(_db.transactions)
            ..where(
              (t) =>
                  t.isOffline.equals(true) & t.syncStatus.isNotValue('synced'),
            )
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .get();

      for (final tx in offlineTxs) {
        final key = 'legacy-tx-${tx.id}';
        final exists = await (_db.select(_db.syncOutbox)
              ..where((t) => t.idempotencyKey.equals(key))
              ..limit(1))
            .getSingleOrNull();
        if (exists != null) continue;

        final items = await (_db.select(
          _db.transactionItems,
        )..where((i) => i.transactionId.equals(tx.id))).get();
        final payments = await (_db.select(
          _db.transactionPayments,
        )..where((p) => p.transactionId.equals(tx.id))).get();
        final promos = await (_db.select(
          _db.transactionPromos,
        )..where((p) => p.transactionId.equals(tx.id))).get();

        final itemsPayload = <Map<String, dynamic>>[];
        for (final item in items) {
          final mods = await (_db.select(
            _db.transactionItemModifiers,
          )..where((m) => m.transactionItemId.equals(item.id))).get();
          itemsPayload.add({
            'product_id': item.productId,
            'product_item_id': item.productItemId,
            'inventory_item_id': item.inventoryItemId,
            'product_name': item.productName,
            'price': item.price,
            'qty': item.qty,
            'discount_amount': item.discountAmount,
            'subtotal': item.subtotal,
            'promo_name': item.promoName,
            'notes': item.notes,
            'metadata': item.metadata != null ? jsonDecode(item.metadata!) : null,
            'modifiers': mods
                .map(
                  (m) => {
                    'modifier_option_id': m.modifierOptionId,
                    'modifier_name': m.modifierName,
                    'price': m.price,
                    'qty': m.qty,
                  },
                )
                .toList(),
          });
        }

        await enqueueOperation(
          idempotencyKey: key,
          operationType: 'transaction.create',
          entityId: tx.id,
          occurredAt: tx.createdAt,
          payload: {
            'offline_id': tx.offlineId ?? tx.id,
            'shift_id': tx.shiftId,
            'customer_id': tx.customerId,
            'channel': tx.channel,
            'type': tx.type,
            'transaction_number': tx.transactionNumber,
            'subtotal': tx.subtotal,
            'discount_amount': tx.discountAmount,
            'discount_type': tx.discountType,
            'discount_value': tx.discountValue,
            'promo_name': tx.promoName,
            'tax_amount': tx.taxAmount,
            'service_charge_amount': tx.serviceChargeAmount,
            'shipping_fee': tx.shippingFee,
            'total': tx.total,
            'payment_status': tx.paymentStatus,
            'status': tx.status,
            'notes': tx.notes,
            'items': itemsPayload,
            'payments': payments
                .map(
                  (p) => {
                    'payment_method_id': p.paymentMethodId,
                    'amount': p.amount,
                    'change_amount': p.changeAmount,
                    'payment_reference': p.paymentReference,
                    'paid_at': p.paidAt.toIso8601String(),
                  },
                )
                .toList(),
            'promos': promos
                .map(
                  (p) => {
                    'promo_id': p.promoId,
                    'promo_name': p.promoName,
                    'discount_type': p.discountType,
                    'discount_value': p.discountValue,
                    'discount_amount': p.discountAmount,
                  },
                )
                .toList(),
          },
        );
        count++;
      }
    });

    return count;
  }
}
