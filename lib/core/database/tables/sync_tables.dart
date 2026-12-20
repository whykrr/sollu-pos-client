import 'package:drift/drift.dart';

/// Unified FIFO Outbox for all offline POS mutations:
/// `shift.open`, `shift.close`, `shift.cash_log`, `transaction.create`, `transaction.void`.
@DataClassName('SyncOutboxEntry')
@TableIndex(name: 'idx_sync_outbox_status_seq', columns: {#status, #sequence})
@TableIndex(name: 'idx_sync_outbox_entity', columns: {#entityId})
class SyncOutbox extends Table {
  /// Auto-incrementing monotonic sequence guaranteeing strict FIFO push order.
  IntColumn get sequence => integer().autoIncrement()();

  /// UUID serving as both row identifier and server `idempotency_key`.
  TextColumn get idempotencyKey => text().unique()();

  /// Operation type: shift.open | shift.close | shift.cash_log | transaction.create | transaction.void
  TextColumn get operationType => text()();

  /// Target domain entity UUID (shiftId, cashLogId, transactionId).
  TextColumn get entityId => text()();

  /// Serialized JSON payload ready for POST /v2/pos/sync/push.
  TextColumn get payloadJson => text()();

  /// Original client occurrence timestamp (preserved for offline sales/shifts).
  DateTimeColumn get occurredAt => dateTime()();

  /// pending | syncing | synced | failed | quarantined
  TextColumn get status => text().withDefault(const Constant('pending'))();

  IntColumn get attempts => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextRetryAt => dateTime().nullable()();
  TextColumn get lastErrorCode => text().nullable()();
  TextColumn get lastErrorMessage => text().nullable()();
  TextColumn get serverDeadLetterId => text().nullable()();
  TextColumn get lastTraceId => text().nullable()();
  DateTimeColumn get quarantinedAt => dateTime().nullable()();
  TextColumn get quarantineNote => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get syncedAt => dateTime().nullable()();
}

/// Tracks un-synced local stock mutations separated from authoritative `inventories.stock`.
/// Effective Local Stock = `inventories.stock + SUM(local_stock_reservations.delta_qty)`.
/// Sale inserts negative delta (-qty); Void inserts positive delta (+qty).
/// Cleared atomically in the same DB transaction when the corresponding outbox entry succeeds.
@DataClassName('LocalStockReservation')
@TableIndex(name: 'idx_lsr_inventory_item', columns: {#inventoryItemId})
@TableIndex(name: 'idx_lsr_outbox_key', columns: {#outboxKey})
class LocalStockReservations extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get outboxKey => text()(); // Matches SyncOutbox.idempotencyKey
  TextColumn get inventoryItemId => text()();
  RealColumn get deltaQty => real()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Authoritative server-only sync state & watermarks (never overwritten by local DateTime.now()).
@DataClassName('SyncStateEntry')
class SyncStates extends Table {
  TextColumn get key => text()(); // e.g. 'outlet_cursor'
  TextColumn get serverCursor => text().nullable()();
  DateTimeColumn get lastFullSyncAt => dateTime().nullable()();
  DateTimeColumn get lastSuccessSyncAt => dateTime().nullable()();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Ring-buffered local sync activity log (last 20–50 entries) for Sync Center diagnostics.
@DataClassName('SyncActivityLog')
class SyncActivityLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get triggerSource =>
      text()(); // manual | checkout | void_tx | shift | reverb | reconnect | heartbeat | full_resync | retry
  TextColumn get status => text()(); // success | partial | failed
  IntColumn get pushedCount => integer().withDefault(const Constant(0))();
  IntColumn get failedCount => integer().withDefault(const Constant(0))();
  TextColumn get pulledSummary => text().withDefault(const Constant(''))();
  IntColumn get durationMs => integer().withDefault(const Constant(0))();
  TextColumn get errorMessage => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
