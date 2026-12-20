import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/models/printer_model.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/services/device_info_service.dart';
import 'package:sollu_pos_client/core/services/secure_storage_service.dart';
import 'package:sollu_pos_client/core/services/storage_paths_service.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/features/auth/data/auth_repository.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/auth/providers/auth_provider.dart'
    show AuthNotifier, AuthState, authNotifierProvider, secureStorageProvider;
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

class _FixedSyncStatusNotifier extends SyncStatusNotifier {
  final SyncStatusState _initial;

  _FixedSyncStatusNotifier(this._initial);

  @override
  SyncStatusState build() => _initial;
}

class _SpyAuthNotifier extends AuthNotifier {
  bool forceResetCalled = false;

  @override
  AuthState build() => AuthState.authenticated;

  @override
  Future<void> forceResetAllLocalData() async {
    forceResetCalled = true;
    state = AuthState.unauthenticated;
  }
}

class _RecordingSecureStorageService extends Fake implements SecureStorageService {
  bool cleared = false;

  @override
  Future<void> clearAll() async {
    cleared = true;
  }
}

class _FakeDioClient implements DioClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDeviceInfoService extends Fake implements DeviceInfoService {}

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
            syncStatusProvider.overrideWith(
              () => _FixedSyncStatusNotifier(
                SyncStatusState(
                  isOnline: true,
                  lastSuccessSyncAt: DateTime.now(),
                ),
              ),
            ),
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
      expect(find.text('Terakhir: Baru saja'), findsOneWidget);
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
      // Putuskan Perangkat tidak lagi ada di Sistem & Perangkat biasa (hanya di Mode Developer)
      expect(find.text('Putuskan Perangkat dari Outlet'), findsNothing);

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

  testWidgets(
    'Tapping Versi Aplikasi 7 times unlocks Developer Mode showing storage paths and toggle hides it',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      dotenv.testLoad(mergeWith: {
        'APP_NAME': 'Sollu POS',
        'APP_PUBLISHER': 'PT Sollu Maju',
        'APP_VERSION': '1.2.5',
      });

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      const fakePaths = [
        StoragePathItem(
          id: 'install_dir',
          label: 'Folder Instalasi Aplikasi',
          description: 'Lokasi executable sollu_pos_app.exe',
          path: r'C:\Users\Kasir\AppData\Local\Programs\SolluPOS',
          isFile: false,
          exists: true,
        ),
        StoragePathItem(
          id: 'sqlite_db',
          label: 'Database Lokal (SQLite)',
          description: 'Penyimpanan transaksi offline',
          path: r'C:\Users\Kasir\Documents\sollu_pos.sqlite',
          isFile: true,
          exists: true,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            secureStorageProvider.overrideWithValue(_FakeSecureStorageService()),
            quarantinedOutboxCountProvider.overrideWith((ref) => Stream.value(0)),
            activeEmployeeProvider.overrideWith(
              () => _FixedActiveEmployeeNotifier({
                'id': 'u-1',
                'name': 'Budi',
                'role': 'Supervisor',
                'permissions': ['setting.device'],
              }),
            ),
            storagePathsProvider.overrideWith((ref) async => fakePaths),
          ],
          child: const MaterialApp(
            home: SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sollu POS • PT Sollu Maju'), findsOneWidget);
      expect(find.text('Mode Developer'), findsNothing);

      final versionTile = find.byKey(const Key('settings_app_version_tile'));
      await tester.ensureVisible(versionTile);
      for (var i = 0; i < 7; i++) {
        await tester.tap(versionTile);
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();

      expect(find.text('Mode Developer'), findsOneWidget);
      expect(find.text('PT Sollu Maju'), findsOneWidget);
      expect(
        find.text(r'C:\Users\Kasir\AppData\Local\Programs\SolluPOS'),
        findsOneWidget,
      );
      expect(
        find.text(r'C:\Users\Kasir\Documents\sollu_pos.sqlite'),
        findsOneWidget,
      );

      final devSwitch = find.byKey(const Key('developer_mode_switch'));
      await tester.ensureVisible(devSwitch);
      await tester.tap(devSwitch);
      await tester.pumpAndSettle();

      expect(find.text('Mode Developer'), findsNothing);
    },
  );

  testWidgets(
    'Force Clear Local Data only appears in Developer Mode and requires confirmation checkbox before executing',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final spyAuth = _SpyAuthNotifier();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            secureStorageProvider.overrideWithValue(_FakeSecureStorageService()),
            quarantinedOutboxCountProvider.overrideWith((ref) => Stream.value(0)),
            authNotifierProvider.overrideWith(() => spyAuth),
            storagePathsProvider.overrideWith((ref) async => const []),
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

      // Hidden when Developer Mode is off
      expect(find.byKey(const Key('developer_unpair_device_tile')), findsNothing);
      expect(find.byKey(const Key('developer_force_clear_data_tile')), findsNothing);

      // Unlock Developer Mode via 7x tap
      final versionTile = find.byKey(const Key('settings_app_version_tile'));
      await tester.ensureVisible(versionTile);
      for (var i = 0; i < 7; i++) {
        await tester.tap(versionTile);
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('developer_unpair_device_tile')), findsOneWidget);
      final forceTile = find.byKey(const Key('developer_force_clear_data_tile'));
      expect(forceTile, findsOneWidget);

      await tester.ensureVisible(forceTile);
      await tester.tap(forceTile);
      await tester.pumpAndSettle();

      // Dialog is open and button is disabled before checkbox
      final confirmBtnFinder = find.byKey(const Key('force_clear_confirm_button'));
      expect(find.text('Hapus Data Lokal (Force Reset)'), findsNWidgets(2));
      expect(tester.widget<ElevatedButton>(confirmBtnFinder).onPressed, isNull);

      await tester.tap(find.byKey(const Key('force_clear_confirm_checkbox')));
      await tester.pumpAndSettle();

      expect(tester.widget<ElevatedButton>(confirmBtnFinder).onPressed, isNotNull);

      await tester.tap(confirmBtnFinder);
      await tester.pumpAndSettle();

      expect(spyAuth.forceResetCalled, isTrue);
    },
  );

  test('AuthRepository.forceResetAllLocalData wipes SQLite, prefs, secure storage, and local logo file', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.into(db.shifts).insert(
      ShiftsCompanion.insert(
        id: 'shift-force-1',
        outletId: 'outlet-1',
        userId: 'user-1',
        shiftNumber: 1,
        openingCash: 100000,
        status: 'open',
      ),
    );

    SharedPreferences.setMockInitialValues({
      'outlet_profile': '{"id":"outlet-1","name":"Toko Test"}',
      'is_developer_mode': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final secureStorage = _RecordingSecureStorageService();

    final tempDir = await Directory.systemTemp.createTemp('sollu_force_clear_test');
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });
    final logoFile = File('${tempDir.path}/outlet_logo.png');
    await logoFile.writeAsBytes([1, 2, 3, 4]);

    final repo = AuthRepository(
      _FakeDioClient(),
      _FakeDeviceInfoService(),
      secureStorage,
      db,
      prefs,
    );

    await repo.forceResetAllLocalData(getDocumentsDir: () async => tempDir);

    final remainingShifts = await db.select(db.shifts).get();
    expect(remainingShifts, isEmpty);
    expect(secureStorage.cleared, isTrue);
    expect(prefs.getString('outlet_profile'), isNull);
    expect(prefs.getBool('is_developer_mode'), isNull);
    expect(await logoFile.exists(), isFalse);
  });
}
