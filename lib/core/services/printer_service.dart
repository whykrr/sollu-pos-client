import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:printing/printing.dart';

import 'package:sollu_pos_client/core/models/printer_model.dart';
import 'package:sollu_pos_client/core/models/receipt_print_context.dart';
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

  Future<void> _appendLogoIfEnabled({
    required EscPosReceiptBuilder builder,
    required PrinterConfig config,
    required ReceiptPrintContext ctx,
  }) async {
    if (!ctx.showLogo || ctx.logoBytes == null) {
      return;
    }
    try {
      final paperWidthDots =
          config.paperSize == PrinterPaperSize.mm58 ? 384 : 576;
      final resized = await _getProcessedLogo(ctx.logoBytes!, paperWidthDots);
      if (resized != null) {
        builder.image(resized, mode: config.imageMode);
        builder.feed(1);
      }
    } catch (e) {
      debugPrint('Error rasterizing logo for ESC/POS: $e');
    }
  }

  /// Header toko terpusat untuk seluruh output cetak (Uji Cetak, Struk Transaksi,
  /// Laporan Tutup Shift, dan Slip Kas Masuk/Keluar).
  Future<void> _appendStoreHeader({
    required EscPosReceiptBuilder builder,
    required PrinterConfig config,
    required ReceiptPrintContext ctx,
    bool includeLogo = true,
    bool includeHeaderNote = true,
  }) async {
    if (includeLogo) {
      await _appendLogoIfEnabled(builder: builder, config: config, ctx: ctx);
    }

    builder.text(
      ctx.storeName,
      align: PosAlign.center,
      bold: true,
      font: PrinterFontType.fontA,
    );

    if (ctx.showAddress && ctx.address != null) {
      builder.text(ctx.address!, align: PosAlign.center);
    }
    if (ctx.showPhone && ctx.phone != null) {
      builder.text('Telp: ${ctx.phone}', align: PosAlign.center);
    }
    if (ctx.showEmail && ctx.email != null) {
      builder.text('Email: ${ctx.email}', align: PosAlign.center);
    }
    if (includeHeaderNote && ctx.headerNote != null) {
      builder.text(ctx.headerNote!, align: PosAlign.center);
    }

    builder.hr();
  }

  /// Footer promosi & QR Code (khusus Struk Transaksi).
  void _appendTransactionFooter(
    EscPosReceiptBuilder builder,
    ReceiptPrintContext ctx,
    String transactionNumber,
  ) {
    if (ctx.footerNote != null) {
      builder.text(ctx.footerNote!, align: PosAlign.center);
    }
    if (ctx.socialMediaInfo != null) {
      builder.text(ctx.socialMediaInfo!, align: PosAlign.center);
    }
    if (ctx.wifiInfo != null) {
      builder.text('WiFi: ${ctx.wifiInfo}', align: PosAlign.center);
    }
    if (ctx.showQrCode) {
      builder.feed(1);
      builder.qrCode(transactionNumber, size: QRSize.size4);
      builder.text('Scan untuk detail transaksi', align: PosAlign.center);
    }
  }

  /// Penutup kertas terpusat: feed baris akhir, auto-cut, dan opsional drawer kick.
  void _appendReceiptEnding(
    EscPosReceiptBuilder builder,
    PrinterConfig config, {
    bool triggerDrawer = false,
  }) {
    builder.feed(config.feedLines);
    if (config.autoCut) {
      builder.cut();
    }
    if (triggerDrawer && config.openCashDrawer) {
      builder.drawer();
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
        final statuses = await [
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

  /// Single Transport Dispatcher (Layer 3):
  /// Mengirim byte ESC/POS ke printer System Spooler, Network TCP, atau Bluetooth.
  Future<({bool success, String message})> _dispatchBytes({
    required PrinterConfig config,
    required Future<List<int>> Function() buildBytes,
    required String docName,
    String emptyAddressMessage = 'Printer belum dipilih di Pengaturan Printer!',
    String systemErrorPrefix = 'Error cetak',
    String? networkSuccessMessage,
    String bluetoothSuccessMessage = 'Struk berhasil dicetak!',
    String bluetoothFailMessage = 'Gagal mencetak ke printer Bluetooth!',
  }) async {
    if (config.address.isEmpty &&
        (config.ipAddress == null || config.ipAddress!.isEmpty)) {
      return (success: false, message: emptyAddressMessage);
    }

    // A. Mode SYSTEM (Windows / macOS / Linux Print Spooler)
    if (config.connectionType == PrinterConnectionType.system) {
      try {
        final bytes = await buildBytes();
        return await DesktopRawPrinter.printRawBytes(
          printerName: config.name,
          bytes: bytes,
          docName: docName,
        );
      } catch (e) {
        debugPrint('Error printing on desktop OS ($docName): $e');
        return (success: false, message: '$systemErrorPrefix: $e');
      }
    }

    // B. Mode NETWORK (LAN / WiFi Socket TCP Port 9100)
    if (config.connectionType == PrinterConnectionType.network) {
      try {
        final ip = config.ipAddress ?? config.address;
        final bytes = await buildBytes();
        final netResult = await sendToNetworkPrinter(
          ipAddress: ip,
          port: config.port,
          bytes: bytes,
        );
        if (netResult.success && networkSuccessMessage != null) {
          return (success: true, message: networkSuccessMessage);
        }
        return netResult;
      } catch (e) {
        debugPrint('Error printing on network printer ($docName): $e');
        return (success: false, message: '$systemErrorPrefix: $e');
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

    try {
      final bytes = await buildBytes();
      final printSuccess = await _writeBluetoothBytesChunked(bytes);
      if (printSuccess) {
        return (success: true, message: bluetoothSuccessMessage);
      }
      return (success: false, message: bluetoothFailMessage);
    } catch (e) {
      debugPrint('Error printing on bluetooth ($docName): $e');
      return (success: false, message: '$systemErrorPrefix: $e');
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
    final ctx = ReceiptPrintContext.resolve(
      config: config,
      outletProfile: outletProfile,
      outletSetting: outletSetting,
      logoBytes: logoBytes,
    );

    // 1. Banner Test Print
    builder.text(
      '*** TEST PRINT / UJI STRUK ***',
      align: PosAlign.center,
      bold: true,
      linesAfter: 1,
    );

    // 2. Header Toko Terpusat
    await _appendStoreHeader(
      builder: builder,
      config: config,
      ctx: ctx,
      includeLogo: true,
      includeHeaderNote: true,
    );

    // 3. Metadata Transaksi Simulasi
    builder.text('No: TRX/2026.08.14/OUT.POS/0001', bold: true);
    builder.columns(
      DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now()),
      'Walk In',
    );
    _appendPairOrStack(builder, 'Kasir: Kasir Uji Coba', 'Pelanggan: Tamu');

    builder.hr();

    // 4. Item Belanja Simulasi
    builder.text('Kopi Susu Aren (Reguler)');
    builder.columns('2 x Rp 25.000', 'Rp 50.000');
    builder.text('  + Less Sugar, Extra Shot');

    builder.text('Croissant Butter Pastry');
    builder.columns('1 x Rp 28.000', 'Rp 28.000');

    builder.hr();

    // 5. Kalkulasi Pajak & Service Charge Riil
    const double subtotal = 78000;
    final double taxPct = ctx.taxPercentage ?? 11.0;
    final double servicePct = ctx.serviceChargePercentage ?? 5.0;
    final bool taxIncluded = ctx.taxIncluded;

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
    builder.columns(
      'TOTAL',
      CurrencyFormatter.format(totalAmount.toInt()),
      bold: true,
    );
    builder.columns('Tunai (Pas)', CurrencyFormatter.format(totalAmount.toInt()));
    builder.columns('Kembalian', 'Rp 0');

    // 6. Footer Notes Riil
    builder.text(
      ctx.footerNote ?? 'Terima kasih atas kunjungan Anda!',
      align: PosAlign.center,
    );

    builder.hr();

    // 7. Diagnostik Teknis Hardware
    builder.text(
      'DIAGNOSTIK HARDWARE PRINTER:',
      align: PosAlign.center,
      bold: true,
    );
    builder.text('Lebar Kertas: ${config.paperSize.label}', align: PosAlign.center);
    builder.text(
      'Tipe Koneksi: ${config.connectionType.label}',
      align: PosAlign.center,
    );
    builder.text('Font: ${config.fontType.label}', align: PosAlign.center);
    builder.text('Jeda Kertas: ${config.feedLines} baris', align: PosAlign.center);
    builder.text(
      'Waktu Uji: ${DateFormat('dd/MM/yyyy HH:mm:ss').format(DateTime.now())}',
      align: PosAlign.center,
    );

    _appendReceiptEnding(builder, config, triggerDrawer: true);
    return builder.build();
  }

  /// Menghasilkan byte untuk Struk Transaksi
  Future<List<int>> generateTransactionReceiptBytes({
    required TransactionDetailData detail,
    required PrinterConfig config,
    Map<String, dynamic>? outletSetting,
    Map<String, dynamic>? outletProfile,
    Uint8List? logoBytes,
    String? cashierName,
    String? outletName,
    String? outletAddress,
    String? outletPhone,
    String? outletEmail,
  }) async {
    final builder = await _createBuilder(config);
    final ctx = ReceiptPrintContext.resolve(
      config: config,
      outletSetting: outletSetting,
      outletProfile: outletProfile,
      logoBytes: logoBytes,
      outletName: outletName,
      outletAddress: outletAddress,
      outletPhone: outletPhone,
      outletEmail: outletEmail,
    );

    // 1. Header Toko Terpusat
    await _appendStoreHeader(
      builder: builder,
      config: config,
      ctx: ctx,
      includeLogo: true,
      includeHeaderNote: true,
    );

    // 2. Meta Info
    final tx = detail.transaction;
    builder.text('No: ${tx.transactionNumber.trim()}', bold: true);

    String orderTypeText = '';
    if (ctx.showOrderType) {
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

    final cashierText =
        (ctx.showCashierName && cashierName != null && cashierName.isNotEmpty)
            ? 'Kasir: $cashierName'
            : '';
    final customerText = (ctx.showCustomerName && detail.customer != null)
        ? 'Pelanggan: ${detail.customer!.name}'
        : '';

    _appendPairOrStack(builder, cashierText, customerText);

    builder.hr();

    // 3. Item List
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

      if (ctx.showModifiers) {
        final modifiers = detail.modifiersByItemId[item.id] ?? [];
        if (modifiers.isNotEmpty) {
          final modsText = modifiers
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

      if (ctx.showItemNotes &&
          item.notes != null &&
          item.notes!.isNotEmpty) {
        builder.text('  * ${item.notes}');
      }

      if (item.discountAmount > 0) {
        builder.columns(
          '  Diskon Item',
          '-${CurrencyFormatter.format(item.discountAmount.toInt())}',
        );
      }
    }

    builder.hr();

    // 4. Financial Calculation
    builder.columns('Subtotal', CurrencyFormatter.format(tx.subtotal.toInt()));

    if (tx.discountAmount > 0) {
      builder.columns(
        'Diskon',
        '-${CurrencyFormatter.format(tx.discountAmount.toInt())}',
      );
    }

    if (ctx.showTaxDetail && tx.taxAmount > 0) {
      builder.columns(
        ctx.taxIncluded ? 'Pajak Inklusif' : 'Pajak (PB1/PPN)',
        CurrencyFormatter.format(tx.taxAmount.toInt()),
      );
    }

    if (ctx.showServiceCharge && tx.serviceChargeAmount > 0) {
      builder.columns(
        'Service Charge',
        CurrencyFormatter.format(tx.serviceChargeAmount.toInt()),
      );
    }

    builder.hr();

    // 5. Total & Pembayaran
    builder.columns(
      'TOTAL',
      CurrencyFormatter.format(tx.total.toInt()),
      bold: true,
    );

    if (detail.payments.isNotEmpty) {
      final methodMap = {
        for (final m in detail.paymentMethods) m.id: m,
      };
      double totalChange = 0.0;

      for (final payment in detail.payments) {
        final matchedMethod = payment.paymentMethodId != null
            ? methodMap[payment.paymentMethodId!]
            : null;
        final methodName =
            matchedMethod?.name ?? detail.paymentMethod?.name ?? 'Tunai';
        builder.columns(
          methodName,
          CurrencyFormatter.format(payment.amount.toInt()),
        );
        final refCode = payment.paymentReference?.trim();
        if (refCode != null && refCode.isNotEmpty) {
          builder.text('  Ref: $refCode');
        }
        totalChange += payment.changeAmount;
      }

      if (totalChange > 0) {
        builder.columns(
          'Kembalian',
          CurrencyFormatter.format(totalChange.toInt()),
        );
      }
    }

    final bool shouldTriggerDrawer = detail.paymentMethods.isNotEmpty
        ? detail.paymentMethods.any((m) => m.openCashDrawer)
        : (detail.paymentMethod?.openCashDrawer ?? true);

    // 6. Footer & Penutup
    _appendTransactionFooter(builder, ctx, tx.transactionNumber);
    _appendReceiptEnding(builder, config, triggerDrawer: shouldTriggerDrawer);
    return builder.build();
  }

  /// Menghasilkan byte untuk cetak Laporan Tutup Shift
  Future<List<int>> generateShiftReportBytes({
    required ShiftSummary summary,
    required PrinterConfig config,
    Map<String, dynamic>? outletSetting,
    Map<String, dynamic>? outletProfile,
    Uint8List? logoBytes,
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

    // 2. Rincian Laporan Finansial
    builder.columns(
      'Modal Awal',
      CurrencyFormatter.format(summary.openingCash.toInt()),
    );

    builder.feed(1);
    builder.text('Pemasukan per Metode:', bold: true);

    for (final entry in summary.salesByPaymentMethod.entries) {
      builder.columns(
        '- ${entry.key}',
        CurrencyFormatter.format(entry.value.toInt()),
      );
    }

    builder.columns(
      'Total Tunai',
      CurrencyFormatter.format(summary.cashSales.toInt()),
    );
    builder.columns(
      'Total Non-Tunai',
      CurrencyFormatter.format(summary.nonCashSales.toInt()),
    );
    builder.columns(
      'Total Penjualan',
      CurrencyFormatter.format(summary.totalSales.toInt()),
      bold: true,
    );

    builder.feed(1);
    builder.columns(
      'Kas Masuk',
      '+${CurrencyFormatter.format(summary.cashIn.toInt())}',
    );
    builder.columns(
      'Kas Keluar',
      '-${CurrencyFormatter.format(summary.cashOut.toInt())}',
    );

    // 3. Rincian Log Kas Masuk / Keluar per Item
    if (summary.cashLogs.isNotEmpty) {
      builder.feed(1);
      builder.text('Rincian Kas Masuk/Keluar:', bold: true);
      for (final log in summary.cashLogs) {
        final isCashIn = log.type == 'cash_in';
        final timeStr = DateFormat('HH:mm').format(log.createdAt.toLocal());
        final typeTag = isCashIn ? '[+] Masuk' : '[-] Keluar';
        final amountStr = isCashIn
            ? '+${CurrencyFormatter.format(log.amount.toInt())}'
            : '-${CurrencyFormatter.format(log.amount.toInt())}';
        builder.columns('$typeTag $timeStr', amountStr);
        final trimmedNote = log.note?.trim();
        if (trimmedNote != null && trimmedNote.isNotEmpty) {
          builder.text('  * $trimmedNote');
        }
      }
    }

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

    _appendReceiptEnding(builder, config);
    return builder.build();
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
    Map<String, dynamic>? outletSetting,
    Map<String, dynamic>? outletProfile,
    Uint8List? logoBytes,
    String? outletAddress,
    String? outletPhone,
    String? outletEmail,
  }) async {
    final builder = await _createBuilder(config);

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

    if (cashierName != null && cashierName.isNotEmpty) {
      builder.columns('Kasir:', cashierName);
    }

    if (supervisorName != null && supervisorName.isNotEmpty) {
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

    _appendReceiptEnding(builder, config);
    return builder.build();
  }

  /// Eksekusi Test Print Multiplatform (Bluetooth, System Spooler OS, atau Network TCP)
  Future<({bool success, String message})> printTest(
    PrinterConfig config, {
    Map<String, dynamic>? outletProfile,
    Map<String, dynamic>? outletSetting,
    Uint8List? logoBytes,
  }) {
    return _dispatchBytes(
      config: config,
      docName: 'Test_Receipt_${config.name}',
      emptyAddressMessage: 'Alamat / Identitas printer tidak valid!',
      systemErrorPrefix: 'Error cetak desktop',
      bluetoothSuccessMessage: 'Uji cetak Bluetooth berhasil!',
      bluetoothFailMessage: 'Gagal mengirim data ke printer Bluetooth!',
      buildBytes: () => generateTestReceiptBytes(
        config,
        outletProfile: outletProfile,
        outletSetting: outletSetting,
        logoBytes: logoBytes,
      ),
    );
  }

  /// Eksekusi Cetak Struk Transaksi Multiplatform
  Future<({bool success, String message})> printTransactionReceipt({
    required TransactionDetailData detail,
    required PrinterConfig config,
    Map<String, dynamic>? outletSetting,
    Map<String, dynamic>? outletProfile,
    Uint8List? logoBytes,
    String? cashierName,
    String? outletName,
    String? outletAddress,
    String? outletPhone,
    String? outletEmail,
  }) {
    return _dispatchBytes(
      config: config,
      docName: 'Struk_${detail.transaction.transactionNumber}',
      systemErrorPrefix: 'Error cetak struk',
      networkSuccessMessage: 'Struk berhasil dicetak ke printer jaringan!',
      bluetoothSuccessMessage: 'Struk berhasil dicetak!',
      bluetoothFailMessage: 'Gagal mencetak struk Bluetooth!',
      buildBytes: () => generateTransactionReceiptBytes(
        detail: detail,
        config: config,
        outletSetting: outletSetting,
        outletProfile: outletProfile,
        logoBytes: logoBytes,
        cashierName: cashierName,
        outletName: outletName,
        outletAddress: outletAddress,
        outletPhone: outletPhone,
        outletEmail: outletEmail,
      ),
    );
  }

  /// Eksekusi Cetak Laporan Tutup Shift
  Future<({bool success, String message})> printShiftReport({
    required ShiftSummary summary,
    required PrinterConfig config,
    Map<String, dynamic>? outletSetting,
    Map<String, dynamic>? outletProfile,
    Uint8List? logoBytes,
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
  }) {
    return _dispatchBytes(
      config: config,
      docName: 'Shift_Report_${DateTime.now().millisecondsSinceEpoch}',
      systemErrorPrefix: 'Error cetak laporan',
      networkSuccessMessage: 'Laporan berhasil dicetak ke printer jaringan!',
      bluetoothSuccessMessage: 'Laporan shift berhasil dicetak!',
      bluetoothFailMessage: 'Gagal mencetak laporan Bluetooth!',
      buildBytes: () => generateShiftReportBytes(
        summary: summary,
        config: config,
        outletSetting: outletSetting,
        outletProfile: outletProfile,
        logoBytes: logoBytes,
        cashierName: cashierName,
        outletName: outletName,
        outletAddress: outletAddress,
        outletPhone: outletPhone,
        outletEmail: outletEmail,
        closingCash: closingCash,
        retainedCash: retainedCash,
        depositedCash: depositedCash,
        closingNote: closingNote,
        hideExpected: hideExpected,
      ),
    );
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
    Map<String, dynamic>? outletSetting,
    Map<String, dynamic>? outletProfile,
    Uint8List? logoBytes,
    String? outletAddress,
    String? outletPhone,
    String? outletEmail,
  }) {
    return _dispatchBytes(
      config: config,
      docName: 'Cash_Slip_${DateTime.now().millisecondsSinceEpoch}',
      systemErrorPrefix: 'Error cetak slip',
      bluetoothSuccessMessage: 'Slip kas berhasil dicetak!',
      bluetoothFailMessage: 'Gagal mencetak slip Bluetooth!',
      buildBytes: () => generateCashMovementSlipBytes(
        shiftId: shiftId,
        type: type,
        amount: amount,
        note: note,
        cashierName: cashierName,
        supervisorName: supervisorName,
        config: config,
        storeName: storeName,
        outletSetting: outletSetting,
        outletProfile: outletProfile,
        logoBytes: logoBytes,
        outletAddress: outletAddress,
        outletPhone: outletPhone,
        outletEmail: outletEmail,
      ),
    );
  }

  /// Eksekusi perintah pembukaan Cash Drawer (Laci Uang)
  Future<({bool success, String message})> openCashDrawer(
    PrinterConfig config,
  ) {
    // Pin 2 kick: ESC p 0 25 250
    const drawerBytes = [0x1B, 0x70, 0x00, 0x19, 0xFA];
    return _dispatchBytes(
      config: config,
      docName: 'Drawer_Kick',
      systemErrorPrefix: 'Error membuka laci uang',
      networkSuccessMessage: 'Laci uang berhasil dibuka (Network)!',
      bluetoothSuccessMessage: 'Laci uang berhasil dibuka (Bluetooth)!',
      bluetoothFailMessage: 'Gagal mengirim perintah ke printer Bluetooth!',
      buildBytes: () async => drawerBytes,
    );
  }
}
