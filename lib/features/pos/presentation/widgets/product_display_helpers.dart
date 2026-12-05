import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/pos/data/pos_repository.dart';

/// Client-side stock status classification for [PosItem].
enum ProductStockCondition {
  nonTracked,
  available,
  low,
  out,
}

/// Low-stock threshold when Drift `Inventories` has no per-item threshold.
const double kProductLowStockThreshold = 5.0;

ProductStockCondition classifyProductStock(PosItem item) {
  if (item.isService || !item.trackInventory) {
    return ProductStockCondition.nonTracked;
  }
  if (item.stock <= 0) {
    return ProductStockCondition.out;
  }
  if (item.stock <= kProductLowStockThreshold) {
    return ProductStockCondition.low;
  }
  return ProductStockCondition.available;
}

String formatProductStockValue(double stock) {
  if (stock == stock.roundToDouble()) {
    return stock.toInt().toString();
  }
  return stock.toStringAsFixed(1);
}

String formatProductStockLabel(PosItem item) {
  if (item.isService) return 'Layanan (∞)';
  if (!item.trackInventory) return 'Stok: ∞';
  return '${formatProductStockValue(item.stock)} ${item.unit}';
}

String resolveProductSku(PosItem item) {
  final candidates = [
    item.sku,
    item.product?.sku,
    item.inventory?.sku,
  ];
  for (final c in candidates) {
    if (c != null && c.trim().isNotEmpty) return c.trim();
  }
  return '';
}

String resolveProductBarcode(PosItem item) {
  final candidates = [
    item.barcode,
    item.product?.barcode,
    item.inventory?.barcode,
  ];
  for (final c in candidates) {
    if (c != null && c.trim().isNotEmpty) return c.trim();
  }
  return '';
}

String resolveProductTypeLabel(String productType) {
  switch (productType) {
    case 'service':
      return 'Layanan';
    case 'bundle':
      return 'Bundle';
    default:
      return 'Barang';
  }
}

Color resolveProductTypeColor(String productType) {
  switch (productType) {
    case 'service':
      return SolluColors.info;
    case 'bundle':
      return SolluColors.warning;
    default:
      return SolluColors.neutralDark;
  }
}

Color resolveProductTypeBg(String productType) {
  switch (productType) {
    case 'service':
      return const Color(0xFFE0F2FE);
    case 'bundle':
      return const Color(0xFFFEF3C7);
    default:
      return const Color(0xFFF1F5F9);
  }
}
