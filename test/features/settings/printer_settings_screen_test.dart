import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sollu_pos_client/core/models/printer_model.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/pages/printer_settings_screen.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/printer_provider.dart';

class _FakeAvailablePrintersNotifier extends AvailablePrintersNotifier {
  final List<DiscoveredPrinterInfo> _devices;

  _FakeAvailablePrintersNotifier(this._devices);

  @override
  Future<List<DiscoveredPrinterInfo>> build() async => _devices;
}

void main() {
  testWidgets(
    'PrinterSettingsScreen uses non-technical SaaS/ERP wording and collapsible advanced settings',
    (tester) async {
      const savedPrinter = PrinterConfig(
        name: 'Epson TM-T82',
        address: 'USB001',
        connectionType: PrinterConnectionType.system,
        paperSize: PrinterPaperSize.mm80,
      );

      SharedPreferences.setMockInitialValues({
        'sollu_saved_printer_config': savedPrinter.toJson(),
      });
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            availablePrintersProvider.overrideWith(
              () => _FakeAvailablePrintersNotifier([
                const DiscoveredPrinterInfo(
                  name: 'Epson TM-T82',
                  address: 'USB001',
                  connectionType: PrinterConnectionType.system,
                  isDefault: true,
                ),
              ]),
            ),
          ],
          child: const MaterialApp(
            home: PrinterSettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Main status & primary settings visible
      expect(find.text('Pengaturan Printer'), findsOneWidget);
      expect(find.text('Printer Terhubung'), findsOneWidget);
      expect(find.text('Epson TM-T82'), findsWidgets);
      expect(find.text('Uji Cetak'), findsOneWidget);
      expect(find.text('Pengaturan Cetak'), findsOneWidget);
      expect(find.text('Ukuran Kertas'), findsOneWidget);
      expect(find.text('Cetak Struk Otomatis'), findsOneWidget);
      expect(find.text('Potong Kertas Otomatis'), findsOneWidget);
      expect(find.text('Buka Laci Kasir Otomatis'), findsOneWidget);
      expect(find.text('Utama'), findsOneWidget);

      // Technical jargon must NOT appear anywhere
      expect(find.textContaining('PHP Native'), findsNothing);
      expect(find.textContaining('GS v 0'), findsNothing);
      expect(find.textContaining('ESC *'), findsNothing);
      expect(find.textContaining('Chars'), findsNothing);
      expect(find.textContaining('Default OS'), findsNothing);

      // Advanced settings collapsed by default
      expect(find.text('Pengaturan Lanjutan'), findsOneWidget);
      expect(find.text('Ukuran Teks Struk'), findsNothing);
      expect(find.text('Kualitas Cetak Logo'), findsNothing);
      expect(find.text('Spasi Akhir Struk'), findsNothing);

      // Expand Pengaturan Lanjutan
      await tester.ensureVisible(find.text('Pengaturan Lanjutan'));
      await tester.tap(find.text('Pengaturan Lanjutan'));
      await tester.pumpAndSettle();

      expect(find.text('Ukuran Teks Struk'), findsOneWidget);
      expect(find.text('Teks Normal'), findsOneWidget);
      expect(find.text('Teks Ringkas'), findsOneWidget);
      expect(find.text('Kualitas Cetak Logo'), findsOneWidget);
      expect(find.text('Kualitas Tinggi'), findsOneWidget);
      expect(find.text('Mode Kompatibel'), findsOneWidget);
      expect(find.text('Spasi Akhir Struk'), findsOneWidget);
      expect(find.byType(Slider), findsNothing);

      // Switch to Printer Jaringan tab
      await tester.ensureVisible(find.text('Printer Jaringan'));
      await tester.tap(find.text('Printer Jaringan'));
      await tester.pumpAndSettle();

      expect(find.text('Alamat IP Printer'), findsOneWidget);
      expect(find.text('Uji Koneksi'), findsOneWidget);
      expect(find.text('Simpan & Gunakan'), findsOneWidget);
    },
  );

  testWidgets(
    'PrinterSettingsScreen displays active receipt logo status card for outlet override and business fallback',
    (tester) async {
      late Directory tempDir;
      late File logoFile;
      await tester.runAsync(() async {
        tempDir = await Directory.systemTemp.createTemp(
          'sollu_printer_logo_card_test',
        );
        final logoImg = img.Image(width: 24, height: 24);
        img.fill(logoImg, color: img.ColorRgb8(20, 40, 80));
        logoFile = File('${tempDir.path}/outlet_logo.png');
        await logoFile.writeAsBytes(img.encodePng(logoImg));
      });
      addTearDown(() async {
        await tester.runAsync(() async {
          if (await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });
      });

      SharedPreferences.setMockInitialValues({
        'outlet_settings': jsonEncode({
          'showLogo': true,
          'logoSource': 'outlet',
          'resolvedLogoSource': 'outlet',
          'localLogoPath': logoFile.path,
        }),
      });
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            availablePrintersProvider.overrideWith(
              () => _FakeAvailablePrintersNotifier(const []),
            ),
          ],
          child: const MaterialApp(
            home: PrinterSettingsScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Logo Struk Kasir'), findsOneWidget);
      expect(find.text('Logo Outlet'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
    },
  );
}
