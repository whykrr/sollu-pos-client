import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/database/database_provider.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/sync/engine/sync_engine.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_status_button.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/features/pos/presentation/pages/products_screen.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/product_detail_dialog.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/products_data_table.dart';

class _FixedSyncStatusNotifier extends SyncStatusNotifier {
  final SyncStatusState _initial;

  _FixedSyncStatusNotifier(this._initial);

  @override
  SyncStatusState build() => _initial;
}

class _FakeSyncEngine implements SyncEngine {
  @override
  SyncStatusState get state => const SyncStatusState();

  @override
  Future<SyncRunResult> syncNow({
    SyncTrigger trigger = SyncTrigger.manual,
    bool forcePull = false,
    List<String>? entities,
  }) async {
    return const SyncRunResult(success: true, pullSummary: '2 item');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = AppDatabase.forTesting(NativeDatabase.memory());

    // Seed categories (Parent + Child)
    await db.into(db.productCategories).insert(
          ProductCategoriesCompanion.insert(
            id: 'cat-drink',
            name: 'Minuman',
            sortOrder: const Value(1),
          ),
        );
    await db.into(db.productCategories).insert(
          ProductCategoriesCompanion.insert(
            id: 'cat-coffee',
            name: 'Kopi',
            parentId: const Value('cat-drink'),
            sortOrder: const Value(2),
          ),
        );
    await db.into(db.productCategories).insert(
          ProductCategoriesCompanion.insert(
            id: 'cat-service',
            name: 'Jasa Barista',
            sortOrder: const Value(3),
          ),
        );

    // 1. Active variant with healthy stock
    await db.into(db.products).insert(
          ProductsCompanion.insert(
            id: 'p-1',
            name: 'Espresso',
            categoryId: const Value('cat-coffee'),
            price: const Value(20000),
            isAvailable: const Value(true),
            productType: const Value('basic'),
            trackInventory: const Value(true),
          ),
        );
    await db.into(db.productItems).insert(
          ProductItemsCompanion.insert(
            id: 'pi-1',
            productId: 'p-1',
            name: 'Espresso Single',
            variantCombination: const Value('Single'),
            sku: const Value('ESP-SGL'),
            barcode: const Value('8991111'),
            trackInventory: const Value(true),
            isActive: const Value(true),
          ),
        );
    await db.into(db.inventories).insert(
          InventoriesCompanion.insert(
            id: 'inv-1',
            productId: 'p-1',
            productItemId: const Value('pi-1'),
            name: 'Espresso Single',
            stock: const Value(25),
            trackInventory: const Value(true),
            isActive: const Value(true),
          ),
        );

    // 2. Inactive variant with low stock
    await db.into(db.productItems).insert(
          ProductItemsCompanion.insert(
            id: 'pi-2',
            productId: 'p-1',
            name: 'Espresso Double',
            variantCombination: const Value('Double'),
            sku: const Value('ESP-DBL'),
            barcode: const Value('8992222'),
            trackInventory: const Value(true),
            isActive: const Value(false),
          ),
        );
    await db.into(db.inventories).insert(
          InventoriesCompanion.insert(
            id: 'inv-2',
            productId: 'p-1',
            productItemId: const Value('pi-2'),
            name: 'Espresso Double',
            stock: const Value(3),
            trackInventory: const Value(true),
            isActive: const Value(false),
          ),
        );

    // 3. Service product (non-tracked stock)
    await db.into(db.products).insert(
          ProductsCompanion.insert(
            id: 'p-2',
            name: 'Pelatihan Seduh',
            categoryId: const Value('cat-service'),
            price: const Value(150000),
            isAvailable: const Value(true),
            productType: const Value('service'),
            trackInventory: const Value(false),
          ),
        );
    await db.into(db.productItems).insert(
          ProductItemsCompanion.insert(
            id: 'pi-3',
            productId: 'p-2',
            name: 'Pelatihan Seduh',
            sku: const Value('SRV-01'),
            trackInventory: const Value(false),
            isActive: const Value(true),
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildTestApp() {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWithValue(prefs),
        syncEngineProvider.overrideWithValue(_FakeSyncEngine()),
      ],
      child: const MaterialApp(
        home: ProductsScreen(),
      ),
    );
  }

  testWidgets(
    'Windows desktop (1280x800) renders ProductsScreen without ParentDataWidget/overflow errors and shows all active + inactive items',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(ProductsDataTable), findsOneWidget);

      // All 3 variant items are rendered (including inactive Espresso Double)
      expect(find.text('Espresso Single'), findsOneWidget);
      expect(find.text('Espresso Double'), findsOneWidget);
      expect(find.text('Pelatihan Seduh'), findsOneWidget);
      expect(find.text('Menampilkan 3 dari 3 item'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
    },
  );

  testWidgets(
    'Filters (search, category parent aggregation, status segmented, KPI tap, grouping & view toggle) and detail modal work properly',
    (tester) async {
      tester.view.physicalSize = const Size(1366, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      // 1. Search by SKU
      await tester.enterText(find.byType(TextField).first, 'ESP-DBL');
      await tester.pumpAndSettle();
      expect(find.text('Espresso Double'), findsOneWidget);
      expect(find.text('Espresso Single'), findsNothing);
      expect(find.text('Menampilkan 1 dari 3 item'), findsOneWidget);

      // Reset filters
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(find.text('Menampilkan 3 dari 3 item'), findsOneWidget);

      // 2. Category Dropdown: selecting parent 'Minuman' includes child 'Kopi'
      await tester.tap(find.text('Kategori').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Minuman'));
      await tester.pumpAndSettle();
      expect(find.text('Espresso Single'), findsOneWidget);
      expect(find.text('Espresso Double'), findsOneWidget);
      expect(find.text('Pelatihan Seduh'), findsNothing);

      // Reset
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();

      // 3. Status Segmented: 'Nonaktif'
      await tester.tap(find.text('Nonaktif').first);
      await tester.pumpAndSettle();
      expect(find.text('Espresso Double'), findsOneWidget);
      expect(find.text('Espresso Single'), findsNothing);

      // Back to 'Semua'
      await tester.tap(find.text('Semua').first);
      await tester.pumpAndSettle();

      // 4. Grouping Mode: switch to 'Induk' (2 parent products: Espresso & Pelatihan Seduh)
      await tester.tap(find.text('Induk'));
      await tester.pumpAndSettle();
      expect(find.text('Menampilkan 2 dari 2 item'), findsOneWidget);
      expect(find.text('Mode Data: Per Produk Induk'), findsOneWidget);

      // Switch back to 'Varian'
      await tester.tap(find.text('Varian'));
      await tester.pumpAndSettle();
      expect(find.text('Menampilkan 3 dari 3 item'), findsOneWidget);

      // 5. View Mode: switch to 'Grid'
      await tester.tap(find.byIcon(Icons.grid_view_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(GridView), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Switch back to 'Tabel' and open ProductDetailDialog
      await tester.tap(find.byIcon(Icons.table_rows_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Espresso Single'));
      await tester.pumpAndSettle();
      expect(find.byType(ProductDetailDialog), findsOneWidget);
      expect(find.text('Daftar Varian / Item (2)'), findsOneWidget);

      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      expect(find.byType(ProductDetailDialog), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
    },
  );

  testWidgets(
    'Mobile viewport (390x844) adapts cleanly without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Espresso Single'), findsOneWidget);
      expect(find.text('Pelatihan Seduh'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
    },
  );

  testWidgets(
    'ProductsScreen removes redundant Sinkronisasi button and displays live sync timestamp from syncStatusProvider',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
            syncEngineProvider.overrideWithValue(_FakeSyncEngine()),
            syncStatusProvider.overrideWith(
              () => _FixedSyncStatusNotifier(
                SyncStatusState(
                  isOnline: true,
                  lastSuccessSyncAt: DateTime.now(),
                ),
              ),
            ),
          ],
          child: const MaterialApp(home: ProductsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SyncStatusButton), findsOneWidget);
      expect(find.text('Sinkronisasi'), findsNothing);
      expect(find.text('Sync: Baru saja'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
    },
  );
}
