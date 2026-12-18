import 'package:drift/drift.dart';

/// Local hybrid cache + offline store for Stock Adjustment headers.
@DataClassName('StockAdjustmentRow')
@TableIndex(name: 'idx_stock_adj_status_created', columns: {#status, #createdAt})
@TableIndex(name: 'idx_stock_adj_number', columns: {#adjustmentNumber})
class StockAdjustments extends Table {
  TextColumn get id => text()(); // UUID (client-generated or server UUID)
  TextColumn get outletId => text()();
  TextColumn get outletName => text().nullable()();
  TextColumn get adjustmentNumber => text()();
  TextColumn get status =>
      text().withDefault(const Constant('draft'))(); // draft | pending_approval | approved | rejected | voided
  BoolColumn get requiresApproval =>
      boolean().withDefault(const Constant(false))();
  TextColumn get notes => text().nullable()();
  TextColumn get createdBy => text().nullable()();
  TextColumn get creatorName => text().nullable()();
  TextColumn get approvedBy => text().nullable()();
  TextColumn get approverName => text().nullable()();
  DateTimeColumn get approvedAt => dateTime().nullable()();
  TextColumn get rejectedBy => text().nullable()();
  TextColumn get rejecterName => text().nullable()();
  DateTimeColumn get rejectedAt => dateTime().nullable()();
  TextColumn get rejectionReason => text().nullable()();
  TextColumn get voidedBy => text().nullable()();
  TextColumn get voidedByName => text().nullable()();
  DateTimeColumn get voidedAt => dateTime().nullable()();
  TextColumn get voidReason => text().nullable()();
  IntColumn get itemsCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isOffline => boolean().withDefault(const Constant(false))();
  TextColumn get syncStatus =>
      text().withDefault(const Constant('synced'))(); // synced | pending | failed
  TextColumn get lastSyncError => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Line items belonging to a [StockAdjustments] document.
@DataClassName('StockAdjustmentItemRow')
@TableIndex(name: 'idx_stock_adj_items_adj_id', columns: {#stockAdjustmentId})
class StockAdjustmentItems extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get stockAdjustmentId =>
      text().references(StockAdjustments, #id, onDelete: KeyAction.cascade)();
  TextColumn get inventoryItemId => text()();
  TextColumn get itemName => text()();
  TextColumn get sku => text().nullable()();
  TextColumn get uom => text().withDefault(const Constant('Pcs'))();
  TextColumn get reason => text()();
  TextColumn get movementType =>
      text().withDefault(const Constant('adjustment'))();
  RealColumn get qtyChange => real()();
  RealColumn get unitCost => real().nullable()();
  RealColumn get stockBefore => real().nullable()();
  RealColumn get stockAfter => real().nullable()();
  RealColumn get currentStockSnapshot => real().nullable()();
  TextColumn get description => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
