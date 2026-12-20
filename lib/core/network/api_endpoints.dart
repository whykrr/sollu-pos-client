/// Centralized API Endpoints Configuration for Sollu POS Client
/// All endpoints are mapped to canonical versioned paths to avoid magic strings and leading slash Dio resolution bugs.
class ApiEndpoints {
  /// Current Active API Version
  static const String currentVersion = 'v1';

  /// Base Prefix for POS Module
  static const String posPrefix = '/$currentVersion/pos';

  /// Base Prefix for POS Sync V2 Module (Hermetic)
  static const String posV2Prefix = '/v2/pos';

  // --- Sync Engine V2 (Unified Push & Pull) ---
  static const String syncV2Push = '$posV2Prefix/sync/push';
  static const String syncV2Pull = '$posV2Prefix/sync/pull';
  static const String transactionsV2 = '$posV2Prefix/transactions';

  // --- Inventory Items (V2 Hybrid: 1:1 Web Inventory > Barang) ---
  static const String inventoryItemsV2 = '$posV2Prefix/inventory/items';
  static String inventoryItemDetailV2(String id) => '$inventoryItemsV2/$id';
  static String inventoryItemMovementsV2(String id) =>
      '$inventoryItemsV2/$id/movements';
  static String inventoryItemMinStockV2(String id) =>
      '$inventoryItemsV2/$id/minimum-stock';
  static String inventoryItemToggleTrackingV2(String id) =>
      '$inventoryItemsV2/$id/toggle-tracking';

  // --- Stock Adjustments & Stock Freeze (V2 Hybrid) ---
  static const String stockAdjustmentsV2 = '$posV2Prefix/stock-adjustments';
  static String stockAdjustmentDetailV2(String id) => '$stockAdjustmentsV2/$id';
  static String stockAdjustmentApproveV2(String id) =>
      '$stockAdjustmentsV2/$id/approve';
  static String stockAdjustmentRejectV2(String id) =>
      '$stockAdjustmentsV2/$id/reject';
  static String stockAdjustmentVoidV2(String id) =>
      '$stockAdjustmentsV2/$id/void';
  static const String stockFreezeV2 = '$posV2Prefix/stock/freeze';
  static const String stockUnfreezeV2 = '$posV2Prefix/stock/unfreeze';

  // --- Stock Conversions & Templates (V2 Hybrid) ---
  static const String stockConversionsV2 = '$posV2Prefix/stock-conversions';
  static const String stockConversionOutletsV2 =
      '$stockConversionsV2/outlets';
  static const String stockConversionSearchItemsV2 =
      '$stockConversionsV2/search-items';
  static const String stockConversionResolveFactorsV2 =
      '$stockConversionsV2/resolve-factors';
  static String stockConversionDetailV2(String id) =>
      '$stockConversionsV2/$id';
  static String stockConversionApproveV2(String id) =>
      '$stockConversionsV2/$id/approve';
  static String stockConversionRejectV2(String id) =>
      '$stockConversionsV2/$id/reject';
  static String stockConversionReceiveV2(String id) =>
      '$stockConversionsV2/$id/receive';
  static String stockConversionVoidV2(String id) =>
      '$stockConversionsV2/$id/void';
  static const String stockConversionTemplatesV2 =
      '$posV2Prefix/stock-conversion-templates';
  static String stockConversionTemplateDetailV2(String id) =>
      '$stockConversionTemplatesV2/$id';

  // --- Stock Transfers (V2 Online-Only Cross-Outlet + Local Cache) ---
  static const String stockTransfersV2 = '$posV2Prefix/stock-transfers';
  static const String stockTransferOutletsV2 = '$stockTransfersV2/outlets';
  static const String stockTransferSearchItemsV2 =
      '$stockTransfersV2/search-items';
  static String stockTransferDetailV2(String id) => '$stockTransfersV2/$id';
  static String stockTransferApproveV2(String id) =>
      '$stockTransfersV2/$id/approve';
  static String stockTransferRejectV2(String id) =>
      '$stockTransfersV2/$id/reject';
  static String stockTransferReceiveV2(String id) =>
      '$stockTransfersV2/$id/receive';
  static String stockTransferVoidV2(String id) => '$stockTransfersV2/$id/void';

  // --- Pusat Draf Dokumen (Document Draft Center V2) ---
  static const String draftsV2 = '$posV2Prefix/drafts';
  static const String draftsCountsV2 = '$draftsV2/counts';
  static String draftDetailV2(String id) => '$draftsV2/$id';
  static String draftAssignableUsersV2(String id) =>
      '$draftsV2/$id/assignable-users';
  static String draftAssignV2(String id) => '$draftsV2/$id/assign';
  static String draftReclaimV2(String id) => '$draftsV2/$id/reclaim';

  // --- Device Management & Pairing ---
  static const String deviceConnect = '$posPrefix/device/connect';
  static const String deviceStatus = '$posPrefix/device/status';
  static const String deviceUnpair = '$posPrefix/device/unpair';

  // --- Master Data Synchronization ---
  static const String syncMaster = '$posPrefix/sync/master';
  static const String syncInitial = '$posPrefix/sync/initial';
  static const String syncDelta = '$posPrefix/sync/delta';

  // --- Employee Management ---
  static const String employees = '$posPrefix/employees';
  static const String employeesPin = '$posPrefix/employees/pin';

  // --- Transactions ---
  static const String transactions = '$posPrefix/transactions';
  static const String transactionsBatch = '$posPrefix/transactions/batch';
  static String transactionVoid(String id) => '$transactions/$id/void';

  // --- Shift Management ---
  static const String shiftsSync = '$posPrefix/shifts/sync';
  static const String shiftsOpen = '$posPrefix/shifts/open';
  static const String shiftsClose = '$posPrefix/shifts/close';
  static const String shiftsCashLog = '$posPrefix/shifts/cash-log';

  // --- Settings ---
  static const String settingsPrinter = '$posPrefix/settings/printer';

  // --- Error & Diagnostic Logs ---
  static const String logsError = '$posPrefix/logs/error';
}
