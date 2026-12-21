import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';

/// Explicit RBAC permission constants synced with Laravel `PermissionEnum`.
class InventoryTransferPermissions {
  static const String view = 'inventory.transfer.view';
  static const String create = 'inventory.transfer.create';
  static const String update = 'inventory.transfer.update';
  static const String delete = 'inventory.transfer.delete';
  static const String validate = 'inventory.transfer.validate';
  static const String receive = 'inventory.transfer.receive';
  static const String viewCost = 'inventory.view_cost';
}

/// Lifecycle status of a StockTransfer document — 1:1 with Laravel `StockTransferStatus`.
enum StockTransferStatus {
  draft('draft', 'Draf'),
  requested('requested', 'Diminta'),
  pending('pending', 'Pengajuan'),
  approved('approved', 'Disetujui'),
  inTransit('in_transit', 'Dalam Perjalanan'),
  completed('completed', 'Selesai'),
  rejected('rejected', 'Ditolak'),
  voided('void', 'Dibatalkan');

  final String value;
  final String label;

  const StockTransferStatus(this.value, this.label);

  static StockTransferStatus fromValue(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final status in StockTransferStatus.values) {
      if (status.value == normalized) return status;
    }
    return StockTransferStatus.draft;
  }

  Color get textColor {
    switch (this) {
      case StockTransferStatus.draft:
        return SolluColors.neutralDarker;
      case StockTransferStatus.requested:
        return const Color(0xFF0369A1);
      case StockTransferStatus.pending:
        return SolluColors.warning;
      case StockTransferStatus.approved:
        return SolluColors.info;
      case StockTransferStatus.inTransit:
        return const Color(0xFF7C3AED);
      case StockTransferStatus.completed:
        return SolluColors.success;
      case StockTransferStatus.rejected:
      case StockTransferStatus.voided:
        return SolluColors.danger;
    }
  }

  Color get backgroundColor {
    switch (this) {
      case StockTransferStatus.draft:
        return const Color(0xFFF1F5F9);
      case StockTransferStatus.requested:
        return const Color(0xFFE0F2FE);
      case StockTransferStatus.pending:
        return const Color(0xFFFEF3C7);
      case StockTransferStatus.approved:
        return const Color(0xFFE0F2FE);
      case StockTransferStatus.inTransit:
        return const Color(0xFFF5F3FF);
      case StockTransferStatus.completed:
        return const Color(0xFFECFDF5);
      case StockTransferStatus.rejected:
      case StockTransferStatus.voided:
        return const Color(0xFFFEF2F2);
    }
  }

  Color get borderColor {
    switch (this) {
      case StockTransferStatus.draft:
        return SolluColors.border;
      case StockTransferStatus.requested:
        return const Color(0xFF7DD3FC);
      case StockTransferStatus.pending:
        return const Color(0xFFFDE68A);
      case StockTransferStatus.approved:
        return const Color(0xFFBAE6FD);
      case StockTransferStatus.inTransit:
        return const Color(0xFFDDD6FE);
      case StockTransferStatus.completed:
        return const Color(0xFFA7F3D0);
      case StockTransferStatus.rejected:
      case StockTransferStatus.voided:
        return const Color(0xFFFECACA);
    }
  }
}

/// Workflow execution mode — 1:1 with Laravel `StockTransferMode`.
enum StockTransferMode {
  direct('direct', 'Transfer Langsung (1-Langkah)', '1-Langkah'),
  twoStep('two_step', 'Kirim & Terima (2-Langkah)', '2-Langkah');

  final String value;
  final String label;
  final String shortLabel;

  const StockTransferMode(this.value, this.label, this.shortLabel);

  static StockTransferMode fromValue(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final mode in StockTransferMode.values) {
      if (mode.value == normalized) return mode;
    }
    return StockTransferMode.direct;
  }
}
