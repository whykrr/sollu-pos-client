import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:intl/intl.dart';

import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/enums/stock_initiation_type.dart';
import 'package:sollu_pos_client/core/enums/stock_transfer_enums.dart';
import 'package:sollu_pos_client/core/network/api_endpoints.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/core/sync/data/sync_outbox_dao.dart';
import 'package:sollu_pos_client/features/document_draft/data/document_draft_repository.dart';
import 'package:sollu_pos_client/features/inventory_transfer/domain/stock_transfer_models.dart';

class StockTransferRepository {
  final AppDatabase _db;
  final DioClient _dioClient;
  final SyncOutboxDao _outboxDao;
  final OutletSettingsService _settingsService;
  final DocumentDraftRepository? _draftRepository;
  final Map<String, List<String>> _actorOutletIdsCache = {};

  StockTransferRepository({
    required this._db,
    required this._dioClient,
    required this._outboxDao,
    required this._settingsService,
    DocumentDraftRepository? draftRepository,
  }) : _draftRepository = draftRepository;

  String? get currentOutletId =>
      _settingsService.getOutletProfile()?['id']?.toString();

  List<String>? getCachedActorOutletIds(String? actorId) {
    if (actorId == null || actorId.isEmpty) return null;
    return _actorOutletIdsCache[actorId];
  }

  void _cacheActorOutletIds(String? actorId, dynamic rawIds) {
    if (actorId == null || actorId.isEmpty || rawIds is! List) return;
    _actorOutletIdsCache[actorId] = rawIds.map((e) => e.toString()).toList();
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 1. HYBRID READS (Reactive Local Drift Cache + Remote V2 API)
  // ──────────────────────────────────────────────────────────────────────────

  Stream<List<StockTransferRow>> watchLocalTransfers() {
    return (_db.select(_db.stockTransfers)
          ..where((t) => t.status.isNotValue('draft'))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Stream<StockTransferWithItems?> watchTransferDetail(String id) {
    final headerStream = (_db.select(_db.stockTransfers)
          ..where((t) => t.id.equals(id))
          ..limit(1))
        .watchSingleOrNull();

    return headerStream.asyncMap((header) async {
      if (header == null) return null;
      final items = await (_db.select(_db.stockTransferItems)
            ..where((t) => t.stockTransferId.equals(id)))
          .get();
      return StockTransferWithItems(header: header, items: items);
    });
  }

  Future<StockTransferWithItems?> getLocalTransferDetail(String id) async {
    final header = await (_db.select(_db.stockTransfers)
          ..where((t) => t.id.equals(id))
          ..limit(1))
        .getSingleOrNull();
    if (header == null) return null;
    final items = await (_db.select(_db.stockTransferItems)
          ..where((t) => t.stockTransferId.equals(id)))
        .get();
    return StockTransferWithItems(header: header, items: items);
  }

  Future<RemoteTransferFetchResult> fetchRemoteTransfers({
    required StockTransferFilterState filter,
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
        'transfer_type': filter.transferType.value,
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
      if (filter.transferMode != null && filter.transferMode!.isNotEmpty) {
        queryParams['transfer_mode'] = filter.transferMode;
      }
      if (range.from != null) {
        queryParams['date_from'] = DateFormat('yyyy-MM-dd').format(range.from!);
      }
      if (range.to != null) {
        queryParams['date_to'] = DateFormat('yyyy-MM-dd').format(range.to!);
      }

      final response = await _dioClient.dio.get(
        ApiEndpoints.stockTransfersV2,
        queryParameters: queryParams,
      );

      final data = _extractDataMap(response.data);
      if (data == null) {
        return const RemoteTransferFetchResult(
          success: false,
          errorMessage: 'Format respons server tidak valid.',
        );
      }

      if (data['policy'] is Map) {
        await _settingsService.applyInventoryPolicySnapshot(
          Map<String, dynamic>.from(data['policy'] as Map),
        );
      }
      _cacheActorOutletIds(actorId, data['actor_outlet_ids']);

      final rawList = data['transfers'];
      final transferMaps = rawList is List
          ? rawList
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
          : const <Map<String, dynamic>>[];

      if (transferMaps.isNotEmpty) {
        await _upsertSyncedTransfers(transferMaps);
      }

      final meta = data['meta'] is Map
          ? Map<String, dynamic>.from(data['meta'] as Map)
          : const <String, dynamic>{};
      final summary = data['summary'] is Map
          ? Map<String, dynamic>.from(data['summary'] as Map)
          : const <String, dynamic>{};

      return RemoteTransferFetchResult(
        success: true,
        fetchedCount: transferMaps.length,
        totalRemote: _parseInt(meta['total'], fallback: transferMaps.length),
        currentPage: _parseInt(meta['current_page'], fallback: page),
        hasMore: meta['has_more'] == true,
        incomingRequestsCount: summary.containsKey('incoming_requests')
            ? _parseInt(summary['incoming_requests'])
            : null,
      );
    } on DioException catch (e) {
      return RemoteTransferFetchResult(
        success: false,
        errorMessage: _formatDioError(e),
      );
    } catch (e) {
      return RemoteTransferFetchResult(
        success: false,
        errorMessage: 'Gagal memuat data mutasi stok: $e',
      );
    }
  }

  Future<StockTransferWithItems?> fetchRemoteTransferDetail(
    String id, {
    String? actorId,
  }) async {
    try {
      final response = await _dioClient.dio.get(
        ApiEndpoints.stockTransferDetailV2(id),
        queryParameters: actorId != null && actorId.isNotEmpty
            ? {'actor_id': actorId}
            : null,
      );
      final data = _extractDataMap(response.data);
      if (data == null) return null;

      if (data['policy'] is Map) {
        await _settingsService.applyInventoryPolicySnapshot(
          Map<String, dynamic>.from(data['policy'] as Map),
        );
      }
      _cacheActorOutletIds(actorId, data['actor_outlet_ids']);

      if (data['transfer'] is Map) {
        final tfMap = Map<String, dynamic>.from(data['transfer'] as Map);
        await _upsertSyncedTransfers([tfMap]);
        return getLocalTransferDetail(id);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<List<TransferDestinationOutlet>> fetchDestinationOutlets({
    String? actorId,
  }) async {
    final response = await _dioClient.dio.get(
      ApiEndpoints.stockTransferOutletsV2,
      queryParameters: actorId != null && actorId.isNotEmpty
          ? {'actor_id': actorId}
          : null,
    );
    final data = _extractDataMap(response.data);
    if (data == null) return const [];
    if (data['policy'] is Map) {
      await _settingsService.applyInventoryPolicySnapshot(
        Map<String, dynamic>.from(data['policy'] as Map),
      );
    }
    _cacheActorOutletIds(actorId, data['actor_outlet_ids']);

    final raw = data['outlets'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map(
          (e) =>
              TransferDestinationOutlet.fromApiJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }

  Future<List<TransferableInventoryItem>> searchTransferableItems({
    String? actorId,
    String? outletId,
    StockInitiationType initiationType = StockInitiationType.push,
    String query = '',
    int limit = 40,
  }) async {
    final params = <String, dynamic>{'limit': limit};
    if (actorId != null && actorId.isNotEmpty) {
      params['actor_id'] = actorId;
    }
    if (outletId != null && outletId.isNotEmpty) {
      params['outlet_id'] = outletId;
    }
    if (initiationType.isPull) {
      params['initiation_type'] = initiationType.value;
    }
    if (query.trim().isNotEmpty) {
      params['query'] = query.trim();
    }

    final response = await _dioClient.dio.get(
      ApiEndpoints.stockTransferSearchItemsV2,
      queryParameters: params,
    );
    final data = _extractDataMap(response.data);
    if (data == null) return const [];
    final raw = data['items'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map(
          (e) =>
              TransferableInventoryItem.fromApiJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 2. ONLINE-ONLY MUTATIONS (Cross-Outlet Authoritative Server Execution)
  // ──────────────────────────────────────────────────────────────────────────

  Future<TransferActionResult> createTransfer({
    required String actorId,
    String? toOutletId,
    String? fromOutletId,
    StockInitiationType initiationType = StockInitiationType.push,
    required List<({String inventoryItemId, double qty})> items,
    bool isDraft = false,
    String? notes,
    String? draftId,
  }) async {
    try {
      final isPull = initiationType.isPull;
      final response = await _dioClient.dio.post(
        ApiEndpoints.stockTransfersV2,
        data: {
          if (!isDraft && draftId != null && draftId.isNotEmpty)
            'draft_id': draftId,
          'actor_id': actorId,
          'initiation_type': initiationType.value,
          if (isPull && fromOutletId != null && fromOutletId.isNotEmpty)
            'from_outlet_id': fromOutletId,
          if (!isPull && toOutletId != null && toOutletId.isNotEmpty)
            'to_outlet_id': toOutletId,
          'submit_action': isDraft ? 'draft' : 'submit',
          'is_draft': isDraft,
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
          'items': items
              .map(
                (i) => {
                  'inventory_item_id': i.inventoryItemId,
                  'qty': i.qty,
                },
              )
              .toList(),
        },
      );
      final data = _extractDataMap(response.data);
      if (data == null) {
        return const TransferActionResult(
          success: false,
          message: 'Respons server tidak valid.',
        );
      }
      await _applyRemoteMutationResponse(data);
      if (!isDraft && draftId != null && draftId.isNotEmpty) {
        await _draftRepository?.consumeLocalDraftOnPublish(draftId);
      }
      final id = data['transfer'] is Map
          ? (data['transfer'] as Map)['id']?.toString()
          : null;
      final detail = id != null ? await getLocalTransferDetail(id) : null;
      return TransferActionResult(
        success: true,
        message: _extractMessage(
          response.data,
          fallback: 'Mutasi stok berhasil diproses.',
        ),
        detail: detail,
      );
    } on DioException catch (e) {
      final msg =
          (e.type == DioExceptionType.connectionError ||
              e.type == DioExceptionType.connectionTimeout ||
              e.type == DioExceptionType.receiveTimeout ||
              e.type == DioExceptionType.sendTimeout)
          ? 'Operasi mutasi stok memerlukan koneksi internet.'
          : _formatDioError(e);
      return TransferActionResult(success: false, message: msg);
    } catch (e) {
      return TransferActionResult(
        success: false,
        message: 'Gagal memproses mutasi stok: $e',
      );
    }
  }

  Future<TransferActionResult> updateTransfer({
    required String id,
    required String actorId,
    String? toOutletId,
    String? fromOutletId,
    StockInitiationType? initiationType,
    required List<({String inventoryItemId, double qty})> items,
    bool isDraft = false,
    String? notes,
  }) async {
    try {
      final existing = await getLocalTransferDetail(id);
      final isRejected = existing?.statusEnum == StockTransferStatus.rejected;
      final effectiveInitiation =
          initiationType ??
          StockInitiationType.fromValue(existing?.header.initiationType);
      final isPull = effectiveInitiation.isPull;
      final effectiveIsDraft = isRejected ? false : isDraft;
      final response = await _dioClient.dio.put(
        ApiEndpoints.stockTransferDetailV2(id),
        data: {
          'actor_id': actorId,
          if (isPull && fromOutletId != null && fromOutletId.isNotEmpty)
            'from_outlet_id': fromOutletId,
          if (!isPull && toOutletId != null && toOutletId.isNotEmpty)
            'to_outlet_id': toOutletId,
          'submit_action': effectiveIsDraft ? 'draft' : 'submit',
          'is_draft': effectiveIsDraft,
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
          'items': items
              .map(
                (i) => {
                  'inventory_item_id': i.inventoryItemId,
                  'qty': i.qty,
                },
              )
              .toList(),
        },
      );
      final data = _extractDataMap(response.data);
      if (data == null) {
        return const TransferActionResult(
          success: false,
          message: 'Respons server tidak valid.',
        );
      }
      await _applyRemoteMutationResponse(data);
      final detail = await getLocalTransferDetail(id);
      return TransferActionResult(
        success: true,
        message: _extractMessage(
          response.data,
          fallback: 'Mutasi stok berhasil diperbarui.',
        ),
        detail: detail,
      );
    } on DioException catch (e) {
      final msg =
          (e.type == DioExceptionType.connectionError ||
              e.type == DioExceptionType.connectionTimeout ||
              e.type == DioExceptionType.receiveTimeout ||
              e.type == DioExceptionType.sendTimeout)
          ? 'Operasi mutasi stok memerlukan koneksi internet.'
          : _formatDioError(e);
      return TransferActionResult(success: false, message: msg);
    } catch (e) {
      return TransferActionResult(
        success: false,
        message: 'Gagal memperbarui mutasi stok: $e',
      );
    }
  }

  Future<TransferActionResult> deleteDraft({
    required String id,
    required String actorId,
  }) async {
    try {
      final response = await _dioClient.dio.delete(
        ApiEndpoints.stockTransferDetailV2(id),
        data: {'actor_id': actorId},
      );
      final data = _extractDataMap(response.data);
      if (data?['policy'] is Map) {
        await _settingsService.applyInventoryPolicySnapshot(
          Map<String, dynamic>.from(data!['policy'] as Map),
        );
      }
      await (_db.delete(_db.stockTransfers)..where((t) => t.id.equals(id))).go();
      return TransferActionResult(
        success: true,
        message: _extractMessage(
          response.data,
          fallback: 'Draf mutasi stok berhasil dihapus.',
        ),
      );
    } on DioException catch (e) {
      final msg =
          (e.type == DioExceptionType.connectionError ||
              e.type == DioExceptionType.connectionTimeout ||
              e.type == DioExceptionType.receiveTimeout ||
              e.type == DioExceptionType.sendTimeout)
          ? 'Operasi mutasi stok memerlukan koneksi internet.'
          : _formatDioError(e);
      return TransferActionResult(success: false, message: msg);
    } catch (e) {
      return TransferActionResult(
        success: false,
        message: 'Gagal menghapus draf mutasi stok: $e',
      );
    }
  }

  Future<TransferActionResult> approveTransfer({
    required String id,
    required String actorId,
    String? supervisorId,
    String? supervisorPin,
    String? notes,
    List<({String id, double qty, String? fulfillmentNote})>? adjustedItems,
  }) async {
    return _postMutationAction(
      endpoint: ApiEndpoints.stockTransferApproveV2(id),
      transferId: id,
      payload: {
        'actor_id': actorId,
        if (supervisorId != null && supervisorId.isNotEmpty)
          'supervisor_id': supervisorId,
        if (supervisorPin != null && supervisorPin.isNotEmpty)
          'supervisor_pin': supervisorPin,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        if (adjustedItems != null && adjustedItems.isNotEmpty)
          'items': adjustedItems
              .map(
                (i) => {
                  'id': i.id,
                  'qty': i.qty,
                  if (i.fulfillmentNote != null &&
                      i.fulfillmentNote!.trim().isNotEmpty)
                    'fulfillment_note': i.fulfillmentNote!.trim(),
                },
              )
              .toList(),
      },
      fallbackMessage: 'Mutasi stok berhasil disetujui.',
    );
  }

  Future<TransferActionResult> rejectTransfer({
    required String id,
    required String actorId,
    required String notes,
    String? supervisorId,
    String? supervisorPin,
  }) async {
    return _postMutationAction(
      endpoint: ApiEndpoints.stockTransferRejectV2(id),
      transferId: id,
      payload: {
        'actor_id': actorId,
        'notes': notes,
        if (supervisorId != null && supervisorId.isNotEmpty)
          'supervisor_id': supervisorId,
        if (supervisorPin != null && supervisorPin.isNotEmpty)
          'supervisor_pin': supervisorPin,
      },
      fallbackMessage: 'Mutasi stok berhasil ditolak.',
    );
  }

  Future<TransferActionResult> receiveTransfer({
    required String id,
    required String actorId,
    required List<({String itemId, double qtyReceived, String? differenceReason})>
    items,
    String? supervisorId,
    String? supervisorPin,
  }) async {
    return _postMutationAction(
      endpoint: ApiEndpoints.stockTransferReceiveV2(id),
      transferId: id,
      payload: {
        'actor_id': actorId,
        if (supervisorId != null && supervisorId.isNotEmpty)
          'supervisor_id': supervisorId,
        if (supervisorPin != null && supervisorPin.isNotEmpty)
          'supervisor_pin': supervisorPin,
        'items': items
            .map(
              (i) => {
                'id': i.itemId,
                'qty_received': i.qtyReceived,
                if (i.differenceReason != null &&
                    i.differenceReason!.trim().isNotEmpty)
                  'difference_reason': i.differenceReason!.trim(),
              },
            )
            .toList(),
      },
      fallbackMessage: 'Penerimaan barang mutasi stok berhasil dikonfirmasi.',
    );
  }

  Future<TransferActionResult> voidTransfer({
    required String id,
    required String actorId,
    required String reason,
    String? supervisorId,
    String? supervisorPin,
  }) async {
    return _postMutationAction(
      endpoint: ApiEndpoints.stockTransferVoidV2(id),
      transferId: id,
      payload: {
        'actor_id': actorId,
        'reason': reason,
        'void_reason': reason,
        if (supervisorId != null && supervisorId.isNotEmpty)
          'supervisor_id': supervisorId,
        if (supervisorPin != null && supervisorPin.isNotEmpty)
          'supervisor_pin': supervisorPin,
      },
      fallbackMessage: 'Mutasi stok berhasil dibatalkan.',
    );
  }

  Future<TransferActionResult> _postMutationAction({
    required String endpoint,
    required String transferId,
    required Map<String, dynamic> payload,
    required String fallbackMessage,
  }) async {
    try {
      final response = await _dioClient.dio.post(endpoint, data: payload);
      final data = _extractDataMap(response.data);
      if (data == null) {
        return const TransferActionResult(
          success: false,
          message: 'Respons server tidak valid.',
        );
      }
      await _applyRemoteMutationResponse(data);
      final detail = await getLocalTransferDetail(transferId);
      return TransferActionResult(
        success: true,
        message: _extractMessage(response.data, fallback: fallbackMessage),
        detail: detail,
      );
    } on DioException catch (e) {
      final msg =
          (e.type == DioExceptionType.connectionError ||
              e.type == DioExceptionType.connectionTimeout ||
              e.type == DioExceptionType.receiveTimeout ||
              e.type == DioExceptionType.sendTimeout)
          ? 'Operasi mutasi stok memerlukan koneksi internet.'
          : _formatDioError(e);
      return TransferActionResult(success: false, message: msg);
    } catch (e) {
      return TransferActionResult(
        success: false,
        message: 'Terjadi kesalahan: $e',
      );
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 3. DRIFT CACHE SYNC & HELPER PARSERS
  // ──────────────────────────────────────────────────────────────────────────

  Future<void> _applyRemoteMutationResponse(Map<String, dynamic> data) async {
    if (data['policy'] is Map) {
      await _settingsService.applyInventoryPolicySnapshot(
        Map<String, dynamic>.from(data['policy'] as Map),
      );
    }
    if (data['transfer'] is Map) {
      await _upsertSyncedTransfers([
        Map<String, dynamic>.from(data['transfer'] as Map),
      ]);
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

  Future<void> _upsertSyncedTransfers(
    List<Map<String, dynamic>> transferMaps,
  ) async {
    if (transferMaps.isEmpty) return;

    await _db.transaction(() async {
      for (final m in transferMaps) {
        final id = m['id']?.toString();
        if (id == null || id.isEmpty) continue;

        final rawItems = m['items'] is List
            ? (m['items'] as List)
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList()
            : const <Map<String, dynamic>>[];

        await _db.into(_db.stockTransfers).insertOnConflictUpdate(
              StockTransfersCompanion(
                id: Value(id),
                transferNumber: Value(
                  m['transfer_number']?.toString() ?? 'TF-SYNC',
                ),
                fromOutletId: Value(m['from_outlet_id']?.toString() ?? ''),
                fromOutletName: Value(m['from_outlet_name']?.toString()),
                toOutletId: Value(m['to_outlet_id']?.toString() ?? ''),
                toOutletName: Value(m['to_outlet_name']?.toString()),
                transferMode: Value(
                  m['transfer_mode']?.toString() ?? 'direct',
                ),
                initiationType: Value(
                  m['initiation_type']?.toString() ?? 'push',
                ),
                status: Value(m['status']?.toString() ?? 'draft'),
                requiresApproval: Value(m['requires_approval'] == true),
                notes: Value(m['notes']?.toString()),
                requestedBy: Value(m['requested_by']?.toString()),
                requesterName: Value(m['requester_name']?.toString()),
                approvedBy: Value(m['approved_by']?.toString()),
                approverName: Value(m['approver_name']?.toString()),
                shippedBy: Value(m['shipped_by']?.toString()),
                shipperName: Value(m['shipper_name']?.toString()),
                shippedAt: Value(_parseDateTime(m['shipped_at'])),
                receivedBy: Value(m['received_by']?.toString()),
                receiverName: Value(m['receiver_name']?.toString()),
                receivedAt: Value(_parseDateTime(m['received_at'])),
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
                canViewHpp: Value(m['can_view_hpp'] == true),
                totalCost: Value(_parseNullableDouble(m['total_cost'])),
                createdAt: Value(
                  _parseDateTime(m['created_at']) ?? DateTime.now(),
                ),
                updatedAt: Value(_parseDateTime(m['updated_at'])),
              ),
            );

        if (m.containsKey('items')) {
          await (_db.delete(_db.stockTransferItems)
                ..where((t) => t.stockTransferId.equals(id)))
              .go();

          for (final item in rawItems) {
            final itemId = item['id']?.toString();
            if (itemId == null || itemId.isEmpty) continue;

            await _db.into(_db.stockTransferItems).insertOnConflictUpdate(
                  StockTransferItemsCompanion(
                    id: Value(itemId),
                    stockTransferId: Value(id),
                    inventoryItemId: Value(
                      item['inventory_item_id']?.toString() ?? '',
                    ),
                    name: Value(item['name']?.toString() ?? '-'),
                    sku: Value(item['sku']?.toString()),
                    barcode: Value(item['barcode']?.toString()),
                    uom: Value(item['uom']?.toString() ?? 'Pcs'),
                    qty: Value(_parseDouble(item['qty'])),
                    qtyRequested: Value(
                      _parseNullableDouble(item['qty_requested']),
                    ),
                    fulfillmentNote: Value(
                      item['fulfillment_note']?.toString(),
                    ),
                    qtyReceived: Value(_parseDouble(item['qty_received'])),
                    qtyDifference: Value(_parseDouble(item['qty_difference'])),
                    differenceReason: Value(
                      item['difference_reason']?.toString(),
                    ),
                    currentStock: Value(
                      _parseNullableDouble(item['current_stock']),
                    ),
                    currentCost: Value(
                      _parseNullableDouble(item['current_cost']),
                    ),
                    unitCost: Value(_parseNullableDouble(item['unit_cost'])),
                    totalCost: Value(_parseNullableDouble(item['total_cost'])),
                  ),
                );
          }
        }
      }
    });
  }

  Map<String, dynamic>? _extractDataMap(dynamic body) {
    if (body is! Map) return null;
    final map = Map<String, dynamic>.from(body);
    if (map['data'] is Map) {
      return Map<String, dynamic>.from(map['data'] as Map);
    }
    return map;
  }

  String _extractMessage(dynamic body, {required String fallback}) {
    if (body is Map && body['message'] != null) {
      final msg = body['message'].toString().trim();
      if (msg.isNotEmpty) return msg;
    }
    return fallback;
  }

  String _formatDioError(DioException e) {
    final body = e.response?.data;
    if (body is Map) {
      if (body['errors'] is Map) {
        final errors = body['errors'] as Map;
        if (errors.isNotEmpty) {
          final first = errors.values.first;
          if (first is List && first.isNotEmpty) {
            return first.first.toString();
          }
          if (first != null) return first.toString();
        }
      }
      if (body['message'] != null && body['message'].toString().trim().isNotEmpty) {
        return body['message'].toString().trim();
      }
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return 'Koneksi ke server terputus. Mutasi stok lintas-outlet membutuhkan koneksi online.';
    }
    return e.message ?? 'Gagal menghubungi server.';
  }

  DateTime? _parseDateTime(dynamic raw) {
    if (raw == null) return null;
    return DateTime.tryParse(raw.toString())?.toLocal();
  }

  int _parseInt(dynamic raw, {int fallback = 0}) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  double _parseDouble(dynamic raw, {double fallback = 0.0}) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  double? _parseNullableDouble(dynamic raw) {
    if (raw == null) return null;
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw.toString());
  }
}
