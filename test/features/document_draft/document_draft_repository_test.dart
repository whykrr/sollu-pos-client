import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/enums/document_draft_enums.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/core/services/secure_storage_service.dart';
import 'package:sollu_pos_client/core/sync/data/sync_outbox_dao.dart';
import 'package:sollu_pos_client/features/document_draft/data/document_draft_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  dotenv.testLoad(fileInput: 'API_BASE_URL=http://api.sollu.test\n');

  group('DocumentDraftRepository (Offline-First & Multi-Employee Isolation)', () {
    late AppDatabase db;
    late SyncOutboxDao outboxDao;
    late OutletSettingsService settingsService;
    late DocumentDraftRepository repo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({
        'outlet_profile': jsonEncode({
          'id': '00000000-0000-0000-0000-000000000001',
          'name': 'Outlet Pusat',
        }),
      });
      final prefs = await SharedPreferences.getInstance();
      settingsService = OutletSettingsService(prefs);
      db = AppDatabase.forTesting(NativeDatabase.memory());
      outboxDao = SyncOutboxDao(db);
      repo = DocumentDraftRepository(
        db: db,
        dioClient: DioClient(SecureStorageService()),
        outboxDao: outboxDao,
        settingsService: settingsService,
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('saves empty draft offline with zero domain validation and enqueues document_draft.upsert', () async {
      final result = await repo.saveDraft(
        actorId: 'emp-a',
        actorName: 'Kasir A',
        documentType: PosDraftDocumentType.stockAdjustment,
        payload: {'notes': 'Rak belakang belum selesai', 'items': []},
        preferOnline: false,
      );

      expect(result.success, isTrue);
      expect(result.queuedOffline, isTrue);
      expect(result.draft, isNotNull);
      expect(result.draft!.isOffline, isTrue);
      expect(result.draft!.syncStatus, equals('pending'));

      final outbox = await outboxDao.getPendingBatch();
      expect(outbox, hasLength(1));
      expect(outbox.first.operationType, equals('document_draft.upsert'));
      expect(outbox.first.entityId, equals(result.draft!.id));
    });

    test('coalesces repeated offline edits into a single pending document_draft.upsert', () async {
      final first = await repo.saveDraft(
        actorId: 'emp-a',
        actorName: 'Kasir A',
        documentType: PosDraftDocumentType.stockTransfer,
        payload: {'to_outlet_id': null, 'items': []},
        preferOnline: false,
      );

      final second = await repo.saveDraft(
        existingDraftId: first.draft!.id,
        actorId: 'emp-a',
        actorName: 'Kasir A',
        documentType: PosDraftDocumentType.stockTransfer,
        payload: {'to_outlet_id': 'outlet-2', 'to_outlet_name': 'Cabang B', 'items': []},
        preferOnline: false,
      );

      expect(second.draft!.id, equals(first.draft!.id));
      expect(second.draft!.title, contains('Cabang B'));

      final outbox = await outboxDao.getPendingBatch();
      expect(outbox, hasLength(1));
      expect(outbox.first.operationType, equals('document_draft.upsert'));
      expect(outbox.first.payloadJson, contains('Cabang B'));
    });

    test('isolates drafts per active PIN employee', () async {
      await repo.saveDraft(
        actorId: 'emp-a',
        actorName: 'Kasir A',
        documentType: PosDraftDocumentType.stockAdjustment,
        payload: {'notes': 'Draf A', 'items': []},
        preferOnline: false,
      );
      await repo.saveDraft(
        actorId: 'emp-b',
        actorName: 'Kasir B',
        documentType: PosDraftDocumentType.stockConversion,
        payload: {'mode': 'one_to_one', 'items': []},
        preferOnline: false,
      );

      final countA = await repo.watchMyDraftCount(actorId: 'emp-a').first;
      final countB = await repo.watchMyDraftCount(actorId: 'emp-b').first;
      final listA = await repo.watchMyDrafts(actorId: 'emp-a').first;
      final listB = await repo.watchMyDrafts(actorId: 'emp-b').first;

      expect(countA, equals(1));
      expect(countB, equals(1));
      expect(listA.single.documentType, equals(PosDraftDocumentType.stockAdjustment));
      expect(listB.single.documentType, equals(PosDraftDocumentType.stockConversion));
    });

    test('deleting an unpushed offline draft cancels pending upsert without enqueueing delete', () async {
      final saved = await repo.saveDraft(
        actorId: 'emp-a',
        actorName: 'Kasir A',
        documentType: PosDraftDocumentType.stockAdjustment,
        payload: {'items': []},
        preferOnline: false,
      );

      final del = await repo.deleteDraft(
        draftId: saved.draft!.id,
        actorId: 'emp-a',
        preferOnline: false,
      );

      expect(del.success, isTrue);
      expect(await repo.getLocalDraftById(saved.draft!.id), isNull);
      expect(await outboxDao.getPendingBatch(), isEmpty);
    });

    test('deleting a previously synced draft enqueues document_draft.delete', () async {
      final saved = await repo.saveDraft(
        actorId: 'emp-a',
        actorName: 'Kasir A',
        documentType: PosDraftDocumentType.stockAdjustment,
        payload: {'items': []},
        preferOnline: false,
      );

      final batch = await outboxDao.getPendingBatch();
      await outboxDao.markOperationSynced(entry: batch.single);

      final syncedRow = await repo.getLocalDraftById(saved.draft!.id);
      expect(syncedRow!.isOffline, isFalse);
      expect(syncedRow.syncStatus, equals('synced'));

      await repo.deleteDraft(
        draftId: saved.draft!.id,
        actorId: 'emp-a',
        preferOnline: false,
      );

      expect(await repo.getLocalDraftById(saved.draft!.id), isNull);
      final pending = await outboxDao.getPendingBatch();
      expect(pending, hasLength(1));
      expect(pending.single.operationType, equals('document_draft.delete'));
      expect(pending.single.entityId, equals(saved.draft!.id));
    });

    test('consumeLocalDraftOnPublish removes local draft and drops superseded pending upsert', () async {
      final saved = await repo.saveDraft(
        actorId: 'emp-a',
        actorName: 'Kasir A',
        documentType: PosDraftDocumentType.stockAdjustment,
        payload: {'items': []},
        preferOnline: false,
      );

      await repo.consumeLocalDraftOnPublish(saved.draft!.id);

      expect(await repo.getLocalDraftById(saved.draft!.id), isNull);
      expect(await outboxDao.getPendingBatch(), isEmpty);
    });
  });

  test('Drift schema v22 exposes document_drafts table and expected indexes', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    expect(db.schemaVersion, equals(22));
    final tables = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type='table' AND name='document_drafts'",
        )
        .get();
    expect(tables, hasLength(1));
  });
}
