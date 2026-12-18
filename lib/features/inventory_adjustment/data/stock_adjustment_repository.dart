import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/enums/stock_adjustment_enums.dart';
import 'package:sollu_pos_client/core/network/api_endpoints.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/core/sync/data/sync_outbox_dao.dart';
import 'package:sollu_pos_client/core/sync/engine/sync_engine.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/features/document_draft/data/document_draft_repository.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/domain/stock_adjustment_models.dart';

class StockAdjustmentRepository {
  final AppDatabase _db;
  final DioClient _dioClient;
  final SyncOutboxDao _outboxDao;
  final OutletSettingsService _settingsService;
  final SyncEngine? _syncEngine;
  final DocumentDraftRepository? _draftRepository;
  final Uuid _uuid = const Uuid();

  StockAdjustmentRepository({
    required AppDatabase db,
    required DioClient dioClient,
    required SyncOutboxDao outboxDao,
    required OutletSettingsService settingsService,
    SyncEngine? syncEngine,
    DocumentDraftRepository? draftRepository,
  }) : _db = db,
       _dioClient = dioClient,
       _outboxDao = outboxDao,
       _settingsService = settingsService,
       _syncEngine = syncEngine,
       _draftRepository = draftRepository;

  // ──────────────────────────────────────────────────────────────────────────
  // 1. HYBRID READS (Reactive Local SQLite + Paginated Remote Upsert)
  // ──────────────────────────────────────────────────────────────────────────

  Stream<List<StockAdjustmentRow>> watchLocalAdjustments() {
    return (_db.select(_db.stockAdjustments)
          ..where((t) => t.status.isNotValue('draft'))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Stream<StockAdjustmentWithItems?> watchAdjustmentDetail(String id) {
    final headerStream = (_db.select(_db.stockAdjustments)
          ..where((t) => t.id.equals(id))
          ..limit(1))
        .watchSingleOrNull();

    return headerStream.asyncMap((header) async {
      if (header == null) return null;
      final items = await (_db.select(_db.stockAdjustmentItems)
            ..where((t) => t.stockAdjustmentId.equals(id)))
          .get();
      return StockAdjustmentWithItems(header: header, items: items);
    });
  }

  Future<StockAdjustmentWithItems?> getLocalAdjustmentDetail(String id) async {
    final header = await (_db.select(_db.stockAdjustments)
          ..where((t) => t.id.equals(id))
          ..limit(1))
        .getSingleOrNull();
    if (header == null) return null;
    final items = await (_db.select(_db.stockAdjustmentItems)
          ..where((t) => t.stockAdjustmentId.equals(id)))
        .get();
    return StockAdjustmentWithItems(header: header, items: items);
  }

  /// Reactive stream of sellable `variant_sku` inventory items in the outlet
  /// using Effective Local Stock = `inventories.stock + SUM(local_stock_reservations.delta_qty)`.
  Stream<List<AdjustableInventoryItem>> watchAdjustableInventoryItems() {
    return _db
        .customSelect(
          '''
          SELECT
            i.id AS inventory_item_id,
            i.product_id AS product_id,
            i.product_item_id AS product_item_id,
            COALESCE(NULLIF(i.name, ''), pi.name, p.name) AS display_name,
            COALESCE(NULLIF(pi.sku, ''), NULLIF(i.sku, ''), p.sku) AS sku,
            COALESCE(NULLIF(pi.barcode, ''), NULLIF(i.barcode, ''), p.barcode) AS barcode,
            COALESCE(NULLIF(i.unit, ''), NULLIF(pi.unit, ''), p.unit, 'Pcs') AS uom,
            COALESCE(i.stock, 0.0) + COALESCE(
              (SELECT SUM(delta_qty) FROM local_stock_reservations WHERE inventory_item_id = i.id),
              0.0
            ) AS effective_stock,
            COALESCE(i.average_cost, 0.0) AS average_cost
          FROM inventories i
          INNER JOIN product_items pi ON pi.id = i.product_item_id
          INNER JOIN products p ON p.id = i.product_id
          WHERE i.is_active = 1
            AND pi.is_active = 1
            AND p.product_type != 'service'
          ORDER BY display_name ASC
          ''',
          readsFrom: {
            _db.inventories,
            _db.productItems,
            _db.products,
            _db.localStockReservations,
          },
        )
        .watch()
        .map(
          (rows) => rows
              .map(
                (r) => AdjustableInventoryItem(
                  inventoryItemId: r.read<String>('inventory_item_id'),
                  productId: r.read<String>('product_id'),
                  productItemId: r.readNullable<String>('product_item_id'),
                  name: r.read<String>('display_name'),
                  sku: r.readNullable<String>('sku'),
                  barcode: r.readNullable<String>('barcode'),
                  uom: r.read<String>('uom'),
                  effectiveStock: r.read<double>('effective_stock'),
                  averageCost: r.read<double>('average_cost'),
                ),
              )
              .toList(),
        );
  }

  /// Fetch paginated stock adjustments from `/v2/pos/stock-adjustments` and upsert into Drift
  /// without overwriting un-synced local offline records.
  Future<RemoteAdjustmentFetchResult> fetchRemoteAdjustments({
    required StockAdjustmentFilterState filter,
    String? actorId,
    int page = 1,
    int perPage = 25,
  }) async {
    try {
      final range = filter.resolveDateRange();
      final queryParams = <String, dynamic>{
        'page': page,
        'per_page': perPage,
        'sort': filter.sortField.apiField,
        'direction': filter.sortAscending ? 'asc' : 'desc',
        'exclude_drafts': 1,
      };
      if (actorId != null && actorId.isNotEmpty) {
        queryParams['actor_id'] = actorId;
      }
      if (filter.search.trim().isNotEmpty) {
        queryParams['search'] = filter.search.trim();
      }
      if (filter.status != null && filter.status!.isNotEmpty) {
        queryParams['status'] = filter.status;
      }
      if (range.from != null) {
        queryParams['date_from'] = DateFormat('yyyy-MM-dd').format(range.from!);
      }
      if (range.to != null) {
        queryParams['date_to'] = DateFormat('yyyy-MM-dd').format(range.to!);
      }

      final response = await _dioClient.dio.get(
        ApiEndpoints.stockAdjustmentsV2,
        queryParameters: queryParams,
      );

      final data = _extractDataMap(response.data);
      if (data == null) {
        return const RemoteAdjustmentFetchResult(
          success: false,
          errorMessage: 'Format respons server tidak valid.',
        );
      }

      if (data['policy'] is Map) {
        await _settingsService.applyInventoryPolicySnapshot(
          Map<String, dynamic>.from(data['policy'] as Map),
        );
      }

      final rawList = data['adjustments'];
      final adjMaps = rawList is List
          ? rawList
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
          : const <Map<String, dynamic>>[];

      if (adjMaps.isNotEmpty) {
        await _upsertSyncedAdjustments(adjMaps);
      }

      final meta = data['meta'] is Map
          ? Map<String, dynamic>.from(data['meta'] as Map)
          : const <String, dynamic>{};

      return RemoteAdjustmentFetchResult(
        success: true,
        fetchedCount: adjMaps.length,
        totalRemote: _parseInt(meta['total'], fallback: adjMaps.length),
        currentPage: _parseInt(meta['current_page'], fallback: page),
        hasMore: meta['has_more'] == true,
      );
    } on DioException catch (e) {
      return RemoteAdjustmentFetchResult(
        success: false,
        errorMessage: _formatDioError(e),
      );
    } catch (e) {
      return RemoteAdjustmentFetchResult(
        success: false,
        errorMessage: 'Gagal memuat data penyesuaian stok: $e',
      );
    }
  }

  /// Fetch fresh detail from server and upsert into SQLite.
  Future<StockAdjustmentWithItems?> fetchRemoteAdjustmentDetail(
    String id, {
    String? actorId,
  }) async {
    try {
      final response = await _dioClient.dio.get(
        ApiEndpoints.stockAdjustmentDetailV2(id),
        queryParameters: actorId != null ? {'actor_id': actorId} : null,
      );
      final data = _extractDataMap(response.data);
      if (data == null) return getLocalAdjustmentDetail(id);

      if (data['policy'] is Map) {
        await _settingsService.applyInventoryPolicySnapshot(
          Map<String, dynamic>.from(data['policy'] as Map),
        );
      }

      if (data['adjustment'] is Map) {
        await _upsertSyncedAdjustments([
          Map<String, dynamic>.from(data['adjustment'] as Map),
        ]);
      }
      return getLocalAdjustmentDetail(id);
    } catch (_) {
      return getLocalAdjustmentDetail(id);
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 2. HYBRID CERDAS MUTATIONS (Online-First + Offline Outbox for Create/Draft)
  // ──────────────────────────────────────────────────────────────────────────

  Future<AdjustmentActionResult> createAdjustment({
    required String actorId,
    required String actorName,
    required bool isDraft,
    required bool requiresSupervision,
    required List<AdjustmentFormLineItem> items,
    String? notes,
    String? draftId,
  }) async {
    if (items.isEmpty) {
      return const AdjustmentActionResult(
        success: false,
        message: 'Minimal 1 barang harus ditambahkan.',
      );
    }

    final adjustmentId = _uuid.v4();
    final now = DateTime.now();
    final apiPayload = {
      'id': adjustmentId,
      if (!isDraft && draftId != null && draftId.isNotEmpty)
        'draft_id': draftId,
      'actor_id': actorId,
      'occurred_at': now.toIso8601String(),
      'notes': notes?.trim().isNotEmpty == true ? notes!.trim() : null,
      'is_draft': isDraft,
      'items': items.map((e) => e.toApiJson()).toList(),
    };

    // 1. Try Online Direct first
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.stockAdjustmentsV2,
        data: apiPayload,
      );
      final data = _extractDataMap(response.data);
      if (data != null) {
        await _applyRemoteMutationResponse(data);
        if (!isDraft && draftId != null && draftId.isNotEmpty) {
          await _draftRepository?.consumeLocalDraftOnPublish(draftId);
        }
        final detail = await getLocalAdjustmentDetail(adjustmentId);
        return AdjustmentActionResult(
          success: true,
          message:
              response.data?['message']?.toString() ??
              'Penyesuaian stok berhasil disimpan.',
          detail: detail,
        );
      }
    } on DioException catch (e) {
      if (!_isTransientNetworkError(e)) {
        return AdjustmentActionResult(
          success: false,
          message: _formatDioError(e),
        );
      }
      // Fall through to Offline Outbox on transient network error
    }

    // 2. Offline Fallback (Hybrid Cerdas)
    final targetStatus = isDraft
        ? AdjustmentStatus.draft
        : (requiresSupervision
              ? AdjustmentStatus.pendingApproval
              : AdjustmentStatus.approved);

    // Local non-negative stock guard when directly applying offline
    if (targetStatus == AdjustmentStatus.approved) {
      for (final item in items) {
        if (item.projectedStock < -0.0001) {
          return AdjustmentActionResult(
            success: false,
            message:
                'Stok tidak mencukupi untuk ${item.name}. Stok saat ini: ${item.currentStock}, perubahan: ${item.qtyChange}.',
          );
        }
      }
    }

    final profile = _settingsService.getOutletProfile();
    final outletId = profile?['id']?.toString() ?? 'default-outlet';
    final outletName = profile?['name']?.toString() ?? 'Outlet';
    final localNumber =
        'ADJ-LOCAL-${DateFormat('HHmmss').format(now)}';

    final reservations = targetStatus == AdjustmentStatus.approved
        ? items
              .map(
                (i) => StockReservationInput(
                  inventoryItemId: i.inventoryItemId,
                  deltaQty: i.qtyChange ?? 0.0,
                ),
              )
              .toList()
        : const <StockReservationInput>[];

    await _db.transaction(() async {
      await _db.into(_db.stockAdjustments).insert(
            StockAdjustmentsCompanion.insert(
              id: adjustmentId,
              outletId: outletId,
              outletName: Value(outletName),
              adjustmentNumber: localNumber,
              status: Value(targetStatus.value),
              requiresApproval: Value(
                targetStatus == AdjustmentStatus.pendingApproval,
              ),
              notes: Value(
                notes?.trim().isNotEmpty == true ? notes!.trim() : null,
              ),
              createdBy: Value(actorId),
              creatorName: Value(actorName),
              approvedBy: Value(
                targetStatus == AdjustmentStatus.approved ? actorId : null,
              ),
              approverName: Value(
                targetStatus == AdjustmentStatus.approved ? actorName : null,
              ),
              approvedAt: Value(
                targetStatus == AdjustmentStatus.approved ? now : null,
              ),
              itemsCount: Value(items.length),
              createdAt: now,
              updatedAt: Value(now),
              isOffline: const Value(true),
              syncStatus: const Value('pending'),
            ),
          );

      for (final item in items) {
        final reason = item.reason ?? AdjustmentReason.correction.value;
        final movementType =
            (reason == AdjustmentReason.waste.value ||
                reason == AdjustmentReason.expired.value)
            ? 'waste'
            : 'adjustment';
        await _db.into(_db.stockAdjustmentItems).insert(
              StockAdjustmentItemsCompanion.insert(
                id: _uuid.v4(),
                stockAdjustmentId: adjustmentId,
                inventoryItemId: item.inventoryItemId,
                itemName: item.name,
                sku: Value(item.sku),
                uom: Value(item.uom),
                reason: reason,
                movementType: Value(movementType),
                qtyChange: item.qtyChange ?? 0.0,
                unitCost: Value(
                  (item.qtyChange ?? 0) > 0 ? item.unitCost : null,
                ),
                stockBefore: Value(
                  targetStatus == AdjustmentStatus.approved
                      ? item.currentStock
                      : null,
                ),
                stockAfter: Value(
                  targetStatus == AdjustmentStatus.approved
                      ? item.projectedStock
                      : null,
                ),
                currentStockSnapshot: Value(item.currentStock),
                description: Value(
                  item.description.trim().isNotEmpty
                      ? item.description.trim()
                      : null,
                ),
              ),
            );
      }

      await _outboxDao.enqueueOperation(
        operationType: 'stock_adjustment.create',
        entityId: adjustmentId,
        occurredAt: now,
        payload: apiPayload,
        stockReservations: reservations,
      );
    });

    if (!isDraft && draftId != null && draftId.isNotEmpty) {
      await _draftRepository?.consumeLocalDraftOnPublish(draftId);
    }
    _syncEngine?.schedulePush(trigger: SyncTrigger.manual);
    final detail = await getLocalAdjustmentDetail(adjustmentId);

    return AdjustmentActionResult(
      success: true,
      queuedOffline: true,
      message: isDraft
          ? 'Draf disimpan secara offline dan akan disinkronkan otomatis.'
          : 'Penyesuaian stok disimpan offline & masuk antrean sinkronisasi.',
      detail: detail,
    );
  }

  Future<AdjustmentActionResult> updateDraftAdjustment({
    required String adjustmentId,
    required String actorId,
    required String actorName,
    required bool isDraft,
    required bool requiresSupervision,
    required List<AdjustmentFormLineItem> items,
    String? notes,
  }) async {
    if (items.isEmpty) {
      return const AdjustmentActionResult(
        success: false,
        message: 'Minimal 1 barang harus ditambahkan.',
      );
    }

    final existing = await getLocalAdjustmentDetail(adjustmentId);
    final isRejected = existing?.statusEnum == AdjustmentStatus.rejected;
    final isLocalOnlyUnpushed =
        existing != null &&
        existing.header.isOffline &&
        existing.header.adjustmentNumber.startsWith('ADJ-LOCAL-');

    final apiPayload = {
      'id': adjustmentId,
      'actor_id': actorId,
      'notes': notes?.trim().isNotEmpty == true ? notes!.trim() : null,
      'is_draft': isRejected ? false : isDraft,
      'items': items.map((e) => e.toApiJson()).toList(),
    };

    // 1. Try Online Direct when document already exists on server
    if (!isLocalOnlyUnpushed) {
      try {
        final response = await _dioClient.dio.put(
          ApiEndpoints.stockAdjustmentDetailV2(adjustmentId),
          data: apiPayload,
        );
        final data = _extractDataMap(response.data);
        if (data != null) {
          await _applyRemoteMutationResponse(data);
          final detail = await getLocalAdjustmentDetail(adjustmentId);
          return AdjustmentActionResult(
            success: true,
            message:
                response.data?['message']?.toString() ??
                (isRejected
                    ? 'Penyesuaian stok berhasil direvisi dan diajukan ulang.'
                    : 'Draf penyesuaian stok berhasil diperbarui.'),
            detail: detail,
          );
        }
      } on DioException catch (e) {
        if (isRejected) {
          return AdjustmentActionResult(
            success: false,
            message: _isTransientNetworkError(e)
                ? 'Revisi dokumen ditolak memerlukan koneksi internet.'
                : _formatDioError(e),
          );
        }
        if (!_isTransientNetworkError(e)) {
          return AdjustmentActionResult(
            success: false,
            message: _formatDioError(e),
          );
        }
      }
      if (isRejected) {
        return const AdjustmentActionResult(
          success: false,
          message: 'Revisi dokumen ditolak memerlukan koneksi internet.',
        );
      }
    }

    // 2. Offline Fallback
    final targetStatus = isDraft
        ? AdjustmentStatus.draft
        : (requiresSupervision
              ? AdjustmentStatus.pendingApproval
              : AdjustmentStatus.approved);

    if (targetStatus == AdjustmentStatus.approved) {
      for (final item in items) {
        if (item.projectedStock < -0.0001) {
          return AdjustmentActionResult(
            success: false,
            message:
                'Stok tidak mencukupi untuk ${item.name}. Stok saat ini: ${item.currentStock}, perubahan: ${item.qtyChange}.',
          );
        }
      }
    }

    final now = DateTime.now();
    final reservations = targetStatus == AdjustmentStatus.approved
        ? items
              .map(
                (i) => StockReservationInput(
                  inventoryItemId: i.inventoryItemId,
                  deltaQty: i.qtyChange ?? 0.0,
                ),
              )
              .toList()
        : const <StockReservationInput>[];

    await _db.transaction(() async {
      await (_db.update(
        _db.stockAdjustments,
      )..where((t) => t.id.equals(adjustmentId))).write(
        StockAdjustmentsCompanion(
          status: Value(targetStatus.value),
          requiresApproval: Value(
            targetStatus == AdjustmentStatus.pendingApproval,
          ),
          notes: Value(
            notes?.trim().isNotEmpty == true ? notes!.trim() : null,
          ),
          approvedBy: Value(
            targetStatus == AdjustmentStatus.approved ? actorId : null,
          ),
          approverName: Value(
            targetStatus == AdjustmentStatus.approved ? actorName : null,
          ),
          approvedAt: Value(
            targetStatus == AdjustmentStatus.approved ? now : null,
          ),
          itemsCount: Value(items.length),
          updatedAt: Value(now),
          isOffline: const Value(true),
          syncStatus: const Value('pending'),
        ),
      );

      await (_db.delete(
        _db.stockAdjustmentItems,
      )..where((t) => t.stockAdjustmentId.equals(adjustmentId))).go();

      for (final item in items) {
        final reason = item.reason ?? AdjustmentReason.correction.value;
        final movementType =
            (reason == AdjustmentReason.waste.value ||
                reason == AdjustmentReason.expired.value)
            ? 'waste'
            : 'adjustment';
        await _db.into(_db.stockAdjustmentItems).insert(
              StockAdjustmentItemsCompanion.insert(
                id: _uuid.v4(),
                stockAdjustmentId: adjustmentId,
                inventoryItemId: item.inventoryItemId,
                itemName: item.name,
                sku: Value(item.sku),
                uom: Value(item.uom),
                reason: reason,
                movementType: Value(movementType),
                qtyChange: item.qtyChange ?? 0.0,
                unitCost: Value(
                  (item.qtyChange ?? 0) > 0 ? item.unitCost : null,
                ),
                stockBefore: Value(
                  targetStatus == AdjustmentStatus.approved
                      ? item.currentStock
                      : null,
                ),
                stockAfter: Value(
                  targetStatus == AdjustmentStatus.approved
                      ? item.projectedStock
                      : null,
                ),
                currentStockSnapshot: Value(item.currentStock),
                description: Value(
                  item.description.trim().isNotEmpty
                      ? item.description.trim()
                      : null,
                ),
              ),
            );
      }

      await _outboxDao.enqueueOperation(
        operationType: 'stock_adjustment.update',
        entityId: adjustmentId,
        occurredAt: now,
        payload: apiPayload,
        stockReservations: reservations,
      );
    });

    _syncEngine?.schedulePush(trigger: SyncTrigger.manual);
    final detail = await getLocalAdjustmentDetail(adjustmentId);

    return AdjustmentActionResult(
      success: true,
      queuedOffline: true,
      message: 'Perubahan draf disimpan offline & masuk antrean sinkronisasi.',
      detail: detail,
    );
  }

  Future<AdjustmentActionResult> deleteDraftAdjustment({
    required String adjustmentId,
    required String actorId,
  }) async {
    final existing = await getLocalAdjustmentDetail(adjustmentId);
    final isRejected = existing?.statusEnum == AdjustmentStatus.rejected;
    final isLocalOnlyUnpushed =
        existing != null &&
        existing.header.isOffline &&
        existing.header.adjustmentNumber.startsWith('ADJ-LOCAL-');

    // If unpushed local draft, cleanly cancel local outbox entries & remove from SQLite
    if (isLocalOnlyUnpushed) {
      await _db.transaction(() async {
        final outboxRows = await (_db.select(_db.syncOutbox)
              ..where((t) => t.entityId.equals(adjustmentId)))
            .get();
        final keys = outboxRows.map((e) => e.idempotencyKey).toList();
        if (keys.isNotEmpty) {
          await (_db.delete(_db.localStockReservations)
                ..where((t) => t.outboxKey.isIn(keys)))
              .go();
          await (_db.delete(_db.syncOutbox)
                ..where((t) => t.entityId.equals(adjustmentId)))
              .go();
        }
        await (_db.delete(_db.stockAdjustments)
              ..where((t) => t.id.equals(adjustmentId)))
            .go();
      });
      return const AdjustmentActionResult(
        success: true,
        message: 'Draf lokal berhasil dihapus.',
      );
    }

    // Try Online Direct
    try {
      final response = await _dioClient.dio.delete(
        ApiEndpoints.stockAdjustmentDetailV2(adjustmentId),
        data: {'actor_id': actorId},
      );
      final data = _extractDataMap(response.data);
      if (data?['policy'] is Map) {
        await _settingsService.applyInventoryPolicySnapshot(
          Map<String, dynamic>.from(data!['policy'] as Map),
        );
      }
      await (_db.delete(_db.stockAdjustments)
            ..where((t) => t.id.equals(adjustmentId)))
          .go();
      return AdjustmentActionResult(
        success: true,
        message:
            response.data?['message']?.toString() ??
            (isRejected
                ? 'Dokumen penyesuaian stok yang ditolak berhasil dihapus.'
                : 'Draf penyesuaian stok berhasil dihapus.'),
      );
    } on DioException catch (e) {
      if (isRejected) {
        return AdjustmentActionResult(
          success: false,
          message: _isTransientNetworkError(e)
              ? 'Menghapus dokumen ditolak memerlukan koneksi internet.'
              : _formatDioError(e),
        );
      }
      if (!_isTransientNetworkError(e)) {
        return AdjustmentActionResult(
          success: false,
          message: _formatDioError(e),
        );
      }
    }

    if (isRejected) {
      return const AdjustmentActionResult(
        success: false,
        message: 'Menghapus dokumen ditolak memerlukan koneksi internet.',
      );
    }

    // Offline fallback: delete locally & queue delete op
    await _db.transaction(() async {
      await (_db.delete(_db.stockAdjustments)
            ..where((t) => t.id.equals(adjustmentId)))
          .go();
      await _outboxDao.enqueueOperation(
        operationType: 'stock_adjustment.delete',
        entityId: adjustmentId,
        occurredAt: DateTime.now(),
        payload: {'id': adjustmentId, 'actor_id': actorId},
      );
    });
    _syncEngine?.schedulePush(trigger: SyncTrigger.manual);

    return const AdjustmentActionResult(
      success: true,
      queuedOffline: true,
      message: 'Penghapusan draf masuk antrean sinkronisasi.',
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 3. ONLINE-AUTHORITATIVE ACTIONS (Approve, Reject, Void, Stock Freeze)
  // ──────────────────────────────────────────────────────────────────────────

  Future<AdjustmentActionResult> approveAdjustment({
    required String adjustmentId,
    required String actorId,
    String? supervisorId,
    String? supervisorPin,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.stockAdjustmentApproveV2(adjustmentId),
        data: {
          'actor_id': actorId,
          'supervisor_id': ?supervisorId,
          'supervisor_pin': ?supervisorPin,
        },
      );
      final data = _extractDataMap(response.data);
      if (data != null) {
        await _applyRemoteMutationResponse(data);
      }
      final detail = await getLocalAdjustmentDetail(adjustmentId);
      return AdjustmentActionResult(
        success: true,
        message:
            response.data?['message']?.toString() ??
            'Penyesuaian stok berhasil disetujui.',
        detail: detail,
      );
    } on DioException catch (e) {
      return AdjustmentActionResult(
        success: false,
        message: _isTransientNetworkError(e)
            ? 'Persetujuan dokumen membutuhkan koneksi internet aktif ke server.'
            : _formatDioError(e),
      );
    }
  }

  Future<AdjustmentActionResult> rejectAdjustment({
    required String adjustmentId,
    required String actorId,
    required String notes,
    String? supervisorId,
    String? supervisorPin,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.stockAdjustmentRejectV2(adjustmentId),
        data: {
          'actor_id': actorId,
          'notes': notes.trim(),
          'supervisor_id': ?supervisorId,
          'supervisor_pin': ?supervisorPin,
        },
      );
      final data = _extractDataMap(response.data);
      if (data != null) {
        await _applyRemoteMutationResponse(data);
      }
      final detail = await getLocalAdjustmentDetail(adjustmentId);
      return AdjustmentActionResult(
        success: true,
        message:
            response.data?['message']?.toString() ??
            'Penyesuaian stok berhasil ditolak.',
        detail: detail,
      );
    } on DioException catch (e) {
      return AdjustmentActionResult(
        success: false,
        message: _isTransientNetworkError(e)
            ? 'Penolakan dokumen membutuhkan koneksi internet aktif ke server.'
            : _formatDioError(e),
      );
    }
  }

  Future<AdjustmentActionResult> voidAdjustment({
    required String adjustmentId,
    required String actorId,
    required String reason,
    String? supervisorId,
    String? supervisorPin,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.stockAdjustmentVoidV2(adjustmentId),
        data: {
          'actor_id': actorId,
          'reason': reason.trim(),
          'supervisor_id': ?supervisorId,
          'supervisor_pin': ?supervisorPin,
        },
      );
      final data = _extractDataMap(response.data);
      if (data != null) {
        await _applyRemoteMutationResponse(data);
      }
      final detail = await getLocalAdjustmentDetail(adjustmentId);
      return AdjustmentActionResult(
        success: true,
        message:
            response.data?['message']?.toString() ??
            'Penyesuaian stok berhasil dibatalkan.',
        detail: detail,
      );
    } on DioException catch (e) {
      return AdjustmentActionResult(
        success: false,
        message: _isTransientNetworkError(e)
            ? 'Pembatalan (Void) membutuhkan koneksi internet aktif ke server.'
            : _formatDioError(e),
      );
    }
  }

  Future<AdjustmentActionResult> toggleStockFreeze({
    required bool freeze,
    required String actorId,
    String? supervisorId,
    String? supervisorPin,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        freeze ? ApiEndpoints.stockFreezeV2 : ApiEndpoints.stockUnfreezeV2,
        data: {
          'actor_id': actorId,
          'supervisor_id': ?supervisorId,
          'supervisor_pin': ?supervisorPin,
        },
      );
      final data = _extractDataMap(response.data);
      if (data?['policy'] is Map) {
        await _settingsService.applyInventoryPolicySnapshot(
          Map<String, dynamic>.from(data!['policy'] as Map),
        );
      }
      return AdjustmentActionResult(
        success: true,
        message:
            response.data?['message']?.toString() ??
            (freeze
                ? 'Stok outlet berhasil dibekukan.'
                : 'Stok outlet berhasil dicairkan.'),
      );
    } on DioException catch (e) {
      return AdjustmentActionResult(
        success: false,
        message: _isTransientNetworkError(e)
            ? 'Kelola pembekuan stok membutuhkan koneksi internet aktif ke server.'
            : _formatDioError(e),
      );
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Internal Upsert & Helpers
  // ──────────────────────────────────────────────────────────────────────────

  Future<void> _applyRemoteMutationResponse(Map<String, dynamic> data) async {
    if (data['policy'] is Map) {
      await _settingsService.applyInventoryPolicySnapshot(
        Map<String, dynamic>.from(data['policy'] as Map),
      );
    }
    if (data['adjustment'] is Map) {
      await _upsertSyncedAdjustments(
        [Map<String, dynamic>.from(data['adjustment'] as Map)],
        forceOverwrite: true,
      );
    }
    if (data['updated_inventory_balances'] is List) {
      final balances = (data['updated_inventory_balances'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (balances.isNotEmpty) {
        await _outboxDao.applyAuthoritativeBalances(balances);
      }
    }
  }

  Future<void> _upsertSyncedAdjustments(
    List<Map<String, dynamic>> adjMaps, {
    bool forceOverwrite = false,
  }) async {
    final ids = adjMaps
        .map((m) => m['id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toList();
    if (ids.isEmpty) return;

    await _db.transaction(() async {
      final existingById = {
        for (final row in await (_db.select(
          _db.stockAdjustments,
        )..where((t) => t.id.isIn(ids))).get())
          row.id: row,
      };

      for (final m in adjMaps) {
        final id = m['id']?.toString();
        if (id == null || id.isEmpty) continue;

        final existing = existingById[id];
        if (!forceOverwrite &&
            existing != null &&
            (existing.isOffline || existing.syncStatus != 'synced')) {
          continue;
        }

        final rawItems = m['items'] is List
            ? (m['items'] as List)
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList()
            : const <Map<String, dynamic>>[];

        await _db.into(_db.stockAdjustments).insertOnConflictUpdate(
              StockAdjustmentsCompanion(
                id: Value(id),
                outletId: Value(m['outlet_id']?.toString() ?? ''),
                outletName: Value(m['outlet_name']?.toString()),
                adjustmentNumber: Value(
                  m['adjustment_number']?.toString() ?? '-',
                ),
                status: Value(m['status']?.toString() ?? 'draft'),
                requiresApproval: Value(
                  m['requires_approval'] == true || m['requires_approval'] == 1,
                ),
                notes: Value(m['notes']?.toString()),
                createdBy: Value(m['created_by']?.toString()),
                creatorName: Value(m['creator_name']?.toString()),
                approvedBy: Value(m['approved_by']?.toString()),
                approverName: Value(m['approver_name']?.toString()),
                approvedAt: Value(_parseDateTime(m['approved_at'])),
                rejectedBy: Value(m['rejected_by']?.toString()),
                rejecterName: Value(m['rejecter_name']?.toString()),
                rejectedAt: Value(_parseDateTime(m['rejected_at'])),
                rejectionReason: Value(m['rejection_reason']?.toString()),
                voidedBy: Value(m['voided_by']?.toString()),
                voidedByName: Value(m['voided_by_name']?.toString()),
                voidedAt: Value(_parseDateTime(m['voided_at'])),
                voidReason: Value(m['void_reason']?.toString()),
                itemsCount: Value(
                  _parseInt(m['items_count'], fallback: rawItems.length),
                ),
                createdAt: Value(
                  _parseDateTime(m['created_at']) ?? DateTime.now(),
                ),
                updatedAt: Value(_parseDateTime(m['updated_at'])),
                isOffline: const Value(false),
                syncStatus: const Value('synced'),
                lastSyncError: const Value(null),
              ),
            );

        if (rawItems.isNotEmpty) {
          await (_db.delete(
            _db.stockAdjustmentItems,
          )..where((t) => t.stockAdjustmentId.equals(id))).go();

          for (final item in rawItems) {
            await _db.into(_db.stockAdjustmentItems).insert(
                  StockAdjustmentItemsCompanion.insert(
                    id: item['id']?.toString() ?? _uuid.v4(),
                    stockAdjustmentId: id,
                    inventoryItemId:
                        item['inventory_item_id']?.toString() ?? '',
                    itemName: item['name']?.toString() ?? '-',
                    sku: Value(item['sku']?.toString()),
                    uom: Value(item['uom']?.toString() ?? 'Pcs'),
                    reason: item['reason']?.toString() ?? 'other',
                    movementType: Value(
                      item['movement_type']?.toString() ?? 'adjustment',
                    ),
                    qtyChange: _parseDouble(item['qty_change']) ?? 0.0,
                    unitCost: Value(_parseDouble(item['unit_cost'])),
                    stockBefore: Value(_parseDouble(item['stock_before'])),
                    stockAfter: Value(_parseDouble(item['stock_after'])),
                    currentStockSnapshot: Value(
                      _parseDouble(item['current_stock']),
                    ),
                    description: Value(item['description']?.toString()),
                  ),
                );
          }
        }
      }
    });
  }

  Map<String, dynamic>? _extractDataMap(dynamic body) {
    if (body is! Map) return null;
    final data = body['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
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
    final data = e.response?.data;
    if (data is Map) {
      if (data['errors'] is Map) {
        final errs = (data['errors'] as Map).values;
        for (final v in errs) {
          if (v is List && v.isNotEmpty) return v.first.toString();
          if (v is String && v.isNotEmpty) return v;
        }
      }
      if (data['message'] != null && data['message'].toString().isNotEmpty) {
        return data['message'].toString();
      }
    }
    return e.message ?? 'Terjadi kesalahan saat menghubungi server.';
  }

  DateTime? _parseDateTime(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw;
    return DateTime.tryParse(raw.toString())?.toLocal();
  }

  int _parseInt(dynamic raw, {int fallback = 0}) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  double? _parseDouble(dynamic raw) {
    if (raw == null) return null;
    if (raw is double) return raw;
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw.toString());
  }
}
