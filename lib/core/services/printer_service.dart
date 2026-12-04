import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:printing/printing.dart';

import 'package:sollu_pos_client/core/models/printer_model.dart';
import 'package:sollu_pos_client/core/services/desktop_raw_printer.dart';
import 'package:sollu_pos_client/core/services/esc_pos_receipt_builder.dart';
import 'package:sollu_pos_client/core/services/printer_image_utils.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/features/pos/data/transaction_repository.dart';
import 'package:sollu_pos_client/features/shift/data/shift_repository.dart';

class PrinterService {
  // Image cache (disimpan sebagai grayscale canvas agar perubahan mode raster/ESC* instan)
  String? _lastLogoHash;
  int? _lastLogoWidth;
  img.Image? _cachedProcessedLogo;

  Future<img.Image?> _getProcessedLogo(Uint8List bytes, int width) async {
    final hash =
        '${bytes.length}_${bytes.isNotEmpty ? bytes[0] : 0}_${bytes.length > 50 ? bytes[50] : 0}_${bytes.length > 100 ? bytes[100] : 0}_${bytes.last}';
    if (_lastLogoHash == hash &&
        _lastLogoWidth == width &&
        _cachedProcessedLogo != null) {
      return _cachedProcessedLogo;
    }

    final resized = await compute(processReceiptLogo, {
      'bytes': bytes,
      'paperWidthDots': width,
      'width': width,
    });

    if (resized != null) {
      _lastLogoHash = hash;
      _lastLogoWidth = width;
      _cachedProcessedLogo = resized;
    }
    return resized;
  }

  CapabilityProfile? _profile;

  Future<CapabilityProfile> _getProfile() async {
    _profile ??= await CapabilityProfile.load();
    return _profile!;
  }

  Future<EscPosReceiptBuilder> _createBuilder(PrinterConfig config) async {
    final profile = config.imageMode == PrinterImageMode.bitImageColumn
        ? await _getProfile()
        : null;
    return EscPosReceiptBuilder(
      paperSize: config.paperSize,
      defaultFont: config.fontType,
      profile: profile,
    );
  }

  bool _shouldShowLogo(
    Map<String, dynamic>? outletSetting,
    Map<String, dynamic>? outletProfile,
  ) {
    final rawShowLogo =
        outletSetting?['show_logo'] ?? outletSetting?['showLogo'];
    return rawShowLogo == true ||
        rawShowLogo == 1 ||
        rawShowLogo == '1' ||
        (rawShowLogo == null &&
            (outletSetting?['logoUrl'] != null ||
                outletSetting?['localLogoPath'] != null ||
                outletProfile?['logo_url'] != null));
  }

  Future<void> _appendLogoIfEnabled({
    required EscPosReceiptBuilder builder,
    required PrinterConfig config,
    required Uint8List? logoBytes,
    Map<String, dynamic>? outletSetting,
    Map<String, dynamic>? outletProfile,
  }) async {
    if (!_shouldShowLogo(outletSetting, outletProfile) || logoBytes == null) {
      return;
    }
    try {
      final paperWidthDots =
          config.paperSize == PrinterPaperSize.mm58 ? 384 : 576;
      final resized = await _getProcessedLogo(logoBytes, paperWidthDots);
      if (resized != null) {
        builder.image(resized, mode: config.imageMode);
      }
    } catch (e) {
      debugPrint('Error rasterizing logo for ESC/POS: $e');
    }
  }

  void _appendPairOrStack(
    EscPosReceiptBuilder builder,
    String left,
    String right,
  ) {
    if (left.isNotEmpty && right.isNotEmpty) {
      if (left.length + 1 + right.length <= builder.maxChars) {
        builder.columns(left, right);
      } else {
        builder.text(left);
        builder.text(right);
      }
    } else if (left.isNotEmpty) {
      builder.text(left);
    } else if (right.isNotEmpty) {
      builder.text(right);
    }
  }

  /// Memeriksa apakah platform saat ini adalah platform Desktop
  bool get isDesktopPlatform =>
      Platform.isWindows || Platform.isMacOS || Platform.isLinux;

  /// Memeriksa apakah platform saat ini adalah Mobile (Android / iOS)
  bool get isMobilePlatform => Platform.isAndroid || Platform.isIOS;

  /// Memeriksa dan meminta izin Bluetooth & Lokasi (khusus Mobile)
  Future<bool> checkAndRequestPermissions() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return true;
    }

    try {
      if (Platform.isAndroid) {
        Map<Permission, PermissionStatus> statuses = await [
          Permission.bluetoothScan,
          Permission.bluetoothConnect,
          Permission.location,
        ].request();

        final bluetoothScanGranted =
            statuses[Permission.bluetoothScan]?.isGranted ?? true;
        final bluetoothConnectGranted =
            statuses[Permission.bluetoothConnect]?.isGranted ?? true;
        final locationGranted =
            statuses[Permission.location]?.isGranted ?? true;

        return (bluetoothScanGranted && bluetoothConnectGranted) ||
            locationGranted;
      }
      return true;
    } catch (e) {
      debugPrint('Error requesting permissions: $e');
      return false;
    }
  }

  /// Cek apakah Bluetooth di perangkat aktif
  Future<bool> isBluetoothEnabled() async {
    if (!isMobilePlatform) return true;
    try {
      return await PrintBluetoothThermal.bluetoothEnabled;
    } catch (e) {
      debugPrint('Error checking bluetooth enabled: $e');
      return false;
    }
  }

  /// Mengambil daftar printer yang tersedia secara adaptif berdasarkan platform OS
  Future<List<DiscoveredPrinterInfo>> getAvailablePrinters() async {
    final List<DiscoveredPrinterInfo> result = [];

    // 1. Desktop (Windows / macOS / Linux): Ambil dari System Print Spooler / USB Driver
    if (isDesktopPlatform) {
      try {
        final printers = await Printing.listPrinters();
        for (final p in printers) {
          result.add(
            DiscoveredPrinterInfo(
              name: p.name,
              address: p.url,
              connectionType: PrinterConnectionType.system,
              isDefault: p.isDefault,
              location: p.location,
            ),
          );
        }
      } catch (e) {
        debugPrint('Error listing desktop printers: $e');
      }
      return result;
    }

    // 2. Mobile (Android / iOS): Ambil dari Bluetooth Paired
    if (isMobilePlatform) {
      final hasPermission = await checkAndRequestPermissions();
      if (hasPermission) {
        try {
          final List<BluetoothInfo> list =
              await PrintBluetoothThermal.pairedBluetooths;
          for (final d in list) {
            result.add(
              DiscoveredPrinterInfo(
                name: d.name.isNotEmpty ? d.name : 'Unknown Device',
                address: d.macAdress,
                connectionType: PrinterConnectionType.bluetooth,
              ),
            );
          }
        } catch (e) {
          debugPrint('Error getting bluetooth paired devices: $e');
        }
      }
    }

    return result;
  }

  /// Kirim byte ESC/POS langsung ke printer jaringan melalui Socket TCP (Port 9100)
  Future<({bool success, String message})> sendToNetworkPrinter({
    required String ipAddress,
    int port = 9100,
    required List<int> bytes,
  }) async {
    Socket? socket;
    try {
      socket = await Socket.connect(
        ipAddress,
        port,
        timeout: const Duration(seconds: 4),
      );
      socket.add(bytes);
      await socket.flush();
      await socket.close();
      return (
        success: true,
        message: 'Berhasil mengirim data ke printer jaringan $ipAddress:$port',
      );
    } catch (e) {
      debugPrint(
        'Error sending bytes to network printer ($ipAddress:$port): $e',
      );
      return (
        success: false,
        message:
            'Gagal menghubungkan ke printer jaringan ($ipAddress:$port): $e',
      );
    } finally {
      socket?.destroy();
    }
  }

  /// Hubungkan ke printer Bluetooth
  Future<bool> connectBluetooth(String macAddress) async {
    try {
      final connected = await PrintBluetoothThermal.connectionStatus;
      if (connected) return true;
      return await PrintBluetoothThermal.connect(macPrinterAddress: macAddress);
    } catch (e) {
      debugPrint('Error connecting to bluetooth: $e');
      return false;
    }
  }

  /// Menghasilkan byte untuk Live Setup Test Print ESC/POS sesuai format riil toko
  Future<List<int>> generateTestReceiptBytes(
    PrinterConfig config, {
    Map<String, dynamic>? outletProfile,
    Map<String, dynamic>? outletSetting,
    Uint8List? logoBytes,
  }) async {
    final builder = await _createBuilder(config);

    // 1. Banner Test Print
    builder.text(
      '*** TEST PRINT / UJI STRUK ***',
      align: PosAlign.center,
      bold: true,
      linesAfter: 1,
    );

    // 2. Logo Toko Riil
    await _appendLogoIfEnabled(
      builder: builder,
      config: config,
      logoBytes: logoBytes,
      outletSetting: outletSetting,
      outletProfile: outletProfile,
    );

    // 3. Nama Toko Riil
    final String customHeader =
        outletSetting?['custom_header_title']?.toString() ??
        outletSetting?['customHeaderTitle']?.toString() ??
        '';
    final String profileName = outletProfile?['name']?.toString() ?? '';
    final displayName = customHeader.isNotEmpty
        ? customHeader
        : (profileName.isNotEmpty
            ? profileName
            : (config.storeName ?? 'SOLLU POS STORE'));
    builder.text(
      displayName.toUpperCase(),
      align: PosAlign.center,
      bold: true,
      font: PrinterFontType.fontA,
    );

    // 4. Detail Alamat & Kontak Riil
    final String address =
        outletProfile?['address']?.toString() ?? 'Alamat Outlet Toko';
    final String phone = outletProfile?['phone']?.toString() ?? '';
    final String email = outletProfile?['email']?.toString() ?? '';

    bool showAddress =
        (outletSetting?['show_address'] as bool?) ??
        (outletSetting?['showAddress'] as bool?) ??
        true;
    if (showAddress && address.isNotEmpty) {
      builder.text(address, align: PosAlign.center);
    }

    bool showPhone =
        (outletSetting?['show_phone'] as bool?) ??
        (outletSetting?['showPhone'] as bool?) ??
        true;
    if (showPhone && phone.isNotEmpty) {
      builder.text('Telp: $phone', align: PosAlign.center);
    }

    bool showEmail =
        (outletSetting?['show_email'] as bool?) ??
        (outletSetting?['showEmail'] as bool?) ??
        false;
    if (showEmail && email.isNotEmpty) {
      builder.text('Email: $email', align: PosAlign.center);
    }

    // 5. Header Notes Riil
    final headerNote =
        (outletSetting?['header_notes']?.toString()) ??
        (outletSetting?['headerNotes']?.toString()) ??
        config.headerNote;
    if (headerNote != null && headerNote.isNotEmpty) {
      builder.text(headerNote, align: PosAlign.center);
    }

    builder.hr();

    // 6. Metadata Transaksi Simulasi
    builder.text('No: TRX/2026.08.14/OUT.POS/0001', bold: true);
    builder.columns(
      DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now()),
      'Walk In',
    );
    _appendPairOrStack(builder, 'Kasir: Kasir Uji Coba', 'Pelanggan: Tamu');

    builder.hr();

    // 7. Item Belanja Simulasi
    builder.text('Kopi Susu Aren (Reguler)');
    builder.columns('2 x Rp 25.000', 'Rp 50.000');
    builder.text('  + Less Sugar, Extra Shot');

    builder.text('Croissant Butter Pastry');
    builder.columns('1 x Rp 28.000', 'Rp 28.000');

    builder.hr();

    // 8. Kalkulasi Pajak & Service Charge Riil
    const double subtotal = 78000;
    final double taxPct = double.tryParse(
          (outletSetting?['tax_percentage'] ??
                  outletSetting?['taxPercentage'] ??
                  11)
              .toString(),
        ) ??
        11.0;
    final double servicePct = double.tryParse(
          (outletSetting?['service_charge_percentage'] ??
                  outletSetting?['serviceChargePercentage'] ??
                  5)
              .toString(),
        ) ??
        5.0;
    final bool taxIncluded = (outletSetting?['tax_included_in_price'] ??
            outletSetting?['taxIncludedInPrice'] ??
            false) ==
        true;

    final double taxAmount = taxIncluded
        ? (subtotal - (subtotal / (1 + (taxPct / 100.0))))
        : (subtotal * (taxPct / 100));
    final double serviceAmount = subtotal * (servicePct / 100);
    final double totalAmount = taxIncluded
        ? (subtotal + serviceAmount)
        : (subtotal + taxAmount + serviceAmount);

    builder.columns('Subtotal', CurrencyFormatter.format(subtotal.toInt()));

    if (serviceAmount > 0) {
      builder.columns(
        'Service Fee (${servicePct.toInt()}%)',
        CurrencyFormatter.format(serviceAmount.toInt()),
      );
    }

    if (taxAmount > 0) {
      builder.columns(
        taxIncluded
            ? 'Pajak Inklusif (${taxPct.toInt()}%)'
            : 'Pajak PPN (${taxPct.toInt()}%)',
        CurrencyFormatter.format(taxAmount.toInt()),
      );
    }

    builder.hr();
    builder.columns('TOTAL', CurrencyFormatter.format(totalAmount.toInt()), bold: true);
    builder.columns('Tunai (Pas)', CurrencyFormatter.format(totalAmount.toInt()));
    builder.columns('Kembalian', 'Rp 0');

    // 9. Footer Notes Riil
    final footerNote =
        (outletSetting?['footer_notes']?.toString()) ??
        (outletSetting?['footerNotes']?.toString()) ??
        config.footerNote ??
        'Terima kasih atas kunjungan Anda!';
    builder.text(footerNote, align: PosAlign.center);

    builder.hr();

    // 10. Diagnostik Teknis Hardware
    builder.text('DIAGNOSTIK HARDWARE PRINTER:', align: PosAlign.center, bold: true);
    builder.text('Lebar Kertas: ${config.paperSize.label}', align: PosAlign.center);
    builder.text('Tipe Koneksi: ${config.connectionType.label}', align: PosAlign.center);
    builder.text('Font: ${config.fontType.label}', align: PosAlign.center);
    builder.text('Jeda Kertas: ${config.feedLines} baris', align: PosAlign.center);
    builder.text(
      'Waktu Uji: ${DateFormat('dd/MM/yyyy HH:mm:ss').format(DateTime.now())}',
      align: PosAlign.center,
    );

    builder.feed(config.feedLines);

    if (config.autoCut) {
      builder.cut();
    }

    if (config.openCashDrawer) {
      builder.drawer();
    }

    return builder.build();
  }

  Future<List<int>> generateTransactionReceiptBytes({
    required TransactionDetailData detail,
    required PrinterConfig config,
    Map<String, dynamic>? outletSetting,
    Uint8List? logoBytes,
    String? cashierName,
    String? outletName,
    String? outletAddress,
    String? outletPhone,
    String? outletEmail,
  }) async {
    final builder = await _createBuilder(config);

    // Logo Toko
    await _appendLogoIfEnabled(
      builder: builder,
      config: config,
      logoBytes: logoBytes,
      outletSetting: outletSetting,
    );

    // Header Title
    final String customHeader =
        outletSetting?['custom_header_title']?.toString() ??
        outletSetting?['customHeaderTitle']?.toString() ??
        '';
    final displayName = customHeader.isNotEmpty
        ? customHeader
        : (outletName ?? config.storeName ?? 'NAMA OUTLET KASIR');
    builder.text(
      displayName,
      align: PosAlign.center,
      bold: true,
      font: PrinterFontType.fontA,
    );

    // Address & Contact
    bool showAddress =
        (outletSetting?['show_address'] as bool?) ??
        (outletSetting?['showAddress'] as bool?) ??
        true;
    if (showAddress && outletAddress != null && outletAddress.isNotEmpty) {
      builder.text(outletAddress, align: PosAlign.center);
    }
    bool showPhone =
        (outletSetting?['show_phone'] as bool?) ??
        (outletSetting?['showPhone'] as bool?) ??
        true;
    if (showPhone && outletPhone != null && outletPhone.isNotEmpty) {
      builder.text('Telp: $outletPhone', align: PosAlign.center);
    }
    bool showEmail =
        (outletSetting?['show_email'] as bool?) ??
        (outletSetting?['showEmail'] as bool?) ??
        false;
    if (showEmail && outletEmail != null && outletEmail.isNotEmpty) {
      builder.text('Email: $outletEmail', align: PosAlign.center);
    }

    // Header Note
    final headerNote =
        (outletSetting?['header_notes']?.toString()) ??
        (outletSetting?['headerNotes']?.toString()) ??
        config.headerNote;
    if (headerNote != null && headerNote.isNotEmpty) {
      builder.text(headerNote, align: PosAlign.center);
    }

    builder.hr();

    // Meta Info
    final tx = detail.transaction;
    builder.text('No: ${tx.transactionNumber.trim()}', bold: true);

    bool showOrderType =
        (outletSetting?['show_order_type'] as bool?) ??
        (outletSetting?['showOrderType'] as bool?) ??
        true;
    String orderTypeText = '';
    if (showOrderType) {
      final t = tx.type.toLowerCase();
      orderTypeText = t == 'walk_in'
          ? 'Walk In'
          : t == 'dine_in'
              ? 'Dine In'
              : t == 'take_away'
                  ? 'Take Away'
                  : 'Faktur';
    }

    final dateStr = DateFormat('dd/MM/yyyy HH:mm').format(tx.createdAt);
    if (orderTypeText.isNotEmpty) {
      builder.columns(dateStr, orderTypeText);
    } else {
      builder.text(dateStr);
    }

    bool showCashier =
        (outletSetting?['show_cashier_name'] as bool?) ??
        (outletSetting?['showCashierName'] as bool?) ??
        true;
    String cashierText =
        (showCashier && cashierName != null && cashierName.isNotEmpty)
            ? 'Kasir: $cashierName'
            : '';

    bool showCustomer =
        (outletSetting?['show_customer_name'] as bool?) ??
        (outletSetting?['showCustomerName'] as bool?) ??
        true;
    String customerText = (showCustomer && detail.customer != null)
        ? 'Pelanggan: ${detail.customer!.name}'
        : '';

    _appendPairOrStack(builder, cashierText, customerText);

    builder.hr();

    // Item List
    for (final item in detail.items) {
      builder.text(item.productName);

      final qtyStr = item.qty % 1 == 0
          ? item.qty.toInt().toString()
          : item.qty.toString();
      final priceStr = CurrencyFormatter.format(item.price.toInt());
      final subtotalStr = CurrencyFormatter.format(
        item.subtotal.toInt() + item.discountAmount.toInt(),
      );

      builder.columns('$qtyStr x $priceStr', subtotalStr);

      // Modifiers
      if ((outletSetting?['show_modifiers'] as bool?) ??
          (outletSetting?['showModifiers'] as bool?) ??
          true) {
        final modifiers = detail.modifiersByItemId[item.id] ?? [];
        if (modifiers.isNotEmpty) {
          String modsText = modifiers
              .map((mod) {
                final modPrice = mod.price > 0
                    ? ' (+${CurrencyFormatter.format(mod.price.toInt())})'
                    : '';
                return '${mod.modifierName}$modPrice';
              })
              .join(', ');
          builder.text('  + $modsText');
        }
      }

      // Notes
      if (((outletSetting?['show_item_notes'] as bool?) ??
              (outletSetting?['showItemNotes'] as bool?) ??
              true) &&
          item.notes != null &&
          item.notes!.isNotEmpty) {
        builder.text('  * ${item.notes}');
      }

      // Diskon item
      if (item.discountAmount > 0) {
        builder.columns(
          '  Diskon Item',
          '-${CurrencyFormatter.format(item.discountAmount.toInt())}',
        );
      }
    }

    builder.hr();

    // Financial Calculation
    builder.columns('Subtotal', CurrencyFormatter.format(tx.subtotal.toInt()));

    if (tx.discountAmount > 0) {
      builder.columns(
        'Diskon',
        '-${CurrencyFormatter.format(tx.discountAmount.toInt())}',
      );
    }

    final bool taxIncluded = (outletSetting?['tax_included_in_price'] ??
            outletSetting?['taxIncludedInPrice'] ??
            false) ==
        true;

    if (((outletSetting?['show_tax_detail'] as bool?) ??
            (outletSetting?['showTaxDetail'] as bool?) ??
            true) &&
        tx.taxAmount > 0) {
      builder.columns(
        taxIncluded ? 'Pajak Inklusif' : 'Pajak (PB1/PPN)',
        CurrencyFormatter.format(tx.taxAmount.toInt()),
      );
    }

    if (((outletSetting?['show_service_charge'] as bool?) ??
            (outletSetting?['showServiceCharge'] as bool?) ??
            true) &&
        tx.serviceChargeAmount > 0) {
      builder.columns(
        'Service Charge',
        CurrencyFormatter.format(tx.serviceChargeAmount.toInt()),
      );
    }

    builder.hr();

    // Total
    builder.columns('TOTAL', CurrencyFormatter.format(tx.total.toInt()), bold: true);

    // Pembayaran
    if (detail.payments.isNotEmpty) {
      for (final payment in detail.payments) {
        final methodName = detail.paymentMethod?.name ?? 'Tunai';
        builder.columns(methodName, CurrencyFormatter.format(payment.amount.toInt()));

        if (payment.changeAmount > 0) {
          builder.columns(
            'Kembalian',
            CurrencyFormatter.format(payment.changeAmount.toInt()),
          );
        }
      }
    }

    // Footer Area
    final footer =
        (outletSetting?['footer_notes']?.toString()) ??
        (outletSetting?['footerNotes']?.toString()) ??
        config.footerNote;
    if (footer != null && footer.isNotEmpty) {
      builder.text(footer, align: PosAlign.center);
    }

    final socialMedia =
        (outletSetting?['social_media_info']?.toString()) ??
        (outletSetting?['socialMediaInfo']?.toString());
    if (socialMedia != null && socialMedia.isNotEmpty) {
      builder.text(socialMedia, align: PosAlign.center);
    }

    final wifiInfo =
        (outletSetting?['wifi_info']?.toString()) ??
        (outletSetting?['wifiInfo']?.toString());
    if (wifiInfo != null && wifiInfo.isNotEmpty) {
      builder.text('WiFi: $wifiInfo', align: PosAlign.center);
    }

    if ((outletSetting?['show_qr_code'] as bool?) ??
        (outletSetting?['showQrCode'] as bool?) ??
        false) {
      builder.feed(1);
      builder.qrCode(tx.transactionNumber, size: QRSize.size4);
      builder.text('Scan untuk detail transaksi', align: PosAlign.center);
    }

    builder.feed(config.feedLines);

    if (config.autoCut) {
      builder.cut();
    }

    if (config.openCashDrawer) {
      builder.drawer();
    }

    return builder.build();
  }

  /// Eksekusi Test Print Multiplatform (Bluetooth, System Spooler OS, atau Network TCP)
  Future<({bool success, String message})> printTest(
    PrinterConfig config, {
    Map<String, dynamic>? outletProfile,
    Map<String, dynamic>? outletSetting,
    Uint8List? logoBytes,
  }) async {
    if (config.address.isEmpty &&
        (config.ipAddress == null || config.ipAddress!.isEmpty)) {
      return (
        success: false,
        message: 'Alamat / Identitas printer tidak valid!',
      );
    }

    // A. Mode SYSTEM (Windows / macOS Print Spooler)
    if (config.connectionType == PrinterConnectionType.system) {
      try {
        final bytes = await generateTestReceiptBytes(
          config,
          outletProfile: outletProfile,
          outletSetting: outletSetting,
          logoBytes: logoBytes,
        );
        return await DesktopRawPrinter.printRawBytes(
          printerName: config.name,
          bytes: bytes,
          docName: 'Test_Receipt_${config.name}',
        );
      } catch (e) {
        debugPrint('Error printing test on desktop OS: $e');
        return (success: false, message: 'Error cetak desktop: $e');
      }
    }

    // B. Mode NETWORK (LAN / WiFi Socket TCP Port 9100)
    if (config.connectionType == PrinterConnectionType.network) {
      final ip = config.ipAddress ?? config.address;
      final bytes = await generateTestReceiptBytes(
        config,
        outletProfile: outletProfile,
        outletSetting: outletSetting,
        logoBytes: logoBytes,
      );
      return await sendToNetworkPrinter(
        ipAddress: ip,
        port: config.port,
        bytes: bytes,
      );
    }

    // C. Mode BLUETOOTH (Mobile)
    final isBluetoothOn = await isBluetoothEnabled();
    if (!isBluetoothOn) {
      return (success: false, message: 'Bluetooth perangkat belum dinyalakan!');
    }

    final connected = await connectBluetooth(config.address);
    if (!connected) {
      return (
        success: false,
        message: 'Gagal menghubungkan ke printer Bluetooth ${config.name}',
      );
    }

    final bytes = await generateTestReceiptBytes(
      config,
      outletProfile: outletProfile,
      outletSetting: outletSetting,
      logoBytes: logoBytes,
    );
    final printSuccess = await _writeBluetoothBytesChunked(bytes);

    if (printSuccess) {
      return (success: true, message: 'Uji cetak Bluetooth berhasil!');
    } else {
      return (
        success: false,
        message: 'Gagal mengirim data ke printer Bluetooth!',
      );
    }
  }

  /// Eksekusi Cetak Struk Transaksi Multiplatform
  Future<({bool success, String message})> printTransactionReceipt({
    required TransactionDetailData detail,
    required PrinterConfig config,
    Map<String, dynamic>? outletSetting,
    Uint8List? logoBytes,
    String? cashierName,
    String? outletName,
    String? outletAddress,
    String? outletPhone,
    String? outletEmail,
  }) async {
    if (config.address.isEmpty &&
        (config.ipAddress == null || config.ipAddress!.isEmpty)) {
      return (
        success: false,
        message: 'Printer belum dipilih di Pengaturan Printer!',
      );
    }

    // A. Mode SYSTEM (Windows / macOS Print Spooler)
    if (config.connectionType == PrinterConnectionType.system) {
      try {
        final bytes = await generateTransactionReceiptBytes(
          detail: detail,
          config: config,
          outletSetting: outletSetting,
          logoBytes: logoBytes,
          cashierName: cashierName,
          outletName: outletName,
          outletAddress: outletAddress,
          outletPhone: outletPhone,
          outletEmail: outletEmail,
        );
        return await DesktopRawPrinter.printRawBytes(
          printerName: config.name,
          bytes: bytes,
          docName: 'Struk_${detail.transaction.transactionNumber}',
        );
      } catch (e) {
        debugPrint('Error printing transaction on desktop OS: $e');
        return (success: false, message: 'Error cetak struk: $e');
      }
    }

    // B. Mode NETWORK (LAN / WiFi Socket TCP Port 9100)
    if (config.connectionType == PrinterConnectionType.network) {
      final ip = config.ipAddress ?? config.address;
      final bytes = await generateTransactionReceiptBytes(
        detail: detail,
        config: config,
        outletSetting: outletSetting,
        logoBytes: logoBytes,
        cashierName: cashierName,
        outletName: outletName,
        outletAddress: outletAddress,
        outletPhone: outletPhone,
        outletEmail: outletEmail,
      );
      final netResult = await sendToNetworkPrinter(
        ipAddress: ip,
        port: config.port,
        bytes: bytes,
      );
      if (netResult.success) {
        return (
          success: true,
          message: 'Struk berhasil dicetak ke printer jaringan!',
        );
      } else {
        return netResult;
      }
    }

    // C. Mode BLUETOOTH (Mobile)
    final isBluetoothOn = await isBluetoothEnabled();
    if (!isBluetoothOn) {
      return (success: false, message: 'Bluetooth perangkat belum dinyalakan!');
    }

    final connected = await connectBluetooth(config.address);
    if (!connected) {
      return (
        success: false,
        message: 'Gagal menghubungkan ke printer ${config.name}',
      );
    }

    final bytes = await generateTransactionReceiptBytes(
      detail: detail,
      config: config,
      outletSetting: outletSetting,
      logoBytes: logoBytes,
      cashierName: cashierName,
      outletName: outletName,
      outletAddress: outletAddress,
      outletPhone: outletPhone,
      outletEmail: outletEmail,
    );

    final printSuccess = await _writeBluetoothBytesChunked(bytes);
    if (printSuccess) {
      return (success: true, message: 'Struk berhasil dicetak!');
    } else {
      return (success: false, message: 'Gagal mencetak struk Bluetooth!');
    }
  }

  /// Mengirim byte data ke printer Bluetooth dalam potongan (chunk) kecil
  /// untuk mencegah buffer overflow pada mikroprosesor printer thermal murah.
  Future<bool> _writeBluetoothBytesChunked(List<int> bytes) async {
    if (bytes.isEmpty) return true;
    const chunkSize = 512;
    if (bytes.length <= chunkSize) {
      return await PrintBluetoothThermal.writeBytes(bytes);
    }

    for (int i = 0; i < bytes.length; i += chunkSize) {
      final end = (i + chunkSize < bytes.length) ? i + chunkSize : bytes.length;
      final chunk = bytes.sublist(i, end);
      final ok = await PrintBluetoothThermal.writeBytes(chunk);
      if (!ok) return false;
      await Future.delayed(const Duration(milliseconds: 15));
    }
    return true;
  }

  /// Menghasilkan byte untuk cetak laporan tutup shift
  Future<List<int>> generateShiftReportBytes({
    required ShiftSummary summary,
    required PrinterConfig config,
    String? cashierName,
    String? outletName,
    String? outletAddress,
    String? outletPhone,
    String? outletEmail,
    double? closingCash,
    double? retainedCash,
    double? depositedCash,
    String? closingNote,
    bool hideExpected = false,
  }) async {
    final builder = await _createBuilder(config);

    // 1. Header Toko
    final displayName = outletName ?? config.storeName ?? 'SOLLU POS';
    builder.text(
      displayName,
      align: PosAlign.center,
      bold: true,
      font: PrinterFontType.fontA,
    );

    if (outletAddress != null && outletAddress.isNotEmpty) {
      builder.text(outletAddress, align: PosAlign.center);
    }
    if (outletPhone != null && outletPhone.isNotEmpty) {
      builder.text('Telp: $outletPhone', align: PosAlign.center);
    }

    builder.hr();

    builder.text(
      'LAPORAN TUTUP SHIFT',
      align: PosAlign.center,
      bold: true,
      font: PrinterFontType.fontA,
      linesAfter: 1,
    );

    builder.columns(
      'Waktu Cetak:',
      DateFormat('dd/MM/yy HH:mm').format(DateTime.now()),
    );

    if (cashierName != null && cashierName.isNotEmpty) {
      builder.columns('Kasir:', cashierName);
    }

    builder.hr();

    // 2. Rincian Laporan
    builder.columns('Modal Awal', CurrencyFormatter.format(summary.openingCash.toInt()));

    builder.feed(1);
    builder.text('Pemasukan per Metode:', bold: true);

    for (final entry in summary.salesByPaymentMethod.entries) {
      builder.columns('- ${entry.key}', CurrencyFormatter.format(entry.value.toInt()));
    }

    builder.feed(1);
    builder.columns(
      'Kas Masuk/Keluar',
      CurrencyFormatter.format((summary.cashIn - summary.cashOut).toInt()),
    );

    builder.hr();

    if (!hideExpected) {
      builder.columns(
        'Ekspektasi Kas Laci',
        CurrencyFormatter.format(summary.expectedCash.toInt()),
        bold: true,
      );
    }

    if (closingCash != null) {
      builder.columns(
        'Kas Aktual (Fisik)',
        CurrencyFormatter.format(closingCash.toInt()),
        bold: true,
      );

      if (!hideExpected) {
        final variance = closingCash - summary.expectedCash;
        final varianceText = variance == 0
            ? 'Rp 0 (Pas)'
            : (variance > 0
                ? '+${CurrencyFormatter.format(variance.toInt())} (Lebih)'
                : '${CurrencyFormatter.format(variance.toInt())} (Kurang)');
        builder.columns('Selisih Kas', varianceText, bold: true);
      }

      final double resolvedRetained =
          (retainedCash ?? 0.0).clamp(0.0, closingCash);
      final double resolvedDeposited =
          (depositedCash ?? (closingCash - resolvedRetained))
              .clamp(0.0, closingCash);

      builder.hr();
      builder.text('ALOKASI KAS AKHIR:', bold: true);
      builder.columns(
        'Kas Disetor',
        CurrencyFormatter.format(resolvedDeposited.toInt()),
        bold: true,
      );
      builder.columns(
        'Ditahan (Modal Next)',
        CurrencyFormatter.format(resolvedRetained.toInt()),
        bold: true,
      );
    }

    if (closingNote != null && closingNote.trim().isNotEmpty) {
      builder.hr();
      builder.text('Catatan: ${closingNote.trim()}');
    }

    builder.hr();

    builder.text(
      'Laporan ini dicetak secara otomatis\ndari sistem Sollu POS.',
      align: PosAlign.center,
    );

    builder.feed(config.feedLines);

    if (config.autoCut) {
      builder.cut();
    }

    return builder.build();
  }

  /// Eksekusi Cetak Laporan Tutup Shift
  Future<({bool success, String message})> printShiftReport({
    required ShiftSummary summary,
    required PrinterConfig config,
    String? cashierName,
    String? outletName,
    String? outletAddress,
    String? outletPhone,
    double? closingCash,
    double? retainedCash,
    double? depositedCash,
    String? closingNote,
    bool hideExpected = false,
  }) async {
    if (config.address.isEmpty &&
        (config.ipAddress == null || config.ipAddress!.isEmpty)) {
      return (
        success: false,
        message: 'Printer belum dipilih di Pengaturan Printer!',
      );
    }

    // A. Mode SYSTEM (Windows / macOS Print Spooler)
    if (config.connectionType == PrinterConnectionType.system) {
      try {
        final bytes = await generateShiftReportBytes(
          summary: summary,
          config: config,
          cashierName: cashierName,
          outletName: outletName,
          outletAddress: outletAddress,
          outletPhone: outletPhone,
          closingCash: closingCash,
          retainedCash: retainedCash,
          depositedCash: depositedCash,
          closingNote: closingNote,
          hideExpected: hideExpected,
        );
        return await DesktopRawPrinter.printRawBytes(
          printerName: config.name,
          bytes: bytes,
          docName: 'Shift_Report_${DateTime.now().millisecondsSinceEpoch}',
        );
      } catch (e) {
        debugPrint('Error printing shift report on desktop OS: $e');
        return (success: false, message: 'Error cetak laporan: $e');
      }
    }

    // B. Mode NETWORK
    if (config.connectionType == PrinterConnectionType.network) {
      final ip = config.ipAddress ?? config.address;
      final bytes = await generateShiftReportBytes(
        summary: summary,
        config: config,
        cashierName: cashierName,
        outletName: outletName,
        outletAddress: outletAddress,
        outletPhone: outletPhone,
        closingCash: closingCash,
        retainedCash: retainedCash,
        depositedCash: depositedCash,
        closingNote: closingNote,
        hideExpected: hideExpected,
      );
      final netResult = await sendToNetworkPrinter(
        ipAddress: ip,
        port: config.port,
        bytes: bytes,
      );
      if (netResult.success) {
        return (
          success: true,
          message: 'Laporan berhasil dicetak ke printer jaringan!',
        );
      } else {
        return netResult;
      }
    }

    // C. Mode BLUETOOTH
    final isBluetoothOn = await isBluetoothEnabled();
    if (!isBluetoothOn) {
      return (success: false, message: 'Bluetooth perangkat belum dinyalakan!');
    }

    final connected = await connectBluetooth(config.address);
    if (!connected) {
      return (
        success: false,
        message: 'Gagal menghubungkan ke printer ${config.name}',
      );
    }

    final bytes = await generateShiftReportBytes(
      summary: summary,
      config: config,
      cashierName: cashierName,
      outletName: outletName,
      outletAddress: outletAddress,
      outletPhone: outletPhone,
      closingCash: closingCash,
      retainedCash: retainedCash,
      depositedCash: depositedCash,
      closingNote: closingNote,
      hideExpected: hideExpected,
    );

    final printSuccess = await _writeBluetoothBytesChunked(bytes);
    if (printSuccess) {
      return (success: true, message: 'Laporan shift berhasil dicetak!');
    } else {
      return (success: false, message: 'Gagal mencetak laporan Bluetooth!');
    }
  }

  /// Format slip bukti kas masuk / keluar (Paid Out / Paid In)
  Future<List<int>> generateCashMovementSlipBytes({
    required String shiftId,
    required String type, // 'cash_in' atau 'cash_out'
    required double amount,
    String? note,
    String? cashierName,
    String? supervisorName,
    required PrinterConfig config,
    String? storeName,
  }) async {
    final builder = await _createBuilder(config);

    builder.text(
      storeName ?? config.storeName ?? 'SOLLU POS',
      align: PosAlign.center,
      bold: true,
      font: PrinterFontType.fontA,
    );
    builder.text(
      type == 'cash_in' ? 'BUKTI KAS MASUK' : 'BUKTI KAS KELUAR',
      align: PosAlign.center,
      bold: true,
    );
    builder.text(
      DateFormat('dd/MM/yyyy HH:mm:ss').format(DateTime.now()),
      align: PosAlign.center,
    );
    builder.hr();

    if (cashierName != null) {
      builder.columns('Kasir:', cashierName);
    }

    if (supervisorName != null) {
      builder.columns('Otorisasi SPV:', supervisorName);
    }

    if (note != null && note.isNotEmpty) {
      builder.columns('Keterangan:', note);
    }

    builder.hr();
    builder.columns(
      'NOMINAL',
      CurrencyFormatter.format(amount.toInt()),
      bold: true,
    );
    builder.hr();

    builder.text(
      'Dokumen bukti transaksi fisik laci kasir.',
      align: PosAlign.center,
    );

    builder.feed(config.feedLines);
    if (config.autoCut) {
      builder.cut();
    }

    return builder.build();
  }

  /// Eksekusi Cetak Slip Kas Masuk / Kas Keluar
  Future<({bool success, String message})> printCashMovementSlip({
    required String shiftId,
    required String type,
    required double amount,
    String? note,
    String? cashierName,
    String? supervisorName,
    required PrinterConfig config,
    String? storeName,
  }) async {
    if (config.address.isEmpty &&
        (config.ipAddress == null || config.ipAddress!.isEmpty)) {
      return (
        success: false,
        message: 'Printer belum dipilih di Pengaturan Printer!',
      );
    }

    if (config.connectionType == PrinterConnectionType.system) {
      try {
        final bytes = await generateCashMovementSlipBytes(
          shiftId: shiftId,
          type: type,
          amount: amount,
          note: note,
          cashierName: cashierName,
          supervisorName: supervisorName,
          config: config,
          storeName: storeName,
        );
        return await DesktopRawPrinter.printRawBytes(
          printerName: config.name,
          bytes: bytes,
          docName: 'Cash_Slip_${DateTime.now().millisecondsSinceEpoch}',
        );
      } catch (e) {
        return (success: false, message: 'Error cetak slip: $e');
      }
    }

    if (config.connectionType == PrinterConnectionType.network) {
      final ip = config.ipAddress ?? config.address;
      final bytes = await generateCashMovementSlipBytes(
        shiftId: shiftId,
        type: type,
        amount: amount,
        note: note,
        cashierName: cashierName,
        supervisorName: supervisorName,
        config: config,
        storeName: storeName,
      );
      return await sendToNetworkPrinter(
        ipAddress: ip,
        port: config.port,
        bytes: bytes,
      );
    }

    if (config.connectionType == PrinterConnectionType.bluetooth) {
      final connected = await PrintBluetoothThermal.connect(
        macPrinterAddress: config.address,
      );
      if (!connected) {
        return (
          success: false,
          message: 'Gagal menghubungkan ke printer ${config.name}',
        );
      }

      final bytes = await generateCashMovementSlipBytes(
        shiftId: shiftId,
        type: type,
        amount: amount,
        note: note,
        cashierName: cashierName,
        supervisorName: supervisorName,
        config: config,
        storeName: storeName,
      );

      final printSuccess = await _writeBluetoothBytesChunked(bytes);
      if (printSuccess) {
        return (success: true, message: 'Slip kas berhasil dicetak!');
      } else {
        return (success: false, message: 'Gagal mencetak slip Bluetooth!');
      }
    }

    return (success: false, message: 'Tipe koneksi printer tidak didukung');
  }

  /// Eksekusi perintah pembukaan Cash Drawer (Laci Uang)
  Future<({bool success, String message})> openCashDrawer(
    PrinterConfig config,
  ) async {
    if (config.address.isEmpty &&
        (config.ipAddress == null || config.ipAddress!.isEmpty)) {
      return (
        success: false,
        message: 'Printer belum dipilih di Pengaturan Printer!',
      );
    }

    final profile = await _getProfile();
    final paperSize = config.paperSize == PrinterPaperSize.mm58
        ? PaperSize.mm58
        : PaperSize.mm80;
    final generator = Generator(paperSize, profile);

    // Command standar ESC/POS untuk membuka laci (drawer kick)
    List<int> bytes = [];
    bytes += generator.drawer();

    // A. Mode NETWORK (LAN / WiFi Socket TCP Port 9100)
    if (config.connectionType == PrinterConnectionType.network) {
      final ip = config.ipAddress ?? config.address;
      final netResult = await sendToNetworkPrinter(
        ipAddress: ip,
        port: config.port,
        bytes: bytes,
      );
      if (netResult.success) {
        return (success: true, message: 'Laci uang berhasil dibuka (Network)!');
      } else {
        return netResult;
      }
    }

    // B. Mode BLUETOOTH (Mobile)
    if (config.connectionType == PrinterConnectionType.bluetooth) {
      final isBluetoothOn = await isBluetoothEnabled();
      if (!isBluetoothOn) {
        return (
          success: false,
          message: 'Bluetooth perangkat belum dinyalakan!',
        );
      }

      final connected = await connectBluetooth(config.address);
      if (!connected) {
        return (
          success: false,
          message: 'Gagal menghubungkan ke printer Bluetooth ${config.name}',
        );
      }

      final printSuccess = await PrintBluetoothThermal.writeBytes(bytes);
      if (printSuccess) {
        return (
          success: true,
          message: 'Laci uang berhasil dibuka (Bluetooth)!',
        );
      } else {
        return (
          success: false,
          message: 'Gagal mengirim perintah ke printer Bluetooth!',
        );
      }
    }

    // C. Mode SYSTEM (Desktop Print Spooler)
    if (config.connectionType == PrinterConnectionType.system) {
      return await DesktopRawPrinter.printRawBytes(
        printerName: config.name,
        bytes: bytes,
        docName: 'Drawer_Kick',
      );
    }

    return (success: false, message: 'Tipe koneksi printer tidak dikenali.');
  }
}
