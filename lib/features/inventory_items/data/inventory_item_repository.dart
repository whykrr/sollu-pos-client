import 'dart:io';

import 'package:dio/dio.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/enums/inventory_item_enums.dart';
import 'package:sollu_pos_client/core/network/api_endpoints.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/features/inventory_items/domain/inventory_item_models.dart';

class InventoryItemRepository {
  final AppDatabase _db;
  final DioClient _dioClient;

  InventoryItemRepository({
    required AppDatabase db,
    required DioClient dioClient,
  }) : _db = db,
       _dioClient = dioClient;

  /// Online-first fetch from `/v2/pos/inventory/items` (1:1 with Web Inventory > Barang per outlet).
  /// Falls back cleanly to local Drift `inventories` + `local_stock_reservations` on network failure.
  Future<PaginatedInventoryItemsResult> fetchItems({
    required InventoryItemFilterState filter,
    required String actorId,
    required bool localCanViewCost,
    required bool localCanUpdate,
    int page = 1,
    int perPage = 20,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'actor_id': actorId,
        'page': page,
        'per_page': perPage,
        'sort': filter.sortField.apiField,
        'direction': filter.sortAscending ? 'asc' : 'desc',
      };
      if (filter.search.trim().isNotEmpty) {
        queryParams['search'] = filter.search.trim();
      }
      if (filter.itemType != null && filter.itemType!.isNotEmpty) {
        queryParams['item_type'] = filter.itemType;
      }
      if (filter.categoryId != null && filter.categoryId!.isNotEmpty) {
        queryParams['category_id'] = filter.categoryId;
      }
      if (filter.stockStatus != null && filter.stockStatus!.isNotEmpty) {
        queryParams['stock_status'] = filter.stockStatus;
      }
      if (filter.trackingStatus == InventoryTrackingStatus.untracked) {
        queryParams['tracking_status'] = 'untracked';
      }

      final response = await _dioClient.dio.get(
        ApiEndpoints.inventoryItemsV2,
        queryParameters: queryParams,
      );

      final data = _extractDataMap(response.data);
      if (data == null) {
        return loadLocalFallbackItems(
          filter: filter,
          canViewCost: localCanViewCost,
          canUpdate: localCanUpdate,
          page: page,
          perPage: perPage,
          errorMessage: 'Format respons server tidak valid.',
        );
      }

      final rawItems = data['items'] is List
          ? (data['items'] as List)
                .whereType<Map>()
                .map((e) => InventoryStockRow.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const <InventoryStockRow>[];

      final rawCategories = data['categories'] is List
          ? (data['categories'] as List)
                .whereType<Map>()
                .map(
                  (e) => InventoryCategoryOption.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const <InventoryCategoryOption>[];

      final summary = data['summary'] is Map
          ? InventoryStockSummary.fromJson(
              Map<String, dynamic>.from(data['summary'] as Map),
            )
          : const InventoryStockSummary();

      final perms = data['permissions'] is Map
          ? Map<String, dynamic>.from(data['permissions'] as Map)
          : const <String, dynamic>{};

      final meta = data['meta'] is Map
          ? Map<String, dynamic>.from(data['meta'] as Map)
          : const <String, dynamic>{};

      return PaginatedInventoryItemsResult(
        success: true,
        isOfflineFallback: false,
        items: rawItems,
        summary: summary,
        categories: rawCategories,
        canViewCost: perms['can_view_cost'] == true,
        canUpdate: perms['can_update'] == true,
        currentPage: (meta['current_page'] as num?)?.toInt() ?? page,
        lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
        perPage: (meta['per_page'] as num?)?.toInt() ?? perPage,
        total: (meta['total'] as num?)?.toInt() ?? rawItems.length,
        from: (meta['from'] as num?)?.toInt(),
        to: (meta['to'] as num?)?.toInt(),
      );
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode;
      final body = e.response?.data is Map
          ? Map<String, dynamic>.from(e.response!.data as Map)
          : const <String, dynamic>{};
      final message = body['message']?.toString();

      if (statusCode == 403 && body['is_feature_locked'] == true) {
        return PaginatedInventoryItemsResult(
          success: false,
          isFeatureLocked: true,
          errorMessage:
              message ??
              'Fitur Manajemen Inventori tidak tersedia pada paket langganan Anda.',
        );
      }
      if (statusCode == 403) {
        return PaginatedInventoryItemsResult(
          success: false,
          isUnauthorized: true,
          errorMessage:
              message ?? 'Anda tidak memiliki izin untuk melihat barang inventori.',
        );
      }

      final isNetwork = _isNetworkError(e);
      if (isNetwork || (statusCode != null && statusCode >= 500)) {
        return loadLocalFallbackItems(
          filter: filter,
          canViewCost: localCanViewCost,
          canUpdate: localCanUpdate,
          page: page,
          perPage: perPage,
          errorMessage: isNetwork
              ? 'Offline — menampilkan snapshot lokal perangkat.'
              : (message ?? 'Server sedang bermasalah — menampilkan snapshot lokal.'),
        );
      }

      return PaginatedInventoryItemsResult(
        success: false,
        errorMessage: message ?? 'Gagal memuat daftar barang inventori.',
      );
    } catch (e) {
      return loadLocalFallbackItems(
        filter: filter,
        canViewCost: localCanViewCost,
        canUpdate: localCanUpdate,
        page: page,
        perPage: perPage,
        errorMessage: 'Menampilkan snapshot lokal ($e).',
      );
    }
  }

  /// Offline fallback reading Drift SQLite `inventories` + `local_stock_reservations`
  /// (Effective Local Stock). Strictly masks cost fields when [canViewCost] is false.
  Future<PaginatedInventoryItemsResult> loadLocalFallbackItems({
    required InventoryItemFilterState filter,
    required bool canViewCost,
    required bool canUpdate,
    int page = 1,
    int perPage = 20,
    String? errorMessage,
  }) async {
    final rows = await _db
        .customSelect(
          '''
          SELECT
            i.id AS inventory_item_id,
            i.product_id AS product_id,
            i.product_item_id AS product_item_id,
            COALESCE(NULLIF(i.name, ''), p.name, '-') AS item_name,
            COALESCE(NULLIF(i.item_type, ''), 'variant_sku') AS item_type,
            COALESCE(NULLIF(i.sku, ''), pi.sku, p.sku) AS sku,
            COALESCE(NULLIF(i.barcode, ''), pi.barcode, p.barcode) AS barcode,
            i.is_active AS is_active,
            COALESCE(pi.track_inventory, i.track_inventory) AS track_inventory,
            COALESCE(NULLIF(i.unit, ''), pi.unit, p.unit, 'Pcs') AS uom,
            COALESCE(NULLIF(i.category_name, ''), c.name) AS category_name,
            p.category_id AS category_id,
            COALESCE(i.stock, 0.0) + COALESCE(
              (SELECT SUM(delta_qty) FROM local_stock_reservations WHERE inventory_item_id = i.id),
              0.0
            ) AS current_stock,
            COALESCE(i.minimum_stock, 0.0) AS minimum_stock,
            i.average_cost AS average_cost,
            i.last_purchase_cost AS last_purchase_cost,
            i.last_purchased_at AS last_purchased_at,
            i.total_value AS total_value
          FROM inventories i
          LEFT JOIN product_items pi ON pi.id = i.product_item_id
          LEFT JOIN products p ON p.id = i.product_id
          LEFT JOIN product_categories c ON c.id = p.category_id
          ''',
          readsFrom: {
            _db.inventories,
            _db.productItems,
            _db.products,
            _db.productCategories,
            _db.localStockReservations,
          },
        )
        .get();

    final categories = (await _db.select(_db.productCategories).get())
        .map((c) => InventoryCategoryOption(id: c.id, name: c.name))
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    // Build all active rows for KPI calculation (matching StockQueryService::getSummary)
    int totalActive = 0;
    int lowActive = 0;
    int outActive = 0;
    double totalVal = 0.0;

    final filtered = <InventoryStockRow>[];
    final q = filter.search.trim().toLowerCase();

    for (final r in rows) {
      final isActive = r.read<bool>('is_active');
      final trackInv = r.read<bool>('track_inventory');
      final stock = r.read<double>('current_stock');
      final minStock = r.read<double>('minimum_stock');
      final rawVal = r.readNullable<double>('total_value');
      final avgCost = r.readNullable<double>('average_cost');
      final effectiveVal =
          rawVal ?? (stock > 0 && avgCost != null ? stock * avgCost : 0.0);

      final isTrackedActive = isActive && trackInv;
      if (isTrackedActive) {
        totalActive++;
        if (stock <= 0) {
          outActive++;
        } else if (stock <= minStock) {
          lowActive++;
        }
        totalVal += effectiveVal;
      }

      if (filter.trackingStatus == InventoryTrackingStatus.untracked) {
        if (isTrackedActive) continue;
      } else {
        if (!isTrackedActive) continue;
      }

      final itemType = r.read<String>('item_type');
      if (filter.itemType != null &&
          filter.itemType!.isNotEmpty &&
          itemType != filter.itemType) {
        continue;
      }

      final catId = r.readNullable<String>('category_id');
      if (filter.categoryId != null &&
          filter.categoryId!.isNotEmpty &&
          catId != filter.categoryId) {
        continue;
      }

      final isOut = stock <= 0;
      final isLow = stock > 0 && stock <= minStock;
      if (filter.stockStatus == 'aman' && (isOut || isLow)) continue;
      if (filter.stockStatus == 'menipis' && !isLow) continue;
      if (filter.stockStatus == 'habis' && !isOut) continue;

      final name = r.read<String>('item_name');
      final sku = r.readNullable<String>('sku');
      final barcode = r.readNullable<String>('barcode');
      if (q.isNotEmpty) {
        final match =
            name.toLowerCase().contains(q) ||
            (sku?.toLowerCase().contains(q) ?? false) ||
            (barcode?.toLowerCase().contains(q) ?? false);
        if (!match) continue;
      }

      final uom = r.read<String>('uom');
      filtered.add(
        InventoryStockRow(
          id: r.read<String>('inventory_item_id'),
          inventoryItemId: r.read<String>('inventory_item_id'),
          itemName: name,
          itemType: itemType,
          sku: sku,
          barcode: barcode,
          isActive: isActive,
          trackInventory: trackInv,
          uom: uom,
          uomName: uom,
          categoryName: r.readNullable<String>('category_name'),
          currentStock: stock,
          currentStockFormatted: formatStockQty(stock),
          minimumStock: minStock,
          minimumStockFormatted: formatStockQty(minStock),
          isLowStock: isLow,
          isOutOfStock: isOut,
          lastPurchaseCost:
              canViewCost ? r.readNullable<double>('last_purchase_cost') : null,
          lastPurchasedAt:
              canViewCost ? r.readNullable<DateTime>('last_purchased_at') : null,
          averageCost: canViewCost ? avgCost : null,
          totalValue: canViewCost ? effectiveVal : null,
        ),
      );
    }

    filtered.sort((a, b) {
      int cmp;
      switch (filter.sortField) {
        case InventoryItemSortField.sku:
          cmp = (a.sku ?? '').toLowerCase().compareTo(
            (b.sku ?? '').toLowerCase(),
          );
        case InventoryItemSortField.currentStock:
          cmp = a.currentStock.compareTo(b.currentStock);
        case InventoryItemSortField.lastPurchaseCost:
          cmp = (a.lastPurchaseCost ?? 0).compareTo(b.lastPurchaseCost ?? 0);
        case InventoryItemSortField.averageCost:
          cmp = (a.averageCost ?? 0).compareTo(b.averageCost ?? 0);
        case InventoryItemSortField.itemName:
          cmp = a.itemName.toLowerCase().compareTo(b.itemName.toLowerCase());
      }
      if (cmp == 0) {
        cmp = a.itemName.toLowerCase().compareTo(b.itemName.toLowerCase());
      }
      return filter.sortAscending ? cmp : -cmp;
    });

    final total = filtered.length;
    final lastPage = total == 0 ? 1 : (total / perPage).ceil();
    final safePage = page.clamp(1, lastPage);
    final startIdx = (safePage - 1) * perPage;
    final endIdx = (startIdx + perPage).clamp(0, total);
    final pageItems =
        startIdx < total ? filtered.sublist(startIdx, endIdx) : <InventoryStockRow>[];

    return PaginatedInventoryItemsResult(
      success: true,
      isOfflineFallback: true,
      items: pageItems,
      summary: InventoryStockSummary(
        totalItem: totalActive,
        totalNilaiStok: canViewCost ? totalVal.round() : null,
        stokMenipis: lowActive,
        stokHabis: outActive,
      ),
      categories: categories,
      canViewCost: canViewCost,
      canUpdate: canUpdate,
      currentPage: safePage,
      lastPage: lastPage,
      perPage: perPage,
      total: total,
      from: total == 0 ? null : startIdx + 1,
      to: total == 0 ? null : endIdx,
      errorMessage: errorMessage,
    );
  }

  Future<InventoryItemDetailPayload?> fetchItemDetail({
    required String id,
    required String actorId,
    InventoryStockRow? fallbackRow,
    required bool localCanViewCost,
    required bool localCanUpdate,
    int perPage = 15,
  }) async {
    try {
      final response = await _dioClient.dio.get(
        ApiEndpoints.inventoryItemDetailV2(id),
        queryParameters: {'actor_id': actorId, 'per_page': perPage},
      );
      final data = _extractDataMap(response.data);
      if (data == null) return _buildOfflineDetail(fallbackRow, localCanViewCost, localCanUpdate);

      final item = data['item'] is Map
          ? Map<String, dynamic>.from(data['item'] as Map)
          : const <String, dynamic>{};
      final uomMap = item['uom'] is Map
          ? Map<String, dynamic>.from(item['uom'] as Map)
          : null;
      final outlet = data['outlet'] is Map
          ? Map<String, dynamic>.from(data['outlet'] as Map)
          : const <String, dynamic>{};
      final perms = data['permissions'] is Map
          ? Map<String, dynamic>.from(data['permissions'] as Map)
          : const <String, dynamic>{};
      final balance = data['current_balance'] is Map
          ? InventoryItemDetailBalance.fromJson(
              Map<String, dynamic>.from(data['current_balance'] as Map),
            )
          : null;
      final movements = data['movements'] is Map
          ? InventoryMovementsPage.fromJson(
              Map<String, dynamic>.from(data['movements'] as Map),
            )
          : const InventoryMovementsPage();

      return InventoryItemDetailPayload(
        itemId: (item['id'] ?? id).toString(),
        name: (item['name'] ?? fallbackRow?.itemName ?? '-').toString(),
        sku: item['sku']?.toString(),
        barcode: item['barcode']?.toString(),
        itemType: (item['item_type'] ?? 'variant_sku').toString(),
        isActive: item['is_active'] != false,
        trackInventory: item['track_inventory'] != false,
        uomLabel:
            uomMap?['code']?.toString() ??
            uomMap?['name']?.toString() ??
            fallbackRow?.uom ??
            'Pcs',
        categoryName: item['category_name']?.toString(),
        outletName: (outlet['name'] ?? '-').toString(),
        currentBalance: balance,
        movements: movements,
        canViewCost: perms['can_view_cost'] == true,
        canUpdate: perms['can_update'] == true,
        isOfflineFallback: false,
      );
    } catch (_) {
      return _buildOfflineDetail(fallbackRow, localCanViewCost, localCanUpdate);
    }
  }

  InventoryItemDetailPayload? _buildOfflineDetail(
    InventoryStockRow? row,
    bool canViewCost,
    bool canUpdate,
  ) {
    if (row == null) return null;
    return InventoryItemDetailPayload(
      itemId: row.inventoryItemId,
      name: row.itemName,
      sku: row.sku,
      barcode: row.barcode,
      itemType: row.itemType,
      isActive: row.isActive,
      trackInventory: row.trackInventory,
      uomLabel: row.uom,
      categoryName: row.categoryName,
      outletName: row.outletName ?? 'Outlet Saat Ini',
      currentBalance: InventoryItemDetailBalance(
        balanceId: row.id,
        outletId: row.outletId ?? '',
        outletName: row.outletName ?? 'Outlet Saat Ini',
        currentStock: row.currentStock,
        currentStockFormatted: row.currentStockFormatted,
        minimumStock: row.minimumStock,
        minimumStockFormatted: row.minimumStockFormatted,
        isOutOfStock: row.isOutOfStock,
        isLowStock: row.isLowStock,
        averageCost: canViewCost ? row.averageCost : null,
        lastPurchaseCost: canViewCost ? row.lastPurchaseCost : null,
        lastPurchasedAt: canViewCost ? row.lastPurchasedAt : null,
        totalValue: canViewCost ? row.totalValue : null,
      ),
      movements: const InventoryMovementsPage(),
      canViewCost: canViewCost,
      canUpdate: canUpdate,
      isOfflineFallback: true,
    );
  }

  Future<InventoryMovementsPage?> fetchMovements({
    required String id,
    required String actorId,
    required int page,
    int perPage = 15,
  }) async {
    try {
      final response = await _dioClient.dio.get(
        ApiEndpoints.inventoryItemMovementsV2(id),
        queryParameters: {
          'actor_id': actorId,
          'page': page,
          'per_page': perPage,
        },
      );
      final data = _extractDataMap(response.data);
      if (data == null) return null;
      return InventoryMovementsPage.fromJson(data);
    } catch (_) {
      return null;
    }
  }

  Future<({bool success, String message})> updateMinimumStock({
    required String id,
    required String actorId,
    required double minimumStock,
  }) async {
    try {
      await _dioClient.dio.patch(
        ApiEndpoints.inventoryItemMinStockV2(id),
        data: {'actor_id': actorId, 'minimum_stock': minimumStock},
      );
      return (success: true, message: 'Batas minimum stok berhasil diperbarui.');
    } on DioException catch (e) {
      final msg =
          (e.response?.data is Map
              ? e.response?.data['message']?.toString()
              : null) ??
          'Gagal memperbarui batas minimum stok.';
      return (success: false, message: msg);
    } catch (e) {
      return (success: false, message: 'Gagal memperbarui minimum stok: $e');
    }
  }

  Future<({bool success, String message})> toggleTracking({
    required String id,
    required String actorId,
    required bool isActive,
  }) async {
    try {
      await _dioClient.dio.patch(
        ApiEndpoints.inventoryItemToggleTrackingV2(id),
        data: {'actor_id': actorId, 'is_active': isActive},
      );
      return (
        success: true,
        message: isActive
            ? 'Pelacakan stok berhasil diaktifkan kembali.'
            : 'Pelacakan stok dinonaktifkan.',
      );
    } on DioException catch (e) {
      final msg =
          (e.response?.data is Map
              ? e.response?.data['message']?.toString()
              : null) ??
          'Gagal memperbarui status pelacakan stok.';
      return (success: false, message: msg);
    } catch (e) {
      return (success: false, message: 'Gagal mengubah status pelacakan: $e');
    }
  }

  Map<String, dynamic>? _extractDataMap(dynamic body) {
    if (body is! Map) return null;
    final data = body['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return null;
  }

  bool _isNetworkError(DioException e) {
    return e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError ||
        e.error is SocketException;
  }
}
