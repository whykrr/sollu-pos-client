import 'package:drift/drift.dart';

/// Local Drift cache for Stock Transfer headers (Online-Only mutations, fast local history).
@DataClassName('StockTransferRow')
@TableIndex(name: 'idx_stock_tf_status_created', columns: {#status, #createdAt})
@TableIndex(name: 'idx_stock_tf_number', columns: {#transferNumber})
class StockTransfers extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get transferNumber => text()();
  TextColumn get fromOutletId => text()();
  TextColumn get fromOutletName => text().nullable()();
  TextColumn get toOutletId => text()();
  TextColumn get toOutletName => text().nullable()();
  TextColumn get transferMode =>
      text().withDefault(const Constant('direct'))(); // direct | two_step
  TextColumn get initiationType =>
      text().withDefault(const Constant('push'))(); // push | pull
  TextColumn get status =>
      text().withDefault(const Constant('draft'))(); // draft | requested | pending | approved | in_transit | completed | rejected | void
  BoolColumn get requiresApproval =>
      boolean().withDefault(const Constant(false))();
  TextColumn get notes => text().nullable()();
  TextColumn get requestedBy => text().nullable()();
  TextColumn get requesterName => text().nullable()();
  TextColumn get approvedBy => text().nullable()();
  TextColumn get approverName => text().nullable()();
  TextColumn get shippedBy => text().nullable()();
  TextColumn get shipperName => text().nullable()();
  DateTimeColumn get shippedAt => dateTime().nullable()();
  TextColumn get receivedBy => text().nullable()();
  TextColumn get receiverName => text().nullable()();
  DateTimeColumn get receivedAt => dateTime().nullable()();
  TextColumn get rejectedBy => text().nullable()();
  TextColumn get rejecterName => text().nullable()();
  DateTimeColumn get rejectedAt => dateTime().nullable()();
  TextColumn get rejectionReason => text().nullable()();
  TextColumn get voidedBy => text().nullable()();
  TextColumn get voidedByName => text().nullable()();
  DateTimeColumn get voidedAt => dateTime().nullable()();
  TextColumn get voidReason => text().nullable()();
  IntColumn get itemsCount => integer().withDefault(const Constant(0))();
  BoolColumn get canViewHpp =>
      boolean().withDefault(const Constant(false))();
  RealColumn get totalCost => real().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Line items belonging to [StockTransfers].
@DataClassName('StockTransferItemRow')
@TableIndex(name: 'idx_stock_tf_items_tf_id', columns: {#stockTransferId})
class StockTransferItems extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get stockTransferId =>
      text().references(StockTransfers, #id, onDelete: KeyAction.cascade)();
  TextColumn get inventoryItemId => text()();
  TextColumn get name => text()();
  TextColumn get sku => text().nullable()();
  TextColumn get barcode => text().nullable()();
  TextColumn get uom => text().withDefault(const Constant('Pcs'))();
  RealColumn get qty => real()();
  RealColumn get qtyRequested => real().nullable()();
  TextColumn get fulfillmentNote => text().nullable()();
  RealColumn get qtyReceived => real().withDefault(const Constant(0.0))();
  RealColumn get qtyDifference => real().withDefault(const Constant(0.0))();
  TextColumn get differenceReason => text().nullable()();
  RealColumn get currentStock => real().nullable()();
  RealColumn get currentCost => real().nullable()();
  RealColumn get unitCost => real().nullable()();
  RealColumn get totalCost => real().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
