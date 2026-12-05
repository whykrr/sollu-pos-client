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
