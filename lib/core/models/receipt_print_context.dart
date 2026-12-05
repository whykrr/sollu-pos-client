import 'dart:typed_data';

import 'package:sollu_pos_client/core/models/printer_model.dart';

/// Konteks cetak terpusat untuk seluruh output struk kasir
/// (Uji Cetak, Struk Transaksi, Laporan Tutup Shift, dan Slip Kas Masuk/Keluar).
///
/// Menyatukan resolusi nama toko, profil outlet, dan normalisasi flag
/// pengaturan (`snake_case` dari server maupun `camelCase` dari cache lokal).
class ReceiptPrintContext {
  final String storeName;
  final String? address;
  final String? phone;
  final String? email;
  final String? headerNote;
  final String? footerNote;
  final String? socialMediaInfo;
  final String? wifiInfo;
  final Uint8List? logoBytes;

  final bool showLogo;
  final bool showAddress;
  final bool showPhone;
  final bool showEmail;
  final bool showOrderType;
  final bool showCashierName;
  final bool showCustomerName;
  final bool showModifiers;
  final bool showItemNotes;
  final bool showTaxDetail;
  final bool showServiceCharge;
  final bool showQrCode;

  final bool taxIncluded;
  final double? taxPercentage;
  final double? serviceChargePercentage;

  const ReceiptPrintContext({
    required this.storeName,
    this.address,
    this.phone,
    this.email,
    this.headerNote,
    this.footerNote,
    this.socialMediaInfo,
    this.wifiInfo,
    this.logoBytes,
    required this.showLogo,
    required this.showAddress,
    required this.showPhone,
    required this.showEmail,
    required this.showOrderType,
    required this.showCashierName,
    required this.showCustomerName,
    required this.showModifiers,
    required this.showItemNotes,
    required this.showTaxDetail,
    required this.showServiceCharge,
    required this.showQrCode,
    required this.taxIncluded,
    this.taxPercentage,
    this.serviceChargePercentage,
  });

  /// Mengembalikan string non-kosong pertama (mengabaikan null, whitespace, dan literal `'null'`).
  static String? firstNonEmpty(Iterable<String?> candidates) {
    for (final raw in candidates) {
      if (raw == null) continue;
      final trimmed = raw.trim();
      if (trimmed.isNotEmpty && trimmed.toLowerCase() != 'null') {
        return trimmed;
      }
    }
    return null;
  }

  static dynamic _readKey(
    Map<String, dynamic>? map,
    String snakeKey,
    String camelKey,
  ) {
    if (map == null) return null;
    if (map.containsKey(snakeKey)) return map[snakeKey];
    if (map.containsKey(camelKey)) return map[camelKey];
    return null;
  }

  static bool _readBool(
    Map<String, dynamic>? map,
    String snakeKey,
    String camelKey, {
    required bool defaultValue,
  }) {
    final val = _readKey(map, snakeKey, camelKey);
    if (val == null) return defaultValue;
    if (val is bool) return val;
    if (val is num) return val == 1;
    final str = val.toString().trim().toLowerCase();
    if (str == '1' || str == 'true') return true;
    if (str == '0' || str == 'false') return false;
    return defaultValue;
  }

  static double? _readDouble(
    Map<String, dynamic>? map,
    String snakeKey,
    String camelKey,
  ) {
    final val = _readKey(map, snakeKey, camelKey);
    if (val == null) return null;
    if (val is num) return val.toDouble();
    return double.tryParse(val.toString());
  }

  static String? _readString(
    Map<String, dynamic>? map,
    String snakeKey,
    String camelKey,
  ) {
    final val = _readKey(map, snakeKey, camelKey);
    return firstNonEmpty([val?.toString()]);
  }

  static bool shouldShowLogo(
    Map<String, dynamic>? outletSetting,
    Map<String, dynamic>? outletProfile,
  ) {
    final rawShowLogo = _readKey(outletSetting, 'show_logo', 'showLogo');
    if (rawShowLogo != null) {
      return _readBool(
        outletSetting,
        'show_logo',
        'showLogo',
        defaultValue: false,
      );
    }
    return _readString(outletSetting, 'logo_url', 'logoUrl') != null ||
        _readString(outletSetting, 'local_logo_path', 'localLogoPath') !=
            null ||
        _readString(outletProfile, 'logo_url', 'logoUrl') != null;
  }

  /// Resolusi terpusat konteks toko & pengaturan struk.
  /// Urutan prioritas nama toko:
  /// 1. `custom_header_title` / `customHeaderTitle`
  /// 2. [outletName] eksplisit (bila diisi pemanggil)
  /// 3. `outletProfile['name']`
  /// 4. `config.storeName`
  /// 5. Fallback `'SOLLU POS'`
  factory ReceiptPrintContext.resolve({
    required PrinterConfig config,
    Map<String, dynamic>? outletSetting,
    Map<String, dynamic>? outletProfile,
    Uint8List? logoBytes,
    String? outletName,
    String? outletAddress,
    String? outletPhone,
    String? outletEmail,
  }) {
    final customHeader = _readString(
      outletSetting,
      'custom_header_title',
      'customHeaderTitle',
    );
    final profileName = firstNonEmpty([outletProfile?['name']?.toString()]);
    final resolvedStoreName = firstNonEmpty([
          customHeader,
          outletName,
          profileName,
          config.storeName,
        ]) ??
        'SOLLU POS';

    final resolvedAddress = firstNonEmpty([
      outletAddress,
      outletProfile?['address']?.toString(),
    ]);
    final resolvedPhone = firstNonEmpty([
      outletPhone,
      outletProfile?['phone']?.toString(),
    ]);
    final resolvedEmail = firstNonEmpty([
      outletEmail,
      outletProfile?['email']?.toString(),
    ]);

    final headerNote = firstNonEmpty([
      _readString(outletSetting, 'header_notes', 'headerNotes'),
      config.headerNote,
    ]);
    final footerNote = firstNonEmpty([
      _readString(outletSetting, 'footer_notes', 'footerNotes'),
      config.footerNote,
    ]);

    return ReceiptPrintContext(
      storeName: resolvedStoreName,
      address: resolvedAddress,
      phone: resolvedPhone,
      email: resolvedEmail,
      headerNote: headerNote,
      footerNote: footerNote,
      socialMediaInfo: _readString(
        outletSetting,
        'social_media_info',
        'socialMediaInfo',
      ),
      wifiInfo: _readString(outletSetting, 'wifi_info', 'wifiInfo'),
      logoBytes: logoBytes,
      showLogo: shouldShowLogo(outletSetting, outletProfile),
      showAddress: _readBool(
        outletSetting,
        'show_address',
        'showAddress',
        defaultValue: true,
      ),
      showPhone: _readBool(
        outletSetting,
        'show_phone',
        'showPhone',
        defaultValue: true,
      ),
      showEmail: _readBool(
        outletSetting,
        'show_email',
        'showEmail',
        defaultValue: false,
      ),
      showOrderType: _readBool(
        outletSetting,
        'show_order_type',
        'showOrderType',
        defaultValue: true,
      ),
      showCashierName: _readBool(
        outletSetting,
        'show_cashier_name',
        'showCashierName',
        defaultValue: true,
      ),
      showCustomerName: _readBool(
        outletSetting,
        'show_customer_name',
        'showCustomerName',
        defaultValue: true,
      ),
      showModifiers: _readBool(
        outletSetting,
        'show_modifiers',
        'showModifiers',
        defaultValue: true,
      ),
      showItemNotes: _readBool(
        outletSetting,
        'show_item_notes',
        'showItemNotes',
        defaultValue: true,
      ),
      showTaxDetail: _readBool(
        outletSetting,
        'show_tax_detail',
        'showTaxDetail',
        defaultValue: true,
      ),
      showServiceCharge: _readBool(
        outletSetting,
        'show_service_charge',
        'showServiceCharge',
        defaultValue: true,
      ),
      showQrCode: _readBool(
        outletSetting,
        'show_qr_code',
        'showQrCode',
        defaultValue: false,
      ),
      taxIncluded: _readBool(
        outletSetting,
        'tax_included_in_price',
        'taxIncludedInPrice',
        defaultValue: false,
      ),
      taxPercentage: _readDouble(
        outletSetting,
        'tax_percentage',
        'taxPercentage',
      ),
      serviceChargePercentage: _readDouble(
        outletSetting,
        'service_charge_percentage',
        'serviceChargePercentage',
      ),
    );
  }

  /// Menghasilkan salinan [PrinterConfig] yang disinkronkan dengan konteks toko terkini.
  PrinterConfig toEffectiveConfig(PrinterConfig base) {
    return base.copyWith(
      storeName: storeName,
      headerNote: headerNote,
      footerNote: footerNote,
    );
  }
}
