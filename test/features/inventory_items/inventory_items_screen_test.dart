import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/database/database_provider.dart';
import 'package:sollu_pos_client/core/enums/inventory_item_enums.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/core/sync/data/sync_outbox_dao.dart';
import 'package:sollu_pos_client/core/sync/data/sync_pull_executor.dart';
import 'package:sollu_pos_client/core/sync/data/sync_push_executor.dart';
import 'package:sollu_pos_client/core/sync/engine/sync_engine.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/inventory_items/data/inventory_item_repository.dart';
import 'package:sollu_pos_client/features/inventory_items/domain/inventory_item_models.dart';
import 'package:sollu_pos_client/features/inventory_items/presentation/pages/inventory_items_screen.dart';
import 'package:sollu_pos_client/features/inventory_items/presentation/providers/inventory_item_providers.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/feature_gating_provider.dart';

class _FailingHttpAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException.connectionError(
      requestOptions: options,
      reason: 'Offline in test',
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FailingDioClient extends Fake implements DioClient {
  @override
  final Dio dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
    ..httpClientAdapter = _FailingHttpAdapter();
}

class _FakeInventoryItemRepository extends Fake
    implements InventoryItemRepository {
  PaginatedInventoryItemsResult nextResult;
  InventoryItemDetailPayload? nextDetail;

  _FakeInventoryItemRepository({required this.nextResult});

  @override
  Future<PaginatedInventoryItemsResult> fetchItems({
    required InventoryItemFilterState filter,
    required String actorId,
    required bool localCanViewCost,
    required bool localCanUpdate,
    int page = 1,
    int perPage = 20,
  }) async {
    return nextResult;
  }

  @override
  Future<InventoryItemDetailPayload?> fetchItemDetail({
    required String id,
    required String actorId,
    InventoryStockRow? fallbackRow,
    required bool localCanViewCost,
    required bool localCanUpdate,
    int perPage = 15,
  }) async {
    return nextDetail;
  }
}

class _StaticSyncStatusNotifier extends SyncStatusNotifier {
  @override
  SyncStatusState build() => const SyncStatusState();
}

class _StaticEmployeeNotifier extends ActiveEmployeeNotifier {
  final Map<String, dynamic>? _initial;
  _StaticEmployeeNotifier(this._initial);

  @override
  Map<String, dynamic>? build() => _initial;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    dotenv.testLoad(
      mergeWith: {
        'API_BASE_URL': 'https://api.test',
        'APP_NAME': 'Sollu POS',
      },
    );
  });

  late SharedPreferences sharedPrefs;
  late AppDatabase db;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    sharedPrefs = await SharedPreferences.getInstance();
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildScreen({
    required InventoryItemRepository repo,
    required List<String> activeFeatures,
    required Map<String, dynamic>? employee,
  }) {
    final dao = SyncOutboxDao(db);
    final dio = Dio();
    final engine = SyncEngine(
      outboxDao: dao,
      pushExecutor: SyncPushExecutor(dio, db, dao),
      pullExecutor: SyncPullExecutor(
        dio,
        db,
        dao,
        OutletSettingsService(sharedPrefs),
      ),
    );

    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWithValue(sharedPrefs),
        syncEngineProvider.overrideWithValue(engine),
        syncStateStreamProvider.overrideWith((ref) => Stream.value(null)),
        syncStatusProvider.overrideWith(_StaticSyncStatusNotifier.new),
        featureGatingProvider.overrideWith(
          (ref) => FeatureGatingService(activeFeatures: activeFeatures),
        ),
        activeEmployeeProvider.overrideWith(
          () => _StaticEmployeeNotifier(employee),
        ),
        inventoryItemRepositoryProvider.overrideWithValue(repo),
      ],
      child: const MaterialApp(home: InventoryItemsScreen()),
    );
  }

  PaginatedInventoryItemsResult sampleResult({
    required bool canViewCost,
    required bool canUpdate,
    bool isOfflineFallback = false,
  }) {
    return PaginatedInventoryItemsResult(
      success: true,
      isOfflineFallback: isOfflineFallback,
      canViewCost: canViewCost,
      canUpdate: canUpdate,
      total: 2,
      from: 1,
      to: 2,
      summary: InventoryStockSummary(
        totalItem: 2,
        totalNilaiStok: canViewCost ? 450000 : null,
        stokMenipis: 1,
        stokHabis: 0,
      ),
      items: [
        InventoryStockRow(
          id: 'bal-1',
          inventoryItemId: 'inv-1',
          itemName: 'Kopi Susu',
          itemType: 'variant_sku',
          sku: 'KOPI-001',
          uom: 'Pcs',
          categoryName: 'Minuman',
          currentStock: 25,
          currentStockFormatted: '25',
          minimumStock: 5,
          minimumStockFormatted: '5',
          lastPurchaseCost: canViewCost ? 11500 : null,
          averageCost: canViewCost ? 12000 : null,
          totalValue: canViewCost ? 300000 : null,
        ),
        InventoryStockRow(
          id: 'bal-2',
          inventoryItemId: 'inv-2',
          itemName: 'Biji Kopi Arabika',
          itemType: 'raw_material',
          sku: 'RAW-001',
          uom: 'gr',
          categoryName: 'Bahan Baku',
          currentStock: 3,
          currentStockFormatted: '3',
          minimumStock: 5,
          minimumStockFormatted: '5',
          isLowStock: true,
          lastPurchaseCost: canViewCost ? 50000 : null,
          averageCost: canViewCost ? 50000 : null,
          totalValue: canViewCost ? 150000 : null,
        ),
      ],
    );
  }

  testWidgets(
    'Desktop 1280x800 hides cost KPI and columns without inventory.view_cost',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _FakeInventoryItemRepository(
        nextResult: sampleResult(canViewCost: false, canUpdate: false),
      );

      await tester.pumpWidget(
        buildScreen(
          repo: repo,
          activeFeatures: ['inventory_management'],
          employee: {
            'id': 'emp-1',
            'name': 'Staf Gudang',
            'permissions': [InventoryItemPermissions.view],
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Kopi Susu'), findsOneWidget);
      expect(find.text('Biji Kopi Arabika'), findsOneWidget);
      expect(find.text('Total Nilai Stok'), findsNothing);
      expect(find.text('HPP'), findsNothing);
      expect(find.text('Harga Beli Terakhir'), findsNothing);
    },
  );

  testWidgets(
    'Shows cost KPI and valuation columns when inventory.view_cost is granted',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _FakeInventoryItemRepository(
        nextResult: sampleResult(canViewCost: true, canUpdate: true),
      );

      await tester.pumpWidget(
        buildScreen(
          repo: repo,
          activeFeatures: ['inventory_management'],
          employee: {
            'id': 'emp-mgr',
            'name': 'Manager',
            'permissions': [
              InventoryItemPermissions.view,
              InventoryItemPermissions.viewCost,
              InventoryItemPermissions.update,
            ],
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Total Nilai Stok'), findsOneWidget);
      expect(find.text('HPP'), findsOneWidget);
      expect(find.text('Harga Beli Terakhir'), findsOneWidget);
    },
  );

  testWidgets(
    'Blocks access when inventory_management feature is off or inventory.view is missing',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _FakeInventoryItemRepository(
        nextResult: sampleResult(canViewCost: false, canUpdate: false),
      );

      await tester.pumpWidget(
        buildScreen(
          repo: repo,
          activeFeatures: ['pos'],
          employee: {
            'id': 'emp-root',
            'name': 'Owner',
            'is_root_user': true,
            'permissions': ['*'],
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kopi Susu'), findsNothing);
      expect(find.text('Fitur Inventori Tidak Tersedia'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        buildScreen(
          repo: repo,
          activeFeatures: ['inventory_management'],
          employee: {
            'id': 'emp-kasir',
            'name': 'Kasir',
            'permissions': ['transaction.create'],
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kopi Susu'), findsNothing);
      expect(find.text('Akses Ditolak'), findsOneWidget);
    },
  );

  testWidgets(
    'Offline fallback renders Drift Effective Local Stock snapshot and offline banner',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await db.into(db.inventories).insert(
            InventoriesCompanion.insert(
              id: 'inv-local-1',
              productId: 'prod-local-1',
              name: 'Gula Aren Offline',
              sku: const Value('RAW-GULA'),
              unit: const Value('kg'),
              stock: const Value(10),
              minimumStock: const Value(4),
              itemType: const Value('raw_material'),
              categoryName: const Value('Bahan Baku'),
              averageCost: const Value(25000),
              lastPurchaseCost: const Value(24000),
              totalValue: const Value(250000),
            ),
          );
      await db.into(db.localStockReservations).insert(
            LocalStockReservationsCompanion.insert(
              id: 'res-local-1',
              outboxKey: 'tx-offline-1',
              inventoryItemId: 'inv-local-1',
              deltaQty: -7,
              createdAt: Value(DateTime.utc(2026, 12, 20)),
            ),
          );

      // Force network failure so real repository falls back to Drift SQLite
      final failingDio = _FailingDioClient();
      final offlineRepo = InventoryItemRepository(db: db, dioClient: failingDio);

      await tester.pumpWidget(
        buildScreen(
          repo: offlineRepo,
          activeFeatures: ['inventory_management'],
          employee: {
            'id': 'emp-mgr',
            'name': 'Manager',
            'permissions': [
              InventoryItemPermissions.view,
              InventoryItemPermissions.viewCost,
            ],
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Gula Aren Offline'), findsOneWidget);
      // Effective stock: 10 - 7 = 3 (low stock vs min 4)
      expect(find.text('3 kg'), findsOneWidget);
      expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
      expect(find.text('Coba Online'), findsOneWidget);
    },
  );

  testWidgets(
    'Gates Aktifkan Lacak Stok action strictly by inventory.update',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      PaginatedInventoryItemsResult untrackedResult(bool canUpdate) =>
          PaginatedInventoryItemsResult(
            success: true,
            canViewCost: false,
            canUpdate: canUpdate,
            total: 1,
            from: 1,
            to: 1,
            summary: const InventoryStockSummary(totalItem: 1),
            items: const [
              InventoryStockRow(
                id: 'bal-untracked',
                inventoryItemId: 'inv-untracked',
                itemName: 'Item Non-Lacak',
                itemType: 'variant_sku',
                isActive: false,
                trackInventory: false,
                uom: 'Pcs',
                currentStock: 0,
                currentStockFormatted: '0',
              ),
            ],
          );

      // Without inventory.update -> no Aktifkan Lacak Stok button
      await tester.pumpWidget(
        buildScreen(
          repo: _FakeInventoryItemRepository(nextResult: untrackedResult(false)),
          activeFeatures: ['inventory_management'],
          employee: {
            'id': 'emp-view',
            'name': 'Viewer',
            'permissions': [InventoryItemPermissions.view],
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Item Non-Lacak'), findsOneWidget);
      expect(find.text('Aktifkan Lacak Stok'), findsNothing);

      // With inventory.update -> Aktifkan Lacak Stok button visible
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        buildScreen(
          repo: _FakeInventoryItemRepository(nextResult: untrackedResult(true)),
          activeFeatures: ['inventory_management'],
          employee: {
            'id': 'emp-upd',
            'name': 'Updater',
            'permissions': [
              InventoryItemPermissions.view,
              InventoryItemPermissions.update,
            ],
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Aktifkan Lacak Stok'), findsOneWidget);
    },
  );
}
