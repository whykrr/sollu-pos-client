import 'package:drift/drift.dart';

/// Local hybrid cache + offline store for Stock Conversion headers.
@DataClassName('StockConversionRow')
@TableIndex(name: 'idx_stock_conv_status_created', columns: {#status, #createdAt})
@TableIndex(name: 'idx_stock_conv_number', columns: {#conversionNumber})
class StockConversions extends Table {
  TextColumn get id => text()(); // UUID (client-generated or server UUID)
  TextColumn get conversionNumber => text()();
  TextColumn get conversionType =>
      text().withDefault(const Constant('one_to_one'))(); // one_to_one | many_to_one | one_to_many
  TextColumn get fromOutletId => text()();
  TextColumn get fromOutletName => text().nullable()();
  TextColumn get toOutletId => text()();
  TextColumn get toOutletName => text().nullable()();
  BoolColumn get isCrossOutlet =>
      boolean().withDefault(const Constant(false))();
  TextColumn get conversionMode =>
      text().withDefault(const Constant('direct'))(); // direct | with_receipt
  TextColumn get initiationType =>
      text().withDefault(const Constant('push'))(); // push | pull
  TextColumn get allocationMethod => text().nullable()(); // conversion_factor | sales_value
  TextColumn get templateId => text().nullable()();
  TextColumn get status =>
      text().withDefault(const Constant('draft'))(); // draft | requested | pending_approval | waiting_receipt | completed | rejected | voided
  BoolColumn get requiresApproval =>
      boolean().withDefault(const Constant(false))();
  RealColumn get yieldPercentage => real().nullable()();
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
  TextColumn get receivedBy => text().nullable()();
  TextColumn get receiverName => text().nullable()();
  DateTimeColumn get receivedAt => dateTime().nullable()();
  TextColumn get voidedBy => text().nullable()();
  TextColumn get voidedByName => text().nullable()();
  DateTimeColumn get voidedAt => dateTime().nullable()();
  TextColumn get voidReason => text().nullable()();
  IntColumn get itemsCount => integer().withDefault(const Constant(0))();
  BoolColumn get canViewHpp =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isOffline => boolean().withDefault(const Constant(false))();
  TextColumn get syncStatus =>
      text().withDefault(const Constant('synced'))(); // synced | pending | failed
  TextColumn get lastSyncError => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Line items belonging to a 1-to-1 [StockConversions] document.
@DataClassName('StockConversionItemRow')
@TableIndex(name: 'idx_stock_conv_items_conv_id', columns: {#stockConversionId})
class StockConversionItems extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get stockConversionId =>
      text().references(StockConversions, #id, onDelete: KeyAction.cascade)();
  TextColumn get templateId => text().nullable()();
  TextColumn get sourceInventoryItemId => text()();
  TextColumn get sourceName => text()();
  TextColumn get sourceCode => text().nullable()();
  TextColumn get sourceBarcode => text().nullable()();
  TextColumn get sourceUom => text().withDefault(const Constant('Pcs'))();
  RealColumn get sourceQty => real()();
  RealColumn get requestedSourceQty => real().nullable()();
  RealColumn get currentSourceStock => real().nullable()();
  RealColumn get currentSourceCost => real().nullable()();
  RealColumn get sourceUnitCost => real().nullable()();
  RealColumn get totalSourceCost => real().nullable()();
  RealColumn get sourceStockBefore => real().nullable()();
  RealColumn get sourceStockAfter => real().nullable()();

  TextColumn get targetInventoryItemId => text()();
  TextColumn get targetName => text()();
  TextColumn get targetCode => text().nullable()();
  TextColumn get targetBarcode => text().nullable()();
  TextColumn get targetUom => text().withDefault(const Constant('Pcs'))();
  RealColumn get targetQty => real()();
  RealColumn get requestedTargetQty => real().nullable()();
  RealColumn get currentTargetStock => real().nullable()();
  RealColumn get targetUnitCost => real().nullable()();
  RealColumn get targetStockBefore => real().nullable()();
  RealColumn get targetStockAfter => real().nullable()();

  RealColumn get qtyReceived => real().withDefault(const Constant(0.0))();
  RealColumn get qtyDifference => real().withDefault(const Constant(0.0))();
  TextColumn get differenceReason => text().nullable()();
  TextColumn get fulfillmentNote => text().nullable()();
  TextColumn get notes => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Multi-type lines belonging to Many-to-One or One-to-Many [StockConversions] documents.
@DataClassName('StockConversionLineRow')
@TableIndex(name: 'idx_stock_conv_lines_conv_id', columns: {#stockConversionId})
class StockConversionLines extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get stockConversionId =>
      text().references(StockConversions, #id, onDelete: KeyAction.cascade)();
  TextColumn get role => text()(); // source | target
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  TextColumn get inventoryItemId => text()();
  TextColumn get name => text()();
  TextColumn get code => text().nullable()();
  TextColumn get barcode => text().nullable()();
  TextColumn get uom => text().withDefault(const Constant('Pcs'))();
  RealColumn get qty => real()();
  RealColumn get qtyRequested => real().nullable()();
  TextColumn get fulfillmentNote => text().nullable()();
  RealColumn get conversionFactor => real().nullable()();
  RealColumn get referencePrice => real().nullable()();
  RealColumn get costAllocationRatio => real().nullable()();
  RealColumn get currentStock => real().nullable()();
  RealColumn get currentCost => real().nullable()();
  RealColumn get unitCost => real().nullable()();
  RealColumn get totalCost => real().nullable()();
  RealColumn get stockBefore => real().nullable()();
  RealColumn get stockAfter => real().nullable()();
  RealColumn get qtyReceived => real().withDefault(const Constant(0.0))();
  RealColumn get qtyDifference => real().withDefault(const Constant(0.0))();
  TextColumn get differenceReason => text().nullable()();
  TextColumn get notes => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
