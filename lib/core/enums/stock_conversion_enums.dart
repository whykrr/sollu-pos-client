import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';

/// Explicit RBAC permission constants synced with Laravel `PermissionEnum`.
class InventoryConversionPermissions {
  static const String view = 'inventory.conversion.view';
  static const String create = 'inventory.conversion.create';
  static const String update = 'inventory.conversion.update';
  static const String delete = 'inventory.conversion.delete';
  static const String validate = 'inventory.conversion.validate';
  static const String receive = 'inventory.conversion.receive';
  static const String viewCost = 'inventory.view_cost';
}

/// Lifecycle status of a StockConversion document — 1:1 with Laravel `StockConversionStatus`.
enum StockConversionStatus {
  draft('draft', 'Draf'),
  requested('requested', 'Diminta'),
  pendingApproval('pending_approval', 'Pengajuan'),
  waitingReceipt('waiting_receipt', 'Menunggu Penerimaan'),
  completed('completed', 'Selesai'),
  rejected('rejected', 'Ditolak'),
  voided('voided', 'Dibatalkan');

  final String value;
  final String label;

  const StockConversionStatus(this.value, this.label);

  static StockConversionStatus fromValue(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final status in StockConversionStatus.values) {
      if (status.value == normalized) return status;
    }
    return StockConversionStatus.draft;
  }

  Color get textColor {
    switch (this) {
      case StockConversionStatus.draft:
        return SolluColors.neutralDarker;
      case StockConversionStatus.requested:
        return const Color(0xFF0369A1);
      case StockConversionStatus.pendingApproval:
        return SolluColors.warning;
      case StockConversionStatus.waitingReceipt:
        return const Color(0xFF7C3AED);
      case StockConversionStatus.completed:
        return SolluColors.success;
      case StockConversionStatus.rejected:
        return SolluColors.danger;
      case StockConversionStatus.voided:
        return SolluColors.danger;
    }
  }

  Color get backgroundColor {
    switch (this) {
      case StockConversionStatus.draft:
        return const Color(0xFFF1F5F9);
      case StockConversionStatus.requested:
        return const Color(0xFFE0F2FE);
      case StockConversionStatus.pendingApproval:
        return const Color(0xFFFEF3C7);
      case StockConversionStatus.waitingReceipt:
        return const Color(0xFFF5F3FF);
      case StockConversionStatus.completed:
        return const Color(0xFFECFDF5);
      case StockConversionStatus.rejected:
        return const Color(0xFFFEF2F2);
      case StockConversionStatus.voided:
        return const Color(0xFFFEF2F2);
    }
  }

  Color get borderColor {
    switch (this) {
      case StockConversionStatus.draft:
        return SolluColors.border;
      case StockConversionStatus.requested:
        return const Color(0xFF7DD3FC);
      case StockConversionStatus.pendingApproval:
        return const Color(0xFFFDE68A);
      case StockConversionStatus.waitingReceipt:
        return const Color(0xFFDDD6FE);
      case StockConversionStatus.completed:
        return const Color(0xFFA7F3D0);
      case StockConversionStatus.rejected:
        return const Color(0xFFFECACA);
      case StockConversionStatus.voided:
        return const Color(0xFFFECACA);
    }
  }
}

/// Workflow execution mode — 1:1 with Laravel `StockConversionMode`.
enum StockConversionMode {
  direct('direct', 'Langsung Selesai', 'Langsung'),
  withReceipt('with_receipt', 'Dengan Konfirmasi Terima', 'Konfirmasi Terima');

  final String value;
  final String label;
  final String shortLabel;

  const StockConversionMode(this.value, this.label, this.shortLabel);

  static StockConversionMode fromValue(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final mode in StockConversionMode.values) {
      if (mode.value == normalized) return mode;
    }
    return StockConversionMode.direct;
  }
}

/// SKU mapping type — 1:1 with Laravel `StockConversionType`.
enum StockConversionType {
  oneToOne('one_to_one', '1-ke-1 (Pecah / Gabung)', '1-ke-1', '1 : 1'),
  manyToOne('many_to_one', 'Banyak-ke-1 (Perakitan)', 'Banyak-ke-1', 'N → 1'),
  oneToMany('one_to_many', '1-ke-Banyak (Pemecahan)', '1-ke-Banyak', '1 → M');

  final String value;
  final String label;
  final String shortLabel;
  final String badgeLabel;

  const StockConversionType(
    this.value,
    this.label,
    this.shortLabel,
    this.badgeLabel,
  );

  static StockConversionType fromValue(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final t in StockConversionType.values) {
      if (t.value == normalized) return t;
    }
    return StockConversionType.oneToOne;
  }

  Color get textColor {
    switch (this) {
      case StockConversionType.oneToOne:
        return SolluColors.neutralDarker;
      case StockConversionType.manyToOne:
        return SolluColors.info;
      case StockConversionType.oneToMany:
        return const Color(0xFF7C3AED);
    }
  }

  Color get backgroundColor {
    switch (this) {
      case StockConversionType.oneToOne:
        return const Color(0xFFF1F5F9);
      case StockConversionType.manyToOne:
        return const Color(0xFFE0F2FE);
      case StockConversionType.oneToMany:
        return const Color(0xFFF5F3FF);
    }
  }

  Color get borderColor {
    switch (this) {
      case StockConversionType.oneToOne:
        return SolluColors.border;
      case StockConversionType.manyToOne:
        return const Color(0xFFBAE6FD);
      case StockConversionType.oneToMany:
        return const Color(0xFFDDD6FE);
    }
  }
}

/// HPP allocation method for 1-to-Many conversions — 1:1 with Laravel `StockConversionAllocationMethod`.
enum StockConversionAllocationMethod {
  conversionFactor('conversion_factor', 'Faktor Rasio (1 : X)', 'Faktor Rasio'),
  salesValue('sales_value', 'Rasio Nilai Jual (PSAK 14)', 'Nilai Jual');

  final String value;
  final String label;
  final String shortLabel;

  const StockConversionAllocationMethod(
    this.value,
    this.label,
    this.shortLabel,
  );

  static StockConversionAllocationMethod fromValue(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final m in StockConversionAllocationMethod.values) {
      if (m.value == normalized) return m;
    }
    return StockConversionAllocationMethod.conversionFactor;
  }
}

/// Line role for multi-type conversions — 1:1 with Laravel `StockConversionLineRole`.
enum StockConversionLineRole {
  source('source', 'Barang Sumber'),
  target('target', 'Barang Tujuan');

  final String value;
  final String label;

  const StockConversionLineRole(this.value, this.label);

  static StockConversionLineRole fromValue(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final r in StockConversionLineRole.values) {
      if (r.value == normalized) return r;
    }
    return StockConversionLineRole.source;
  }
}
