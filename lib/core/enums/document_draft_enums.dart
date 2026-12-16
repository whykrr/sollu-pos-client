import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';

/// Explicit RBAC permission constants synced with Laravel `PermissionEnum`.
class DraftPermissions {
  static const String manageAll = 'drafts.manage_all';
}

/// Supported POS document types in Pusat Draf Dokumen.
/// Values mirror Laravel `DraftDocumentTypeEnum` 1:1.
enum PosDraftDocumentType {
  stockAdjustment(
    value: 'stock_adjustment',
    label: 'Penyesuaian Stok',
    shortLabel: 'Penyesuaian',
    route: '/stock-adjustments',
    icon: Icons.tune_rounded,
    color: SolluColors.info,
    createPermissions: ['inventory.adjust.create'],
  ),
  stockConversion(
    value: 'stock_conversion',
    label: 'Konversi Stok',
    shortLabel: 'Konversi',
    route: '/stock-conversions',
    icon: Icons.compare_arrows_rounded,
    color: SolluColors.warning,
    createPermissions: ['inventory.conversion.create'],
  ),
  stockTransfer(
    value: 'stock_transfer',
    label: 'Mutasi Stok',
    shortLabel: 'Mutasi',
    route: '/stock-transfers',
    icon: Icons.local_shipping_outlined,
    color: SolluColors.primary,
    createPermissions: ['inventory.transfer.create'],
  );

  final String value;
  final String label;
  final String shortLabel;
  final String route;
  final IconData icon;
  final Color color;
  final List<String> createPermissions;

  const PosDraftDocumentType({
    required this.value,
    required this.label,
    required this.shortLabel,
    required this.route,
    required this.icon,
    required this.color,
    required this.createPermissions,
  });

  Color get backgroundColor => color.withValues(alpha: 0.10);
  Color get borderColor => color.withValues(alpha: 0.28);

  static PosDraftDocumentType? fromValue(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final t in PosDraftDocumentType.values) {
      if (t.value == normalized) return t;
    }
    return null;
  }

  static List<String> get allValues =>
      PosDraftDocumentType.values.map((e) => e.value).toList(growable: false);
}

/// Tabs in the Draft Center screen.
enum DraftCenterTab {
  mine('mine', 'Draf Saya'),
  handedOver('handed_over', 'Diserahkan'),
  team('team', 'Draf Tim');

  final String value;
  final String label;

  const DraftCenterTab(this.value, this.label);
}
