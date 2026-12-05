import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sollu_pos_client/core/models/printer_model.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/services/secure_storage_service.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/auth/providers/auth_provider.dart'
    show secureStorageProvider;
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_mode_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/pages/settings_screen.dart';

class _FixedActiveEmployeeNotifier extends ActiveEmployeeNotifier {
  final Map<String, dynamic>? _employee;

  _FixedActiveEmployeeNotifier(this._employee);

  @override
  Map<String, dynamic>? build() => _employee;
}

class _FakeSecureStorageService extends Fake implements SecureStorageService {
  @override
  Future<String?> getToken() async => 'tok-test-123';

  @override
  Future<String?> getDeviceUuid() async => 'dev-uuid-123';

  @override
  Future<String?> getHardwareSignature() async => 'sig-abc-123';
}

void main() {
  setUp(() {
    dotenv.testLoad(mergeWith: {
      'APP_NAME': 'Sollu POS',
      'APP_VERSION': '1.0.0',
    });
  });

  testWidgets(
    'SettingsScreen applies centered layout, non-technical wording, and collapsible advanced disclosure',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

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
            secureStorageProvider.overrideWithValue(_FakeSecureStorageService()),
            activeEmployeeProvider.overrideWith(
              () => _FixedActiveEmployeeNotifier({
                'id': 'u-1',
                'name': 'Budi',
                'role': 'Supervisor',
                'permissions': ['setting.device'],
              }),
            ),
          ],
          child: const MaterialApp(
            home: SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Centered maxWidth: 720 constraint exists
      final constrained = tester.widgetList<ConstrainedBox>(
        find.byType(ConstrainedBox),
      );
      expect(
        constrained.any((box) => box.constraints.maxWidth == 720),
        isTrue,
      );

      // Main visible sections & SaaS/ERP wording
      expect(find.text('Pengaturan'), findsOneWidget);
      expect(find.text('Operasional Utama'), findsOneWidget);
      expect(find.text('Sinkronisasi Data'), findsOneWidget);
      expect(find.text('Pengaturan Printer'), findsOneWidget);
      expect(find.text('Epson TM-T82 • 80 mm'), findsOneWidget);
      expect(find.text('Ubah PIN'), findsOneWidget);
      expect(find.text('Akun aktif: Budi (Supervisor)'), findsOneWidget);

      expect(find.text('Tampilan Kasir'), findsOneWidget);
      expect(find.text('Kasir Cepat'), findsOneWidget);
      expect(find.text('Layar Sentuh'), findsOneWidget);

      expect(find.text('Sistem & Perangkat'), findsOneWidget);
      expect(find.text('Versi Aplikasi'), findsOneWidget);

      // Jargon must not appear anywhere
      expect(find.textContaining('Fast Retail'), findsNothing);
      expect(find.textContaining('Visual Touch'), findsNothing);
      expect(find.textContaining('jendela OS'), findsNothing);
      expect(find.textContaining('Sanctum'), findsNothing);
      expect(find.textContaining('Device UUID'), findsNothing);
      expect(find.textContaining('Hardware Signature'), findsNothing);
      expect(find.textContaining('Cloudflare R2'), findsNothing);
      expect(find.textContaining('API'), findsNothing);

      // Progressive disclosure: both Pengaturan Lanjutan sections collapsed by default
      expect(find.text('Pengaturan Lanjutan'), findsNWidgets(2));
      expect(find.text('Tampilan Katalog Produk'), findsNothing);
      expect(find.text('Informasi Perangkat'), findsNothing);
      expect(find.text('Putuskan Perangkat dari Outlet'), findsNothing);

      // Expand Tampilan Kasir -> Pengaturan Lanjutan
      await tester.ensureVisible(find.text('Pengaturan Lanjutan').first);
      await tester.tap(find.text('Pengaturan Lanjutan').first);
      await tester.pumpAndSettle();

      expect(find.text('Tampilan Katalog Produk'), findsOneWidget);
      expect(find.text('Per Produk'), findsOneWidget);
      expect(find.text('Per Varian'), findsOneWidget);

      // Switch POS mode to Layar Sentuh and catalog mode to Per Produk
      await tester.ensureVisible(find.text('Layar Sentuh'));
      await tester.tap(find.text('Layar Sentuh'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Per Produk'));
      await tester.tap(find.text('Per Produk'));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SettingsScreen)),
      );
      expect(container.read(posModeProvider), PosMode.visualTouch);
      expect(container.read(posDisplayModeProvider), 'product');

      // Expand Sistem & Perangkat -> Pengaturan Lanjutan
      await tester.ensureVisible(find.text('Pengaturan Lanjutan').last);
      await tester.tap(find.text('Pengaturan Lanjutan').last);
      await tester.pumpAndSettle();

      expect(find.text('Informasi Perangkat'), findsOneWidget);
      expect(find.text('Putuskan Perangkat dari Outlet'), findsOneWidget);

      // Open Informasi Perangkat dialog and verify non-technical labels
      await tester.ensureVisible(find.text('Informasi Perangkat'));
      await tester.tap(find.text('Informasi Perangkat'));
      await tester.pumpAndSettle();

      expect(find.text('Identitas Perangkat'), findsOneWidget);
      expect(find.text('Kode Pengenal Perangkat'), findsOneWidget);
      expect(find.text('Kode Akses Outlet'), findsOneWidget);
      expect(find.textContaining('Sanctum'), findsNothing);
      expect(find.textContaining('UUID'), findsNothing);
      expect(find.textContaining('SHA-256'), findsNothing);
    },
  );
}
