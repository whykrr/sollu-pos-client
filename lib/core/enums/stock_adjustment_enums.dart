import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';

/// Explicit RBAC permission constants synced with Laravel `PermissionEnum`.
class InventoryAdjustmentPermissions {
  static const String view = 'inventory.adjust.view';
  static const String create = 'inventory.adjust.create';
  static const String update = 'inventory.adjust.update';
  static const String delete = 'inventory.adjust.delete';
  static const String validate = 'inventory.adjust.validate';
  static const String opnameValidate = 'inventory.opname.validate';
}

/// Lifecycle status of a StockAdjustment document — 1:1 with Laravel `AdjustmentStatus`.
enum AdjustmentStatus {
  draft('draft', 'Draf'),
  pendingApproval('pending_approval', 'Pengajuan'),
  approved('approved', 'Selesai'),
  rejected('rejected', 'Ditolak'),
  voided('voided', 'Dibatalkan');

  final String value;
  final String label;

  const AdjustmentStatus(this.value, this.label);

  static AdjustmentStatus fromValue(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final status in AdjustmentStatus.values) {
      if (status.value == normalized) return status;
    }
    return AdjustmentStatus.draft;
  }

  Color get textColor {
    switch (this) {
      case AdjustmentStatus.draft:
        return SolluColors.neutralDarker;
      case AdjustmentStatus.pendingApproval:
        return SolluColors.info;
      case AdjustmentStatus.approved:
        return SolluColors.success;
      case AdjustmentStatus.rejected:
        return SolluColors.danger;
      case AdjustmentStatus.voided:
        return SolluColors.warning;
    }
  }

  Color get backgroundColor {
    switch (this) {
      case AdjustmentStatus.draft:
        return const Color(0xFFF1F5F9);
      case AdjustmentStatus.pendingApproval:
        return const Color(0xFFE0F2FE);
      case AdjustmentStatus.approved:
        return const Color(0xFFECFDF5);
      case AdjustmentStatus.rejected:
        return const Color(0xFFFEF2F2);
      case AdjustmentStatus.voided:
        return const Color(0xFFFEF3C7);
    }
  }

  Color get borderColor {
    switch (this) {
      case AdjustmentStatus.draft:
        return SolluColors.border;
      case AdjustmentStatus.pendingApproval:
        return const Color(0xFFBAE6FD);
      case AdjustmentStatus.approved:
        return const Color(0xFFA7F3D0);
      case AdjustmentStatus.rejected:
        return const Color(0xFFFECACA);
      case AdjustmentStatus.voided:
        return const Color(0xFFFDE68A);
    }
  }
}

/// Adjustment reason — 1:1 with Laravel `AdjustmentReason`.
enum AdjustmentReason {
  initialStock('initial_stock', 'Stok Awal'),
  waste('waste', 'Rusak / Terbuang'),
  expired('expired', 'Kedaluwarsa'),
  lost('lost', 'Hilang'),
  correction('correction', 'Koreksi'),
  production('production', 'Produksi'),
  other('other', 'Lainnya');

  final String value;
  final String label;

  const AdjustmentReason(this.value, this.label);

  /// Reasons selectable for manual stock adjustments (excludes `initial_stock`).
  static List<AdjustmentReason> get manualReasons => AdjustmentReason.values
      .where((r) => r != AdjustmentReason.initialStock)
      .toList();

  static AdjustmentReason? tryFromValue(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final reason in AdjustmentReason.values) {
      if (reason.value == normalized) return reason;
    }
    return null;
  }

  static String labelOf(String? raw) {
    return tryFromValue(raw)?.label ?? (raw?.isNotEmpty == true ? raw! : '-');
  }
}
