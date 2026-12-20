/// Explicit RBAC permission keys matching Laravel `PermissionEnum` for Inventory > Barang.
class InventoryItemPermissions {
  const InventoryItemPermissions._();

  static const String view = 'inventory.view';
  static const String viewCost = 'inventory.view_cost';
  static const String update = 'inventory.update';
}

enum InventoryItemType {
  variantSku('variant_sku', 'Produk'),
  rawMaterial('raw_material', 'Bahan Baku');

  final String apiValue;
  final String label;
  const InventoryItemType(this.apiValue, this.label);

  static InventoryItemType fromValue(String? raw) {
    return raw == 'raw_material' ? rawMaterial : variantSku;
  }
}

enum InventoryStockStatus {
  aman('aman', 'Aman'),
  menipis('menipis', 'Menipis'),
  habis('habis', 'Habis');

  final String apiValue;
  final String label;
  const InventoryStockStatus(this.apiValue, this.label);
}

enum InventoryTrackingStatus {
  active('', 'Aktif'),
  untracked('untracked', 'Tidak Dilacak');

  final String apiValue;
  final String label;
  const InventoryTrackingStatus(this.apiValue, this.label);
}

enum InventoryItemSortField {
  sku('sku'),
  itemName('item_name'),
  currentStock('current_stock'),
  lastPurchaseCost('last_purchase_cost'),
  averageCost('average_cost');

  final String apiField;
  const InventoryItemSortField(this.apiField);
}
