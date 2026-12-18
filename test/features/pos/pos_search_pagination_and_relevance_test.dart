import 'package:collection/collection.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/providers/connectivity_provider.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/features/pos/data/pos_repository.dart';
import 'package:sollu_pos_client/features/pos/data/transaction_repository.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/cart_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/hold_cart_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_mode_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/views/fast_retail/fast_retail_header.dart';
import 'package:sollu_pos_client/features/pos/presentation/views/fast_retail/fast_retail_search_dropdown.dart';
import 'package:sollu_pos_client/features/pos/presentation/views/fast_retail/fast_retail_view.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/feature_gating_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';

class _TestPosModeNotifier extends PosModeNotifier {
  @override
  PosMode build() => PosMode.fastRetail;
}

class _TestConnectivityNotifier extends ConnectivityNotifier {
  @override
  bool build() => true;
}

class _TestSyncStatusNotifier extends SyncStatusNotifier {
  @override
  SyncStatusState build() => const SyncStatusState(isOnline: true);
}

class _FakeTransactionRepo implements TransactionRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InMemoryPosRepo implements PosRepository {
  final List<PosItem> items;
  _InMemoryPosRepo(this.items);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<List<String>> checkCartStockAvailability(List<dynamic> cart) async =>
      [];

  @override
  Future<PosItem?> findExactItemByBarcodeOrSku(String query) async {
    final trimmed = query.trim();
    return items.firstWhereOrNull(
      (i) => i.barcode == trimmed || i.sku == trimmed,
    );
  }

  @override
  Future<PosItem?> findItemByBarcodeOrSku(String query) async {
    return findExactItemByBarcodeOrSku(query);
  }

  @override
  Future<List<PosItem>> searchItems(String query, {int limit = 10}) async {
    final page = await searchItemsPaginated(query, limit: limit, offset: 0);
    return page.items;
  }

  @override
  Future<PosSearchPageResult> searchItemsPaginated(
    String query, {
    int limit = 25,
    int offset = 0,
  }) async {
    final tokens = query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();
    if (tokens.isEmpty) {
      return const PosSearchPageResult(items: [], totalCount: 0, hasMore: false);
    }

    final matched = items.where((item) {
      return tokens.every(
        (t) =>
            item.name.toLowerCase().contains(t) ||
            (item.barcode?.toLowerCase().contains(t) ?? false) ||
            (item.sku?.toLowerCase().contains(t) ?? false) ||
            (item.variantCombination?.toLowerCase().contains(t) ?? false) ||
            (item.product?.name.toLowerCase().contains(t) ?? false),
      );
    }).toList();

    final pageItems = matched.skip(offset).take(limit).toList();
    return PosSearchPageResult(
      items: pageItems,
      totalCount: matched.length,
      hasMore: offset + pageItems.length < matched.length,
    );
  }
}

Future<void> _insertProductAndItem(
  AppDatabase db, {
  required String id,
  required String name,
  String? productName,
  String? variantCombination,
  String? sku,
  String? barcode,
  bool isAvailable = true,
  bool isActive = true,
  double price = 10000,
}) async {
  final prodId = 'prod-$id';
  await db.into(db.products).insert(
        ProductsCompanion.insert(
          id: prodId,
          name: productName ?? name,
          price: Value(price),
          isAvailable: Value(isAvailable),
          productType: const Value('basic'),
          unit: const Value('Pcs'),
        ),
      );
  await db.into(db.productItems).insert(
        ProductItemsCompanion.insert(
          id: 'item-$id',
          productId: prodId,
          name: name,
          variantCombination: Value(variantCombination),
          sku: Value(sku),
          barcode: Value(barcode),
          isActive: Value(isActive),
          unit: const Value('Pcs'),
        ),
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    dotenv.testLoad(mergeWith: {
      'API_BASE_URL': 'https://api.test',
      'APP_NAME': 'Sollu POS',
    });
  });

  group('PosRepository.searchItemsPaginated & Relevance', () {
    late AppDatabase db;
    late PosRepository repository;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      repository = PosRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'returns all matching items via pagination without 8-item truncation',
      () async {
        // Insert 32 active products containing 'life' + 1 inactive + 2 unrelated
        for (var i = 1; i <= 20; i++) {
          final padded = i.toString().padLeft(2, '0');
          await _insertProductAndItem(
            db,
            id: 'prefix-$padded',
            name: 'Lifebuoy Variant $padded',
            sku: 'LF-$padded',
          );
        }
        for (var i = 1; i <= 12; i++) {
          final padded = i.toString().padLeft(2, '0');
          await _insertProductAndItem(
            db,
            id: 'contains-$padded',
            name: 'Sabun Herbalife $padded',
            sku: 'HL-$padded',
          );
        }
        await _insertProductAndItem(
          db,
          id: 'inactive-life',
          name: 'Life Inactive Item',
          isActive: false,
        );
        await _insertProductAndItem(
          db,
          id: 'unrelated-1',
          name: 'Aqua 600ml',
          sku: 'AQ-01',
        );

        final page1 = await repository.searchItemsPaginated(
          'life',
          limit: 25,
          offset: 0,
        );
        expect(page1.totalCount, equals(32));
        expect(page1.items.length, equals(25));
        expect(page1.hasMore, isTrue);

        final page2 = await repository.searchItemsPaginated(
          'life',
          limit: 25,
          offset: 25,
        );
        expect(page2.totalCount, equals(32));
        expect(page2.items.length, equals(7));
        expect(page2.hasMore, isFalse);

        final allIds = {
          ...page1.items.map((e) => e.id),
          ...page2.items.map((e) => e.id),
        };
        expect(allIds.length, equals(32));
        expect(allIds.contains('item-inactive-life'), isFalse);
      },
    );

    test(
      'ranks exact barcode/SKU, exact name, prefix, then contains alphabetically',
      () async {
        await _insertProductAndItem(
          db,
          id: 'contains-z',
          name: 'Zebra Herbalife',
        );
        await _insertProductAndItem(
          db,
          id: 'contains-a',
          name: 'Alpha Life Plus',
        );
        await _insertProductAndItem(
          db,
          id: 'prefix-b',
          name: 'Lifebuoy Mild',
        );
        await _insertProductAndItem(
          db,
          id: 'prefix-a',
          name: 'Life Care Soap',
        );
        await _insertProductAndItem(
          db,
          id: 'exact-name',
          name: 'Life',
        );
        await _insertProductAndItem(
          db,
          id: 'exact-sku',
          name: 'Produk Kode SKU',
          sku: 'life',
        );
        await _insertProductAndItem(
          db,
          id: 'exact-barcode',
          name: 'Produk Kode Barcode',
          barcode: 'life',
        );

        final result = await repository.searchItemsPaginated('life', limit: 25);
        expect(
          result.items.map((e) => e.name).toList(),
          equals([
            'Produk Kode Barcode',
            'Produk Kode SKU',
            'Life',
            'Life Care Soap',
            'Lifebuoy Mild',
            'Alpha Life Plus',
            'Zebra Herbalife',
          ]),
        );

        // findExactItemByBarcodeOrSku must NOT match partial product names
        final exactPartial = await repository.findExactItemByBarcodeOrSku('care');
        expect(exactPartial, isNull);

        final exactSku = await repository.findExactItemByBarcodeOrSku('life');
        expect(exactSku?.name, equals('Produk Kode Barcode'));
      },
    );

    test(
      'supports multi-token AND matching and escapes SQLite LIKE wildcards',
      () async {
        await _insertProductAndItem(
          db,
          id: 'life-100',
          name: 'Lifebuoy Total',
          variantCombination: '100ml',
        );
        await _insertProductAndItem(
          db,
          id: 'life-250',
          name: 'Lifebuoy Total',
          variantCombination: '250ml',
        );
        await _insertProductAndItem(
          db,
          id: 'pct-literal',
          name: 'Diskon 100% Promo',
        );
        await _insertProductAndItem(
          db,
          id: 'pct-other',
          name: 'Diskon 1000 Rupiah',
        );
        await _insertProductAndItem(
          db,
          id: 'underscore-literal',
          name: 'Kode item_a',
        );
        await _insertProductAndItem(
          db,
          id: 'underscore-other',
          name: 'Kode itemxa',
        );

        final multiToken = await repository.searchItemsPaginated('life 100');
        expect(multiToken.totalCount, equals(1));
        expect(multiToken.items.single.id, equals('item-life-100'));

        final pctMatch = await repository.searchItemsPaginated('100%');
        expect(pctMatch.totalCount, equals(1));
        expect(pctMatch.items.single.id, equals('item-pct-literal'));

        final underscoreMatch = await repository.searchItemsPaginated('item_a');
        expect(underscoreMatch.totalCount, equals(1));
        expect(underscoreMatch.items.single.id, equals('item-underscore-literal'));
      },
    );
  });

  group('FastRetailSearchDropdown & Header Pagination / Smart Enter', () {
    testWidgets(
      'dropdown displays total count header, highlights query text via Text.rich, and triggers onLoadMore on scroll',
      (tester) async {
        final items = List.generate(
          25,
          (i) => PosItem(
            id: 'item-$i',
            productItemId: 'item-$i',
            name: 'Lifebuoy Produk $i',
            price: 5000,
            stock: 10,
            isActive: true,
            isProductMode: false,
            sku: 'LIFE-$i',
          ),
        );

        var loadMoreCalled = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: FastRetailSearchDropdown(
                  items: items,
                  selectedIndex: 0,
                  query: 'life',
                  totalCount: 40,
                  hasMore: true,
                  onLoadMore: () => loadMoreCalled++,
                  onItemSelected: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Menampilkan 25 dari 40 produk'), findsOneWidget);
        expect(find.text('Scroll / ↓ muat lagi'), findsOneWidget);
        // Text.rich still matches find.text with full plain text
        expect(find.text('Lifebuoy Produk 0'), findsOneWidget);

        final scrollable = find.byType(Scrollable).first;
        await tester.drag(scrollable, const Offset(0, -1600));
        await tester.pumpAndSettle();

        expect(loadMoreCalled, greaterThan(0));
      },
    );

    testWidgets(
      'FastRetailHeader displays empty-state dropdown when query matches nothing',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final searchCtrl = TextEditingController();
        final searchFocus = FocusNode();
        addTearDown(() {
          searchCtrl.dispose();
          searchFocus.dispose();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              posRepositoryProvider.overrideWithValue(_InMemoryPosRepo(const [])),
              connectivityProvider.overrideWith(_TestConnectivityNotifier.new),
              syncStatusProvider.overrideWith(_TestSyncStatusNotifier.new),
              activeShiftProvider.overrideWith((ref) => Stream.value(null)),
              currentShiftTransactionsProvider.overrideWith(
                (ref) => Stream.value([]),
              ),
              featureGatingProvider.overrideWith(
                (ref) => const FeatureGatingService(activeFeatures: ['pos']),
              ),
            ],
            child: MaterialApp(
              home: Scaffold(
                appBar: FastRetailHeader(
                  searchController: searchCtrl,
                  searchFocusNode: searchFocus,
                  onFocusTable: () {},
                  onBarcodeOrSearchSubmit: (_, _) {},
                  onItemPickedFromDropdown: (_) {},
                  onEmptyEnterCheckout: () {},
                  onClearCartRequested: () {},
                  onBackToDashboard: () {},
                ),
                body: const SizedBox.shrink(),
              ),
            ),
          ),
        );

        await tester.tap(find.byType(TextField));
        await tester.pump();
        await tester.enterText(find.byType(TextField), 'xyznotfound');
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pump();

        expect(find.byType(FastRetailSearchDropdown), findsOneWidget);
        expect(
          find.text('Tidak ada produk yang cocok untuk "xyznotfound".'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'FastRetailHeader loads initial 25 items and appends remaining items on scroll without 8-item limit',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final searchCtrl = TextEditingController();
        final searchFocus = FocusNode();
        addTearDown(() {
          searchCtrl.dispose();
          searchFocus.dispose();
        });

        final items = List.generate(
          32,
          (i) => PosItem(
            id: 'life-$i',
            productItemId: 'life-$i',
            name: 'Lifebuoy Item ${i.toString().padLeft(2, '0')}',
            price: 5000,
            stock: 10,
            isActive: true,
            isProductMode: false,
            sku: 'LF-$i',
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              posRepositoryProvider.overrideWithValue(_InMemoryPosRepo(items)),
              connectivityProvider.overrideWith(_TestConnectivityNotifier.new),
              syncStatusProvider.overrideWith(_TestSyncStatusNotifier.new),
              activeShiftProvider.overrideWith((ref) => Stream.value(null)),
              currentShiftTransactionsProvider.overrideWith(
                (ref) => Stream.value([]),
              ),
              featureGatingProvider.overrideWith(
                (ref) => const FeatureGatingService(activeFeatures: ['pos']),
              ),
            ],
            child: MaterialApp(
              home: Scaffold(
                appBar: FastRetailHeader(
                  searchController: searchCtrl,
                  searchFocusNode: searchFocus,
                  onFocusTable: () {},
                  onBarcodeOrSearchSubmit: (_, _) {},
                  onItemPickedFromDropdown: (_) {},
                  onEmptyEnterCheckout: () {},
                  onClearCartRequested: () {},
                  onBackToDashboard: () {},
                ),
                body: const SizedBox.shrink(),
              ),
            ),
          ),
        );

        await tester.tap(find.byType(TextField));
        await tester.pump();
        await tester.enterText(find.byType(TextField), 'life');
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pumpAndSettle();

        expect(find.byType(FastRetailSearchDropdown), findsOneWidget);
        expect(find.text('Menampilkan 25 dari 32 produk'), findsOneWidget);

        final scrollable = find.descendant(
          of: find.byType(FastRetailSearchDropdown),
          matching: find.byType(Scrollable),
        );
        await tester.drag(scrollable, const Offset(0, -1800));
        await tester.pumpAndSettle();

        expect(find.text('32 produk ditemukan'), findsOneWidget);
      },
    );

    testWidgets(
      'Smart Enter: exact barcode adds immediately; multiple partial matches reveal dropdown without adding random item; unique partial adds immediately',
      (tester) async {
        tester.view.physicalSize = const Size(1366, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        final items = [
          PosItem(
            id: 'life-1',
            productItemId: 'life-1',
            name: 'Lifebuoy Merah',
            price: 4500,
            stock: 20,
            isActive: true,
            isProductMode: false,
            barcode: '8991001',
            sku: 'LF-01',
          ),
          PosItem(
            id: 'life-2',
            productItemId: 'life-2',
            name: 'Lifebuoy Biru',
            price: 4500,
            stock: 15,
            isActive: true,
            isProductMode: false,
            barcode: '8991002',
            sku: 'LF-02',
          ),
          PosItem(
            id: 'unique-1',
            productItemId: 'unique-1',
            name: 'Susu Unik Spesial',
            price: 12000,
            stock: 5,
            isActive: true,
            isProductMode: false,
            barcode: '8999999',
            sku: 'SU-01',
          ),
        ];

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            posModeProvider.overrideWith(_TestPosModeNotifier.new),
            posRepositoryProvider.overrideWithValue(_InMemoryPosRepo(items)),
            transactionRepositoryProvider.overrideWithValue(
              _FakeTransactionRepo(),
            ),
            connectivityProvider.overrideWith(_TestConnectivityNotifier.new),
            syncStatusProvider.overrideWith(_TestSyncStatusNotifier.new),
            activePaymentMethodsProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
            activeShiftProvider.overrideWith((ref) => Stream.value(null)),
            heldTransactionsStreamProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
            currentShiftTransactionsProvider.overrideWith(
              (ref) => Stream.value(const []),
            ),
            featureGatingProvider.overrideWith(
              (ref) => const FeatureGatingService(activeFeatures: ['pos']),
            ),
            activeTaxRateProvider.overrideWith((ref) => 0.0),
            activeServiceChargeRateProvider.overrideWith((ref) => 0.0),
            outletProfileProvider.overrideWithValue({'name': 'Outlet Uji'}),
            outletSettingsServiceProvider.overrideWithValue(
              OutletSettingsService(prefs),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: Scaffold(body: FastRetailView())),
          ),
        );
        await tester.pumpAndSettle();

        final omniField = find.byType(TextField);

        // 1. Multiple partial matches ('life') + Enter without ArrowDown:
        //    Must NOT add an arbitrary item, and MUST keep dropdown open for selection.
        await tester.enterText(omniField, 'life');
        await tester.pump(const Duration(milliseconds: 200));
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(container.read(cartProvider), isEmpty);
        expect(find.byType(FastRetailSearchDropdown), findsOneWidget);
        expect(find.text('2 produk ditemukan'), findsOneWidget);

        // Pressing Enter now (after dropdown was highlighted) picks row 1
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(container.read(cartProvider).length, equals(1));
        expect(container.read(cartProvider).first.name, equals('Lifebuoy Merah'));

        // 2. Exact barcode + Enter immediately adds without navigating dropdown
        await tester.enterText(omniField, '8991002');
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(container.read(cartProvider).length, equals(2));
        expect(container.read(cartProvider)[1].name, equals('Lifebuoy Biru'));

        // 3. Unique partial match ('unik') + Enter immediately adds
        await tester.enterText(omniField, 'unik');
        await tester.pump(const Duration(milliseconds: 200));
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(container.read(cartProvider).length, equals(3));
        expect(
          container.read(cartProvider)[2].name,
          equals('Susu Unik Spesial'),
        );
      },
    );
  });

  group('Visual Touch filteredPosItemsProvider Parity', () {
    test('supports multi-token search and matches parent product.name', () async {
      final items = [
        PosItem(
          id: 'v-1',
          name: 'Regular 100ml',
          variantCombination: '100ml',
          price: 15000,
          stock: 10,
          isActive: true,
          isProductMode: false,
          product: const Product(
            id: 'p-1',
            name: 'Lifebuoy Bodywash',
            price: 15000,
            isAvailable: true,
            productType: 'basic',
            unit: 'Pcs',
            hasVariants: true,
            hasModifiers: false,
            hasRecipe: false,
            trackInventory: true,
          ),
        ),
        PosItem(
          id: 'v-2',
          name: 'Refill 450ml',
          variantCombination: '450ml',
          price: 35000,
          stock: 8,
          isActive: true,
          isProductMode: false,
          product: const Product(
            id: 'p-1',
            name: 'Lifebuoy Bodywash',
            price: 35000,
            isAvailable: true,
            productType: 'basic',
            unit: 'Pcs',
            hasVariants: true,
            hasModifiers: false,
            hasRecipe: false,
            trackInventory: true,
          ),
        ),
      ];

      final container = ProviderContainer(
        overrides: [
          posItemsProvider.overrideWith((ref) => Stream.value(items)),
          posCategoriesProvider.overrideWith((ref) => Stream.value(const [])),
        ],
      );
      addTearDown(container.dispose);

      // Keep auto-dispose providers alive while stream emits
      final sub = container.listen(filteredPosItemsProvider, (_, _) {});
      addTearDown(sub.close);

      await container.read(posItemsProvider.future);
      await container.read(posCategoriesProvider.future);

      container.read(posSearchQueryProvider.notifier).setQuery('bodywash 100');

      final filtered = container.read(filteredPosItemsProvider);
      expect(filtered.hasValue, isTrue);
      expect(filtered.value!.length, equals(1));
      expect(filtered.value!.single.id, equals('v-1'));
    });
  });
}
