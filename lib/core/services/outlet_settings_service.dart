import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/dio_client.dart';

class OutletSettingsService {
  final SharedPreferences _prefs;
  final StreamController<int> _changeController =
      StreamController<int>.broadcast();
  int _revision = 0;

  OutletSettingsService(this._prefs);

  /// Stream yang memancarkan revisi terbaru setiap kali profil/pengaturan outlet berubah.
  Stream<int> get onSettingsChanged => _changeController.stream;
  int get revision => _revision;

  void _notifyChanged() {
    _revision++;
    if (!_changeController.isClosed) {
      _changeController.add(_revision);
    }
  }

  static const _outletProfileKey = 'outlet_profile';
  static const _outletSettingsKey = 'outlet_settings';

  Future<void> saveOutletProfile(Map<String, dynamic> profile) async {
    await _prefs.setString(_outletProfileKey, jsonEncode(profile));
    _notifyChanged();
  }

  Map<String, dynamic>? getOutletProfile() {
    final data = _prefs.getString(_outletProfileKey);
    if (data != null) {
      return jsonDecode(data) as Map<String, dynamic>;
    }
    return null;
  }

  Future<void> saveOutletSettings(Map<String, dynamic> settings) async {
    await _prefs.setString(_outletSettingsKey, jsonEncode(settings));
    _notifyChanged();
  }

  Map<String, dynamic>? getOutletSettings() {
    final data = _prefs.getString(_outletSettingsKey);
    if (data != null) {
      return jsonDecode(data) as Map<String, dynamic>;
    }
    return null;
  }

  static const _autoPrintKey = 'pos_auto_print';

  Future<void> saveAutoPrint(bool autoPrint) async {
    await _prefs.setBool(_autoPrintKey, autoPrint);
  }

  bool getAutoPrint() {
    return _prefs.getBool(_autoPrintKey) ?? true;
  }

  /// Mengambil pengaturan toleransi stok minus (allow_sell_negative_stock).
  /// Default true untuk standar ritel kasir cepat.
  bool get allowSellNegativeStock {
    final settings = getOutletSettings();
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
  }

  /// Backward-compatible alias untuk [allowSellNegativeStock]
  bool get allowNegativeStock => allowSellNegativeStock;

  bool isSupervisorPinEnabled() {
    final settings = getOutletSettings();
    final isConfigured = settings?['enableSupervisorPin'] == true ||
        settings?['enableSupervisorPin'] == 1 ||
        settings?['enableSupervisorPin'] == 'true';
    if (!isConfigured) return false;
    final features = getActiveFeatures();
    if (features.isNotEmpty) {
      return hasFeature('double_authorization');
    }
    return true;
  }

  /// Status pembekuan stok outlet aktif (sinkron dari Cloud `outlet.is_stock_frozen`).
  bool isStockFrozen() {
    final profile = getOutletProfile();
    final raw = profile?['is_stock_frozen'];
    return raw == true || raw == 1 || raw == '1' || raw == 'true';
  }

  /// Konfigurasi persetujuan & pemisahan tugas (SoD) inventori dari Cloud (`inventory_sod`).
  Map<String, dynamic> getInventorySodSettings() {
    final settings = getOutletSettings();
    final raw = settings?['inventorySod'] ?? settings?['inventory_sod'];
    final map = raw is Map ? Map<String, dynamic>.from(raw) : const <String, dynamic>{};
    final rawRules = map['rules'] is Map
        ? Map<String, dynamic>.from(map['rules'] as Map)
        : const <String, dynamic>{};

    bool parseBool(dynamic val, {bool fallback = false}) {
      if (val == null) return fallback;
      return val == true || val == 1 || val == '1' || val == 'true';
    }

    final hasDoubleAuth = getActiveFeatures().isEmpty || hasFeature('double_authorization');
    final enabled = hasDoubleAuth && parseBool(map['enabled'], fallback: false);

    return {
      'enabled': enabled,
      'allow_owner_bypass': parseBool(map['allow_owner_bypass'], fallback: true),
      'allow_non_owner_rejected_edit': parseBool(
        map['allow_non_owner_rejected_edit'],
        fallback: false,
      ),
      'allow_non_owner_rejected_delete': parseBool(
        map['allow_non_owner_rejected_delete'],
        fallback: false,
      ),
      'rules': {
        'stock_adjustment': parseBool(rawRules['stock_adjustment'], fallback: true),
        'stock_opname': parseBool(rawRules['stock_opname'], fallback: true),
        'stock_transfer_approval': parseBool(rawRules['stock_transfer_approval'], fallback: true),
        'stock_transfer_receive': parseBool(rawRules['stock_transfer_receive'], fallback: true),
        'stock_conversion_approval': parseBool(rawRules['stock_conversion_approval'], fallback: true),
        'stock_conversion_receive': parseBool(rawRules['stock_conversion_receive'], fallback: true),
        'purchase_order_approval': parseBool(rawRules['purchase_order_approval'], fallback: true),
        'purchase_order_receive': parseBool(rawRules['purchase_order_receive'], fallback: true),
        'direct_purchase_allowed': parseBool(rawRules['direct_purchase_allowed'], fallback: true),
      },
    };
  }

  /// Konfigurasi modul Konversi Stok dari Cloud (`inventory_conversion`).
  Map<String, dynamic> getInventoryConversionSettings() {
    final settings = getOutletSettings();
    final raw =
        settings?['inventoryConversion'] ?? settings?['inventory_conversion'];
    final map = raw is Map
        ? Map<String, dynamic>.from(raw)
        : const <String, dynamic>{};

    final rawMode = map['workflow_mode']?.toString().trim().toLowerCase();
    final workflowMode = rawMode == 'with_receipt' ? 'with_receipt' : 'direct';

    bool parseBool(dynamic val, {bool fallback = false}) {
      if (val == null) return fallback;
      return val == true || val == 1 || val == '1' || val == 'true';
    }

    final allowCrossOutlet = parseBool(
      map['allow_cross_outlet'],
      fallback: false,
    );
    return {
      'workflow_mode': workflowMode,
      'allow_cross_outlet': allowCrossOutlet,
      'allow_stock_request':
          allowCrossOutlet &&
          parseBool(map['allow_stock_request'], fallback: false),
      'allow_partial_fulfillment':
          allowCrossOutlet &&
          parseBool(map['allow_partial_fulfillment'], fallback: false),
      'show_hpp': parseBool(map['show_hpp'], fallback: true),
    };
  }

  /// Konfigurasi modul Mutasi Stok dari Cloud (`inventory_transfer`).
  Map<String, dynamic> getInventoryTransferSettings() {
    final settings = getOutletSettings();
    final raw =
        settings?['inventoryTransfer'] ?? settings?['inventory_transfer'];
    final map = raw is Map
        ? Map<String, dynamic>.from(raw)
        : const <String, dynamic>{};

    final rawMode = map['transfer_mode']?.toString().trim().toLowerCase();
    final transferMode = rawMode == 'two_step' ? 'two_step' : 'direct';

    bool parseBool(dynamic val, {bool fallback = false}) {
      if (val == null) return fallback;
      return val == true || val == 1 || val == '1' || val == 'true';
    }

    return {
      'transfer_mode': transferMode,
      'allow_stock_request': parseBool(
        map['allow_stock_request'],
        fallback: false,
      ),
      'allow_partial_fulfillment': parseBool(
        map['allow_partial_fulfillment'],
        fallback: false,
      ),
      'show_hpp': parseBool(map['show_hpp'], fallback: true),
    };
  }

  /// Menyegarkan snapshot kebijakan verifikasi & SoD inventori dari respon API V2 secara instan.
  Future<void> applyInventoryPolicySnapshot(Map<String, dynamic> policy) async {
    if (policy.containsKey('is_stock_frozen')) {
      final profile = Map<String, dynamic>.from(getOutletProfile() ?? {});
      final rawFrozen = policy['is_stock_frozen'];
      profile['is_stock_frozen'] =
          rawFrozen == true || rawFrozen == 1 || rawFrozen == '1' || rawFrozen == 'true';
      await saveOutletProfile(profile);
    }

    final existingSettings = Map<String, dynamic>.from(getOutletSettings() ?? {});
    bool changed = false;
    if (policy.containsKey('enable_supervisor_pin')) {
      final rawPin = policy['enable_supervisor_pin'];
      existingSettings['enableSupervisorPin'] =
          rawPin == true || rawPin == 1 || rawPin == '1' || rawPin == 'true';
      changed = true;
    }
    if (policy['inventory_sod'] is Map) {
      existingSettings['inventorySod'] =
          Map<String, dynamic>.from(policy['inventory_sod'] as Map);
      changed = true;
    }
    if (policy['inventory_conversion'] is Map) {
      existingSettings['inventoryConversion'] =
          Map<String, dynamic>.from(policy['inventory_conversion'] as Map);
      changed = true;
    }
    if (policy['inventory_transfer'] is Map) {
      existingSettings['inventoryTransfer'] =
          Map<String, dynamic>.from(policy['inventory_transfer'] as Map);
      changed = true;
    }
    if (changed) {
      await saveOutletSettings(existingSettings);
    }
  }

  /// Mengambil daftar kode fitur aktif merchant dari pengaturan lokal
  List<String> getActiveFeatures() {
    final settings = getOutletSettings();
    final raw = settings?['activeFeatures'] ?? settings?['active_features'];
    if (raw is List) {
      return raw
          .map((e) => e.toString().trim().toLowerCase())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return const [];
  }

  /// Mengecek apakah merchant memiliki hak akses terhadap fitur tertentu
  bool hasFeature(String featureCode) {
    final features = getActiveFeatures();
    return features.contains(featureCode.trim().toLowerCase());
  }

  static const _posModeKey = 'user_pos_mode_preference';

  /// Simpan preferensi mode tampilan POS kasir
  Future<void> savePosMode(String mode) async {
    await _prefs.setString(_posModeKey, mode);
  }

  /// Ambil preferensi mode tampilan POS kasir
  String? getPosMode() {
    return _prefs.getString(_posModeKey);
  }

  /// Hapus override preferensi mode tampilan POS
  Future<void> clearPosMode() async {
    await _prefs.remove(_posModeKey);
  }

  Future<void> clearAll() async {
    await _prefs.remove(_outletProfileKey);
    await _prefs.remove(_outletSettingsKey);
    await _prefs.remove(_autoPrintKey);
    await _prefs.remove(_posModeKey);
    _notifyChanged();
  }

  /// Sinkronisasikan payload pengaturan & profil outlet dari backend
  Future<void> syncSettingsPayload({
    required Map<String, dynamic> data,
    DioClient? dioClient,
    Future<Directory> Function()? getDocumentsDir,
  }) async {
    final Map<String, dynamic> structuredSettings =
        data['settings'] is Map<String, dynamic>
            ? data['settings'] as Map<String, dynamic>
            : (data['settings'] is Map ? Map<String, dynamic>.from(data['settings']) : {});
    final List<dynamic> outletSettings =
        data['outlet_settings'] is List ? data['outlet_settings'] : [];
    final Map<String, dynamic> outletDataRaw =
        data['outlet'] is Map<String, dynamic>
            ? data['outlet'] as Map<String, dynamic>
            : (data['outlet'] is Map ? Map<String, dynamic>.from(data['outlet']) : {});

    if (structuredSettings.isEmpty && outletSettings.isEmpty && outletDataRaw.isEmpty) {
      return;
    }

    final existingProfile = getOutletProfile();
    final existingSettings = getOutletSettings();
    final existingLocalLogoPath =
        existingProfile?['local_logo_path']?.toString() ??
        existingSettings?['localLogoPath']?.toString();

    final dynamic rawReceipt = structuredSettings['receipt'];
    final Map<String, dynamic> receiptObj =
        rawReceipt is Map<String, dynamic>
            ? rawReceipt
            : (rawReceipt is Map ? Map<String, dynamic>.from(rawReceipt) : {});

    double parsedTax =
        double.tryParse(structuredSettings['tax_percentage']?.toString() ?? '') ??
        (existingSettings?['taxPercentage'] as num?)?.toDouble() ??
        0.0;
    double parsedService =
        double.tryParse(structuredSettings['service_charge_percentage']?.toString() ?? '') ??
        (existingSettings?['serviceChargePercentage'] as num?)?.toDouble() ??
        0.0;
    bool parsedTaxIncluded = structuredSettings.containsKey('tax_included_in_price') &&
            structuredSettings['tax_included_in_price'] != null
        ? (structuredSettings['tax_included_in_price'] == true ||
            structuredSettings['tax_included_in_price'] == 1 ||
            structuredSettings['tax_included_in_price'] == '1' ||
            structuredSettings['tax_included_in_price'] == 'true')
        : (existingSettings?['taxIncludedInPrice'] == true);
    bool parsedRoundingEnabled = structuredSettings.containsKey('rounding_enabled') &&
            structuredSettings['rounding_enabled'] != null
        ? (structuredSettings['rounding_enabled'] == true ||
            structuredSettings['rounding_enabled'] == 1 ||
            structuredSettings['rounding_enabled'] == '1' ||
            structuredSettings['rounding_enabled'] == 'true')
        : (existingSettings?['roundingEnabled'] == true);
    String parsedRoundingMode =
        structuredSettings['rounding_mode']?.toString() ??
        existingSettings?['roundingMode']?.toString() ??
        'nearest';

    Map<String, dynamic> parsedReceipt = Map<String, dynamic>.from(receiptObj);
    bool? outletSettingsAllowSellNegative;
    String? outletSettingsPosDiscountMode;
    if (outletSettings.isNotEmpty) {
      for (final row in outletSettings) {
        if (row is Map) {
          final key = row['key']?.toString();
          if (key == 'allow_sell_negative_stock' || key == 'allow_negative_stock') {
            final val = row['value'];
            outletSettingsAllowSellNegative = val == true || val == 1 || val == '1' || val == 'true';
          } else if (key == 'pos_discount_mode') {
            outletSettingsPosDiscountMode = row['value']?.toString();
          }
        }
        if (row['key'] == 'tax') {
          parsedTax = double.tryParse(row['value']?.toString() ?? '0') ?? parsedTax;
        } else if (row['key'] == 'service_fee') {
          parsedService = double.tryParse(row['value']?.toString() ?? '0') ?? parsedService;
        } else if (row['key'] == 'tax_included_in_price') {
          parsedTaxIncluded = row['value'] == true || row['value'] == 1;
        } else if (row['key'] == 'rounding_enabled') {
          parsedRoundingEnabled = row['value'] == true || row['value'] == 1;
        } else if (row['key'] == 'rounding_mode') {
          parsedRoundingMode = row['value']?.toString() ?? 'nearest';
        } else if (row['category'] == 'receipt' &&
            row['key'] == 'layout_config' &&
            row['value'] is Map) {
          parsedReceipt = Map<String, dynamic>.from(row['value']);
        }
      }
    }

    final paperSize = parsedReceipt['paper_size']?.toString() ??
        existingSettings?['paperSize']?.toString() ??
        '58mm';
    final autoPrint = parsedReceipt['auto_print'] == true ||
        parsedReceipt['auto_print'] == 1 ||
        (parsedReceipt['auto_print'] == null && (existingSettings?['autoPrint'] ?? true));

    final dynamic rawAllowSellNegative = structuredSettings['allow_sell_negative_stock'] ??
        structuredSettings['allow_negative_stock'] ??
        outletSettingsAllowSellNegative;
    final bool allowSellNegativeStock;
    if (rawAllowSellNegative != null) {
      allowSellNegativeStock = rawAllowSellNegative == true ||
          rawAllowSellNegative == 1 ||
          rawAllowSellNegative == '1' ||
          rawAllowSellNegative == 'true';
    } else {
      final existing = existingSettings?['allowSellNegativeStock'] ??
          existingSettings?['allowNegativeStock'];
      if (existing != null) {
        allowSellNegativeStock = existing == true ||
            existing == 1 ||
            existing == '1' ||
            existing == 'true';
      } else {
        allowSellNegativeStock = true; // Default standar kasir ritel
      }
    }
    final bool allowNegativeStock = allowSellNegativeStock;
    final bool enableSupervisorPin =
        structuredSettings['enable_supervisor_pin'] == true ||
        structuredSettings['enable_supervisor_pin'] == 1 ||
        structuredSettings['enable_supervisor_pin'] == 'true' ||
        structuredSettings['enable_supervisor_pin'] == '1' ||
        (structuredSettings['enable_supervisor_pin'] == null && (existingSettings?['enableSupervisorPin'] == true));

    final dynamic rawInventorySod = structuredSettings['inventory_sod'] ??
        existingSettings?['inventorySod'] ??
        existingSettings?['inventory_sod'];
    final Map<String, dynamic>? parsedInventorySod = rawInventorySod is Map
        ? Map<String, dynamic>.from(rawInventorySod)
        : null;

    final dynamic rawInventoryConversion = structuredSettings['inventory_conversion'] ??
        existingSettings?['inventoryConversion'] ??
        existingSettings?['inventory_conversion'];
    final Map<String, dynamic>? parsedInventoryConversion = rawInventoryConversion is Map
        ? Map<String, dynamic>.from(rawInventoryConversion)
        : null;

    final dynamic rawInventoryTransfer = structuredSettings['inventory_transfer'] ??
        existingSettings?['inventoryTransfer'] ??
        existingSettings?['inventory_transfer'];
    final Map<String, dynamic>? parsedInventoryTransfer = rawInventoryTransfer is Map
        ? Map<String, dynamic>.from(rawInventoryTransfer)
        : null;

    final dynamic rawSplitPayment = structuredSettings['split_payment'] ??
        existingSettings?['splitPayment'] ??
        existingSettings?['split_payment'];
    final Map<String, dynamic>? parsedSplitPayment = rawSplitPayment is Map
        ? Map<String, dynamic>.from(rawSplitPayment)
        : null;

    final rawActiveFeatures =
        structuredSettings['active_features'] ?? data['active_features'];
    final List<String> parsedActiveFeatures = (rawActiveFeatures is List)
        ? rawActiveFeatures
            .map((e) => e.toString().trim().toLowerCase())
            .where((e) => e.isNotEmpty)
            .toList()
        : (existingSettings?['activeFeatures'] is List
            ? (existingSettings!['activeFeatures'] as List)
                .map((e) => e.toString().trim().toLowerCase())
                .where((e) => e.isNotEmpty)
                .toList()
            : const <String>[]);

    final List<String> posOrderTypes = (structuredSettings['pos_order_types'] is List)
        ? (structuredSettings['pos_order_types'] as List).map((e) => e.toString()).toList()
        : (existingSettings?['posOrderTypes'] is List
            ? (existingSettings!['posOrderTypes'] as List).map((e) => e.toString()).toList()
            : const ['walk_in', 'dine_in', 'take_away']);

    String retainedCashPolicy =
        structuredSettings['retained_cash_policy']?.toString() ??
        existingSettings?['retainedCashPolicy']?.toString() ??
        'zero';
    if (!['zero', 'follow_opening', 'fixed'].contains(retainedCashPolicy)) {
      retainedCashPolicy = 'zero';
    }
    double defaultRetainedCashAmount =
        double.tryParse(structuredSettings['default_retained_cash_amount']?.toString() ?? '') ??
        (existingSettings?['defaultRetainedCashAmount'] as num?)?.toDouble() ??
        0.0;
    if (defaultRetainedCashAmount < 0) defaultRetainedCashAmount = 0.0;
    final dynamic rawBlindClose = structuredSettings['blind_close_shift'];
    final bool blindCloseShift = rawBlindClose != null
        ? (rawBlindClose == true || rawBlindClose == 1 || rawBlindClose == '1' || rawBlindClose == 'true')
        : (existingSettings?['blindCloseShift'] == true);

    String posDiscountMode =
        (structuredSettings['pos_discount_mode'] ??
                outletSettingsPosDiscountMode ??
                existingSettings?['posDiscountMode'] ??
                existingSettings?['pos_discount_mode'] ??
                'both')
            .toString()
            .trim()
            .toLowerCase();
    if (!['both', 'percentage', 'fixed'].contains(posDiscountMode)) {
      posDiscountMode = 'both';
    }

    String shiftMode = (structuredSettings['shift_mode'] ??
            existingSettings?['shiftMode'] ??
            existingSettings?['shift_mode'] ??
            'shared_drawer')
        .toString()
        .trim()
        .toLowerCase();
    if (!['shared_drawer', 'dedicated'].contains(shiftMode)) {
      shiftMode = 'shared_drawer';
    }

    String idleLockPolicy = (structuredSettings['idle_lock_policy'] ??
            existingSettings?['idleLockPolicy'] ??
            existingSettings?['idle_lock_policy'] ??
            'off')
        .toString()
        .trim()
        .toLowerCase();
    if (!['off', 'after_idle', 'after_transaction'].contains(idleLockPolicy)) {
      idleLockPolicy = 'off';
    }

    int idleLockTimeoutMinutes =
        int.tryParse(
          structuredSettings['idle_lock_timeout_minutes']?.toString() ?? '',
        ) ??
        (existingSettings?['idleLockTimeoutMinutes'] as num?)?.toInt() ??
        5;
    idleLockTimeoutMinutes = idleLockTimeoutMinutes.clamp(1, 120);

    final dynamic rawRequireExplicitPay =
        structuredSettings['require_explicit_payment_method'];
    final bool requireExplicitPaymentMethod = rawRequireExplicitPay != null
        ? (rawRequireExplicitPay == true ||
            rawRequireExplicitPay == 1 ||
            rawRequireExplicitPay == '1' ||
            rawRequireExplicitPay == 'true')
        : (existingSettings?['requireExplicitPaymentMethod'] == true);

    String? resolveReceiptText(
      String snakeKey,
      String camelKey, {
      String? defaultValue,
    }) {
      if (parsedReceipt.containsKey(snakeKey)) {
        final raw = parsedReceipt[snakeKey]?.toString().trim();
        return (raw == null || raw.isEmpty) ? null : raw;
      }
      final existing = existingSettings?[camelKey]?.toString().trim();
      if (existing != null && existing.isNotEmpty) return existing;
      return defaultValue;
    }

    final showLogo = parsedReceipt['show_logo'] == true ||
        parsedReceipt['show_logo'] == 1 ||
        (parsedReceipt['show_logo'] == null && (existingSettings?['showLogo'] ?? true));
    final customHeaderTitle = resolveReceiptText(
      'custom_header_title',
      'customHeaderTitle',
    );
    final headerNotes = resolveReceiptText(
      'header_notes',
      'headerNotes',
      defaultValue: 'Terima kasih atas kunjungan Anda!',
    );
    final showAddress = parsedReceipt['show_address'] == true ||
        parsedReceipt['show_address'] == 1 ||
        (parsedReceipt['show_address'] == null && (existingSettings?['showAddress'] ?? true));
    final showPhone = parsedReceipt['show_phone'] == true ||
        parsedReceipt['show_phone'] == 1 ||
        (parsedReceipt['show_phone'] == null && (existingSettings?['showPhone'] ?? true));
    final showEmail = parsedReceipt['show_email'] == true ||
        parsedReceipt['show_email'] == 1 ||
        (parsedReceipt['show_email'] == null && (existingSettings?['showEmail'] == true));
    final showCashierName = parsedReceipt['show_cashier_name'] == true ||
        parsedReceipt['show_cashier_name'] == 1 ||
        (parsedReceipt['show_cashier_name'] == null && (existingSettings?['showCashierName'] ?? true));
    final showCustomerName = parsedReceipt['show_customer_name'] == true ||
        parsedReceipt['show_customer_name'] == 1 ||
        (parsedReceipt['show_customer_name'] == null && (existingSettings?['showCustomerName'] ?? true));
    final showOrderType = parsedReceipt['show_order_type'] == true ||
        parsedReceipt['show_order_type'] == 1 ||
        (parsedReceipt['show_order_type'] == null && (existingSettings?['showOrderType'] ?? true));
    final showModifiers = parsedReceipt['show_modifiers'] == true ||
        parsedReceipt['show_modifiers'] == 1 ||
        (parsedReceipt['show_modifiers'] == null && (existingSettings?['showModifiers'] ?? true));
    final showItemNotes = parsedReceipt['show_item_notes'] == true ||
        parsedReceipt['show_item_notes'] == 1 ||
        (parsedReceipt['show_item_notes'] == null && (existingSettings?['showItemNotes'] ?? true));
    final showTaxDetail = parsedReceipt['show_tax_detail'] == true ||
        parsedReceipt['show_tax_detail'] == 1 ||
        (parsedReceipt['show_tax_detail'] == null && (existingSettings?['showTaxDetail'] ?? true));
    final showServiceCharge = parsedReceipt['show_service_charge'] == true ||
        parsedReceipt['show_service_charge'] == 1 ||
        (parsedReceipt['show_service_charge'] == null && (existingSettings?['showServiceCharge'] == true));
    final footerNotes = resolveReceiptText(
      'footer_notes',
      'footerNotes',
      defaultValue: 'Barang yang sudah dibeli tidak dapat ditukar atau dikembalikan.',
    );
    final socialMediaInfo = resolveReceiptText(
      'social_media_info',
      'socialMediaInfo',
    );
    final wifiInfo = resolveReceiptText(
      'wifi_info',
      'wifiInfo',
    );
    final showQrCode = parsedReceipt['show_qr_code'] == true ||
        parsedReceipt['show_qr_code'] == 1 ||
        (parsedReceipt['show_qr_code'] == null && (existingSettings?['showQrCode'] == true));
    final qrType = parsedReceipt['qr_type']?.toString() ??
        existingSettings?['qrType']?.toString() ??
        'invoice';

    String? normalizeNullableString(dynamic raw) {
      final str = raw?.toString().trim();
      if (str == null || str.isEmpty || str.toLowerCase() == 'null') {
        return null;
      }
      return str;
    }

    final bool hasReceiptLogoKey = parsedReceipt.containsKey('logo_url');
    final String? logoUrl = hasReceiptLogoKey
        ? normalizeNullableString(parsedReceipt['logo_url'])
        : (normalizeNullableString(outletDataRaw['logo_url']) ??
            normalizeNullableString(existingSettings?['logoUrl']));

    final String logoSource =
        normalizeNullableString(parsedReceipt['logo_source']) ??
        normalizeNullableString(existingSettings?['logoSource']) ??
        'outlet';

    final String? resolvedLogoSource =
        parsedReceipt.containsKey('resolved_logo_source')
            ? normalizeNullableString(parsedReceipt['resolved_logo_source'])
            : (logoUrl != null
                ? normalizeNullableString(existingSettings?['resolvedLogoSource'])
                : null);

    final String? existingLogoUrl =
        normalizeNullableString(existingSettings?['logoUrl']);
    String? localLogoPath = existingLocalLogoPath;

    if (logoUrl == null) {
      localLogoPath = null;
      if (existingLocalLogoPath != null && existingLocalLogoPath.isNotEmpty) {
        try {
          final oldFile = File(existingLocalLogoPath);
          if (await oldFile.exists()) {
            await oldFile.delete();
          }
        } catch (e) {
          debugPrint('Error deleting stale local logo: $e');
        }
      }
    } else if (dioClient != null) {
      final bool needsDownload = logoUrl != existingLogoUrl ||
          existingLocalLogoPath == null ||
          existingLocalLogoPath.isEmpty ||
          !(await File(existingLocalLogoPath).exists());

      if (needsDownload) {
        try {
          String fullLogoUrl = logoUrl;
          if (!fullLogoUrl.startsWith('http://') &&
              !fullLogoUrl.startsWith('https://')) {
            final baseUrl = dioClient.dio.options.baseUrl;
            if (baseUrl.isNotEmpty) {
              final baseUri = Uri.parse(baseUrl);
              final origin =
                  '${baseUri.scheme}://${baseUri.host}${baseUri.hasPort ? ':${baseUri.port}' : ''}';
              fullLogoUrl = fullLogoUrl.startsWith('/')
                  ? '$origin$fullLogoUrl'
                  : '$origin/$fullLogoUrl';
            }
          }

          final appDir =
              await (getDocumentsDir ?? getApplicationDocumentsDirectory)();
          final logoFile = File(p.join(appDir.path, 'outlet_logo.png'));

          final imgRes = await dioClient.dio.get<List<int>>(
            fullLogoUrl,
            options: Options(responseType: ResponseType.bytes),
          );
          if (imgRes.statusCode == 200 &&
              imgRes.data != null &&
              imgRes.data!.isNotEmpty) {
            await logoFile.writeAsBytes(imgRes.data!);
            localLogoPath = logoFile.path;
          }
        } catch (e) {
          debugPrint('Error downloading logo: $e');
        }
      }
    }

    if (outletDataRaw.isNotEmpty) {
      final outletData = Map<String, dynamic>.from(existingProfile ?? {});
      outletData.addAll(outletDataRaw);
      if (localLogoPath != null) {
        outletData['local_logo_path'] = localLogoPath;
      } else {
        outletData.remove('local_logo_path');
      }
      await saveOutletProfile(outletData);
    } else if (localLogoPath == null &&
        existingProfile != null &&
        existingProfile.containsKey('local_logo_path')) {
      final updatedProfile = Map<String, dynamic>.from(existingProfile)
        ..remove('local_logo_path');
      await saveOutletProfile(updatedProfile);
    }

    final settingsToSave = {
      'activeFeatures': parsedActiveFeatures,
      'taxPercentage': parsedTax,
      'serviceChargePercentage': parsedService,
      'taxIncludedInPrice': parsedTaxIncluded,
      'roundingEnabled': parsedRoundingEnabled,
      'roundingMode': parsedRoundingMode,
      'allowSellNegativeStock': allowSellNegativeStock,
      'allowNegativeStock': allowNegativeStock,
      'enableSupervisorPin': enableSupervisorPin,
      'inventorySod': ?parsedInventorySod,
      'inventoryConversion': ?parsedInventoryConversion,
      'inventoryTransfer': ?parsedInventoryTransfer,
      'splitPayment': ?parsedSplitPayment,
      'posOrderTypes': posOrderTypes,
      'retainedCashPolicy': retainedCashPolicy,
      'defaultRetainedCashAmount': defaultRetainedCashAmount,
      'blindCloseShift': blindCloseShift,
      'posDiscountMode': posDiscountMode,
      'shiftMode': shiftMode,
      'idleLockPolicy': idleLockPolicy,
      'idleLockTimeoutMinutes': idleLockTimeoutMinutes,
      'requireExplicitPaymentMethod': requireExplicitPaymentMethod,
      'paperSize': paperSize,
      'autoPrint': autoPrint,
      'showLogo': showLogo,
      'customHeaderTitle': customHeaderTitle,
      'headerNotes': headerNotes,
      'showAddress': showAddress,
      'showPhone': showPhone,
      'showEmail': showEmail,
      'showCashierName': showCashierName,
      'showCustomerName': showCustomerName,
      'showOrderType': showOrderType,
      'showModifiers': showModifiers,
      'showItemNotes': showItemNotes,
      'showTaxDetail': showTaxDetail,
      'showServiceCharge': showServiceCharge,
      'footerNotes': footerNotes,
      'socialMediaInfo': socialMediaInfo,
      'wifiInfo': wifiInfo,
      'showQrCode': showQrCode,
      'qrType': qrType,
      'logoSource': logoSource,
      'resolvedLogoSource': resolvedLogoSource,
      'logoUrl': logoUrl,
      'localLogoPath': localLogoPath,
    };
    await saveOutletSettings(settingsToSave);
  }
}
