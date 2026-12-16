import 'package:drift/drift.dart';

/// Local Drift table for Pusat Draf Dokumen (Document Draft Center).
/// Supports offline-first create/update/delete for POS inventory drafts
/// isolated per active employee (`assignedTo` / `createdBy`).
@DataClassName('DocumentDraftRow')
@TableIndex(
  name: 'idx_doc_drafts_assigned_type_updated',
  columns: {#assignedTo, #documentType, #updatedAt},
)
@TableIndex(
  name: 'idx_doc_drafts_creator_assigned',
  columns: {#createdBy, #assignedTo},
)
class DocumentDrafts extends Table {
  TextColumn get id => text()(); // UUID
  TextColumn get businessId => text().nullable()();
  TextColumn get outletId => text().nullable()();
  TextColumn get outletName => text().nullable()();
  TextColumn get documentType => text()(); // stock_adjustment | stock_conversion | stock_transfer
  TextColumn get title => text()();
  TextColumn get summaryMetaJson => text().withDefault(const Constant('{}'))();
  TextColumn get payloadJson => text().withDefault(const Constant('{}'))();
  IntColumn get schemaVersion => integer().withDefault(const Constant(1))();

  TextColumn get createdBy => text()();
  TextColumn get createdByName => text().nullable()();
  TextColumn get assignedTo => text()();
  TextColumn get assignedToName => text().nullable()();
  TextColumn get assignedBy => text().nullable()();
  TextColumn get assignedByName => text().nullable()();
  DateTimeColumn get assignedAt => dateTime().nullable()();
  TextColumn get handoverNote => text().nullable()();

  TextColumn get lastEditedBy => text().nullable()();
  TextColumn get lastEditedByName => text().nullable()();
  DateTimeColumn get lastEditedAt => dateTime()();
  DateTimeColumn get expiresAt => dateTime().nullable()();

  BoolColumn get isOffline => boolean().withDefault(const Constant(false))();
  TextColumn get syncStatus =>
      text().withDefault(const Constant('pending'))(); // pending | synced | failed
  TextColumn get lastSyncError => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
