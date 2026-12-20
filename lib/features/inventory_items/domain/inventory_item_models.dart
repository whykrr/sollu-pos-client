import 'package:sollu_pos_client/core/enums/inventory_item_enums.dart';

class InventoryStockRow {
  final String id;
  final String inventoryItemId;
  final String? outletId;
  final String? outletName;
  final String itemName;
  final String itemType; // variant_sku | raw_material
  final String? sku;
  final String? barcode;
  final bool isActive;
  final bool trackInventory;
  final String uom;
  final String uomName;
  final String? categoryName;
  final double currentStock;
  final String currentStockFormatted;
  final double minimumStock;
  final String minimumStockFormatted;
  final bool isLowStock;
  final bool isOutOfStock;
  final double? lastPurchaseCost;
  final DateTime? lastPurchasedAt;
  final double? averageCost;
  final double? totalValue;
  final DateTime? updatedAt;

  const InventoryStockRow({
    required this.id,
    required this.inventoryItemId,
    this.outletId,
    this.outletName,
    required this.itemName,
    this.itemType = 'variant_sku',
    this.sku,
    this.barcode,
    this.isActive = true,
    this.trackInventory = true,
    this.uom = 'Pcs',
    this.uomName = 'Pcs',
    this.categoryName,
    required this.currentStock,
    required this.currentStockFormatted,
    this.minimumStock = 0,
    this.minimumStockFormatted = '0',
    this.isLowStock = false,
    this.isOutOfStock = false,
    this.lastPurchaseCost,
    this.lastPurchasedAt,
    this.averageCost,
    this.totalValue,
    this.updatedAt,
  });

  bool get isRawMaterial => itemType == 'raw_material';
  bool get isTrackingInactive => !isActive || !trackInventory;

  factory InventoryStockRow.fromJson(Map<String, dynamic> json) {
    final stock = _toDouble(json['current_stock']);
    final minStock = _toDouble(json['minimum_stock']);
    final isOut = stock <= 0;
    final isLow = json['is_low_stock'] == true || (stock > 0 && stock <= minStock);

    return InventoryStockRow(
      id: (json['id'] ?? json['inventory_item_id'] ?? '').toString(),
      inventoryItemId:
          (json['inventory_item_id'] ?? json['id'] ?? '').toString(),
      outletId: json['outlet_id']?.toString(),
      outletName: json['outlet_name']?.toString(),
      itemName: (json['item_name'] ?? json['name'] ?? '-').toString(),
      itemType: (json['item_type'] ?? 'variant_sku').toString(),
      sku: json['sku']?.toString(),
      barcode: json['barcode']?.toString(),
      isActive: json['is_active'] != false,
      trackInventory: json['track_inventory'] != false,
      uom: (json['uom'] ?? json['uom_name'] ?? 'Pcs').toString(),
      uomName: (json['uom_name'] ?? json['uom'] ?? 'Pcs').toString(),
      categoryName: json['category_name']?.toString(),
      currentStock: stock,
      currentStockFormatted:
          json['current_stock_formatted']?.toString() ?? formatStockQty(stock),
      minimumStock: minStock,
      minimumStockFormatted:
          json['minimum_stock_formatted']?.toString() ??
          formatStockQty(minStock),
      isLowStock: isLow,
      isOutOfStock: isOut,
      lastPurchaseCost: json.containsKey('last_purchase_cost') &&
              json['last_purchase_cost'] != null
          ? _toDouble(json['last_purchase_cost'])
          : null,
      lastPurchasedAt: _toDate(json['last_purchased_at']),
      averageCost:
          json.containsKey('average_cost') && json['average_cost'] != null
              ? _toDouble(json['average_cost'])
              : null,
      totalValue:
          json.containsKey('total_value') && json['total_value'] != null
              ? _toDouble(json['total_value'])
              : null,
      updatedAt: _toDate(json['updated_at']),
    );
  }
}

class InventoryStockSummary {
  final int totalItem;
  final int? totalNilaiStok;
  final int stokMenipis;
  final int stokHabis;

  const InventoryStockSummary({
    this.totalItem = 0,
    this.totalNilaiStok,
    this.stokMenipis = 0,
    this.stokHabis = 0,
  });

  factory InventoryStockSummary.fromJson(Map<String, dynamic> json) {
    return InventoryStockSummary(
      totalItem: _toInt(json['total_item']),
      totalNilaiStok: json['total_nilai_stok'] != null
          ? _toInt(json['total_nilai_stok'])
          : null,
      stokMenipis: _toInt(json['stok_menipis']),
      stokHabis: _toInt(json['stok_habis']),
    );
  }
}

class InventoryCategoryOption {
  final String id;
  final String name;

  const InventoryCategoryOption({required this.id, required this.name});

  factory InventoryCategoryOption.fromJson(Map<String, dynamic> json) {
    return InventoryCategoryOption(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '-').toString(),
    );
  }
}

class InventoryItemFilterState {
  final String search;
  final String? itemType; // variant_sku | raw_material
  final String? categoryId;
  final String? stockStatus; // aman | menipis | habis
  final InventoryTrackingStatus trackingStatus;
  final InventoryItemSortField sortField;
  final bool sortAscending;

  const InventoryItemFilterState({
    this.search = '',
    this.itemType,
    this.categoryId,
    this.stockStatus,
    this.trackingStatus = InventoryTrackingStatus.active,
    this.sortField = InventoryItemSortField.itemName,
    this.sortAscending = true,
  });

  bool get hasActiveFilters =>
      search.trim().isNotEmpty ||
      (itemType != null && itemType!.isNotEmpty) ||
      (categoryId != null && categoryId!.isNotEmpty) ||
      (stockStatus != null && stockStatus!.isNotEmpty) ||
      trackingStatus != InventoryTrackingStatus.active;

  InventoryItemFilterState copyWith({
    String? search,
    String? itemType,
    bool clearItemType = false,
    String? categoryId,
    bool clearCategoryId = false,
    String? stockStatus,
    bool clearStockStatus = false,
    InventoryTrackingStatus? trackingStatus,
    InventoryItemSortField? sortField,
    bool? sortAscending,
  }) {
    return InventoryItemFilterState(
      search: search ?? this.search,
      itemType: clearItemType ? null : (itemType ?? this.itemType),
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      stockStatus: clearStockStatus ? null : (stockStatus ?? this.stockStatus),
      trackingStatus: trackingStatus ?? this.trackingStatus,
      sortField: sortField ?? this.sortField,
      sortAscending: sortAscending ?? this.sortAscending,
    );
  }
}

class PaginatedInventoryItemsResult {
  final bool success;
  final bool isOfflineFallback;
  final List<InventoryStockRow> items;
  final InventoryStockSummary summary;
  final List<InventoryCategoryOption> categories;
  final bool canViewCost;
  final bool canUpdate;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;
  final int? from;
  final int? to;
  final bool isFeatureLocked;
  final bool isUnauthorized;
  final String? errorMessage;

  const PaginatedInventoryItemsResult({
    required this.success,
    this.isOfflineFallback = false,
    this.items = const [],
    this.summary = const InventoryStockSummary(),
    this.categories = const [],
    this.canViewCost = false,
    this.canUpdate = false,
    this.currentPage = 1,
    this.lastPage = 1,
    this.perPage = 20,
    this.total = 0,
    this.from,
    this.to,
    this.isFeatureLocked = false,
    this.isUnauthorized = false,
    this.errorMessage,
  });
}

class InventoryMovementRow {
  final String id;
  final String movementType;
  final double qtyChange;
  final String qtyChangeFormatted;
  final double stockBefore;
  final String stockBeforeFormatted;
  final double stockAfter;
  final String stockAfterFormatted;
  final String? description;
  final String? sourceDocumentNumber;
  final String? sourceDocumentLabel;
  final String? creatorName;
  final DateTime? effectiveAt;
  final DateTime? createdAt;
  final bool isBackdated;
  final double? unitCost;
  final double? totalCost;

  const InventoryMovementRow({
    required this.id,
    required this.movementType,
    required this.qtyChange,
    required this.qtyChangeFormatted,
    required this.stockBefore,
    required this.stockBeforeFormatted,
    required this.stockAfter,
    required this.stockAfterFormatted,
    this.description,
    this.sourceDocumentNumber,
    this.sourceDocumentLabel,
    this.creatorName,
    this.effectiveAt,
    this.createdAt,
    this.isBackdated = false,
    this.unitCost,
    this.totalCost,
  });

  factory InventoryMovementRow.fromJson(Map<String, dynamic> json) {
    final qty = _toDouble(json['qty_change']);
    final before = _toDouble(json['stock_before']);
    final after = _toDouble(json['stock_after']);
    final sourceDoc = json['source_document'] is Map
        ? Map<String, dynamic>.from(json['source_document'] as Map)
        : null;
    final creator = json['creator'] is Map
        ? Map<String, dynamic>.from(json['creator'] as Map)
        : null;

    return InventoryMovementRow(
      id: (json['id'] ?? '').toString(),
      movementType: (json['movement_type'] ?? '').toString(),
      qtyChange: qty,
      qtyChangeFormatted:
          json['qty_change_formatted']?.toString() ?? formatStockQty(qty),
      stockBefore: before,
      stockBeforeFormatted:
          json['stock_before_formatted']?.toString() ?? formatStockQty(before),
      stockAfter: after,
      stockAfterFormatted:
          json['stock_after_formatted']?.toString() ?? formatStockQty(after),
      description: json['description']?.toString(),
      sourceDocumentNumber: sourceDoc?['number']?.toString(),
      sourceDocumentLabel: sourceDoc?['label']?.toString(),
      creatorName: creator?['name']?.toString(),
      effectiveAt: _toDate(json['effective_at']),
      createdAt: _toDate(json['created_at']),
      isBackdated: json['is_backdated'] == true,
      unitCost: json.containsKey('unit_cost') && json['unit_cost'] != null
          ? _toDouble(json['unit_cost'])
          : null,
      totalCost: json.containsKey('total_cost') && json['total_cost'] != null
          ? _toDouble(json['total_cost'])
          : null,
    );
  }
}

class InventoryItemDetailBalance {
  final String balanceId;
  final String outletId;
  final String outletName;
  final double currentStock;
  final String currentStockFormatted;
  final double minimumStock;
  final String minimumStockFormatted;
  final bool isOutOfStock;
  final bool isLowStock;
  final double? averageCost;
  final double? lastPurchaseCost;
  final DateTime? lastPurchasedAt;
  final double? totalValue;

  const InventoryItemDetailBalance({
    required this.balanceId,
    required this.outletId,
    required this.outletName,
    required this.currentStock,
    required this.currentStockFormatted,
    required this.minimumStock,
    required this.minimumStockFormatted,
    required this.isOutOfStock,
    required this.isLowStock,
    this.averageCost,
    this.lastPurchaseCost,
    this.lastPurchasedAt,
    this.totalValue,
  });

  factory InventoryItemDetailBalance.fromJson(Map<String, dynamic> json) {
    final stock = _toDouble(json['current_stock']);
    final minStock = _toDouble(json['minimum_stock']);
    return InventoryItemDetailBalance(
      balanceId: (json['balance_id'] ?? json['id'] ?? '').toString(),
      outletId: (json['outlet_id'] ?? '').toString(),
      outletName: (json['outlet_name'] ?? '-').toString(),
      currentStock: stock,
      currentStockFormatted:
          json['current_stock_formatted']?.toString() ?? formatStockQty(stock),
      minimumStock: minStock,
      minimumStockFormatted:
          json['minimum_stock_formatted']?.toString() ??
          formatStockQty(minStock),
      isOutOfStock: json['is_out_of_stock'] == true || stock <= 0,
      isLowStock:
          json['is_low_stock'] == true || (stock > 0 && stock <= minStock),
      averageCost:
          json.containsKey('average_cost') && json['average_cost'] != null
              ? _toDouble(json['average_cost'])
              : null,
      lastPurchaseCost: json.containsKey('last_purchase_cost') &&
              json['last_purchase_cost'] != null
          ? _toDouble(json['last_purchase_cost'])
          : null,
      lastPurchasedAt: _toDate(json['last_purchased_at']),
      totalValue:
          json.containsKey('total_value') && json['total_value'] != null
              ? _toDouble(json['total_value'])
              : null,
    );
  }
}

class InventoryMovementsPage {
  final List<InventoryMovementRow> data;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  const InventoryMovementsPage({
    this.data = const [],
    this.currentPage = 1,
    this.lastPage = 1,
    this.perPage = 15,
    this.total = 0,
  });

  factory InventoryMovementsPage.fromJson(Map<String, dynamic> json) {
    final raw = json['data'];
    final rows = raw is List
        ? raw
              .whereType<Map>()
              .map(
                (m) =>
                    InventoryMovementRow.fromJson(Map<String, dynamic>.from(m)),
              )
              .toList()
        : const <InventoryMovementRow>[];
    return InventoryMovementsPage(
      data: rows,
      currentPage: _toInt(json['current_page'], fallback: 1),
      lastPage: _toInt(json['last_page'], fallback: 1),
      perPage: _toInt(json['per_page'], fallback: 15),
      total: _toInt(json['total']),
    );
  }
}

class InventoryItemDetailPayload {
  final String itemId;
  final String name;
  final String? sku;
  final String? barcode;
  final String itemType;
  final bool isActive;
  final bool trackInventory;
  final String uomLabel;
  final String? categoryName;
  final String outletName;
  final InventoryItemDetailBalance? currentBalance;
  final InventoryMovementsPage movements;
  final bool canViewCost;
  final bool canUpdate;
  final bool isOfflineFallback;

  const InventoryItemDetailPayload({
    required this.itemId,
    required this.name,
    this.sku,
    this.barcode,
    this.itemType = 'variant_sku',
    this.isActive = true,
    this.trackInventory = true,
    this.uomLabel = 'Pcs',
    this.categoryName,
    this.outletName = '-',
    this.currentBalance,
    this.movements = const InventoryMovementsPage(),
    this.canViewCost = false,
    this.canUpdate = false,
    this.isOfflineFallback = false,
  });

  bool get isTrackingInactive => !isActive || !trackInventory;
}

String formatStockQty(double qty) {
  if (qty == qty.roundToDouble()) {
    return qty.toInt().toString();
  }
  final s = qty.toStringAsFixed(4);
  return s
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

double _toDouble(dynamic value, {double fallback = 0.0}) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? fallback;
}

int _toInt(dynamic value, {int fallback = 0}) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString()) ?? fallback;
}

DateTime? _toDate(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  return DateTime.tryParse(value.toString())?.toLocal();
}
