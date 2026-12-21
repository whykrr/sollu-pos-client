import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/enums/pos_discount_mode.dart';
import '../../../../core/enums/pos_shift_mode.dart';
import '../../../../core/providers/preferences_provider.dart';
import 'feature_gating_provider.dart';

/// Provider for outlet settings from SharedPreferences
final outletSettingsProvider = Provider<Map<String, dynamic>?>((ref) {
  final service = ref.watch(outletSettingsServiceProvider);
  final sub = service.onSettingsChanged.listen((_) {
    ref.invalidateSelf();
  });
  ref.onDispose(sub.cancel);
  return service.getOutletSettings();
});

/// Provider for outlet profile from SharedPreferences
final outletProfileProvider = Provider<Map<String, dynamic>?>((ref) {
  final service = ref.watch(outletSettingsServiceProvider);
  final sub = service.onSettingsChanged.listen((_) {
    ref.invalidateSelf();
  });
  ref.onDispose(sub.cancel);
  return service.getOutletProfile();
});

/// Computed provider for active tax percentage (defaults to 0.0)
final activeTaxRateProvider = Provider<double>((ref) {
  final settings = ref.watch(outletSettingsProvider);
  if (settings != null && settings.containsKey('taxPercentage')) {
    return (settings['taxPercentage'] as num).toDouble();
  }
  return 0.0;
});

/// Computed provider for active service charge percentage (defaults to 0.0)
final activeServiceChargeRateProvider = Provider<double>((ref) {
  final settings = ref.watch(outletSettingsProvider);
  if (settings != null && settings.containsKey('serviceChargePercentage')) {
    return (settings['serviceChargePercentage'] as num).toDouble();
  }
  return 0.0;
});

/// Computed provider for current outlet ID
final currentOutletIdProvider = Provider<String>((ref) {
  final profile = ref.watch(outletProfileProvider);
  return profile?['id']?.toString() ?? 'default-outlet';
});

/// Computed provider for allow negative stock setting (defaults to true)
final allowNegativeStockProvider = Provider<bool>((ref) {
  final settings = ref.watch(outletSettingsProvider);
  if (settings != null) {
    if (settings.containsKey('allowSellNegativeStock')) {
      final val = settings['allowSellNegativeStock'];
      return val == true || val == 1 || val == '1' || val == 'true';
    }
    if (settings.containsKey('allowNegativeStock')) {
      final val = settings['allowNegativeStock'];
      return val == true || val == 1 || val == '1' || val == 'true';
    }
  }
  return true;
});

/// Alias provider for unified allowSellNegativeStock key
final allowSellNegativeStockProvider = allowNegativeStockProvider;

/// Computed provider for active POS order types (walk_in, dine_in, take_away)
final posOrderTypesProvider = Provider<List<String>>((ref) {
  final settings = ref.watch(outletSettingsProvider);
  if (settings != null && settings['posOrderTypes'] is List) {
    final list = (settings['posOrderTypes'] as List)
        .map((e) => e.toString())
        .toList();
    if (list.isNotEmpty) return list;
  }
  return const ['walk_in', 'dine_in', 'take_away'];
});

/// Computed provider for enable supervisor PIN setting.
/// WAJIB digate oleh fitur 'double_authorization' dari langganan merchant.
final enableSupervisorPinProvider = Provider<bool>((ref) {
  final settings = ref.watch(outletSettingsProvider);
  if (settings != null && settings.containsKey('enableSupervisorPin')) {
    final val = settings['enableSupervisorPin'];
    final isConfigured = val == true || val == 1 || val == '1' || val == 'true';
    if (!isConfigured) return false;
    final featureGating = ref.watch(featureGatingProvider);
    if (featureGating.activeFeatures.isNotEmpty) {
      return featureGating.canUseDoubleAuthorization();
    }
    return true;
  }
  return false;
});

/// Value object konfigurasi persetujuan & SoD inventori yang disinkronkan dari Cloud.
class InventorySodSettings {
  final bool enabled;
  final bool allowOwnerBypass;
  final bool allowNonOwnerRejectedEdit;
  final bool allowNonOwnerRejectedDelete;
  final bool stockAdjustmentRule;
  final bool stockTransferApprovalRule;
  final bool stockTransferReceiveRule;
  final bool stockConversionApprovalRule;
  final bool stockConversionReceiveRule;

  const InventorySodSettings({
    this.enabled = false,
    this.allowOwnerBypass = true,
    this.allowNonOwnerRejectedEdit = false,
    this.allowNonOwnerRejectedDelete = false,
    this.stockAdjustmentRule = true,
    this.stockTransferApprovalRule = true,
    this.stockTransferReceiveRule = true,
    this.stockConversionApprovalRule = true,
    this.stockConversionReceiveRule = true,
  });

  bool get isStockAdjustmentSupervisionEnabled => enabled && stockAdjustmentRule;
  bool get isStockTransferSupervisionEnabled =>
      enabled && stockTransferApprovalRule;
  bool get isStockTransferReceiveSodEnabled =>
      enabled && stockTransferReceiveRule;
  bool get isStockConversionSupervisionEnabled =>
      enabled && stockConversionApprovalRule;
  bool get isStockConversionReceiveSodEnabled =>
      enabled && stockConversionReceiveRule;
}

/// Value object konfigurasi modul Mutasi Stok yang disinkronkan dari Cloud (`settings.inventory_transfer`).
class InventoryTransferSettings {
  final String transferMode; // 'direct' | 'two_step'
  final bool allowStockRequest;
  final bool allowPartialFulfillment;
  final bool showHpp;

  const InventoryTransferSettings({
    this.transferMode = 'direct',
    this.allowStockRequest = false,
    this.allowPartialFulfillment = false,
    this.showHpp = true,
  });

  bool get isTwoStepMode => transferMode == 'two_step';
  bool get isDirectMode => !isTwoStepMode;
}

/// Value object konfigurasi modul Konversi Stok yang disinkronkan dari Cloud (`settings.inventory_conversion`).
class InventoryConversionSettings {
  final String workflowMode; // 'direct' | 'with_receipt'
  final bool allowCrossOutlet;
  final bool allowStockRequest;
  final bool allowPartialFulfillment;
  final bool showHpp;

  const InventoryConversionSettings({
    this.workflowMode = 'direct',
    this.allowCrossOutlet = false,
    this.allowStockRequest = false,
    this.allowPartialFulfillment = false,
    this.showHpp = true,
  });

  bool get isWithReceiptMode => workflowMode == 'with_receipt';
  bool get isDirectMode => !isWithReceiptMode;
}

/// Value object konfigurasi Pembayaran Split (Split Tender & Split Bill) yang disinkronkan dari Cloud (`settings.split_payment`).
class SplitPaymentSettings {
  final bool enabled;
  final bool allowSplitBill;
  final int? maxPayments;

  const SplitPaymentSettings({
    this.enabled = false,
    this.allowSplitBill = false,
    this.maxPayments = 3,
  });

  bool get canUseSplitTender => enabled;
  bool get canUseSplitBill => enabled && allowSplitBill;
}

/// Provider reaktif konfigurasi Split Payment per outlet yang digate oleh FeatureEnum::SPLIT_PAYMENT ('split_payment').
final splitPaymentSettingsProvider = Provider<SplitPaymentSettings>((ref) {
  final featureGating = ref.watch(featureGatingProvider);
  final hasFeature = featureGating.canUseSplitPayment();
  if (!hasFeature) {
    return const SplitPaymentSettings(
      enabled: false,
      allowSplitBill: false,
      maxPayments: 3,
    );
  }

  final settings = ref.watch(outletSettingsProvider);
  final raw = settings?['splitPayment'] ?? settings?['split_payment'];
  if (raw is! Map) {
    // Backward-compatible default (opt-out) untuk outlet Pro sebelum sync konfigurasi baru
    return const SplitPaymentSettings(
      enabled: true,
      allowSplitBill: true,
      maxPayments: 3,
    );
  }

  bool parseBool(dynamic val, {required bool fallback}) {
    if (val == null) return fallback;
    return val == true || val == 1 || val == '1' || val == 'true';
  }

  final enabled = parseBool(raw['enabled'], fallback: true);
  final allowSplitBill =
      enabled && parseBool(raw['allow_split_bill'], fallback: true);
  int? maxPayments = 3;
  if (raw.containsKey('max_payments')) {
    final rawMax = raw['max_payments'];
    if (rawMax == null || rawMax.toString().trim().isEmpty) {
      maxPayments = null;
    } else {
      final parsed = int.tryParse(rawMax.toString());
      maxPayments = parsed != null ? parsed.clamp(2, 10) : 3;
    }
  }

  return SplitPaymentSettings(
    enabled: enabled,
    allowSplitBill: allowSplitBill,
    maxPayments: maxPayments,
  );
});

/// Shortcut provider: apakah Split Tender aktif di outlet ini.
final canUseSplitTenderProvider = Provider<bool>((ref) {
  return ref.watch(splitPaymentSettingsProvider).canUseSplitTender;
});

/// Shortcut provider: apakah Split Bill (pisah struk per item) aktif di outlet ini.
final canUseSplitBillProvider = Provider<bool>((ref) {
  return ref.watch(splitPaymentSettingsProvider).canUseSplitBill;
});

/// Provider reaktif status pembekuan stok outlet (`outlet.is_stock_frozen`).
final isStockFrozenProvider = Provider<bool>((ref) {
  final profile = ref.watch(outletProfileProvider);
  final raw = profile?['is_stock_frozen'];
  return raw == true || raw == 1 || raw == '1' || raw == 'true';
});

/// Provider reaktif konfigurasi verifikasi & SoD inventori dari Cloud (`settings.inventory_sod`).
final inventorySodSettingsProvider = Provider<InventorySodSettings>((ref) {
  final settings = ref.watch(outletSettingsProvider);
  final featureGating = ref.watch(featureGatingProvider);

  final raw = settings?['inventorySod'] ?? settings?['inventory_sod'];
  if (raw is! Map) {
    return const InventorySodSettings();
  }

  bool parseBool(dynamic val, {bool fallback = false}) {
    if (val == null) return fallback;
    return val == true || val == 1 || val == '1' || val == 'true';
  }

  final hasDoubleAuth =
      featureGating.activeFeatures.isEmpty ||
      featureGating.canUseDoubleAuthorization();
  final enabled = hasDoubleAuth && parseBool(raw['enabled'], fallback: false);
  final allowOwnerBypass = parseBool(raw['allow_owner_bypass'], fallback: true);
  final allowNonOwnerRejectedEdit = parseBool(
    raw['allow_non_owner_rejected_edit'],
    fallback: false,
  );
  final allowNonOwnerRejectedDelete = parseBool(
    raw['allow_non_owner_rejected_delete'],
    fallback: false,
  );
  final rawRules = raw['rules'] is Map ? raw['rules'] as Map : const {};
  final stockAdjustmentRule = parseBool(
    rawRules['stock_adjustment'],
    fallback: true,
  );
  final stockTransferApprovalRule = parseBool(
    rawRules['stock_transfer_approval'],
    fallback: true,
  );
  final stockTransferReceiveRule = parseBool(
    rawRules['stock_transfer_receive'],
    fallback: true,
  );
  final stockConversionApprovalRule = parseBool(
    rawRules['stock_conversion_approval'],
    fallback: true,
  );
  final stockConversionReceiveRule = parseBool(
    rawRules['stock_conversion_receive'],
    fallback: true,
  );

  return InventorySodSettings(
    enabled: enabled,
    allowOwnerBypass: allowOwnerBypass,
    allowNonOwnerRejectedEdit: allowNonOwnerRejectedEdit,
    allowNonOwnerRejectedDelete: allowNonOwnerRejectedDelete,
    stockAdjustmentRule: stockAdjustmentRule,
    stockTransferApprovalRule: stockTransferApprovalRule,
    stockTransferReceiveRule: stockTransferReceiveRule,
    stockConversionApprovalRule: stockConversionApprovalRule,
    stockConversionReceiveRule: stockConversionReceiveRule,
  );
});

/// Provider reaktif konfigurasi modul Mutasi Stok dari Cloud (`settings.inventory_transfer`).
final inventoryTransferSettingsProvider = Provider<InventoryTransferSettings>((ref) {
  final settings = ref.watch(outletSettingsProvider);
  final raw =
      settings?['inventoryTransfer'] ?? settings?['inventory_transfer'];
  if (raw is! Map) {
    return const InventoryTransferSettings();
  }

  bool parseBool(dynamic val, {bool fallback = false}) {
    if (val == null) return fallback;
    return val == true || val == 1 || val == '1' || val == 'true';
  }

  final rawMode = raw['transfer_mode']?.toString().trim().toLowerCase();
  final transferMode = rawMode == 'two_step' ? 'two_step' : 'direct';

  return InventoryTransferSettings(
    transferMode: transferMode,
    allowStockRequest: parseBool(raw['allow_stock_request'], fallback: false),
    allowPartialFulfillment: parseBool(
      raw['allow_partial_fulfillment'],
      fallback: false,
    ),
    showHpp: parseBool(raw['show_hpp'], fallback: true),
  );
});

/// Provider reaktif konfigurasi modul Konversi Stok dari Cloud (`settings.inventory_conversion`).
final inventoryConversionSettingsProvider = Provider<InventoryConversionSettings>((ref) {
  final settings = ref.watch(outletSettingsProvider);
  final raw =
      settings?['inventoryConversion'] ?? settings?['inventory_conversion'];
  if (raw is! Map) {
    return const InventoryConversionSettings();
  }

  bool parseBool(dynamic val, {bool fallback = false}) {
    if (val == null) return fallback;
    return val == true || val == 1 || val == '1' || val == 'true';
  }

  final rawMode = raw['workflow_mode']?.toString().trim().toLowerCase();
  final workflowMode = rawMode == 'with_receipt' ? 'with_receipt' : 'direct';
  final allowCrossOutlet = parseBool(raw['allow_cross_outlet'], fallback: false);

  return InventoryConversionSettings(
    workflowMode: workflowMode,
    allowCrossOutlet: allowCrossOutlet,
    allowStockRequest:
        allowCrossOutlet &&
        parseBool(raw['allow_stock_request'], fallback: false),
    allowPartialFulfillment:
        allowCrossOutlet &&
        parseBool(raw['allow_partial_fulfillment'], fallback: false),
    showHpp: parseBool(raw['show_hpp'], fallback: true),
  );
});

/// Computed provider for whether tax is included in price (inclusive tax)
final taxIncludedInPriceProvider = Provider<bool>((ref) {
  final settings = ref.watch(outletSettingsProvider);
  if (settings != null &&
      (settings.containsKey('taxIncludedInPrice') ||
          settings.containsKey('tax_included_in_price'))) {
    final val =
        settings['taxIncludedInPrice'] ?? settings['tax_included_in_price'];
    return val == true || val == 1 || val == '1' || val == 'true';
  }
  return false;
});

/// Computed provider for rounding enabled
final roundingEnabledProvider = Provider<bool>((ref) {
  final settings = ref.watch(outletSettingsProvider);
  if (settings != null &&
      (settings.containsKey('roundingEnabled') ||
          settings.containsKey('rounding_enabled'))) {
    final val =
        settings['roundingEnabled'] ?? settings['rounding_enabled'];
    return val == true || val == 1 || val == '1' || val == 'true';
  }
  return false;
});

/// Computed provider for rounding mode ('nearest', 'up', 'down')
final roundingModeProvider = Provider<String>((ref) {
  final settings = ref.watch(outletSettingsProvider);
  return (settings?['roundingMode'] ?? settings?['rounding_mode'])?.toString() ??
      'nearest';
});

/// Kebijakan default saldo kas ditahan ('zero', 'follow_opening', 'fixed')
final retainedCashPolicyProvider = Provider<String>((ref) {
  final settings = ref.watch(outletSettingsProvider);
  final raw = (settings?['retainedCashPolicy'] ??
          settings?['retained_cash_policy'])
      ?.toString();
  if (raw == 'follow_opening' || raw == 'fixed' || raw == 'zero') {
    return raw!;
  }
  return 'zero';
});

/// Nominal default saldo kas ditahan saat kebijakan 'fixed' dipilih
final defaultRetainedCashAmountProvider = Provider<double>((ref) {
  final settings = ref.watch(outletSettingsProvider);
  final raw = settings?['defaultRetainedCashAmount'] ??
      settings?['default_retained_cash_amount'];
  final amount = (raw as num?)?.toDouble() ??
      double.tryParse(raw?.toString() ?? '') ??
      0.0;
  return amount < 0 ? 0.0 : amount;
});

/// Mode Blind Close (default false jika belum diaktifkan atau belum diset)
final blindCloseShiftProvider = Provider<bool>((ref) {
  final settings = ref.watch(outletSettingsProvider);
  if (settings == null) return false;
  final raw =
      settings['blindCloseShift'] ?? settings['blind_close_shift'];
  if (raw == null) return false;
  return raw == true || raw == 1 || raw == '1' || raw == 'true';
});

/// Mode tipe diskon manual kasir ('both', 'percentage', 'fixed')
final posDiscountModeProvider = Provider<PosDiscountMode>((ref) {
  final settings = ref.watch(outletSettingsProvider);
  final raw = settings?['posDiscountMode'] ?? settings?['pos_discount_mode'];
  return PosDiscountMode.fromValue(raw);
});

/// Mode pengelolaan shift kasir ('shared_drawer' default vs 'dedicated')
final shiftModeProvider = Provider<PosShiftMode>((ref) {
  final settings = ref.watch(outletSettingsProvider);
  final raw = settings?['shiftMode'] ?? settings?['shift_mode'];
  return PosShiftMode.fromValue(raw);
});

/// Kebijakan kunci layar otomatis POS ('off', 'after_idle', 'after_transaction')
final idleLockPolicyProvider = Provider<PosIdleLockPolicy>((ref) {
  final settings = ref.watch(outletSettingsProvider);
  final raw = settings?['idleLockPolicy'] ?? settings?['idle_lock_policy'];
  return PosIdleLockPolicy.fromValue(raw);
});

/// Durasi idle (menit) sebelum layar POS terkunci otomatis (default 5 menit)
final idleLockTimeoutMinutesProvider = Provider<int>((ref) {
  final settings = ref.watch(outletSettingsProvider);
  final raw = settings?['idleLockTimeoutMinutes'] ??
      settings?['idle_lock_timeout_minutes'];
  final parsed = (raw as num?)?.toInt() ?? int.tryParse(raw?.toString() ?? '') ?? 5;
  return parsed.clamp(1, 120);
});

/// Toggle preventif: wajib pilih metode pembayaran secara manual (tanpa default Tunai)
final requireExplicitPaymentMethodProvider = Provider<bool>((ref) {
  final settings = ref.watch(outletSettingsProvider);
  if (settings == null) return false;
  final raw = settings['requireExplicitPaymentMethod'] ??
      settings['require_explicit_payment_method'];
  if (raw == null) return false;
  return raw == true || raw == 1 || raw == '1' || raw == 'true';
});

/// Helper domain kalkulasi pajak (inklusif vs eksklusif)
double calculateTaxAmount({
  required double taxableAmount,
  required double taxRate,
  required bool taxIncludedInPrice,
}) {
  if (taxRate <= 0) return 0.0;
  if (taxIncludedInPrice) {
    return taxableAmount - (taxableAmount / (1 + (taxRate / 100.0)));
  } else {
    return taxableAmount * (taxRate / 100.0);
  }
}

/// Helper domain kalkulasi grand total
double calculateGrandTotal({
  required double taxableAmount,
  required double taxAmount,
  required double serviceChargeAmount,
  required bool taxIncludedInPrice,
}) {
  if (taxIncludedInPrice) {
    return taxableAmount + serviceChargeAmount;
  } else {
    return taxableAmount + taxAmount + serviceChargeAmount;
  }
}

/// Helper pembulatan nominal tunai kasir (cash rounding)
double applyCashRounding({
  required double amount,
  required bool roundingEnabled,
  required String roundingMode,
  int denomination = 100,
}) {
  if (!roundingEnabled || denomination <= 0) return amount;
  switch (roundingMode.toLowerCase()) {
    case 'up':
    case 'ceil':
      return (amount / denomination).ceilToDouble() * denomination;
    case 'down':
    case 'floor':
      return (amount / denomination).floorToDouble() * denomination;
    case 'nearest':
    default:
      return (amount / denomination).roundToDouble() * denomination;
  }
}

