import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/enums/stock_initiation_type.dart';
import 'package:sollu_pos_client/core/enums/stock_transfer_enums.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

enum StockTransferDatePreset {
  thisMonth('this_month', 'Bulan Ini'),
  today('today', 'Hari Ini'),
  last7Days('last_7_days', '7 Hari Terakhir'),
  all('all', 'Semua Tanggal'),
  custom('custom', 'Rentang Kustom');

  final String value;
  final String label;
  const StockTransferDatePreset(this.value, this.label);
}

enum StockTransferSortField {
  transferNumber('transfer_number'),
  createdAt('created_at'),
  status('status'),
  transferMode('transfer_mode');

  final String apiField;
  const StockTransferSortField(this.apiField);
}

enum StockTransferDirectionFilter {
  all('all', 'Semua'),
  incomingRequests('incoming_requests', 'Permintaan Masuk'),
  outgoing('outgoing', 'Mutasi Keluar'),
  incoming('incoming', 'Mutasi Masuk');

  final String value;
  final String label;
  const StockTransferDirectionFilter(this.value, this.label);
}

class StockTransferFilterState {
  final StockTransferDatePreset preset;
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final String? status;
  final String? transferMode;
  final StockTransferDirectionFilter transferType;
  final String search;
  final StockTransferSortField sortField;
  final bool sortAscending;

  const StockTransferFilterState({
    this.preset = StockTransferDatePreset.thisMonth,
    this.dateFrom,
    this.dateTo,
    this.status,
    this.transferMode,
    this.transferType = StockTransferDirectionFilter.all,
    this.search = '',
    this.sortField = StockTransferSortField.createdAt,
    this.sortAscending = false,
  });

  bool get hasActiveFilters =>
      preset != StockTransferDatePreset.thisMonth ||
      dateFrom != null ||
      dateTo != null ||
      (status != null && status!.isNotEmpty) ||
      (transferMode != null && transferMode!.isNotEmpty) ||
      transferType != StockTransferDirectionFilter.all ||
      search.trim().isNotEmpty;

  ({DateTime? from, DateTime? to}) resolveDateRange({DateTime? now}) {
    final ref = now ?? DateTime.now();
    final todayStart = DateTime(ref.year, ref.month, ref.day);
    final todayEnd = DateTime(ref.year, ref.month, ref.day, 23, 59, 59);
    switch (preset) {
      case StockTransferDatePreset.thisMonth:
        return (from: DateTime(ref.year, ref.month, 1), to: todayEnd);
      case StockTransferDatePreset.today:
        return (from: todayStart, to: todayEnd);
      case StockTransferDatePreset.last7Days:
        return (
          from: todayStart.subtract(const Duration(days: 6)),
          to: todayEnd,
        );
      case StockTransferDatePreset.all:
        return (from: null, to: null);
      case StockTransferDatePreset.custom:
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

  StockTransferFilterState copyWith({
    StockTransferDatePreset? preset,
    DateTime? dateFrom,
    bool clearDateFrom = false,
    DateTime? dateTo,
    bool clearDateTo = false,
    String? status,
    bool clearStatus = false,
    String? transferMode,
    bool clearTransferMode = false,
    StockTransferDirectionFilter? transferType,
    String? search,
    StockTransferSortField? sortField,
    bool? sortAscending,
  }) {
    return StockTransferFilterState(
      preset: preset ?? this.preset,
      dateFrom: clearDateFrom ? null : (dateFrom ?? this.dateFrom),
      dateTo: clearDateTo ? null : (dateTo ?? this.dateTo),
      status: clearStatus ? null : (status ?? this.status),
      transferMode: clearTransferMode
          ? null
          : (transferMode ?? this.transferMode),
      transferType: transferType ?? this.transferType,
      search: search ?? this.search,
      sortField: sortField ?? this.sortField,
      sortAscending: sortAscending ?? this.sortAscending,
    );
  }
}

class TransferableInventoryItem {
  final String inventoryItemId;
  final String name;
  final String? sku;
  final String? barcode;
  final String uom;
  final double currentStock;
  final double reservedStock;
  final double? availableStockOverride;
  final double? averageCost;

  const TransferableInventoryItem({
    required this.inventoryItemId,
    required this.name,
    this.sku,
    this.barcode,
    required this.uom,
    required this.currentStock,
    this.reservedStock = 0.0,
    this.availableStockOverride,
    this.averageCost,
  });

  double get availableStock =>
      availableStockOverride ?? (currentStock - reservedStock);

  factory TransferableInventoryItem.fromApiJson(Map<String, dynamic> json) {
    final current = (json['current_stock'] as num?)?.toDouble() ?? 0.0;
    final reserved = (json['reserved_stock'] as num?)?.toDouble() ?? 0.0;
    return TransferableInventoryItem(
      inventoryItemId:
          json['id']?.toString() ?? json['inventory_item_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '-',
      sku: json['sku']?.toString(),
      barcode: json['barcode']?.toString(),
      uom: json['uom']?.toString() ?? 'Pcs',
      currentStock: current,
      reservedStock: reserved < 0 ? 0.0 : reserved,
      availableStockOverride: (json['available_stock'] as num?)?.toDouble(),
      averageCost: (json['average_cost'] as num?)?.toDouble(),
    );
  }
}

class TransferDestinationOutlet {
  final String id;
  final String name;
  final bool isStockFrozen;
  final bool hasAccess;

  const TransferDestinationOutlet({
    required this.id,
    required this.name,
    this.isStockFrozen = false,
    this.hasAccess = true,
  });

  factory TransferDestinationOutlet.fromApiJson(Map<String, dynamic> json) {
    return TransferDestinationOutlet(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Outlet',
      isStockFrozen:
          json['is_stock_frozen'] == true || json['is_stock_frozen'] == 1,
      hasAccess: json['has_access'] != false && json['has_access'] != 0,
    );
  }
}

class StockTransferWithItems {
  final StockTransferRow header;
  final List<StockTransferItemRow> items;

  const StockTransferWithItems({
    required this.header,
    required this.items,
  });

  StockTransferStatus get statusEnum =>
      StockTransferStatus.fromValue(header.status);

  StockTransferMode get modeEnum =>
      StockTransferMode.fromValue(header.transferMode);

  StockInitiationType get initiationTypeEnum =>
      StockInitiationType.fromValue(header.initiationType);

  bool get isPullRequest => initiationTypeEnum.isPull;

  bool get showProgressStepper =>
      isPullRequest ||
      header.requiresApproval ||
      modeEnum == StockTransferMode.twoStep ||
      statusEnum == StockTransferStatus.requested ||
      statusEnum == StockTransferStatus.draft ||
      statusEnum == StockTransferStatus.rejected ||
      statusEnum == StockTransferStatus.voided;

  bool get isReceived =>
      statusEnum == StockTransferStatus.completed ||
      (statusEnum == StockTransferStatus.voided && header.receivedAt != null);
}

class RemoteTransferFetchResult {
  final bool success;
  final int fetchedCount;
  final int totalRemote;
  final int currentPage;
  final bool hasMore;
  final int? incomingRequestsCount;
  final String? errorMessage;

  const RemoteTransferFetchResult({
    required this.success,
    this.fetchedCount = 0,
    this.totalRemote = 0,
    this.currentPage = 1,
    this.hasMore = false,
    this.incomingRequestsCount,
    this.errorMessage,
  });
}

class TransferActionResult {
  final bool success;
  final String message;
  final StockTransferWithItems? detail;

  const TransferActionResult({
    required this.success,
    required this.message,
    this.detail,
  });
}

/// Pure policy evaluator mirroring Laravel `PosStockTransferService` + `InventorySodService`
/// + Dual-Gate HPP (`show_hpp && (is_root_user || inventory.view_cost)`).
class InventoryTransferAccessPolicy {
  final Map<String, dynamic>? activeEmployee;
  final InventorySodSettings sodSettings;
  final InventoryTransferSettings transferSettings;
  final bool enableSupervisorPin;
  final bool isStockFrozen;

  const InventoryTransferAccessPolicy({
    required this.activeEmployee,
    required this.sodSettings,
    required this.transferSettings,
    required this.enableSupervisorPin,
    required this.isStockFrozen,
  });

  String? get activeEmployeeId => activeEmployee?['id']?.toString();

  bool get isRootUser =>
      activeEmployee?['is_root_user'] == true ||
      activeEmployee?['is_root_user'] == 1;

  bool get canView =>
      activeEmployee?.hasPermission(InventoryTransferPermissions.view) ?? false;

  bool get canCreate =>
      activeEmployee?.hasPermission(InventoryTransferPermissions.create) ??
      false;

  bool get canUpdate =>
      activeEmployee?.hasPermission(InventoryTransferPermissions.update) ??
      false;

  bool get canDeleteDirectly =>
      activeEmployee?.hasPermission(InventoryTransferPermissions.delete) ??
      false;

  bool get canValidateDirectly =>
      activeEmployee?.hasPermission(InventoryTransferPermissions.validate) ??
      false;

  bool get canReceiveDirectly =>
      activeEmployee?.hasPermission(InventoryTransferPermissions.receive) ??
      false;

  /// When SoD is disabled, `update` also qualifies as validation permission (matches backend policy).
  bool get hasValidationPermission =>
      sodSettings.isStockTransferSupervisionEnabled
          ? canValidateDirectly
          : (canValidateDirectly || canUpdate);

  String initiatorOutletIdOf(StockTransferRow transfer) =>
      StockInitiationType.fromValue(transfer.initiationType).isPull
          ? transfer.toOutletId
          : transfer.fromOutletId;

  bool canRequestStock(TransferDestinationOutlet? outlet) =>
      transferSettings.allowStockRequest && outlet != null;

  bool canAdjustFulfillment(StockTransferRow transfer) =>
      StockInitiationType.fromValue(transfer.initiationType).isPull &&
      StockTransferStatus.fromValue(transfer.status) ==
          StockTransferStatus.requested &&
      transferSettings.allowPartialFulfillment;

  /// Dual-Gate AND HPP visibility:
  /// 1) Global Cloud switch `inventory_transfer.show_hpp` must be true.
  /// 2) Active user must hold `inventory.view_cost` (or be Root Owner).
  bool get canViewHpp =>
      transferSettings.showHpp &&
      (activeEmployee?.hasPermission(InventoryTransferPermissions.viewCost) ??
          false);

  bool get requiresSupervisionOnSubmit {
    if (!sodSettings.isStockTransferSupervisionEnabled) return false;
    final emp = activeEmployee;
    if (emp == null) return true;
    return !emp.canBypassInventorySod(
      allowOwnerBypass: sodSettings.allowOwnerBypass,
    );
  }

  StockTransferMode effectiveModeForDestination(
    TransferDestinationOutlet? destination,
  ) {
    final configured = transferSettings.isTwoStepMode
        ? StockTransferMode.twoStep
        : StockTransferMode.direct;
    if (configured == StockTransferMode.direct &&
        requiresForcedTwoStepForDestination(destination)) {
      return StockTransferMode.twoStep;
    }
    return configured;
  }

  bool requiresForcedTwoStepForDestination(
    TransferDestinationOutlet? destination,
  ) {
    if (destination == null || isRootUser) return false;
    return !destination.hasAccess;
  }

  bool isBlockedBySelfApprovalSod(StockTransferRow transfer) {
    if (!sodSettings.isStockTransferSupervisionEnabled) return false;
    final emp = activeEmployee;
    if (emp == null) return false;
    if (emp.canBypassInventorySod(
      allowOwnerBypass: sodSettings.allowOwnerBypass,
    )) {
      return false;
    }
    return transfer.requestedBy != null &&
        transfer.requestedBy == activeEmployeeId;
  }

  bool isBlockedBySelfReceiveSod(StockTransferRow transfer) {
    if (!sodSettings.isStockTransferReceiveSodEnabled) return false;
    final emp = activeEmployee;
    if (emp == null) return false;
    if (emp.canBypassInventorySod(
      allowOwnerBypass: sodSettings.allowOwnerBypass,
    )) {
      return false;
    }
    final isPull = StockInitiationType.fromValue(transfer.initiationType).isPull;
    if (isPull) {
      return (transfer.shippedBy != null &&
              transfer.shippedBy == activeEmployeeId) ||
          (transfer.approvedBy != null &&
              transfer.approvedBy == activeEmployeeId);
    }
    return (transfer.shippedBy != null &&
            transfer.shippedBy == activeEmployeeId) ||
        (transfer.requestedBy != null &&
            transfer.requestedBy == activeEmployeeId);
  }

  bool canEditAtCurrentOutlet(
    StockTransferRow transfer,
    String? currentOutletId,
  ) {
    if (currentOutletId != null &&
        currentOutletId.isNotEmpty &&
        initiatorOutletIdOf(transfer) != currentOutletId) {
      return false;
    }
    final status = StockTransferStatus.fromValue(transfer.status);
    if (status == StockTransferStatus.rejected) {
      return canEditRejected(transfer, currentOutletId);
    }
    if (!canUpdate) return false;
    // Strict immutability: pending & requested are locked until rejected.
    return status == StockTransferStatus.draft;
  }

  /// Whether the active employee can revise (edit & resubmit) a Rejected transfer.
  /// Mirrors Laravel `StockTransferService::resolveActionCapabilities`.
  bool canEditRejected(
    StockTransferRow transfer,
    String? currentOutletId,
  ) {
    if (currentOutletId != null &&
        currentOutletId.isNotEmpty &&
        initiatorOutletIdOf(transfer) != currentOutletId) {
      return false;
    }
    final emp = activeEmployee;
    if (emp == null) return false;
    if (emp.isOwnerUser) return true;
    final isOwner =
        transfer.requestedBy != null &&
        transfer.requestedBy!.isNotEmpty &&
        transfer.requestedBy == activeEmployeeId;
    if (isOwner) {
      return canCreate || canUpdate;
    }
    return sodSettings.allowNonOwnerRejectedEdit && canUpdate;
  }

  /// Whether the active employee can permanently delete a Rejected transfer.
  /// Mirrors Laravel `StockTransferService::resolveActionCapabilities`.
  bool canDeleteRejected(
    StockTransferRow transfer,
    String? currentOutletId,
  ) {
    if (currentOutletId != null &&
        currentOutletId.isNotEmpty &&
        initiatorOutletIdOf(transfer) != currentOutletId) {
      return false;
    }
    final emp = activeEmployee;
    if (emp == null) return false;
    if (emp.isOwnerUser) return true;
    final isOwner =
        transfer.requestedBy != null &&
        transfer.requestedBy!.isNotEmpty &&
        transfer.requestedBy == activeEmployeeId;
    if (isOwner) {
      return canCreate || canDeleteDirectly;
    }
    return sodSettings.allowNonOwnerRejectedDelete && canDeleteDirectly;
  }

  bool canDeleteDraftAtCurrentOutlet(
    StockTransferRow transfer,
    String? currentOutletId,
  ) {
    if (!canDeleteDirectly) return false;
    if (currentOutletId != null &&
        currentOutletId.isNotEmpty &&
        initiatorOutletIdOf(transfer) != currentOutletId) {
      return false;
    }
    return StockTransferStatus.fromValue(transfer.status) ==
        StockTransferStatus.draft;
  }

  bool canReviewAtCurrentOutlet(
    StockTransferRow transfer,
    String? currentOutletId,
  ) {
    if (currentOutletId == null || currentOutletId.isEmpty) return true;
    return transfer.fromOutletId == currentOutletId;
  }

  bool canReceiveAtCurrentOutlet(
    StockTransferRow transfer,
    String? currentOutletId,
  ) {
    if (currentOutletId == null || currentOutletId.isEmpty) return true;
    return transfer.toOutletId == currentOutletId;
  }

  bool canShowReviewActionsFor(
    StockTransferRow transfer,
    String? currentOutletId,
  ) =>
      hasValidationPermission &&
      !isBlockedBySelfApprovalSod(transfer) &&
      canReviewAtCurrentOutlet(transfer, currentOutletId);

  bool canShowReceiveActionsFor(
    StockTransferRow transfer,
    String? currentOutletId,
  ) =>
      canReceiveDirectly &&
      !isBlockedBySelfReceiveSod(transfer) &&
      canReceiveAtCurrentOutlet(transfer, currentOutletId);

  bool get canShowVoidAction => canDeleteDirectly || enableSupervisorPin;

  bool canShowVoidActionFor(
    StockTransferRow transfer, {
    String? currentOutletId,
    List<String>? actorOutletIds,
  }) {
    final status = StockTransferStatus.fromValue(transfer.status);
    if (currentOutletId != null && currentOutletId.isNotEmpty) {
      final isRequested = status == StockTransferStatus.requested;
      final allowedOutlet = isRequested
          ? (transfer.fromOutletId == currentOutletId ||
              transfer.toOutletId == currentOutletId)
          : transfer.fromOutletId == currentOutletId;
      if (!allowedOutlet) {
        return false;
      }
    }
    if (status == StockTransferStatus.draft ||
        status == StockTransferStatus.rejected ||
        status == StockTransferStatus.voided) {
      return false;
    }
    if (status == StockTransferStatus.completed &&
        !isRootUser &&
        actorOutletIds != null &&
        !actorOutletIds.contains('*') &&
        !actorOutletIds.contains(transfer.toOutletId)) {
      return enableSupervisorPin;
    }
    return canShowVoidAction;
  }

  bool needsSupervisorPinForApprove(StockTransferRow transfer) {
    if (!hasValidationPermission) return true;
    if (isBlockedBySelfApprovalSod(transfer)) return true;
    return false;
  }

  bool needsSupervisorPinForReceive(StockTransferRow transfer) {
    if (!canReceiveDirectly) return true;
    if (isBlockedBySelfReceiveSod(transfer)) return true;
    return false;
  }

  bool needsSupervisorPinForVoid(
    StockTransferRow transfer, {
    List<String>? actorOutletIds,
  }) {
    if (!canDeleteDirectly && !canValidateDirectly) return true;
    if (StockTransferStatus.fromValue(transfer.status) ==
        StockTransferStatus.completed) {
      if (isRootUser) return false;
      if (actorOutletIds != null &&
          !actorOutletIds.contains('*') &&
          !actorOutletIds.contains(transfer.toOutletId)) {
        return true;
      }
    }
    return false;
  }
}
