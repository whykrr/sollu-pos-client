import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/database/database_provider.dart';
import 'package:sollu_pos_client/core/models/printer_model.dart';
import 'package:sollu_pos_client/core/models/receipt_print_context.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/services/printer_service.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';
import 'package:sollu_pos_client/features/shift/data/shift_repository.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';

final printerServiceProvider = Provider<PrinterService>((ref) {
  return PrinterService();
});

final posPrintServiceProvider = Provider<PosPrintService>((ref) {
  return PosPrintService(ref);
});

/// Facade terpusat (Layer 4) untuk seluruh operasi cetak kasir & laci uang.
/// Mengonsolidasikan resolusi profil outlet, pengaturan struk, cache logo,
/// nama kasir, dan eksekusi cetak ke [PrinterService].
class PosPrintService {
  final Ref _ref;

  PosPrintService(this._ref);

  Future<
      ({
        PrinterConfig effectiveConfig,
        Map<String, dynamic>? outletSetting,
        Map<String, dynamic>? outletProfile,
        Uint8List? logoBytes,
      })> _resolvePayload(
    PrinterConfig baseConfig, {
    String? outletName,
    String? outletAddress,
    String? outletPhone,
  }) async {
    final outletSetting = _ref.read(outletSettingsProvider);
    final outletProfile = _ref.read(outletProfileProvider);

    Uint8List? logoBytes;
    if (ReceiptPrintContext.shouldShowLogo(outletSetting, outletProfile)) {
      final hasExplicitSettingPath =
          outletSetting != null &&
          (outletSetting.containsKey('localLogoPath') ||
              outletSetting.containsKey('local_logo_path'));
      final logoPath = hasExplicitSettingPath
          ? (outletSetting['localLogoPath'] ?? outletSetting['local_logo_path'])
          : (outletProfile?['local_logo_path'] ??
              outletProfile?['localLogoPath']);

      if (logoPath != null && logoPath.toString().isNotEmpty) {
        try {
          final file = File(logoPath.toString());
          if (await file.exists()) {
            logoBytes = await file.readAsBytes();
          }
        } catch (e) {
          debugPrint('Error reading local logo file: $e');
        }
      }
    }

    final ctx = ReceiptPrintContext.resolve(
      config: baseConfig,
      outletSetting: outletSetting,
      outletProfile: outletProfile,
      logoBytes: logoBytes,
      outletName: outletName,
      outletAddress: outletAddress,
      outletPhone: outletPhone,
    );

    return (
      effectiveConfig: ctx.toEffectiveConfig(baseConfig),
      outletSetting: outletSetting,
      outletProfile: outletProfile,
      logoBytes: logoBytes,
    );
  }

  /// Cetak struk transaksi (checkout maupun cetak ulang).
  Future<({bool success, String message})> printTransactionReceipt({
    required String transactionId,
    String? cashierName,
    String? outletName,
    String? outletAddress,
    String? outletPhone,
  }) async {
    final printerConfig = _ref.read(selectedPrinterProvider);
    if (printerConfig == null) {
      return (
        success: false,
        message: 'Printer belum diatur! Silakan pilih printer di Pengaturan.',
      );
    }

    final repository = _ref.read(transactionRepositoryProvider);
    final detail = await repository.getTransactionDetails(transactionId);
    if (detail == null) {
      return (success: false, message: 'Data transaksi tidak ditemukan!');
    }

    final db = _ref.read(databaseProvider);
    String? resolvedCashierName = cashierName?.trim().isNotEmpty == true
        ? cashierName!.trim()
        : null;
    // Prioritaskan kasir yang melayani transaksi (bukan pembuka shift!)
    if (resolvedCashierName == null &&
        detail.transaction.cashierName != null &&
        detail.transaction.cashierName!.trim().isNotEmpty) {
      resolvedCashierName = detail.transaction.cashierName!.trim();
    }
    if (resolvedCashierName == null &&
        detail.transaction.cashierId != null &&
        detail.transaction.cashierId!.isNotEmpty) {
      resolvedCashierName = await _ref.read(
        cashierNameProvider(detail.transaction.cashierId!).future,
      );
    }
    if (resolvedCashierName == null && detail.transaction.shiftId != null) {
      final shift =
          await (db.select(db.shifts)
                ..where((s) => s.id.equals(detail.transaction.shiftId!)))
              .getSingleOrNull();
      if (shift != null) {
        resolvedCashierName = await _ref.read(
          cashierNameProvider(shift.userId).future,
        );
      }
    }
    resolvedCashierName ??=
        _ref.read(activeEmployeeProvider)?['name']?.toString();

    final payload = await _resolvePayload(
      printerConfig,
      outletName: outletName,
      outletAddress: outletAddress,
      outletPhone: outletPhone,
    );

    return _ref.read(printerServiceProvider).printTransactionReceipt(
          detail: detail,
          config: payload.effectiveConfig,
          outletSetting: payload.outletSetting,
          outletProfile: payload.outletProfile,
          logoBytes: payload.logoBytes,
          cashierName: resolvedCashierName,
          outletName: outletName,
          outletAddress: outletAddress,
          outletPhone: outletPhone,
        );
  }

  /// Cetak Laporan Tutup Shift secara terpusat (konsisten dengan profil outlet).
  Future<({bool success, String message})> printShiftReport({
    required ShiftSummary summary,
    String? cashierUserId,
    String? cashierName,
    double? closingCash,
    double? retainedCash,
    double? depositedCash,
    String? closingNote,
    bool hideExpected = false,
  }) async {
    final printerConfig = _ref.read(selectedPrinterProvider);
    if (printerConfig == null) {
      return (
        success: false,
        message: 'Printer belum diatur di Pengaturan!',
      );
    }

    String? resolvedCashierName = cashierName;
    if (resolvedCashierName == null && cashierUserId != null) {
      resolvedCashierName = await _ref.read(
        cashierNameProvider(cashierUserId).future,
      );
    }
    resolvedCashierName ??=
        _ref.read(activeEmployeeProvider)?['name']?.toString();

    final payload = await _resolvePayload(printerConfig);

    return _ref.read(printerServiceProvider).printShiftReport(
          summary: summary,
          config: payload.effectiveConfig,
          outletSetting: payload.outletSetting,
          outletProfile: payload.outletProfile,
          logoBytes: payload.logoBytes,
          cashierName: resolvedCashierName,
          closingCash: closingCash,
          retainedCash: retainedCash,
          depositedCash: depositedCash,
          closingNote: closingNote,
          hideExpected: hideExpected,
        );
  }

  /// Cetak slip bukti kas masuk / keluar secara terpusat.
  Future<({bool success, String message})> printCashMovementSlip({
    required String shiftId,
    required String type,
    required double amount,
    String? note,
    String? cashierName,
    String? supervisorName,
  }) async {
    final printerConfig = _ref.read(selectedPrinterProvider);
    if (printerConfig == null) {
      return (
        success: false,
        message: 'Printer belum diatur! Hubungkan printer di Pengaturan.',
      );
    }

    final resolvedCashierName = cashierName ??
        _ref.read(activeEmployeeProvider)?['name']?.toString() ??
        'Kasir';

    final payload = await _resolvePayload(printerConfig);

    return _ref.read(printerServiceProvider).printCashMovementSlip(
          shiftId: shiftId,
          type: type,
          amount: amount,
          note: note,
          cashierName: resolvedCashierName,
          supervisorName: supervisorName,
          config: payload.effectiveConfig,
          outletSetting: payload.outletSetting,
          outletProfile: payload.outletProfile,
          logoBytes: payload.logoBytes,
        );
  }

  /// Uji cetak struk dari Pengaturan Printer secara terpusat.
  Future<({bool success, String message})> printTestReceipt({
    required PrinterConfig config,
  }) async {
    final payload = await _resolvePayload(config);

    return _ref.read(printerServiceProvider).printTest(
          payload.effectiveConfig,
          outletProfile: payload.outletProfile,
          outletSetting: payload.outletSetting,
          logoBytes: payload.logoBytes,
        );
  }

  /// Pemicu pembukaan laci kasir (Drawer Kick) secara manual.
  Future<({bool success, String message})> openCashDrawer() async {
    final printerConfig = _ref.read(selectedPrinterProvider);
    if (printerConfig == null) {
      return (
        success: false,
        message: 'Printer belum diatur! Hubungkan printer di Pengaturan.',
      );
    }

    if (!printerConfig.openCashDrawer) {
      return (
        success: false,
        message: 'Pengaturan buka laci otomatis sedang nonaktif.',
      );
    }

    return _ref.read(printerServiceProvider).openCashDrawer(printerConfig);
  }
}

/// Helper aksi cetak struk transaksi (mendelegasikan ke [posPrintServiceProvider]).
Future<({bool success, String message})> printTransactionReceiptAction({
  required WidgetRef ref,
  required String transactionId,
  String? cashierName,
  String? outletName,
  String? outletAddress,
  String? outletPhone,
}) {
  return ref.read(posPrintServiceProvider).printTransactionReceipt(
        transactionId: transactionId,
        cashierName: cashierName,
        outletName: outletName,
        outletAddress: outletAddress,
        outletPhone: outletPhone,
      );
}

/// Helper aksi cetak laporan tutup shift (mendelegasikan ke [posPrintServiceProvider]).
Future<({bool success, String message})> printShiftReportAction({
  required WidgetRef ref,
  required ShiftSummary summary,
  String? cashierUserId,
  String? cashierName,
  double? closingCash,
  double? retainedCash,
  double? depositedCash,
  String? closingNote,
  bool hideExpected = false,
}) {
  return ref.read(posPrintServiceProvider).printShiftReport(
        summary: summary,
        cashierUserId: cashierUserId,
        cashierName: cashierName,
        closingCash: closingCash,
        retainedCash: retainedCash,
        depositedCash: depositedCash,
        closingNote: closingNote,
        hideExpected: hideExpected,
      );
}

/// Helper aksi untuk memicu pembukaan laci kasir (Drawer Kick) secara manual.
Future<({bool success, String message})> openCashDrawerAction({
  required WidgetRef ref,
}) {
  return ref.read(posPrintServiceProvider).openCashDrawer();
}

/// Helper aksi untuk mencetak slip bukti kas masuk / keluar termal.
Future<({bool success, String message})> printCashMovementSlipAction({
  required WidgetRef ref,
  required String shiftId,
  required String type,
  required double amount,
  String? note,
  String? cashierName,
  String? supervisorName,
}) {
  return ref.read(posPrintServiceProvider).printCashMovementSlip(
        shiftId: shiftId,
        type: type,
        amount: amount,
        note: note,
        cashierName: cashierName,
        supervisorName: supervisorName,
      );
}

class SelectedPrinterNotifier extends Notifier<PrinterConfig?> {
  static const String _key = 'sollu_saved_printer_config';

  @override
  PrinterConfig? build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final jsonStr = prefs.getString(_key);
    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        return PrinterConfig.fromJson(jsonStr);
      } catch (e) {
        debugPrint('Error parsing saved printer config: $e');
      }
    }
    return null;
  }

  Future<void> savePrinter(PrinterConfig config) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_key, config.toJson());
    state = config;

    // Simpan ukuran kertas ke OutletSettingsService lokal (dedicated on-device)
    try {
      final service = ref.read(outletSettingsServiceProvider);
      final existing = service.getOutletSettings() ?? <String, dynamic>{};
      final paperSizeStr = config.paperSize == PrinterPaperSize.mm80
          ? '80mm'
          : '58mm';
      existing['paperSize'] = paperSizeStr;
      await service.saveOutletSettings(existing);
    } catch (e) {
      debugPrint('Error updating local outlet settings paper size: $e');
    }
  }

  Future<void> updateAutoPrint(bool autoPrint) async {
    try {
      final service = ref.read(outletSettingsServiceProvider);
      await service.saveAutoPrint(autoPrint);
      final existing = service.getOutletSettings();
      if (existing != null) {
        existing['autoPrint'] = autoPrint;
        await service.saveOutletSettings(existing);
      }
    } catch (e) {
      debugPrint('Error updating auto_print locally: $e');
    }
  }

  Future<void> removePrinter() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.remove(_key);
    state = null;
  }

  Future<void> updatePaperSize(PrinterPaperSize size) async {
    if (state != null) {
      final updated = state!.copyWith(paperSize: size);
      await savePrinter(updated);
    }
  }

  Future<void> updateAutoCut(bool autoCut) async {
    if (state != null) {
      final updated = state!.copyWith(autoCut: autoCut);
      await savePrinter(updated);
    }
  }

  Future<void> updateCashDrawer(bool openCashDrawer) async {
    if (state != null) {
      final updated = state!.copyWith(openCashDrawer: openCashDrawer);
      await savePrinter(updated);
    }
  }

  Future<void> updateFeedLines(int feedLines) async {
    if (state != null) {
      final updated = state!.copyWith(feedLines: feedLines.clamp(0, 10));
      await savePrinter(updated);
    }
  }

  Future<void> updateFontType(PrinterFontType fontType) async {
    if (state != null) {
      final updated = state!.copyWith(fontType: fontType);
      await savePrinter(updated);
    }
  }

  Future<void> updateImageMode(PrinterImageMode imageMode) async {
    if (state != null) {
      final updated = state!.copyWith(imageMode: imageMode);
      await savePrinter(updated);
    }
  }

  Future<void> updateNotes({
    String? storeName,
    String? headerNote,
    String? footerNote,
  }) async {
    if (state != null) {
      final updated = state!.copyWith(
        storeName: storeName ?? state!.storeName,
        headerNote: headerNote ?? state!.headerNote,
        footerNote: footerNote ?? state!.footerNote,
      );
      await savePrinter(updated);
    }
  }
}

final selectedPrinterProvider =
    NotifierProvider<SelectedPrinterNotifier, PrinterConfig?>(
      SelectedPrinterNotifier.new,
    );

class AvailablePrintersNotifier
    extends AsyncNotifier<List<DiscoveredPrinterInfo>> {
  @override
  Future<List<DiscoveredPrinterInfo>> build() async {
    return _fetchDevices();
  }

  Future<List<DiscoveredPrinterInfo>> _fetchDevices() async {
    final service = ref.read(printerServiceProvider);
    return await service.getAvailablePrinters();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _fetchDevices());
  }
}

final availablePrintersProvider =
    AsyncNotifierProvider<
      AvailablePrintersNotifier,
      List<DiscoveredPrinterInfo>
    >(AvailablePrintersNotifier.new);

/// Helper aksi untuk menjalankan Live Setup Test Print dengan konteks toko riil.
Future<({bool success, String message})> printTestReceiptAction({
  required WidgetRef ref,
  required PrinterConfig config,
}) {
  return ref.read(posPrintServiceProvider).printTestReceipt(config: config);
}
