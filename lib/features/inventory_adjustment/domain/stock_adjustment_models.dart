import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/enums/stock_adjustment_enums.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

enum StockAdjustmentDatePreset {
  thisMonth('this_month', 'Bulan Ini'),
  today('today', 'Hari Ini'),
  last7Days('last_7_days', '7 Hari Terakhir'),
  all('all', 'Semua Tanggal'),
  custom('custom', 'Rentang Kustom');

  final String value;
  final String label;
  const StockAdjustmentDatePreset(this.value, this.label);
}

enum StockAdjustmentSortField {
  adjustmentNumber('adjustment_number'),
  createdAt('created_at'),
  status('status');

  final String apiField;
  const StockAdjustmentSortField(this.apiField);
}

class StockAdjustmentFilterState {
  final StockAdjustmentDatePreset preset;
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final String? status; // null = all
  final String search;
  final StockAdjustmentSortField sortField;
  final bool sortAscending;

  const StockAdjustmentFilterState({
    this.preset = StockAdjustmentDatePreset.thisMonth,
    this.dateFrom,
    this.dateTo,
    this.status,
    this.search = '',
    this.sortField = StockAdjustmentSortField.createdAt,
    this.sortAscending = false,
  });

  bool get hasActiveFilters =>
      preset != StockAdjustmentDatePreset.thisMonth ||
      dateFrom != null ||
      dateTo != null ||
      (status != null && status!.isNotEmpty) ||
      search.trim().isNotEmpty;

  ({DateTime? from, DateTime? to}) resolveDateRange({DateTime? now}) {
    final ref = now ?? DateTime.now();
    final todayStart = DateTime(ref.year, ref.month, ref.day);
    final todayEnd = DateTime(ref.year, ref.month, ref.day, 23, 59, 59);
    switch (preset) {
      case StockAdjustmentDatePreset.thisMonth:
        return (from: DateTime(ref.year, ref.month, 1), to: todayEnd);
      case StockAdjustmentDatePreset.today:
        return (from: todayStart, to: todayEnd);
      case StockAdjustmentDatePreset.last7Days:
        return (
          from: todayStart.subtract(const Duration(days: 6)),
          to: todayEnd,
        );
      case StockAdjustmentDatePreset.all:
        return (from: null, to: null);
      case StockAdjustmentDatePreset.custom:
        return (
          from: dateFrom != null
              ? DateTime(dateFrom!.year, dateFrom!.month, dateFrom!.day)
              : null,
          to: dateTo != null
              ? DateTime(dateTo!.year, dateTo!.month, dateTo!.day, 23, 59, 59)
              : null,
        );
    }
  }

  StockAdjustmentFilterState copyWith({
    StockAdjustmentDatePreset? preset,
    DateTime? dateFrom,
    bool clearDateFrom = false,
    DateTime? dateTo,
    bool clearDateTo = false,
    String? status,
    bool clearStatus = false,
    String? search,
    StockAdjustmentSortField? sortField,
    bool? sortAscending,
  }) {
    return StockAdjustmentFilterState(
      preset: preset ?? this.preset,
      dateFrom: clearDateFrom ? null : (dateFrom ?? this.dateFrom),
      dateTo: clearDateTo ? null : (dateTo ?? this.dateTo),
      status: clearStatus ? null : (status ?? this.status),
      search: search ?? this.search,
      sortField: sortField ?? this.sortField,
      sortAscending: sortAscending ?? this.sortAscending,
    );
  }
}

/// Sellable `variant_sku` inventory item selectable in POS Stock Adjustment Item Picker.
class AdjustableInventoryItem {
  final String inventoryItemId;
  final String productId;
  final String? productItemId;
  final String name;
  final String? sku;
  final String? barcode;
  final String uom;
  final double effectiveStock;
  final double averageCost;

  const AdjustableInventoryItem({
    required this.inventoryItemId,
    required this.productId,
    this.productItemId,
    required this.name,
    this.sku,
    this.barcode,
    required this.uom,
    required this.effectiveStock,
    required this.averageCost,
  });
}

/// Editable line item inside `AdjustmentFormDialog`.
class AdjustmentFormLineItem {
  final String inventoryItemId;
  final String name;
  final String? sku;
  final String uom;
  final double currentStock;
  String? reason;
  double? qtyChange;
  double? unitCost;
  String description;

  AdjustmentFormLineItem({
    required this.inventoryItemId,
    required this.name,
    this.sku,
    required this.uom,
    required this.currentStock,
    this.reason,
    this.qtyChange,
    this.unitCost,
    this.description = '',
  });

  double get projectedStock => currentStock + (qtyChange ?? 0.0);

  Map<String, dynamic> toApiJson() => {
    'inventory_item_id': inventoryItemId,
    'reason': reason,
    'qty_change': qtyChange,
    if ((qtyChange ?? 0) > 0 && unitCost != null) 'unit_cost': unitCost,
    if (description.trim().isNotEmpty) 'description': description.trim(),
  };
}

/// Header + line items bundle for Detail / Edit dialogs & PDF export.
class StockAdjustmentWithItems {
  final StockAdjustmentRow header;
  final List<StockAdjustmentItemRow> items;

  const StockAdjustmentWithItems({required this.header, required this.items});

  AdjustmentStatus get statusEnum => AdjustmentStatus.fromValue(header.status);

  /// Parity with `AdjustmentDetailPopUp.vue`: render stepper only if
  /// `requires_approval === true` or status is `Rejected` / `Voided`.
  bool get showProgressStepper =>
      header.requiresApproval ||
      statusEnum == AdjustmentStatus.rejected ||
      statusEnum == AdjustmentStatus.voided;
}

/// Result returned by remote fetch for hybrid pagination.
class RemoteAdjustmentFetchResult {
  final bool success;
  final int fetchedCount;
  final int totalRemote;
  final int currentPage;
  final bool hasMore;
  final String? errorMessage;

  const RemoteAdjustmentFetchResult({
    required this.success,
    this.fetchedCount = 0,
    this.totalRemote = 0,
    this.currentPage = 1,
    this.hasMore = false,
    this.errorMessage,
  });
}

/// Result returned by hybrid write / transition actions.
class AdjustmentActionResult {
  final bool success;
  final bool queuedOffline;
  final String message;
  final StockAdjustmentWithItems? detail;

  const AdjustmentActionResult({
    required this.success,
    this.queuedOffline = false,
    required this.message,
    this.detail,
  });
}

/// Pure policy evaluator mirroring Laravel `StockAdjustmentController` + `InventorySodService`
/// + Cloud `enable_supervisor_pin` fallback rules.
class InventoryAdjustmentAccessPolicy {
  final Map<String, dynamic>? activeEmployee;
  final InventorySodSettings sodSettings;
  final bool enableSupervisorPin;
  final bool isStockFrozen;

  const InventoryAdjustmentAccessPolicy({
    required this.activeEmployee,
    required this.sodSettings,
    required this.enableSupervisorPin,
    required this.isStockFrozen,
  });

  String? get activeEmployeeId => activeEmployee?['id']?.toString();

  bool get canView =>
      activeEmployee?.hasPermission(InventoryAdjustmentPermissions.view) ??
      false;

  bool get canCreate =>
      activeEmployee?.hasPermission(InventoryAdjustmentPermissions.create) ??
      false;

  bool get canUpdate =>
      activeEmployee?.hasPermission(InventoryAdjustmentPermissions.update) ??
      false;

  bool get canDeleteDirectly =>
      activeEmployee?.hasPermission(InventoryAdjustmentPermissions.delete) ??
      false;

  bool get canValidateDirectly =>
      activeEmployee?.hasPermission(InventoryAdjustmentPermissions.validate) ??
      false;

  bool get canManageFreezeDirectly =>
      canValidateDirectly ||
      (activeEmployee?.hasPermission(
            InventoryAdjustmentPermissions.opnameValidate,
          ) ??
          false);

  /// Whether submitting a new/draft adjustment enters `PendingApproval` (`Ajukan Persetujuan`)
  /// instead of directly applying as `Approved` (`Terapkan`).
  bool get requiresSupervisionOnSubmit {
    if (!sodSettings.isStockAdjustmentSupervisionEnabled) return false;
    final emp = activeEmployee;
    if (emp == null) return true;
    if (emp.canBypassInventorySod(
      allowOwnerBypass: sodSettings.allowOwnerBypass,
    )) {
      return false;
    }
    return true;
  }

  /// Whether the active user is blocked from self-approving [adjustment] under SoD.
  bool isBlockedBySelfApprovalSod(StockAdjustmentRow adjustment) {
    if (!sodSettings.isStockAdjustmentSupervisionEnabled) return false;
    final emp = activeEmployee;
    if (emp == null) return false;
    if (emp.canBypassInventorySod(
      allowOwnerBypass: sodSettings.allowOwnerBypass,
    )) {
      return false;
    }
    return adjustment.createdBy != null &&
        adjustment.createdBy == activeEmployeeId;
  }

  /// Whether Review/Approve/Reject UI should be visible strictly for the active user
  /// (permission + SoD check — never leaked via `enableSupervisorPin`).
  bool canShowReviewActionsFor(StockAdjustmentRow adjustment) =>
      canValidateDirectly && !isBlockedBySelfApprovalSod(adjustment);

  /// Whether Void UI should be visible (direct permission OR fallback when `enable_supervisor_pin` is ON).
  bool get canShowVoidAction => canDeleteDirectly || enableSupervisorPin;

  /// Whether Stock Freeze menu should be visible (direct permission OR fallback when `enable_supervisor_pin` is ON).
  bool get canShowFreezeAction =>
      canManageFreezeDirectly || enableSupervisorPin;

  /// Whether executing Approve/Reject needs Supervisor PIN challenge on the spot.
  bool needsSupervisorPinForApprove(StockAdjustmentRow adjustment) {
    if (!canValidateDirectly) return true;
    if (isBlockedBySelfApprovalSod(adjustment)) return true;
    return false;
  }

  /// Whether executing Void needs Supervisor PIN challenge.
  /// Per user decision: permitted users NEVER re-enter PIN; only unpermitted cashiers use PIN fallback when enabled.
  bool get needsSupervisorPinForVoid => !canDeleteDirectly;

  /// Whether executing Stock Freeze/Unfreeze needs Supervisor PIN challenge.
  bool get needsSupervisorPinForFreeze => !canManageFreezeDirectly;

  /// Whether the active employee can revise (edit & resubmit) a Rejected adjustment.
  /// Mirrors Laravel `InventorySodService::canEditRejectedDocument`.
  bool canEditRejected(StockAdjustmentRow adjustment) {
    final emp = activeEmployee;
    if (emp == null) return false;
    if (emp.isOwnerUser) return true;
    final isOwner =
        adjustment.createdBy != null &&
        adjustment.createdBy!.isNotEmpty &&
        adjustment.createdBy == activeEmployeeId;
    if (isOwner) {
      return canCreate || canUpdate;
    }
    return sodSettings.allowNonOwnerRejectedEdit && canUpdate;
  }

  /// Whether the active employee can permanently delete a Rejected adjustment.
  /// Mirrors Laravel `InventorySodService::canDeleteRejectedDocument`.
  bool canDeleteRejected(StockAdjustmentRow adjustment) {
    final emp = activeEmployee;
    if (emp == null) return false;
    if (emp.isOwnerUser) return true;
    final isOwner =
        adjustment.createdBy != null &&
        adjustment.createdBy!.isNotEmpty &&
        adjustment.createdBy == activeEmployeeId;
    if (isOwner) {
      return canCreate || canDeleteDirectly;
    }
    return sodSettings.allowNonOwnerRejectedDelete && canDeleteDirectly;
  }
}
