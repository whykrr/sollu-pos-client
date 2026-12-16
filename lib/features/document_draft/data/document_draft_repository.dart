import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/enums/document_draft_enums.dart';
import 'package:sollu_pos_client/core/network/api_endpoints.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/core/sync/data/sync_outbox_dao.dart';
import 'package:sollu_pos_client/core/sync/engine/sync_engine.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/features/document_draft/domain/document_draft_models.dart';

class DocumentDraftRepository {
  final AppDatabase _db;
  final DioClient _dioClient;
  final SyncOutboxDao _outboxDao;
  final OutletSettingsService _settingsService;
  final SyncEngine? _syncEngine;
  final Uuid _uuid = const Uuid();

  DocumentDraftRepository({
    required AppDatabase db,
    required DioClient dioClient,
    required SyncOutboxDao outboxDao,
    required OutletSettingsService settingsService,
    SyncEngine? syncEngine,
  }) : _db = db,
       _dioClient = dioClient,
       _outboxDao = outboxDao,
       _settingsService = settingsService,
       _syncEngine = syncEngine;

  String? get currentOutletId =>
      _settingsService.getOutletProfile()?['id']?.toString();

  String? get currentOutletName =>
      _settingsService.getOutletProfile()?['name']?.toString();

  // ──────────────────────────────────────────────────────────────────────────
  // 1. REACTIVE LOCAL WATCHERS (Isolated per Active Employee)
  // ──────────────────────────────────────────────────────────────────────────

  Stream<List<DocumentDraftItem>> watchMyDrafts({
    required String actorId,
    PosDraftDocumentType? documentType,
  }) {
    if (actorId.isEmpty) {
      return Stream.value(const <DocumentDraftItem>[]);
    }

    final query = _db.select(_db.documentDrafts)
      ..where((t) {
        final mine = t.assignedTo.equals(actorId);
        if (documentType != null) {
          return mine & t.documentType.equals(documentType.value);
        }
        return mine;
      })
      ..orderBy([(t) => OrderingTerm.desc(t.lastEditedAt)]);

    return query.watch().map(
      (rows) => rows.map(DocumentDraftItem.fromRow).toList(growable: false),
    );
  }

  Stream<int> watchMyDraftCount({required String actorId}) {
    if (actorId.isEmpty) return Stream.value(0);
    final expr = _db.documentDrafts.id.count();
    final query = _db.selectOnly(_db.documentDrafts)
      ..addColumns([expr])
      ..where(_db.documentDrafts.assignedTo.equals(actorId));
    return query.watchSingle().map((row) => row.read(expr) ?? 0);
  }

  Stream<int> watchModuleDraftCount({
    required String actorId,
    required PosDraftDocumentType documentType,
  }) {
    if (actorId.isEmpty) return Stream.value(0);
    final expr = _db.documentDrafts.id.count();
    final query = _db.selectOnly(_db.documentDrafts)
      ..addColumns([expr])
      ..where(
        _db.documentDrafts.assignedTo.equals(actorId) &
            _db.documentDrafts.documentType.equals(documentType.value),
      );
    return query.watchSingle().map((row) => row.read(expr) ?? 0);
  }

  Future<DocumentDraftItem?> getLocalDraftById(String id) async {
    final row = await (_db.select(_db.documentDrafts)
          ..where((t) => t.id.equals(id))
          ..limit(1))
        .getSingleOrNull();
    return row != null ? DocumentDraftItem.fromRow(row) : null;
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 2. OFFLINE-FIRST CRUD (Zero Domain Validation)
  // ──────────────────────────────────────────────────────────────────────────

  Future<DraftActionResult> saveDraft({
    String? existingDraftId,
    required String actorId,
    required String actorName,
    required PosDraftDocumentType documentType,
    required Map<String, dynamic> payload,
    String? customTitle,
    int schemaVersion = 1,
    bool preferOnline = true,
  }) async {
    if (actorId.isEmpty) {
      return const DraftActionResult(
        success: false,
        message: 'Silakan masuk menggunakan PIN karyawan terlebih dahulu.',
      );
    }

    final normalizedPayload = Map<String, dynamic>.from(payload);
    final outletId = currentOutletId;
    final outletName = currentOutletName;
    if (documentType == PosDraftDocumentType.stockTransfer) {
      normalizedPayload['from_outlet_id'] ??= outletId;
    } else {
      normalizedPayload['outlet_id'] ??= outletId;
    }

    final encodedPayload = jsonEncode(normalizedPayload);
    if (utf8.encode(encodedPayload).length >
        PosDraftSummaryBuilder.maxPayloadBytes) {
      return const DraftActionResult(
        success: false,
        message: 'Ukuran data draf melebihi batas maksimal 1 MB.',
      );
    }

    final id = (existingDraftId != null && existingDraftId.isNotEmpty)
        ? existingDraftId
        : _uuid.v4();
    final existing = await getLocalDraftById(id);
    final summary = PosDraftSummaryBuilder.build(
      type: documentType,
      payload: normalizedPayload,
      customTitle: customTitle,
    );
    final now = DateTime.now();

    // Try online direct first for immediate server confirmation when requested.
    if (preferOnline) {
      try {
        final response = await _dioClient.dio.post(
          ApiEndpoints.draftsV2,
          data: {
            'id': id,
            'actor_id': actorId,
            'document_type': documentType.value,
            'title': summary.title,
            'schema_version': schemaVersion,
            'summary_meta': summary.summaryMeta,
            'payload': normalizedPayload,
          },
        );
        final data = _extractDataMap(response.data);
        final draftJson = data?['draft'];
        if (draftJson is Map) {
          final serverDraft = DocumentDraftItem.fromApiJson(
            Map<String, dynamic>.from(draftJson),
          );
          await _db.transaction(() async {
            await _upsertLocalFromModel(serverDraft);
            await _outboxDao.coalescePendingDraftOps(
              serverDraft.id,
              isDelete: false,
            );
          });
          return DraftActionResult(
            success: true,
            message: 'Draf berhasil disimpan ke Pusat Draf.',
            draft: serverDraft,
          );
        }
      } on DioException catch (e) {
        if (!_isTransientNetworkError(e)) {
          return DraftActionResult(
            success: false,
            message: _formatDioError(e),
          );
        }
      } catch (_) {
        // Fall through to offline persistence
      }
    }

    // Offline fallback (or preferOnline == false): atomic Drift upsert + outbox coalesce.
    final createdBy = existing?.createdBy ?? actorId;
    final createdByName = existing?.createdByName ?? actorName;
    final assignedTo = existing?.assignedTo ?? actorId;
    final assignedToName = existing?.assignedToName ?? actorName;
    final createdAt = existing?.createdAt ?? now;
    final expiresAt = now.add(const Duration(days: 90));

    await _db.transaction(() async {
      await _db
          .into(_db.documentDrafts)
          .insertOnConflictUpdate(
            DocumentDraftsCompanion.insert(
              id: id,
              businessId: Value(existing?.businessId),
              outletId: Value(outletId ?? existing?.outletId),
              outletName: Value(outletName ?? existing?.outletName),
              documentType: documentType.value,
              title: summary.title,
              summaryMetaJson: Value(jsonEncode(summary.summaryMeta)),
              payloadJson: Value(encodedPayload),
              schemaVersion: Value(schemaVersion),
              createdBy: createdBy,
              createdByName: Value(createdByName),
              assignedTo: assignedTo,
              assignedToName: Value(assignedToName),
              assignedBy: Value(existing?.assignedBy),
              assignedByName: Value(existing?.assignedByName),
              assignedAt: Value(existing?.assignedAt),
              handoverNote: Value(existing?.handoverNote),
              lastEditedBy: Value(actorId),
              lastEditedByName: Value(actorName),
              lastEditedAt: now,
              expiresAt: Value(expiresAt),
              isOffline: const Value(true),
              syncStatus: const Value('pending'),
              lastSyncError: const Value(null),
              createdAt: createdAt,
              updatedAt: now,
            ),
          );

      await _outboxDao.coalescePendingDraftOps(id, isDelete: false);
      await _outboxDao.enqueueOperation(
        operationType: 'document_draft.upsert',
        entityId: id,
        occurredAt: now,
        payload: {
          'id': id,
          'actor_id': actorId,
          'document_type': documentType.value,
          'title': summary.title,
          'schema_version': schemaVersion,
          'summary_meta': summary.summaryMeta,
          'payload': normalizedPayload,
        },
      );
    });

    _syncEngine?.schedulePush(trigger: SyncTrigger.manual);
    final saved = await getLocalDraftById(id);

    return DraftActionResult(
      success: true,
      queuedOffline: true,
      message: 'Draf disimpan secara offline dan akan disinkronkan otomatis.',
      draft: saved,
    );
  }

  Future<DraftActionResult> deleteDraft({
    required String draftId,
    required String actorId,
    bool preferOnline = true,
  }) async {
    final existing = await getLocalDraftById(draftId);

    if (preferOnline && (existing == null || !existing.isOffline)) {
      try {
        await _dioClient.dio.delete(
          ApiEndpoints.draftDetailV2(draftId),
          data: {'actor_id': actorId},
        );
        await _db.transaction(() async {
          await (_db.delete(
            _db.documentDrafts,
          )..where((t) => t.id.equals(draftId))).go();
          await _outboxDao.coalescePendingDraftOps(draftId, isDelete: true);
        });
        return const DraftActionResult(
          success: true,
          message: 'Draf berhasil dihapus.',
        );
      } on DioException catch (e) {
        if (!_isTransientNetworkError(e)) {
          return DraftActionResult(
            success: false,
            message: _formatDioError(e),
          );
        }
      } catch (_) {}
    }

    await _db.transaction(() async {
      await (_db.delete(
        _db.documentDrafts,
      )..where((t) => t.id.equals(draftId))).go();

      final hadSyncedOrInflight = await _outboxDao.coalescePendingDraftOps(
        draftId,
        isDelete: true,
      );

      final shouldQueueServerDelete =
          hadSyncedOrInflight || (existing != null && !existing.isOffline);

      if (shouldQueueServerDelete) {
        await _outboxDao.enqueueOperation(
          operationType: 'document_draft.delete',
          entityId: draftId,
          occurredAt: DateTime.now(),
          payload: {'id': draftId, 'actor_id': actorId},
        );
      }
    });

    _syncEngine?.schedulePush(trigger: SyncTrigger.manual);
    return const DraftActionResult(
      success: true,
      queuedOffline: true,
      message: 'Draf dihapus dari perangkat dan menunggu sinkronisasi.',
    );
  }

  /// Removes a draft locally after an official document is published (or queued
  /// offline with `draft_id` attached to its outbox operation).
  Future<void> consumeLocalDraftOnPublish(String? draftId) async {
    if (draftId == null || draftId.isEmpty) return;
    await _db.transaction(() async {
      await (_db.delete(
        _db.documentDrafts,
      )..where((t) => t.id.equals(draftId))).go();
      await _outboxDao.coalescePendingDraftOps(draftId, isDelete: true);
    });
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 3. REMOTE REFRESH & ONLINE-ONLY HANDOVER / TEAM TABS
  // ──────────────────────────────────────────────────────────────────────────

  /// Syncs `mine` drafts from Cloud into Drift SQLite without overwriting
  /// local offline/pending edits. Removes stale synced rows no longer held by [actorId].
  Future<bool> refreshMyDraftsFromServer({required String actorId}) async {
    if (actorId.isEmpty) return false;
    try {
      final response = await _dioClient.dio.get(
        ApiEndpoints.draftsV2,
        queryParameters: {
          'actor_id': actorId,
          'tab': 'mine',
          'include_payload': 1,
        },
      );
      final data = _extractDataMap(response.data);
      final rawList = data?['drafts'];
      if (rawList is! List) return false;

      final serverDrafts = rawList
          .whereType<Map>()
          .map(
            (m) => DocumentDraftItem.fromApiJson(Map<String, dynamic>.from(m)),
          )
          .where((d) => d.id.isNotEmpty)
          .toList();
      final serverIds = serverDrafts.map((d) => d.id).toSet();

      await _db.transaction(() async {
        final localRows = await (_db.select(
          _db.documentDrafts,
        )..where((t) => t.assignedTo.equals(actorId))).get();
        final protectedIds = localRows
            .where((r) => r.isOffline || r.syncStatus == 'pending')
            .map((r) => r.id)
            .toSet();

        // Remove synced rows no longer present on server for this actor.
        for (final row in localRows) {
          if (!protectedIds.contains(row.id) && !serverIds.contains(row.id)) {
            await (_db.delete(
              _db.documentDrafts,
            )..where((t) => t.id.equals(row.id))).go();
          }
        }

        for (final draft in serverDrafts) {
          if (protectedIds.contains(draft.id)) continue;
          await _upsertLocalFromModel(draft);
        }
      });

      return true;
    } catch (_) {
      return false;
    }
  }

  /// Fetches `handed_over` or `team` tab directly from the server (Online-Only).
  Future<({bool success, List<DocumentDraftItem> drafts, bool canManageTeam, String? error})>
  fetchRemoteTabDrafts({
    required String actorId,
    required DraftCenterTab tab,
    PosDraftDocumentType? documentType,
    String? search,
  }) async {
    try {
      final params = <String, dynamic>{
        'actor_id': actorId,
        'tab': tab.value,
        'include_payload': tab == DraftCenterTab.team ? 1 : 0,
      };
      if (documentType != null) {
        params['document_type'] = documentType.value;
      }
      if (search != null && search.trim().isNotEmpty) {
        params['search'] = search.trim();
      }
      final response = await _dioClient.dio.get(
        ApiEndpoints.draftsV2,
        queryParameters: params,
      );
      final data = _extractDataMap(response.data);
      final rawList = data?['drafts'];
      final drafts = rawList is List
          ? rawList
                .whereType<Map>()
                .map(
                  (m) => DocumentDraftItem.fromApiJson(
                    Map<String, dynamic>.from(m),
                  ),
                )
                .toList()
          : const <DocumentDraftItem>[];
      return (
        success: true,
        drafts: drafts,
        canManageTeam: data?['can_manage_team'] == true,
        error: null,
      );
    } on DioException catch (e) {
      return (
        success: false,
        drafts: const <DocumentDraftItem>[],
        canManageTeam: false,
        error: _formatDioError(e),
      );
    } catch (e) {
      return (
        success: false,
        drafts: const <DocumentDraftItem>[],
        canManageTeam: false,
        error: 'Gagal memuat daftar draf: $e',
      );
    }
  }

  Future<DocumentDraftItem?> fetchRemoteDraftDetail({
    required String draftId,
    required String actorId,
  }) async {
    try {
      final response = await _dioClient.dio.get(
        ApiEndpoints.draftDetailV2(draftId),
        queryParameters: {'actor_id': actorId},
      );
      final data = _extractDataMap(response.data);
      final draftJson = data?['draft'];
      if (draftJson is Map) {
        return DocumentDraftItem.fromApiJson(
          Map<String, dynamic>.from(draftJson),
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<List<AssignableDraftUser>> fetchAssignableUsers({
    required String draftId,
    required String actorId,
    String? search,
  }) async {
    final params = <String, dynamic>{'actor_id': actorId};
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    final response = await _dioClient.dio.get(
      ApiEndpoints.draftAssignableUsersV2(draftId),
      queryParameters: params,
    );
    final data = _extractDataMap(response.data);
    final raw = data?['users'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map(
          (m) => AssignableDraftUser.fromApiJson(Map<String, dynamic>.from(m)),
        )
        .toList();
  }

  Future<DraftActionResult> assignDraft({
    required String draftId,
    required String actorId,
    required String assigneeId,
    String? handoverNote,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.draftAssignV2(draftId),
        data: {
          'actor_id': actorId,
          'assignee_id': assigneeId,
          if (handoverNote != null && handoverNote.trim().isNotEmpty)
            'handover_note': handoverNote.trim(),
        },
      );
      final data = _extractDataMap(response.data);
      final draftJson = data?['draft'];
      final updated = draftJson is Map
          ? DocumentDraftItem.fromApiJson(Map<String, dynamic>.from(draftJson))
          : null;

      // Single-holder handover: once assigned away, remove from local `mine` cache.
      if (updated != null && updated.assignedTo != actorId) {
        await (_db.delete(
          _db.documentDrafts,
        )..where((t) => t.id.equals(draftId))).go();
      }

      return DraftActionResult(
        success: true,
        message:
            response.data?['message']?.toString() ??
            'Draf berhasil diserahkan.',
        draft: updated,
      );
    } on DioException catch (e) {
      return DraftActionResult(success: false, message: _formatDioError(e));
    } catch (e) {
      return DraftActionResult(
        success: false,
        message: 'Gagal menyerahkan draf: $e',
      );
    }
  }

  Future<DraftActionResult> reclaimDraft({
    required String draftId,
    required String actorId,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.draftReclaimV2(draftId),
        data: {'actor_id': actorId},
      );
      final data = _extractDataMap(response.data);
      final draftJson = data?['draft'];
      final updated = draftJson is Map
          ? DocumentDraftItem.fromApiJson(Map<String, dynamic>.from(draftJson))
          : null;

      // Refresh full detail with payload so it's immediately resumable offline.
      if (updated != null) {
        final full =
            await fetchRemoteDraftDetail(draftId: draftId, actorId: actorId) ??
            updated;
        await _upsertLocalFromModel(full);
        return DraftActionResult(
          success: true,
          message:
              response.data?['message']?.toString() ??
              'Draf berhasil ditarik kembali.',
          draft: full,
        );
      }

      return DraftActionResult(
        success: true,
        message:
            response.data?['message']?.toString() ??
            'Draf berhasil ditarik kembali.',
      );
    } on DioException catch (e) {
      return DraftActionResult(success: false, message: _formatDioError(e));
    } catch (e) {
      return DraftActionResult(
        success: false,
        message: 'Gagal menarik kembali draf: $e',
      );
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // INTERNAL HELPERS
  // ──────────────────────────────────────────────────────────────────────────

  Future<void> _upsertLocalFromModel(DocumentDraftItem draft) async {
    await _db
        .into(_db.documentDrafts)
        .insertOnConflictUpdate(
          DocumentDraftsCompanion.insert(
            id: draft.id,
            businessId: Value(draft.businessId),
            outletId: Value(draft.outletId),
            outletName: Value(draft.outletName),
            documentType: draft.documentType.value,
            title: draft.title,
            summaryMetaJson: Value(jsonEncode(draft.summaryMeta)),
            payloadJson: Value(jsonEncode(draft.payload)),
            schemaVersion: Value(draft.schemaVersion),
            createdBy: draft.createdBy,
            createdByName: Value(draft.createdByName),
            assignedTo: draft.assignedTo,
            assignedToName: Value(draft.assignedToName),
            assignedBy: Value(draft.assignedBy),
            assignedByName: Value(draft.assignedByName),
            assignedAt: Value(draft.assignedAt),
            handoverNote: Value(draft.handoverNote),
            lastEditedBy: Value(draft.lastEditedBy),
            lastEditedByName: Value(draft.lastEditedByName),
            lastEditedAt: draft.lastEditedAt,
            expiresAt: Value(draft.expiresAt),
            isOffline: const Value(false),
            syncStatus: const Value('synced'),
            lastSyncError: const Value(null),
            createdAt: draft.createdAt,
            updatedAt: draft.updatedAt,
          ),
        );
  }

  Map<String, dynamic>? _extractDataMap(dynamic body) {
    if (body is Map && body['data'] is Map) {
      return Map<String, dynamic>.from(body['data'] as Map);
    }
    return null;
  }

  bool _isTransientNetworkError(DioException e) {
    return e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError ||
        e.error is SocketException;
  }

  String _formatDioError(DioException e) {
    if (_isTransientNetworkError(e)) {
      return 'Tidak dapat terhubung ke server. Fitur ini membutuhkan koneksi internet aktif.';
    }
    final data = e.response?.data;
    if (data is Map) {
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) {
          return first.first.toString();
        }
      }
      final msg = data['message']?.toString();
      if (msg != null && msg.isNotEmpty) return msg;
    }
    return 'Terjadi kesalahan (${e.response?.statusCode ?? 'jaringan'}).';
  }
}
