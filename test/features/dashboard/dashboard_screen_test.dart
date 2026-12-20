import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/database/database_provider.dart';
import 'package:sollu_pos_client/core/enums/inventory_item_enums.dart';
import 'package:sollu_pos_client/core/enums/stock_adjustment_enums.dart';
import 'package:sollu_pos_client/core/enums/stock_conversion_enums.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/core/sync/data/sync_outbox_dao.dart';
import 'package:sollu_pos_client/core/sync/data/sync_pull_executor.dart';
import 'package:sollu_pos_client/core/sync/data/sync_push_executor.dart';
import 'package:sollu_pos_client/core/sync/engine/sync_engine.dart';
import 'package:sollu_pos_client/core/sync/engine/sync_reverb_trigger.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_status_button.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/dashboard/presentation/pages/dashboard_screen.dart';
import 'package:sollu_pos_client/features/dashboard/presentation/providers/dashboard_kpi_provider.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/providers/document_draft_providers.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/feature_gating_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    dotenv.testLoad(
      mergeWith: {
        'API_BASE_URL': 'https://api.test',
        'APP_NAME': 'Sollu POS',
      },
    );
  });

  late SharedPreferences sharedPrefs;
  late AppDatabase testDb;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    sharedPrefs = await SharedPreferences.getInstance();
    testDb = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await testDb.close();
  });

  Widget buildDashboard({
    required List<String> activeFeatures,
    Map<String, dynamic>? employee,
  }) {
    final noopDao = SyncOutboxDao(testDb);
    final dio = Dio();
    final noopEngine = SyncEngine(
      outboxDao: noopDao,
      pushExecutor: SyncPushExecutor(dio, testDb, noopDao),
      pullExecutor: SyncPullExecutor(
        dio,
        testDb,
        noopDao,
        OutletSettingsService(sharedPrefs),
      ),
    );
    final noopTrigger = SyncReverbTrigger(dio, noopEngine);

    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(testDb),
        sharedPreferencesProvider.overrideWithValue(sharedPrefs),
        syncEngineProvider.overrideWithValue(noopEngine),
        syncReverbTriggerProvider.overrideWithValue(noopTrigger),
        outletProfileProvider.overrideWith(
          (ref) => {'id': 'outlet-1', 'name': 'Sollu Flagship'},
        ),
        outletSettingsProvider.overrideWith(
          (ref) => {'activeFeatures': activeFeatures},
        ),
        featureGatingProvider.overrideWith(
          (ref) => FeatureGatingService(activeFeatures: activeFeatures),
        ),
        activeShiftProvider.overrideWith((ref) => Stream.value(null)),
        syncStateStreamProvider.overrideWith((ref) => Stream.value(null)),
        syncStatusProvider.overrideWith(
          () => _StaticSyncStatusNotifier(const SyncStatusState()),
        ),
        dashboardKpiProvider.overrideWith(
          (ref) => const DashboardKpiSummary(
            todaySales: 1250000,
            todayTransactions: 18,
            lowOrOutStockCount: 3,
            pendingSyncCount: 0,
            failedSyncCount: 0,
          ),
        ),
        myDraftCountProvider.overrideWith((ref) => Stream.value(0)),
        activeEmployeeProvider.overrideWith(
          () => _StaticEmployeeNotifier(employee),
        ),
      ],
      child: const MaterialApp(home: DashboardScreen()),
    );
  }

  testWidgets(
    'Minimalist Dashboard hides all F1-F5 function marks and displays KPI strip & SyncStatusButton',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildDashboard(
          activeFeatures: [
            'pos',
            'shift_cashier',
            'inventory_management',
            'stock_adjustments',
          ],
          employee: {
            'id': 'emp-1',
            'name': 'Budi',
            'role': 'Supervisor',
            'is_root_user': false,
            'permissions': [
              InventoryAdjustmentPermissions.view,
              InventoryItemPermissions.view,
            ],
          },
        ),
      );
      await tester.pumpAndSettle();

      // Zero function marks on buttons/footer
      expect(find.text('F1'), findsNothing);
      expect(find.text('F2'), findsNothing);
      expect(find.text('F3'), findsNothing);
      expect(find.text('F4'), findsNothing);
      expect(find.textContaining('Tekan F5'), findsNothing);

      // Centralized SyncStatusButton + Operational KPI Strip + Modules
      expect(find.byType(SyncStatusButton), findsOneWidget);
      expect(find.text('Penjualan Hari Ini'), findsOneWidget);
      expect(find.text('Transaksi Hari Ini'), findsOneWidget);
      expect(find.text('Stok Menipis / Habis'), findsOneWidget);
      expect(find.text('Status Sinkronisasi'), findsOneWidget);
      expect(find.text('Kasir'), findsOneWidget);
      expect(find.text('Riwayat Transaksi'), findsOneWidget);
      expect(find.text('Barang Inventori'), findsOneWidget);
      expect(find.text('Data Produk'), findsNothing);
      expect(find.text('Penyesuaian Stok'), findsOneWidget);
      expect(find.text('Pengaturan'), findsOneWidget);

      // Riwayat Transaksi is placed at #2 (between Kasir and Barang Inventori)
      final xKasir = tester.getTopLeft(find.text('Kasir')).dx;
      final xHistory = tester.getTopLeft(find.text('Riwayat Transaksi')).dx;
      final xProducts = tester.getTopLeft(find.text('Barang Inventori')).dx;
      expect(xKasir, lessThan(xHistory));
      expect(xHistory, lessThan(xProducts));

      // Pressing F1-F5 does not throw or open login dialog
      for (final key in [
        LogicalKeyboardKey.f1,
        LogicalKeyboardKey.f2,
        LogicalKeyboardKey.f3,
        LogicalKeyboardKey.f4,
        LogicalKeyboardKey.f5,
      ]) {
        await tester.sendKeyEvent(key);
        await tester.pump();
      }
      expect(find.byType(AlertDialog), findsNothing);
    },
  );

  testWidgets(
    'Silent Gating hides Penyesuaian Stok card when feature or RBAC permission is absent',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Case 1: Feature not active
      await tester.pumpWidget(
        buildDashboard(
          activeFeatures: ['pos'],
          employee: {
            'id': 'emp-root',
            'name': 'Owner',
            'role': 'Akun Utama',
            'is_root_user': true,
            'permissions': ['*'],
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Penyesuaian Stok'), findsNothing);

      // Case 2: Feature active, but cashier lacks inventory.adjust.view
      await tester.pumpWidget(
        buildDashboard(
          activeFeatures: ['pos', 'inventory_management', 'stock_adjustments'],
          employee: {
            'id': 'emp-cashier',
            'name': 'Kasir Biasa',
            'role': 'Kasir',
            'is_root_user': false,
            'permissions': ['transaction.create'],
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Penyesuaian Stok'), findsNothing);
      expect(find.text('Barang Inventori'), findsNothing);
    },
  );

  testWidgets(
    'Silent Gating hides Barang Inventori card when feature or RBAC permission is absent',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildDashboard(
          activeFeatures: ['pos'],
          employee: {
            'id': 'emp-root',
            'name': 'Owner',
            'role': 'Akun Utama',
            'is_root_user': true,
            'permissions': ['*'],
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Barang Inventori'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        buildDashboard(
          activeFeatures: ['pos', 'inventory_management'],
          employee: {
            'id': 'emp-cashier',
            'name': 'Kasir Biasa',
            'role': 'Kasir',
            'is_root_user': false,
            'permissions': ['transaction.create'],
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Barang Inventori'), findsNothing);
    },
  );

  testWidgets(
    'Silent Gating shows/hides Konversi Stok card based on feature and RBAC permission',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildDashboard(
          activeFeatures: [
            'pos',
            'inventory_management',
            'stock_conversions',
          ],
          employee: {
            'id': 'emp-conv',
            'name': 'Admin Gudang',
            'role': 'Staf Gudang',
            'is_root_user': false,
            'permissions': [InventoryConversionPermissions.view],
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Konversi Stok'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        buildDashboard(
          activeFeatures: ['pos', 'inventory_management', 'stock_conversions'],
          employee: {
            'id': 'emp-cashier',
            'name': 'Kasir Biasa',
            'role': 'Kasir',
            'is_root_user': false,
            'permissions': ['transaction.create'],
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Konversi Stok'), findsNothing);
    },
  );
}

class _StaticSyncStatusNotifier extends SyncStatusNotifier {
  final SyncStatusState _initial;
  _StaticSyncStatusNotifier(this._initial);

  @override
  SyncStatusState build() => _initial;
}

class _StaticEmployeeNotifier extends ActiveEmployeeNotifier {
  final Map<String, dynamic>? _initial;
  _StaticEmployeeNotifier(this._initial);

  @override
  Map<String, dynamic>? build() => _initial;
}
