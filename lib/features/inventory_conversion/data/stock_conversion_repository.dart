import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/enums/stock_conversion_enums.dart';
import 'package:sollu_pos_client/core/enums/stock_initiation_type.dart';
import 'package:sollu_pos_client/core/network/api_endpoints.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/core/sync/data/sync_outbox_dao.dart';
import 'package:sollu_pos_client/core/sync/engine/sync_engine.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/features/document_draft/data/document_draft_repository.dart';
import 'package:sollu_pos_client/features/inventory_conversion/domain/stock_conversion_models.dart';

class StockConversionRepository {
  final AppDatabase _db;
  final DioClient _dioClient;
  final SyncOutboxDao _outboxDao;
  final OutletSettingsService _settingsService;
  final SyncEngine? _syncEngine;
  final DocumentDraftRepository? _draftRepository;
  final Uuid _uuid = const Uuid();
  final Map<String, List<String>> _actorOutletIdsCache = {};

  List<String>? getCachedActorOutletIds(String? actorId) {
    if (actorId == null || actorId.isEmpty) return null;
    return _actorOutletIdsCache[actorId];
  }

  void _cacheActorOutletIds(String? actorId, dynamic rawIds) {
    if (actorId == null || actorId.isEmpty || rawIds is! List) return;
    _actorOutletIdsCache[actorId] = rawIds.map((e) => e.toString()).toList();
  }

  StockConversionRepository({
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

  String? get currentOutletId =>
      _settingsService.getOutletProfile()?['id']?.toString();

  // ──────────────────────────────────────────────────────────────────────────
  // 1. HYBRID READS (Reactive Local SQLite + Remote V2 API)
  // ──────────────────────────────────────────────────────────────────────────

  Stream<List<StockConversionRow>> watchLocalConversions() {
    return (_db.select(_db.stockConversions)
          ..where((t) => t.status.isNotValue('draft'))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Stream<StockConversionWithItems?> watchConversionDetail(String id) {
    final headerStream = (_db.select(_db.stockConversions)
          ..where((t) => t.id.equals(id))
          ..limit(1))
        .watchSingleOrNull();

    return headerStream.asyncMap((header) async {
      if (header == null) return null;
      final items = await (_db.select(_db.stockConversionItems)
            ..where((t) => t.stockConversionId.equals(id)))
          .get();
      final lines = await (_db.select(_db.stockConversionLines)
            ..where((t) => t.stockConversionId.equals(id))
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .get();
      return StockConversionWithItems(header: header, items: items, lines: lines);
    });
  }

  Future<StockConversionWithItems?> getLocalConversionDetail(String id) async {
    final header = await (_db.select(_db.stockConversions)
          ..where((t) => t.id.equals(id))
          ..limit(1))
        .getSingleOrNull();
    if (header == null) return null;
    final items = await (_db.select(_db.stockConversionItems)
          ..where((t) => t.stockConversionId.equals(id)))
        .get();
    final lines = await (_db.select(_db.stockConversionLines)
          ..where((t) => t.stockConversionId.equals(id))
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .get();
    return StockConversionWithItems(header: header, items: items, lines: lines);
  }

  /// Reactive stream of convertible items in the current POS outlet
  /// using Effective Local Stock = `inventories.stock + SUM(local_stock_reservations.delta_qty)`.
  Stream<List<ConvertibleInventoryItem>> watchLocalConvertibleItems({
    bool includeCost = false,
  }) {
    return _db
        .customSelect(
          '''
          SELECT
            i.id AS inventory_item_id,
            COALESCE(NULLIF(i.name, ''), pi.name, p.name) AS display_name,
            COALESCE(NULLIF(pi.sku, ''), NULLIF(i.sku, ''), p.sku) AS code,
            COALESCE(NULLIF(pi.barcode, ''), NULLIF(i.barcode, ''), p.barcode) AS barcode,
            COALESCE(NULLIF(i.unit, ''), NULLIF(pi.unit, ''), p.unit, 'Pcs') AS uom,
            COALESCE(i.stock, 0.0) + COALESCE(
              (SELECT SUM(delta_qty) FROM local_stock_reservations WHERE inventory_item_id = i.id),
              0.0
            ) AS effective_stock,
            COALESCE(
              (SELECT amount FROM product_prices WHERE inventory_item_id = i.id LIMIT 1),
              (SELECT amount FROM product_prices WHERE product_item_id = pi.id LIMIT 1),
              (SELECT amount FROM product_prices WHERE product_id = p.id AND product_item_id IS NULL LIMIT 1),
              0.0
            ) AS selling_price,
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
            _db.productPrices,
            _db.localStockReservations,
          },
        )
        .watch()
        .map(
          (rows) => rows
              .map(
                (r) => ConvertibleInventoryItem(
                  inventoryItemId: r.read<String>('inventory_item_id'),
                  name: r.read<String>('display_name'),
                  code: r.readNullable<String>('code'),
                  barcode: r.readNullable<String>('barcode'),
                  uom: r.read<String>('uom'),
                  effectiveStock: r.read<double>('effective_stock'),
                  sellingPrice: r.read<double>('selling_price'),
                  averageCost: includeCost ? r.read<double>('average_cost') : null,
                ),
              )
              .toList(),
        );
  }

  Future<RemoteConversionFetchResult> fetchRemoteConversions({
    required StockConversionFilterState filter,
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
        'conversion_type': filter.conversionType.value,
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
      if (filter.conversionKind != null &&
          filter.conversionKind!.isNotEmpty) {
        queryParams['conversion_kind'] = filter.conversionKind;
      }
      if (range.from != null) {
        queryParams['date_from'] = DateFormat('yyyy-MM-dd').format(range.from!);
      }
      if (range.to != null) {
        queryParams['date_to'] = DateFormat('yyyy-MM-dd').format(range.to!);
      }

      final response = await _dioClient.dio.get(
        ApiEndpoints.stockConversionsV2,
        queryParameters: queryParams,
      );

      final data = _extractDataMap(response.data);
      if (data == null) {
        return const RemoteConversionFetchResult(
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

      final rawList = data['conversions'];
      final convMaps = rawList is List
          ? rawList
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
          : const <Map<String, dynamic>>[];

      if (convMaps.isNotEmpty) {
        await _upsertSyncedConversions(convMaps);
      }

      final meta = data['meta'] is Map
          ? Map<String, dynamic>.from(data['meta'] as Map)
          : const <String, dynamic>{};
      final summary = data['summary'] is Map
          ? Map<String, dynamic>.from(data['summary'] as Map)
          : const <String, dynamic>{};

      return RemoteConversionFetchResult(
        success: true,
        fetchedCount: convMaps.length,
        totalRemote: _parseInt(meta['total'], fallback: convMaps.length),
        currentPage: _parseInt(meta['current_page'], fallback: page),
        hasMore: meta['has_more'] == true,
        incomingRequestsCount: summary.containsKey('incoming_requests')
            ? _parseInt(summary['incoming_requests'])
            : null,
      );
    } on DioException catch (e) {
      return RemoteConversionFetchResult(
        success: false,
        errorMessage: _formatDioError(e),
      );
    } catch (e) {
      return RemoteConversionFetchResult(
        success: false,
        errorMessage: 'Gagal memuat data konversi stok: $e',
      );
    }
  }

  Future<StockConversionWithItems?> fetchRemoteConversionDetail(
    String id, {
    String? actorId,
  }) async {
    try {
      final response = await _dioClient.dio.get(
        ApiEndpoints.stockConversionDetailV2(id),
        queryParameters: actorId != null ? {'actor_id': actorId} : null,
      );
      final data = _extractDataMap(response.data);
      if (data == null) return getLocalConversionDetail(id);

      if (data['policy'] is Map) {
        await _settingsService.applyInventoryPolicySnapshot(
          Map<String, dynamic>.from(data['policy'] as Map),
        );
      }
      _cacheActorOutletIds(actorId, data['actor_outlet_ids']);

      if (data['conversion'] is Map) {
        await _upsertSyncedConversions(
          [Map<String, dynamic>.from(data['conversion'] as Map)],
          forceOverwrite: true,
        );
      }
      return getLocalConversionDetail(id);
    } catch (_) {
      return getLocalConversionDetail(id);
    }
  }

  /// Remote search for items (essential when choosing target items in a destination cross-outlet,
  /// or live database search for large catalogs).
  Future<List<ConvertibleInventoryItem>> searchRemoteItems({
    String? actorId,
    String? outletId,
    String role = 'source',
    StockInitiationType initiationType = StockInitiationType.push,
    String query = '',
    String? excludeId,
    int limit = 25,
  }) async {
    final response = await _dioClient.dio.get(
      ApiEndpoints.stockConversionSearchItemsV2,
      queryParameters: {
        'actor_id': ?actorId,
        'outlet_id': ?outletId,
        'role': role,
        if (initiationType.isPull) 'initiation_type': initiationType.value,
        if (query.trim().isNotEmpty) 'query': query.trim(),
        if (excludeId != null && excludeId.isNotEmpty) 'exclude_id': excludeId,
        'limit': limit,
      },
    );
    final data = _extractDataMap(response.data);
    final list = data?['items'];
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .map((e) => ConvertibleInventoryItem.fromApiJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Map<String, double>> resolveConversionFactors({
    String? actorId,
    required String sourceInventoryItemId,
    required List<String> targetInventoryItemIds,
  }) async {
    if (sourceInventoryItemId.isEmpty || targetInventoryItemIds.isEmpty) {
      return const {};
    }
    try {
      final response = await _dioClient.dio.get(
        ApiEndpoints.stockConversionResolveFactorsV2,
        queryParameters: {
          'actor_id': ?actorId,
          'source_inventory_item_id': sourceInventoryItemId,
          'target_inventory_item_ids[]': targetInventoryItemIds,
        },
      );
      final data = _extractDataMap(response.data);
      final factorsRaw = data?['factors'];
      if (factorsRaw is! Map) return const {};
      final result = <String, double>{};
      factorsRaw.forEach((key, val) {
        if (val is Map && val['conversion_factor'] != null) {
          final parsed = _parseDouble(val['conversion_factor']);
          if (parsed != null && parsed > 0) {
            result[key.toString()] = parsed;
          }
        }
      });
      return result;
    } catch (_) {
      return const {};
    }
  }

  Future<({bool allowCrossOutlet, List<DestinationOutletModel> outlets})>
  fetchDestinationOutlets({String? actorId}) async {
    try {
      final response = await _dioClient.dio.get(
        ApiEndpoints.stockConversionOutletsV2,
        queryParameters: actorId != null ? {'actor_id': actorId} : null,
      );
      final data = _extractDataMap(response.data);
      _cacheActorOutletIds(actorId, data?['actor_outlet_ids']);
      final allow = data?['allow_cross_outlet'] == true;
      final rawOutlets = data?['outlets'];
      final outlets = rawOutlets is List
          ? rawOutlets
                .whereType<Map>()
                .map(
                  (e) => DestinationOutletModel.fromApiJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const <DestinationOutletModel>[];
      return (allowCrossOutlet: allow, outlets: outlets);
    } catch (_) {
      return (
        allowCrossOutlet: false,
        outlets: const <DestinationOutletModel>[],
      );
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 2. HYBRID CERDAS MUTATIONS (Intra-Outlet Offline Fallback; Cross-Outlet Online)
  // ──────────────────────────────────────────────────────────────────────────

  Future<ConversionActionResult> createConversion({
    required String actorId,
    required String actorName,
    String? fromOutletIdOverride,
    String? toOutletId,
    String? toOutletName,
    StockInitiationType initiationType = StockInitiationType.push,
    required bool isDraft,
    required bool requiresSupervision,
    required StockConversionMode conversionMode,
    required bool canViewHpp,
    StockConversionType conversionType = StockConversionType.oneToOne,
    StockConversionAllocationMethod? allocationMethod,
    String? templateId,
    bool saveAsTemplate = false,
    String? templateName,
    List<ConversionFormLineItem> items = const [],
    List<ConversionFormMultiLine> sources = const [],
    List<ConversionFormMultiLine> targets = const [],
    String? notes,
    String? draftId,
  }) async {
    final validationMsg = _validateFormPayload(
      conversionType: conversionType,
      allocationMethod: allocationMethod,
      items: items,
      sources: sources,
      targets: targets,
    );
    if (validationMsg != null) {
      return ConversionActionResult(success: false, message: validationMsg);
    }

    final isPull = initiationType.isPull;
    final profile = _settingsService.getOutletProfile();
    final deviceOutletId = profile?['id']?.toString() ?? 'default-outlet';
    final deviceOutletName = profile?['name']?.toString() ?? 'Outlet';
    final fromOutletId = isPull &&
            fromOutletIdOverride != null &&
            fromOutletIdOverride.isNotEmpty
        ? fromOutletIdOverride
        : deviceOutletId;
    final fromOutletName = deviceOutletName;
    final resolvedToOutletId = isPull
        ? deviceOutletId
        : ((toOutletId != null && toOutletId.isNotEmpty)
              ? toOutletId
              : deviceOutletId);
    final resolvedToOutletName = isPull
        ? deviceOutletName
        : ((toOutletName != null && toOutletName.isNotEmpty)
              ? toOutletName
              : deviceOutletName);
    final isCrossOutlet = isPull || resolvedToOutletId != fromOutletId;

    final conversionId = _uuid.v4();
    final now = DateTime.now();
    final apiPayload = <String, dynamic>{
      'id': conversionId,
      if (!isDraft && draftId != null && draftId.isNotEmpty)
        'draft_id': draftId,
      'actor_id': actorId,
      'initiation_type': initiationType.value,
      if (isPull) 'from_outlet_id': fromOutletId,
      if (!isPull && isCrossOutlet) 'to_outlet_id': resolvedToOutletId,
      'conversion_type': conversionType.value,
      if (conversionType == StockConversionType.oneToMany)
        'allocation_method':
            (allocationMethod ?? StockConversionAllocationMethod.conversionFactor)
                .value,
      if (templateId != null && templateId.isNotEmpty) 'template_id': templateId,
      if (conversionType != StockConversionType.oneToOne && saveAsTemplate)
        'save_as_template': true,
      if (templateName != null && templateName.trim().isNotEmpty)
        'template_name': templateName.trim(),
      'occurred_at': now.toIso8601String(),
      'notes': notes?.trim().isNotEmpty == true ? notes!.trim() : null,
      'is_draft': isDraft,
      if (conversionType == StockConversionType.oneToOne)
        'items': items.map((e) => e.toApiJson()).toList()
      else ...{
        'sources': sources.map((s) => s.toApiJson()).toList(),
        'targets': targets
            .map(
              (t) => t.toApiJson(
                includeConversionFactor:
                    conversionType == StockConversionType.oneToMany &&
                    (allocationMethod ??
                            StockConversionAllocationMethod.conversionFactor) ==
                        StockConversionAllocationMethod.conversionFactor,
              ),
            )
            .toList(),
      },
    };

    // 1. Try Online Direct first
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.stockConversionsV2,
        data: apiPayload,
      );
      final data = _extractDataMap(response.data);
      if (data != null) {
        await _applyRemoteMutationResponse(data);
        if (!isDraft && draftId != null && draftId.isNotEmpty) {
          await _draftRepository?.consumeLocalDraftOnPublish(draftId);
        }
        final detail = await getLocalConversionDetail(conversionId);
        return ConversionActionResult(
          success: true,
          message:
              response.data?['message']?.toString() ??
              'Konversi stok berhasil disimpan.',
          detail: detail,
        );
      }
    } on DioException catch (e) {
      if (!_isTransientNetworkError(e)) {
        return ConversionActionResult(
          success: false,
          message: _formatDioError(e),
        );
      }
      if (isCrossOutlet) {
        return const ConversionActionResult(
          success: false,
          message:
              'Konversi stok lintas outlet membutuhkan koneksi internet aktif ke server.',
        );
      }
      // Fall through to Offline Outbox for intra-outlet conversions
    }

    // 2. Offline Fallback (Intra-Outlet Only)
    final targetStatus = isDraft
        ? StockConversionStatus.draft
        : (requiresSupervision
              ? StockConversionStatus.pendingApproval
              : (conversionMode == StockConversionMode.withReceipt
                    ? StockConversionStatus.waitingReceipt
                    : StockConversionStatus.completed));

    final stockErr = conversionType == StockConversionType.oneToOne
        ? _validateCumulativeLocalStock(targetStatus, items)
        : _validateMultiTypeLocalStock(targetStatus, sources);
    if (stockErr != null) {
      return ConversionActionResult(success: false, message: stockErr);
    }

    final localNumber = 'CNV-LOCAL-${DateFormat('HHmmss').format(now)}';
    final reservations = conversionType == StockConversionType.oneToOne
        ? _buildOfflineReservations(targetStatus, items)
        : _buildMultiTypeOfflineReservations(targetStatus, sources, targets);

    final yieldEval = conversionType == StockConversionType.oneToMany
        ? OneToManyAllocationCalculator.evaluateYield(
            method:
                allocationMethod ??
                StockConversionAllocationMethod.conversionFactor,
            sourceQty: sources.first.qty,
            targets: targets,
          )
        : null;

    final itemsCountValue = conversionType == StockConversionType.oneToOne
        ? items.length
        : (sources.length + targets.length);

    await _db.transaction(() async {
      await _db.into(_db.stockConversions).insert(
            StockConversionsCompanion.insert(
              id: conversionId,
              conversionNumber: localNumber,
              conversionType: Value(conversionType.value),
              fromOutletId: fromOutletId,
              fromOutletName: Value(fromOutletName),
              toOutletId: resolvedToOutletId,
              toOutletName: Value(resolvedToOutletName),
              isCrossOutlet: const Value(false),
              conversionMode: Value(conversionMode.value),
              allocationMethod: Value(
                conversionType == StockConversionType.oneToMany
                    ? (allocationMethod ??
                              StockConversionAllocationMethod.conversionFactor)
                          .value
                    : null,
              ),
              templateId: Value(templateId),
              status: Value(targetStatus.value),
              requiresApproval: Value(requiresSupervision),
              yieldPercentage: Value(yieldEval?.yieldPercentage),
              notes: Value(
                notes?.trim().isNotEmpty == true ? notes!.trim() : null,
              ),
              createdBy: Value(actorId),
              creatorName: Value(actorName),
              approvedBy: Value(
                (targetStatus == StockConversionStatus.completed ||
                        targetStatus == StockConversionStatus.waitingReceipt)
                    ? actorId
                    : null,
              ),
              approverName: Value(
                (targetStatus == StockConversionStatus.completed ||
                        targetStatus == StockConversionStatus.waitingReceipt)
                    ? actorName
                    : null,
              ),
              approvedAt: Value(
                (targetStatus == StockConversionStatus.completed ||
                        targetStatus == StockConversionStatus.waitingReceipt)
                    ? now
                    : null,
              ),
              receivedBy: Value(
                targetStatus == StockConversionStatus.completed ? actorId : null,
              ),
              receiverName: Value(
                targetStatus == StockConversionStatus.completed
                    ? actorName
                    : null,
              ),
              receivedAt: Value(
                targetStatus == StockConversionStatus.completed ? now : null,
              ),
              itemsCount: Value(itemsCountValue),
              canViewHpp: Value(canViewHpp),
              createdAt: now,
              updatedAt: Value(now),
              isOffline: const Value(true),
              syncStatus: const Value('pending'),
            ),
          );

      if (conversionType == StockConversionType.oneToOne) {
        await _insertOfflineLineItems(
          conversionId: conversionId,
          targetStatus: targetStatus,
          canViewHpp: canViewHpp,
          items: items,
        );
      } else {
        await _insertOfflineMultiLines(
          conversionId: conversionId,
          conversionType: conversionType,
          allocationMethod:
              allocationMethod ??
              StockConversionAllocationMethod.conversionFactor,
          targetStatus: targetStatus,
          canViewHpp: canViewHpp,
          sources: sources,
          targets: targets,
        );
      }

      await _outboxDao.enqueueOperation(
        operationType: 'stock_conversion.create',
        entityId: conversionId,
        occurredAt: now,
        payload: apiPayload,
        stockReservations: reservations,
      );
    });

    if (!isDraft && draftId != null && draftId.isNotEmpty) {
      await _draftRepository?.consumeLocalDraftOnPublish(draftId);
    }
    _syncEngine?.schedulePush(trigger: SyncTrigger.manual);
    final detail = await getLocalConversionDetail(conversionId);

    return ConversionActionResult(
      success: true,
      queuedOffline: true,
      message: isDraft
          ? 'Draf konversi disimpan secara offline dan akan disinkronkan otomatis.'
          : 'Konversi stok disimpan offline & masuk antrean sinkronisasi.',
      detail: detail,
    );
  }

  Future<ConversionActionResult> updateDraftConversion({
    required String conversionId,
    required String actorId,
    required String actorName,
    String? fromOutletIdOverride,
    String? toOutletId,
    String? toOutletName,
    StockInitiationType? initiationType,
    required bool isDraft,
    required bool requiresSupervision,
    required StockConversionMode conversionMode,
    required bool canViewHpp,
    StockConversionType conversionType = StockConversionType.oneToOne,
    StockConversionAllocationMethod? allocationMethod,
    String? templateId,
    bool saveAsTemplate = false,
    String? templateName,
    List<ConversionFormLineItem> items = const [],
    List<ConversionFormMultiLine> sources = const [],
    List<ConversionFormMultiLine> targets = const [],
    String? notes,
    String? draftId,
  }) async {
    final validationMsg = _validateFormPayload(
      conversionType: conversionType,
      allocationMethod: allocationMethod,
      items: items,
      sources: sources,
      targets: targets,
    );
    if (validationMsg != null) {
      return ConversionActionResult(success: false, message: validationMsg);
    }

    final existing = await getLocalConversionDetail(conversionId);
    final isRejected = existing?.statusEnum == StockConversionStatus.rejected;
    final effectiveInitiation =
        initiationType ??
        StockInitiationType.fromValue(existing?.header.initiationType);
    final isPull = effectiveInitiation.isPull;
    final isLocalOnlyUnpushed =
        existing != null &&
        existing.header.isOffline &&
        existing.header.conversionNumber.startsWith('CNV-LOCAL-');

    final profile = _settingsService.getOutletProfile();
    final deviceOutletId = profile?['id']?.toString() ?? 'default-outlet';
    final fromOutletId = isPull
        ? ((fromOutletIdOverride != null && fromOutletIdOverride.isNotEmpty)
              ? fromOutletIdOverride
              : (existing?.header.fromOutletId ?? deviceOutletId))
        : deviceOutletId;
    final resolvedToOutletId = isPull
        ? deviceOutletId
        : ((toOutletId != null && toOutletId.isNotEmpty)
              ? toOutletId
              : deviceOutletId);
    final resolvedToOutletName = isPull
        ? (profile?['name']?.toString() ?? 'Outlet')
        : ((toOutletName != null && toOutletName.isNotEmpty)
              ? toOutletName
              : (profile?['name']?.toString() ?? 'Outlet'));
    final isCrossOutlet = isPull || resolvedToOutletId != fromOutletId;

    final apiPayload = <String, dynamic>{
      'id': conversionId,
      if (!isDraft && draftId != null && draftId.isNotEmpty)
        'draft_id': draftId,
      'actor_id': actorId,
      if (isPull) 'from_outlet_id': fromOutletId,
      if (!isPull && isCrossOutlet) 'to_outlet_id': resolvedToOutletId,
      'conversion_type': conversionType.value,
      if (conversionType == StockConversionType.oneToMany)
        'allocation_method':
            (allocationMethod ?? StockConversionAllocationMethod.conversionFactor)
                .value,
      if (templateId != null && templateId.isNotEmpty) 'template_id': templateId,
      if (conversionType != StockConversionType.oneToOne && saveAsTemplate)
        'save_as_template': true,
      if (templateName != null && templateName.trim().isNotEmpty)
        'template_name': templateName.trim(),
      'notes': notes?.trim().isNotEmpty == true ? notes!.trim() : null,
      'is_draft': isRejected ? false : isDraft,
      if (conversionType == StockConversionType.oneToOne)
        'items': items.map((e) => e.toApiJson()).toList()
      else ...{
        'sources': sources.map((s) => s.toApiJson()).toList(),
        'targets': targets
            .map(
              (t) => t.toApiJson(
                includeConversionFactor:
                    conversionType == StockConversionType.oneToMany &&
                    (allocationMethod ??
                            StockConversionAllocationMethod.conversionFactor) ==
                        StockConversionAllocationMethod.conversionFactor,
              ),
            )
            .toList(),
      },
    };

    if (!isLocalOnlyUnpushed) {
      try {
        final response = await _dioClient.dio.put(
          ApiEndpoints.stockConversionDetailV2(conversionId),
          data: apiPayload,
        );
        final data = _extractDataMap(response.data);
        if (data != null) {
          await _applyRemoteMutationResponse(data);
          final detail = await getLocalConversionDetail(conversionId);
          return ConversionActionResult(
            success: true,
            message:
                response.data?['message']?.toString() ??
                (isRejected
                    ? 'Konversi stok berhasil direvisi dan diajukan ulang.'
                    : 'Draf konversi stok berhasil diperbarui.'),
            detail: detail,
          );
        }
      } on DioException catch (e) {
        if (isRejected) {
          return ConversionActionResult(
            success: false,
            message: _isTransientNetworkError(e)
                ? 'Revisi dokumen ditolak memerlukan koneksi internet.'
                : _formatDioError(e),
          );
        }
        if (!_isTransientNetworkError(e)) {
          return ConversionActionResult(
            success: false,
            message: _formatDioError(e),
          );
        }
        if (isCrossOutlet) {
          return const ConversionActionResult(
            success: false,
            message:
                'Konversi stok lintas outlet membutuhkan koneksi internet aktif ke server.',
          );
        }
      }
      if (isRejected) {
        return const ConversionActionResult(
          success: false,
          message: 'Revisi dokumen ditolak memerlukan koneksi internet.',
        );
      }
    }

    if (isCrossOutlet) {
      return const ConversionActionResult(
        success: false,
        message:
            'Konversi stok lintas outlet membutuhkan koneksi internet aktif ke server.',
      );
    }

    final targetStatus = isDraft
        ? StockConversionStatus.draft
        : (requiresSupervision
              ? StockConversionStatus.pendingApproval
              : (conversionMode == StockConversionMode.withReceipt
                    ? StockConversionStatus.waitingReceipt
                    : StockConversionStatus.completed));

    final stockErr = conversionType == StockConversionType.oneToOne
        ? _validateCumulativeLocalStock(targetStatus, items)
        : _validateMultiTypeLocalStock(targetStatus, sources);
    if (stockErr != null) {
      return ConversionActionResult(success: false, message: stockErr);
    }

    final now = DateTime.now();
    final reservations = conversionType == StockConversionType.oneToOne
        ? _buildOfflineReservations(targetStatus, items)
        : _buildMultiTypeOfflineReservations(targetStatus, sources, targets);

    final yieldEval = conversionType == StockConversionType.oneToMany
        ? OneToManyAllocationCalculator.evaluateYield(
            method:
                allocationMethod ??
                StockConversionAllocationMethod.conversionFactor,
            sourceQty: sources.first.qty,
            targets: targets,
          )
        : null;

    final itemsCountValue = conversionType == StockConversionType.oneToOne
        ? items.length
        : (sources.length + targets.length);

    await _db.transaction(() async {
      await (_db.update(
        _db.stockConversions,
      )..where((t) => t.id.equals(conversionId))).write(
        StockConversionsCompanion(
          conversionType: Value(conversionType.value),
          toOutletId: Value(resolvedToOutletId),
          toOutletName: Value(resolvedToOutletName),
          isCrossOutlet: const Value(false),
          conversionMode: Value(conversionMode.value),
          allocationMethod: Value(
            conversionType == StockConversionType.oneToMany
                ? (allocationMethod ??
                          StockConversionAllocationMethod.conversionFactor)
                      .value
                : null,
          ),
          templateId: Value(
            conversionType == StockConversionType.oneToOne ? null : templateId,
          ),
          status: Value(targetStatus.value),
          requiresApproval: Value(requiresSupervision),
          yieldPercentage: Value(yieldEval?.yieldPercentage),
          notes: Value(
            notes?.trim().isNotEmpty == true ? notes!.trim() : null,
          ),
          approvedBy: Value(
            (targetStatus == StockConversionStatus.completed ||
                    targetStatus == StockConversionStatus.waitingReceipt)
                ? actorId
                : null,
          ),
          approverName: Value(
            (targetStatus == StockConversionStatus.completed ||
                    targetStatus == StockConversionStatus.waitingReceipt)
                ? actorName
                : null,
          ),
          approvedAt: Value(
            (targetStatus == StockConversionStatus.completed ||
                    targetStatus == StockConversionStatus.waitingReceipt)
                ? now
                : null,
          ),
          receivedBy: Value(
            targetStatus == StockConversionStatus.completed ? actorId : null,
          ),
          receiverName: Value(
            targetStatus == StockConversionStatus.completed ? actorName : null,
          ),
          receivedAt: Value(
            targetStatus == StockConversionStatus.completed ? now : null,
          ),
          itemsCount: Value(itemsCountValue),
          canViewHpp: Value(canViewHpp),
          updatedAt: Value(now),
          isOffline: const Value(true),
          syncStatus: const Value('pending'),
        ),
      );

      await (_db.delete(
        _db.stockConversionItems,
      )..where((t) => t.stockConversionId.equals(conversionId))).go();
      await (_db.delete(
        _db.stockConversionLines,
      )..where((t) => t.stockConversionId.equals(conversionId))).go();

      if (conversionType == StockConversionType.oneToOne) {
        await _insertOfflineLineItems(
          conversionId: conversionId,
          targetStatus: targetStatus,
          canViewHpp: canViewHpp,
          items: items,
        );
      } else {
        await _insertOfflineMultiLines(
          conversionId: conversionId,
          conversionType: conversionType,
          allocationMethod:
              allocationMethod ??
              StockConversionAllocationMethod.conversionFactor,
          targetStatus: targetStatus,
          canViewHpp: canViewHpp,
          sources: sources,
          targets: targets,
        );
      }

      await _outboxDao.enqueueOperation(
        operationType: 'stock_conversion.update',
        entityId: conversionId,
        occurredAt: now,
        payload: apiPayload,
        stockReservations: reservations,
      );
    });

    if (!isDraft && draftId != null && draftId.isNotEmpty) {
      await _draftRepository?.consumeLocalDraftOnPublish(draftId);
    }
    _syncEngine?.schedulePush(trigger: SyncTrigger.manual);
    final detail = await getLocalConversionDetail(conversionId);

    return ConversionActionResult(
      success: true,
      queuedOffline: true,
      message: 'Perubahan draf disimpan offline & masuk antrean sinkronisasi.',
      detail: detail,
    );
  }

  Future<ConversionActionResult> deleteDraftConversion({
    required String conversionId,
    required String actorId,
  }) async {
    final existing = await getLocalConversionDetail(conversionId);
    final isRejected = existing?.statusEnum == StockConversionStatus.rejected;
    final isLocalOnlyUnpushed =
        existing != null &&
        existing.header.isOffline &&
        existing.header.conversionNumber.startsWith('CNV-LOCAL-');

    if (isLocalOnlyUnpushed) {
      await _db.transaction(() async {
        final outboxRows = await (_db.select(_db.syncOutbox)
              ..where((t) => t.entityId.equals(conversionId)))
            .get();
        final keys = outboxRows.map((e) => e.idempotencyKey).toList();
        if (keys.isNotEmpty) {
          await (_db.delete(_db.localStockReservations)
                ..where((t) => t.outboxKey.isIn(keys)))
              .go();
          await (_db.delete(_db.syncOutbox)
                ..where((t) => t.entityId.equals(conversionId)))
              .go();
        }
        await (_db.delete(_db.stockConversions)
              ..where((t) => t.id.equals(conversionId)))
            .go();
      });
      return const ConversionActionResult(
        success: true,
        message: 'Draf konversi lokal berhasil dihapus.',
      );
    }

    try {
      final response = await _dioClient.dio.delete(
        ApiEndpoints.stockConversionDetailV2(conversionId),
        data: {'actor_id': actorId},
      );
      final data = _extractDataMap(response.data);
      if (data?['policy'] is Map) {
        await _settingsService.applyInventoryPolicySnapshot(
          Map<String, dynamic>.from(data!['policy'] as Map),
        );
      }
      await (_db.delete(_db.stockConversions)
            ..where((t) => t.id.equals(conversionId)))
          .go();
      return ConversionActionResult(
        success: true,
        message:
            response.data?['message']?.toString() ??
            (isRejected
                ? 'Dokumen konversi stok yang ditolak berhasil dihapus.'
                : 'Draf konversi stok berhasil dihapus.'),
      );
    } on DioException catch (e) {
      if (isRejected) {
        return ConversionActionResult(
          success: false,
          message: _isTransientNetworkError(e)
              ? 'Menghapus dokumen ditolak memerlukan koneksi internet.'
              : _formatDioError(e),
        );
      }
      if (!_isTransientNetworkError(e)) {
        return ConversionActionResult(
          success: false,
          message: _formatDioError(e),
        );
      }
    }

    if (isRejected) {
      return const ConversionActionResult(
        success: false,
        message: 'Menghapus dokumen ditolak memerlukan koneksi internet.',
      );
    }

    await _db.transaction(() async {
      await (_db.delete(_db.stockConversions)
            ..where((t) => t.id.equals(conversionId)))
          .go();
      await _outboxDao.enqueueOperation(
        operationType: 'stock_conversion.delete',
        entityId: conversionId,
        occurredAt: DateTime.now(),
        payload: {'id': conversionId, 'actor_id': actorId},
      );
    });
    _syncEngine?.schedulePush(trigger: SyncTrigger.manual);

    return const ConversionActionResult(
      success: true,
      queuedOffline: true,
      message: 'Penghapusan draf masuk antrean sinkronisasi.',
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 3. ONLINE-AUTHORITATIVE WORKFLOW ACTIONS (Approve, Reject, Receive, Void)
  // ──────────────────────────────────────────────────────────────────────────

  Future<ConversionActionResult> approveConversion({
    required String conversionId,
    required String actorId,
    String? supervisorId,
    String? supervisorPin,
    String? notes,
    List<({String id, double sourceQty, double targetQty, String? fulfillmentNote})>?
    adjustedItems,
    List<({String id, double qty, String? fulfillmentNote})>? adjustedLines,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.stockConversionApproveV2(conversionId),
        data: {
          'actor_id': actorId,
          'supervisor_id': ?supervisorId,
          'supervisor_pin': ?supervisorPin,
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
          if (adjustedItems != null && adjustedItems.isNotEmpty)
            'items': adjustedItems
                .map(
                  (i) => {
                    'id': i.id,
                    'source_qty': i.sourceQty,
                    'target_qty': i.targetQty,
                    if (i.fulfillmentNote != null &&
                        i.fulfillmentNote!.trim().isNotEmpty)
                      'fulfillment_note': i.fulfillmentNote!.trim(),
                  },
                )
                .toList(),
          if (adjustedLines != null && adjustedLines.isNotEmpty)
            'lines': adjustedLines
                .map(
                  (l) => {
                    'id': l.id,
                    'qty': l.qty,
                    if (l.fulfillmentNote != null &&
                        l.fulfillmentNote!.trim().isNotEmpty)
                      'fulfillment_note': l.fulfillmentNote!.trim(),
                  },
                )
                .toList(),
        },
      );
      final data = _extractDataMap(response.data);
      if (data != null) {
        await _applyRemoteMutationResponse(data);
      }
      final detail = await getLocalConversionDetail(conversionId);
      return ConversionActionResult(
        success: true,
        message:
            response.data?['message']?.toString() ??
            'Konversi stok berhasil disetujui.',
        detail: detail,
      );
    } on DioException catch (e) {
      return ConversionActionResult(
        success: false,
        message: _isTransientNetworkError(e)
            ? 'Persetujuan konversi membutuhkan koneksi internet aktif ke server.'
            : _formatDioError(e),
      );
    }
  }

  Future<ConversionActionResult> rejectConversion({
    required String conversionId,
    required String actorId,
    required String notes,
    String? supervisorId,
    String? supervisorPin,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.stockConversionRejectV2(conversionId),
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
      final detail = await getLocalConversionDetail(conversionId);
      return ConversionActionResult(
        success: true,
        message:
            response.data?['message']?.toString() ??
            'Konversi stok berhasil ditolak.',
        detail: detail,
      );
    } on DioException catch (e) {
      return ConversionActionResult(
        success: false,
        message: _isTransientNetworkError(e)
            ? 'Penolakan konversi membutuhkan koneksi internet aktif ke server.'
            : _formatDioError(e),
      );
    }
  }

  Future<ConversionActionResult> receiveConversion({
    required String conversionId,
    required String actorId,
    List<Map<String, dynamic>> receivedItems = const [],
    List<Map<String, dynamic>> receivedLines = const [],
    String? supervisorId,
    String? supervisorPin,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.stockConversionReceiveV2(conversionId),
        data: {
          'actor_id': actorId,
          'supervisor_id': ?supervisorId,
          'supervisor_pin': ?supervisorPin,
          if (receivedLines.isNotEmpty)
            'lines': receivedLines
          else
            'items': receivedItems,
        },
      );
      final data = _extractDataMap(response.data);
      if (data != null) {
        await _applyRemoteMutationResponse(data);
      }
      final detail = await getLocalConversionDetail(conversionId);
      return ConversionActionResult(
        success: true,
        message:
            response.data?['message']?.toString() ??
            'Penerimaan barang hasil konversi berhasil dikonfirmasi.',
        detail: detail,
      );
    } on DioException catch (e) {
      return ConversionActionResult(
        success: false,
        message: _isTransientNetworkError(e)
            ? 'Konfirmasi penerimaan membutuhkan koneksi internet aktif ke server.'
            : _formatDioError(e),
      );
    }
  }

  Future<ConversionActionResult> voidConversion({
    required String conversionId,
    required String actorId,
    required String reason,
    String? supervisorId,
    String? supervisorPin,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.stockConversionVoidV2(conversionId),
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
      final detail = await getLocalConversionDetail(conversionId);
      return ConversionActionResult(
        success: true,
        message:
            response.data?['message']?.toString() ??
            'Konversi stok berhasil dibatalkan.',
        detail: detail,
      );
    } on DioException catch (e) {
      return ConversionActionResult(
        success: false,
        message: _isTransientNetworkError(e)
            ? 'Pembatalan (Void) membutuhkan koneksi internet aktif ke server.'
            : _formatDioError(e),
      );
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 4. TEMPLATE RASIO KONVERSI CRUD (Online-Authoritative)
  // ──────────────────────────────────────────────────────────────────────────

  Future<List<ConversionTemplateModel>> fetchTemplates({
    String? actorId,
    String search = '',
    String? templateType,
    bool filterByOutlet = true,
    String? fromOutletId,
    String? toOutletId,
    bool? isActive,
    int limit = 30,
  }) async {
    final response = await _dioClient.dio.get(
      ApiEndpoints.stockConversionTemplatesV2,
      queryParameters: {
        'actor_id': ?actorId,
        if (search.trim().isNotEmpty) 'search': search.trim(),
        if (templateType != null && templateType.isNotEmpty)
          'template_type': templateType,
        'filter_by_outlet': filterByOutlet ? '1' : '0',
        if (fromOutletId != null && fromOutletId.isNotEmpty)
          'from_outlet_id': fromOutletId,
        if (toOutletId != null && toOutletId.isNotEmpty)
          'to_outlet_id': toOutletId,
        if (isActive != null) 'is_active': isActive ? '1' : '0',
        'limit': limit,
      },
    );
    final data = _extractDataMap(response.data);
    final rawList = data?['templates'];
    if (rawList is! List) return const [];
    return rawList
        .whereType<Map>()
        .map(
          (e) =>
              ConversionTemplateModel.fromApiJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }

  Future<ConversionTemplateActionResult> createTemplate({
    required String actorId,
    String? name,
    StockConversionType templateType = StockConversionType.oneToOne,
    StockConversionAllocationMethod? allocationMethod,
    String sourceInventoryItemId = '',
    String targetInventoryItemId = '',
    double sourceQty = 1,
    double targetQty = 1,
    bool isBidirectional = false,
    bool isActive = true,
    List<Map<String, dynamic>> sources = const [],
    List<Map<String, dynamic>> targets = const [],
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.stockConversionTemplatesV2,
        data: {
          'actor_id': actorId,
          if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
          'template_type': templateType.value,
          if (templateType == StockConversionType.oneToMany)
            'allocation_method':
                (allocationMethod ??
                        StockConversionAllocationMethod.conversionFactor)
                    .value,
          if (templateType == StockConversionType.oneToOne) ...{
            'source_inventory_item_id': sourceInventoryItemId,
            'target_inventory_item_id': targetInventoryItemId,
            'source_qty': sourceQty,
            'target_qty': targetQty,
            'is_bidirectional': isBidirectional,
          } else ...{
            'sources': sources,
            'targets': targets,
          },
          'is_active': isActive,
        },
      );
      final data = _extractDataMap(response.data);
      final tplMap = data?['template'] is Map
          ? Map<String, dynamic>.from(data!['template'] as Map)
          : null;
      return ConversionTemplateActionResult(
        success: true,
        message:
            response.data?['message']?.toString() ??
            'Template rasio konversi berhasil ditambahkan.',
        template:
            tplMap != null ? ConversionTemplateModel.fromApiJson(tplMap) : null,
      );
    } on DioException catch (e) {
      return ConversionTemplateActionResult(
        success: false,
        message: _isTransientNetworkError(e)
            ? 'Menambah template membutuhkan koneksi internet aktif ke server.'
            : _formatDioError(e),
      );
    }
  }

  Future<ConversionTemplateActionResult> updateTemplate({
    required String templateId,
    required String actorId,
    String? name,
    StockConversionType templateType = StockConversionType.oneToOne,
    StockConversionAllocationMethod? allocationMethod,
    String sourceInventoryItemId = '',
    String targetInventoryItemId = '',
    double sourceQty = 1,
    double targetQty = 1,
    bool isBidirectional = false,
    bool isActive = true,
    List<Map<String, dynamic>> sources = const [],
    List<Map<String, dynamic>> targets = const [],
  }) async {
    try {
      final response = await _dioClient.dio.put(
        ApiEndpoints.stockConversionTemplateDetailV2(templateId),
        data: {
          'actor_id': actorId,
          'name': name?.trim().isNotEmpty == true ? name!.trim() : null,
          'template_type': templateType.value,
          if (templateType == StockConversionType.oneToMany)
            'allocation_method':
                (allocationMethod ??
                        StockConversionAllocationMethod.conversionFactor)
                    .value,
          if (templateType == StockConversionType.oneToOne) ...{
            'source_inventory_item_id': sourceInventoryItemId,
            'target_inventory_item_id': targetInventoryItemId,
            'source_qty': sourceQty,
            'target_qty': targetQty,
            'is_bidirectional': isBidirectional,
          } else ...{
            'sources': sources,
            'targets': targets,
          },
          'is_active': isActive,
        },
      );
      final data = _extractDataMap(response.data);
      final tplMap = data?['template'] is Map
          ? Map<String, dynamic>.from(data!['template'] as Map)
          : null;
      return ConversionTemplateActionResult(
        success: true,
        message:
            response.data?['message']?.toString() ??
            'Template rasio konversi berhasil diperbarui.',
        template:
            tplMap != null ? ConversionTemplateModel.fromApiJson(tplMap) : null,
      );
    } on DioException catch (e) {
      return ConversionTemplateActionResult(
        success: false,
        message: _isTransientNetworkError(e)
            ? 'Memperbarui template membutuhkan koneksi internet aktif ke server.'
            : _formatDioError(e),
      );
    }
  }

  Future<ConversionTemplateActionResult> deleteTemplate({
    required String templateId,
    required String actorId,
  }) async {
    try {
      final response = await _dioClient.dio.delete(
        ApiEndpoints.stockConversionTemplateDetailV2(templateId),
        data: {'actor_id': actorId},
      );
      return ConversionTemplateActionResult(
        success: true,
        message:
            response.data?['message']?.toString() ??
            'Template rasio konversi berhasil dihapus.',
      );
    } on DioException catch (e) {
      return ConversionTemplateActionResult(
        success: false,
        message: _isTransientNetworkError(e)
            ? 'Menghapus template membutuhkan koneksi internet aktif ke server.'
            : _formatDioError(e),
      );
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // INTERNAL HELPERS
  // ──────────────────────────────────────────────────────────────────────────

  String? _validateFormPayload({
    required StockConversionType conversionType,
    required StockConversionAllocationMethod? allocationMethod,
    required List<ConversionFormLineItem> items,
    required List<ConversionFormMultiLine> sources,
    required List<ConversionFormMultiLine> targets,
  }) {
    if (conversionType == StockConversionType.oneToOne) {
      if (items.isEmpty || items.any((i) => !i.isComplete)) {
        return 'Lengkapi barang sumber, barang tujuan, dan kuantitas konversi yang valid.';
      }
      return null;
    }

    if (conversionType == StockConversionType.manyToOne) {
      if (sources.length < 2 || targets.length != 1) {
        return 'Konversi Banyak-ke-1 membutuhkan minimal 2 barang sumber dan tepat 1 barang tujuan.';
      }
    } else {
      if (sources.length != 1 || targets.length < 2) {
        return 'Konversi 1-ke-Banyak membutuhkan tepat 1 barang sumber dan minimal 2 barang tujuan.';
      }
    }

    if (sources.any((s) => !s.isValidQty) || targets.any((t) => !t.isValidQty)) {
      return 'Pastikan semua barang sumber dan barang tujuan sudah dipilih dengan kuantitas > 0.';
    }

    final srcIds = sources.map((s) => s.inventoryItemId).toSet();
    final tgtIds = targets.map((t) => t.inventoryItemId).toSet();
    if (srcIds.length != sources.length) {
      return 'Barang sumber tidak boleh duplikat.';
    }
    if (tgtIds.length != targets.length) {
      return 'Barang tujuan tidak boleh duplikat.';
    }
    if (srcIds.intersection(tgtIds).isNotEmpty) {
      return 'Barang sumber dan barang tujuan tidak boleh sama.';
    }

    if (conversionType == StockConversionType.oneToMany &&
        (allocationMethod ?? StockConversionAllocationMethod.conversionFactor) ==
            StockConversionAllocationMethod.conversionFactor) {
      if (targets.any((t) => (t.conversionFactor ?? 0.0) <= 0)) {
        return 'Faktor rasio (1 : X) wajib diisi dan lebih besar dari 0 pada metode Faktor Rasio.';
      }
    }
    return null;
  }

  String? _validateMultiTypeLocalStock(
    StockConversionStatus targetStatus,
    List<ConversionFormMultiLine> sources,
  ) {
    if (targetStatus != StockConversionStatus.completed &&
        targetStatus != StockConversionStatus.waitingReceipt) {
      return null;
    }
    for (final src in sources) {
      if (src.currentStock < src.qty - 0.0001) {
        return 'Stok ${src.name} tidak mencukupi (tersedia: ${src.currentStock}, dibutuhkan: ${src.qty}).';
      }
    }
    return null;
  }

  List<StockReservationInput> _buildMultiTypeOfflineReservations(
    StockConversionStatus targetStatus,
    List<ConversionFormMultiLine> sources,
    List<ConversionFormMultiLine> targets,
  ) {
    if (targetStatus == StockConversionStatus.completed) {
      return [
        for (final s in sources)
          StockReservationInput(
            inventoryItemId: s.inventoryItemId,
            deltaQty: -s.qty,
          ),
        for (final t in targets)
          StockReservationInput(
            inventoryItemId: t.inventoryItemId,
            deltaQty: t.qty,
          ),
      ];
    }
    if (targetStatus == StockConversionStatus.waitingReceipt) {
      return sources
          .map(
            (s) => StockReservationInput(
              inventoryItemId: s.inventoryItemId,
              deltaQty: -s.qty,
            ),
          )
          .toList();
    }
    return const [];
  }

  Future<void> _insertOfflineMultiLines({
    required String conversionId,
    required StockConversionType conversionType,
    required StockConversionAllocationMethod allocationMethod,
    required StockConversionStatus targetStatus,
    required bool canViewHpp,
    required List<ConversionFormMultiLine> sources,
    required List<ConversionFormMultiLine> targets,
  }) async {
    final appliesSource =
        targetStatus == StockConversionStatus.completed ||
        targetStatus == StockConversionStatus.waitingReceipt;
    final appliesTarget = targetStatus == StockConversionStatus.completed;

    var totalSourceCost = 0.0;
    var hasAllSourceCosts = true;
    for (var i = 0; i < sources.length; i++) {
      final s = sources[i];
      final double? unitCost = canViewHpp ? s.averageCost : null;
      final double? totCost = unitCost != null ? unitCost * s.qty : null;
      if (totCost != null) {
        totalSourceCost += totCost;
      } else {
        hasAllSourceCosts = false;
      }

      await _db.into(_db.stockConversionLines).insert(
            StockConversionLinesCompanion.insert(
              id: _uuid.v4(),
              stockConversionId: conversionId,
              role: StockConversionLineRole.source.value,
              sortOrder: Value(i),
              inventoryItemId: s.inventoryItemId,
              name: s.name,
              code: Value(s.code),
              barcode: Value(s.barcode),
              uom: Value(s.uom),
              qty: s.qty,
              currentStock: Value(s.currentStock),
              currentCost: Value(unitCost),
              unitCost: Value(appliesSource ? unitCost : null),
              totalCost: Value(appliesSource ? totCost : null),
              stockBefore: Value(appliesSource ? s.currentStock : null),
              stockAfter: Value(appliesSource ? (s.currentStock - s.qty) : null),
              notes: Value(s.notes.trim().isNotEmpty ? s.notes.trim() : null),
            ),
          );
    }

    final allocations = conversionType == StockConversionType.oneToMany
        ? OneToManyAllocationCalculator.computeAllocations(
            method: allocationMethod,
            totalSourceCost: (canViewHpp && hasAllSourceCosts) ? totalSourceCost : 0.0,
            targets: targets,
          )
        : const <OneToManyLineAllocation>[];

    for (var i = 0; i < targets.length; i++) {
      final t = targets[i];
      double? ratio;
      double? targetTotalCost;
      double? targetUnitCost;
      double? refPrice;

      if (conversionType == StockConversionType.manyToOne) {
        ratio = 1.0;
        if (canViewHpp && hasAllSourceCosts) {
          targetTotalCost = totalSourceCost;
          targetUnitCost = t.qty > 0 ? (totalSourceCost / t.qty) : 0.0;
        }
      } else {
        final alloc = allocations[i];
        ratio = alloc.ratio;
        refPrice = alloc.referencePrice;
        if (canViewHpp && hasAllSourceCosts) {
          targetTotalCost = alloc.totalCost;
          targetUnitCost = alloc.unitCost;
        }
      }

      await _db.into(_db.stockConversionLines).insert(
            StockConversionLinesCompanion.insert(
              id: _uuid.v4(),
              stockConversionId: conversionId,
              role: StockConversionLineRole.target.value,
              sortOrder: Value(i),
              inventoryItemId: t.inventoryItemId,
              name: t.name,
              code: Value(t.code),
              barcode: Value(t.barcode),
              uom: Value(t.uom),
              qty: t.qty,
              conversionFactor: Value(t.conversionFactor),
              referencePrice: Value(refPrice),
              costAllocationRatio: Value(ratio),
              currentStock: Value(t.currentStock),
              unitCost: Value(appliesSource ? targetUnitCost : null),
              totalCost: Value(appliesSource ? targetTotalCost : null),
              stockBefore: Value(appliesTarget ? t.currentStock : null),
              stockAfter: Value(appliesTarget ? (t.currentStock + t.qty) : null),
              qtyReceived: Value(appliesTarget ? t.qty : 0.0),
              qtyDifference: const Value(0.0),
              notes: Value(t.notes.trim().isNotEmpty ? t.notes.trim() : null),
            ),
          );
    }
  }

  String? _validateCumulativeLocalStock(
    StockConversionStatus targetStatus,
    List<ConversionFormLineItem> items,
  ) {
    if (targetStatus != StockConversionStatus.completed &&
        targetStatus != StockConversionStatus.waitingReceipt) {
      return null;
    }

    final cumulativeBySource = <String, double>{};
    final itemBySource = <String, ConversionFormLineItem>{};

    for (final item in items) {
      cumulativeBySource[item.sourceInventoryItemId] =
          (cumulativeBySource[item.sourceInventoryItemId] ?? 0.0) +
          item.sourceQty;
      itemBySource.putIfAbsent(item.sourceInventoryItemId, () => item);
    }

    for (final entry in cumulativeBySource.entries) {
      final src = itemBySource[entry.key]!;
      if (src.currentSourceStock < entry.value - 0.0001) {
        return 'Stok ${src.sourceName} tidak mencukupi (tersedia: ${src.currentSourceStock}, dibutuhkan: ${entry.value}).';
      }
    }

    return null;
  }

  List<StockReservationInput> _buildOfflineReservations(
    StockConversionStatus targetStatus,
    List<ConversionFormLineItem> items,
  ) {
    if (targetStatus == StockConversionStatus.completed) {
      final list = <StockReservationInput>[];
      for (final item in items) {
        list.add(
          StockReservationInput(
            inventoryItemId: item.sourceInventoryItemId,
            deltaQty: -item.sourceQty,
          ),
        );
        list.add(
          StockReservationInput(
            inventoryItemId: item.targetInventoryItemId,
            deltaQty: item.targetQty,
          ),
        );
      }
      return list;
    }

    if (targetStatus == StockConversionStatus.waitingReceipt) {
      return items
          .map(
            (i) => StockReservationInput(
              inventoryItemId: i.sourceInventoryItemId,
              deltaQty: -i.sourceQty,
            ),
          )
          .toList();
    }

    return const [];
  }

  Future<void> _insertOfflineLineItems({
    required String conversionId,
    required StockConversionStatus targetStatus,
    required bool canViewHpp,
    required List<ConversionFormLineItem> items,
  }) async {
    final appliesSource =
        targetStatus == StockConversionStatus.completed ||
        targetStatus == StockConversionStatus.waitingReceipt;
    final appliesTarget = targetStatus == StockConversionStatus.completed;

    final runningDelta = <String, double>{};

    for (final item in items) {
      final srcBefore =
          item.currentSourceStock +
          (runningDelta[item.sourceInventoryItemId] ?? 0.0);
      final srcAfter = srcBefore - item.sourceQty;
      if (appliesSource) {
        runningDelta[item.sourceInventoryItemId] =
            (runningDelta[item.sourceInventoryItemId] ?? 0.0) - item.sourceQty;
      }

      final tgtBefore =
          item.currentTargetStock +
          (runningDelta[item.targetInventoryItemId] ?? 0.0);
      final tgtAfter = tgtBefore + item.targetQty;
      if (appliesTarget) {
        runningDelta[item.targetInventoryItemId] =
            (runningDelta[item.targetInventoryItemId] ?? 0.0) + item.targetQty;
      }

      final double? srcCost = canViewHpp ? item.sourceAverageCost : null;
      final double? totCost = srcCost != null ? srcCost * item.sourceQty : null;
      final double? tgtCost =
          (totCost != null && item.targetQty > 0)
              ? totCost / item.targetQty
              : null;

      await _db.into(_db.stockConversionItems).insert(
            StockConversionItemsCompanion.insert(
              id: _uuid.v4(),
              stockConversionId: conversionId,
              templateId: Value(item.templateId),
              sourceInventoryItemId: item.sourceInventoryItemId,
              sourceName: item.sourceName,
              sourceCode: Value(item.sourceCode),
              sourceBarcode: Value(item.sourceBarcode),
              sourceUom: Value(item.sourceUom),
              sourceQty: item.sourceQty,
              currentSourceStock: Value(item.currentSourceStock),
              currentSourceCost: Value(srcCost),
              sourceUnitCost: Value(appliesSource ? srcCost : null),
              totalSourceCost: Value(appliesSource ? totCost : null),
              sourceStockBefore: Value(appliesSource ? srcBefore : null),
              sourceStockAfter: Value(appliesSource ? srcAfter : null),
              targetInventoryItemId: item.targetInventoryItemId,
              targetName: item.targetName,
              targetCode: Value(item.targetCode),
              targetBarcode: Value(item.targetBarcode),
              targetUom: Value(item.targetUom),
              targetQty: item.targetQty,
              currentTargetStock: Value(item.currentTargetStock),
              targetUnitCost: Value(appliesSource ? tgtCost : null),
              targetStockBefore: Value(appliesTarget ? tgtBefore : null),
              targetStockAfter: Value(appliesTarget ? tgtAfter : null),
              qtyReceived: Value(appliesTarget ? item.targetQty : 0.0),
              qtyDifference: const Value(0.0),
              notes: Value(
                item.notes.trim().isNotEmpty ? item.notes.trim() : null,
              ),
            ),
          );
    }
  }

  Future<void> _applyRemoteMutationResponse(Map<String, dynamic> data) async {
    if (data['policy'] is Map) {
      await _settingsService.applyInventoryPolicySnapshot(
        Map<String, dynamic>.from(data['policy'] as Map),
      );
    }
    if (data['conversion'] is Map) {
      await _upsertSyncedConversions(
        [Map<String, dynamic>.from(data['conversion'] as Map)],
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

  Future<void> _upsertSyncedConversions(
    List<Map<String, dynamic>> convMaps, {
    bool forceOverwrite = false,
  }) async {
    final ids = convMaps
        .map((m) => m['id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toList();
    if (ids.isEmpty) return;

    await _db.transaction(() async {
      final existingById = {
        for (final row in await (_db.select(
          _db.stockConversions,
        )..where((t) => t.id.isIn(ids))).get())
          row.id: row,
      };

      for (final m in convMaps) {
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

        final rawLines = m['lines'] is List
            ? (m['lines'] as List)
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList()
            : const <Map<String, dynamic>>[];

        final convType = m['conversion_type']?.toString() ?? 'one_to_one';
        final fallbackCount = convType == 'one_to_one'
            ? rawItems.length
            : rawLines.length;

        await _db.into(_db.stockConversions).insertOnConflictUpdate(
              StockConversionsCompanion(
                id: Value(id),
                conversionNumber: Value(
                  m['conversion_number']?.toString() ?? '-',
                ),
                conversionType: Value(convType),
                fromOutletId: Value(m['from_outlet_id']?.toString() ?? ''),
                fromOutletName: Value(m['from_outlet_name']?.toString()),
                toOutletId: Value(m['to_outlet_id']?.toString() ?? ''),
                toOutletName: Value(m['to_outlet_name']?.toString()),
                isCrossOutlet: Value(
                  m['is_cross_outlet'] == true || m['is_cross_outlet'] == 1,
                ),
                conversionMode: Value(
                  m['conversion_mode']?.toString() ?? 'direct',
                ),
                initiationType: Value(
                  m['initiation_type']?.toString() ?? 'push',
                ),
                allocationMethod: Value(m['allocation_method']?.toString()),
                templateId: Value(m['template_id']?.toString()),
                status: Value(m['status']?.toString() ?? 'draft'),
                requiresApproval: Value(
                  m['requires_approval'] == true ||
                      m['requires_approval'] == 1,
                ),
                yieldPercentage: Value(_parseDouble(m['yield_percentage'])),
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
                receivedBy: Value(m['received_by']?.toString()),
                receiverName: Value(m['receiver_name']?.toString()),
                receivedAt: Value(_parseDateTime(m['received_at'])),
                voidedBy: Value(m['voided_by']?.toString()),
                voidedByName: Value(m['voided_by_name']?.toString()),
                voidedAt: Value(_parseDateTime(m['voided_at'])),
                voidReason: Value(m['void_reason']?.toString()),
                itemsCount: Value(
                  _parseInt(m['items_count'], fallback: fallbackCount),
                ),
                canViewHpp: Value(
                  m['can_view_hpp'] == true || m['can_view_hpp'] == 1,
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
            _db.stockConversionItems,
          )..where((t) => t.stockConversionId.equals(id))).go();

          for (final item in rawItems) {
            await _db.into(_db.stockConversionItems).insert(
                  StockConversionItemsCompanion.insert(
                    id: item['id']?.toString() ?? _uuid.v4(),
                    stockConversionId: id,
                    templateId: Value(item['template_id']?.toString()),
                    sourceInventoryItemId:
                        item['source_inventory_item_id']?.toString() ?? '',
                    sourceName: item['source_name']?.toString() ?? '-',
                    sourceCode: Value(
                      (item['source_code'] ?? item['source_sku'])?.toString(),
                    ),
                    sourceBarcode: Value(item['source_barcode']?.toString()),
                    sourceUom: Value(
                      item['source_uom']?.toString() ?? 'Pcs',
                    ),
                    sourceQty: _parseDouble(item['source_qty']) ?? 0.0,
                    requestedSourceQty: Value(
                      _parseDouble(item['requested_source_qty']),
                    ),
                    currentSourceStock: Value(
                      _parseDouble(item['current_source_stock']),
                    ),
                    currentSourceCost: Value(
                      _parseDouble(item['current_source_cost']),
                    ),
                    sourceUnitCost: Value(
                      _parseDouble(item['source_unit_cost']),
                    ),
                    totalSourceCost: Value(
                      _parseDouble(item['total_source_cost']),
                    ),
                    sourceStockBefore: Value(
                      _parseDouble(item['source_stock_before']),
                    ),
                    sourceStockAfter: Value(
                      _parseDouble(item['source_stock_after']),
                    ),
                    targetInventoryItemId:
                        item['target_inventory_item_id']?.toString() ?? '',
                    targetName: item['target_name']?.toString() ?? '-',
                    targetCode: Value(
                      (item['target_code'] ?? item['target_sku'])?.toString(),
                    ),
                    targetBarcode: Value(item['target_barcode']?.toString()),
                    targetUom: Value(
                      item['target_uom']?.toString() ?? 'Pcs',
                    ),
                    targetQty: _parseDouble(item['target_qty']) ?? 0.0,
                    requestedTargetQty: Value(
                      _parseDouble(item['requested_target_qty']),
                    ),
                    currentTargetStock: Value(
                      _parseDouble(item['current_target_stock']),
                    ),
                    targetUnitCost: Value(
                      _parseDouble(item['target_unit_cost']),
                    ),
                    targetStockBefore: Value(
                      _parseDouble(item['target_stock_before']),
                    ),
                    targetStockAfter: Value(
                      _parseDouble(item['target_stock_after']),
                    ),
                    qtyReceived: Value(
                      _parseDouble(item['qty_received']) ?? 0.0,
                    ),
                    qtyDifference: Value(
                      _parseDouble(item['qty_difference']) ?? 0.0,
                    ),
                    differenceReason: Value(
                      item['difference_reason']?.toString(),
                    ),
                    fulfillmentNote: Value(
                      item['fulfillment_note']?.toString(),
                    ),
                    notes: Value(item['notes']?.toString()),
                  ),
                );
          }
        }

        if (rawLines.isNotEmpty) {
          await (_db.delete(
            _db.stockConversionLines,
          )..where((t) => t.stockConversionId.equals(id))).go();

          for (final line in rawLines) {
            await _db.into(_db.stockConversionLines).insert(
                  StockConversionLinesCompanion.insert(
                    id: line['id']?.toString() ?? _uuid.v4(),
                    stockConversionId: id,
                    role: line['role']?.toString() ?? 'source',
                    sortOrder: Value(_parseInt(line['sort_order'])),
                    inventoryItemId:
                        line['inventory_item_id']?.toString() ?? '',
                    name: line['name']?.toString() ?? '-',
                    code: Value((line['code'] ?? line['sku'])?.toString()),
                    barcode: Value(line['barcode']?.toString()),
                    uom: Value(line['uom']?.toString() ?? 'Pcs'),
                    qty: _parseDouble(line['qty']) ?? 0.0,
                    qtyRequested: Value(_parseDouble(line['qty_requested'])),
                    fulfillmentNote: Value(
                      line['fulfillment_note']?.toString(),
                    ),
                    conversionFactor: Value(
                      _parseDouble(line['conversion_factor']),
                    ),
                    referencePrice: Value(
                      _parseDouble(line['reference_price']),
                    ),
                    costAllocationRatio: Value(
                      _parseDouble(line['cost_allocation_ratio']),
                    ),
                    currentStock: Value(_parseDouble(line['current_stock'])),
                    currentCost: Value(_parseDouble(line['current_cost'])),
                    unitCost: Value(_parseDouble(line['unit_cost'])),
                    totalCost: Value(_parseDouble(line['total_cost'])),
                    stockBefore: Value(_parseDouble(line['stock_before'])),
                    stockAfter: Value(_parseDouble(line['stock_after'])),
                    qtyReceived: Value(
                      _parseDouble(line['qty_received']) ?? 0.0,
                    ),
                    qtyDifference: Value(
                      _parseDouble(line['qty_difference']) ?? 0.0,
                    ),
                    differenceReason: Value(
                      line['difference_reason']?.toString(),
                    ),
                    notes: Value(line['notes']?.toString()),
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
