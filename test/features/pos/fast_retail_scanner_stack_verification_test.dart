import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/features/pos/data/transaction_repository.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/cart_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_mode_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_provider.dart';
import 'package:collection/collection.dart';
import 'package:sollu_pos_client/features/pos/data/pos_repository.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/hold_cart_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/services/pos_keyboard_manager.dart';
import 'package:sollu_pos_client/features/pos/presentation/views/fast_retail/fast_retail_view.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/feature_gating_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';

class FakePosModeNotifier extends PosModeNotifier {
  final PosMode _initial;
  FakePosModeNotifier(this._initial);
  @override
  PosMode build() => _initial;
}

class FakePosRepo implements PosRepository {
  final List<PosItem> testItems;
  FakePosRepo(this.testItems);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<List<String>> checkCartStockAvailability(List<dynamic> items) async => [];

  @override
  Future<PosItem?> findItemByBarcodeOrSku(String query) async {
    return findExactItemByBarcodeOrSku(query);
  }

  @override
  Future<PosItem?> findExactItemByBarcodeOrSku(String query) async {
    return testItems.firstWhereOrNull((item) => item.barcode == query || item.sku == query);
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
    final matched = testItems.where((i) => i.name.toLowerCase().contains(query.toLowerCase())).toList();
    final pageItems = matched.skip(offset).take(limit).toList();
    return PosSearchPageResult(
      items: pageItems,
      totalCount: matched.length,
      hasMore: offset + pageItems.length < matched.length,
    );
  }
}

class FakeTransactionRepo implements TransactionRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences sharedPrefs;
  late List<PaymentMethod> sampleMethods;

  final itemExactBarcode = PosItem(
    id: 'prod-indomie-goreng',
    name: 'Indomie Goreng Spesial',
    price: 3500.0,
    stock: 50,
    unit: 'pcs',
    productType: 'product',
    isActive: true,
    hasVariants: false,
    isProductMode: true,
    barcode: '8999999111',
    sku: 'MIE-001',
  );

  final itemSimilarName = PosItem(
    id: 'prod-indomie-kuah',
    name: 'Indomie Kuah Ayam Bawang',
    price: 3500.0,
    stock: 50,
    unit: 'pcs',
    productType: 'product',
    isActive: true,
    hasVariants: false,
    isProductMode: true,
    barcode: '8999999222',
    sku: 'MIE-002',
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    sharedPrefs = await SharedPreferences.getInstance();

    sampleMethods = [
      PaymentMethod(
        id: 'pm-cash',
        name: 'Tunai',
        type: 'cash',
        isActive: true,
        isSystem: true,
        referencePolicy: 'hidden',
        openCashDrawer: true,
      ),
    ];
  });

  group('Fast Retail Scanner Stack & Dropdown Priority Verification', () {
    testWidgets('Enter without ArrowDown prioritizes exact Barcode/SKU over dropdown list', (tester) async {
      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakePosRepo = FakePosRepo([itemExactBarcode, itemSimilarName]);
      final fakeRepo = FakeTransactionRepo();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPrefs),
          posModeProvider.overrideWith(() => FakePosModeNotifier(PosMode.fastRetail)),
          posRepositoryProvider.overrideWithValue(fakePosRepo),
          activePaymentMethodsProvider.overrideWith((ref) => Stream.value(sampleMethods)),
          activeShiftProvider.overrideWith((ref) => Stream.value(null)),
          heldTransactionsStreamProvider.overrideWith((ref) => Stream.value([])),
          featureGatingProvider.overrideWith((ref) => const FeatureGatingService(activeFeatures: ['pos', 'cash_drawer'])),
          activeTaxRateProvider.overrideWith((ref) => 0.0),
          activeServiceChargeRateProvider.overrideWith((ref) => 0.0),
          outletProfileProvider.overrideWithValue({'name': 'Outlet Retail'}),
          transactionRepositoryProvider.overrideWithValue(fakeRepo),
          outletSettingsServiceProvider.overrideWithValue(OutletSettingsService(sharedPrefs)),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: FastRetailView(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final omniField = find.byType(TextField);
      expect(omniField, findsOneWidget);

      // Type exact barcode '8999999111'
      await tester.enterText(omniField, '8999999111');
      await tester.pump(const Duration(milliseconds: 200));

      // Enter pressed directly WITHOUT pressing ArrowDown
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      // Exactly 'Indomie Goreng Spesial' must be added, matching exact barcode
      final cart = container.read(cartProvider);
      expect(cart.length, equals(1));
      expect(cart.first.name, equals('Indomie Goreng Spesial'));
    });

    testWidgets('ModalDialog scope freezes background scanner and shortcuts', (tester) async {
      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakePosRepo = FakePosRepo([itemExactBarcode]);
      final fakeRepo = FakeTransactionRepo();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPrefs),
          posModeProvider.overrideWith(() => FakePosModeNotifier(PosMode.fastRetail)),
          posRepositoryProvider.overrideWithValue(fakePosRepo),
          activePaymentMethodsProvider.overrideWith((ref) => Stream.value(sampleMethods)),
          activeShiftProvider.overrideWith((ref) => Stream.value(null)),
          heldTransactionsStreamProvider.overrideWith((ref) => Stream.value([])),
          featureGatingProvider.overrideWith((ref) => const FeatureGatingService(activeFeatures: ['pos', 'cash_drawer'])),
          activeTaxRateProvider.overrideWith((ref) => 0.0),
          activeServiceChargeRateProvider.overrideWith((ref) => 0.0),
          outletProfileProvider.overrideWithValue({'name': 'Outlet Retail'}),
          transactionRepositoryProvider.overrideWithValue(fakeRepo),
          outletSettingsServiceProvider.overrideWithValue(OutletSettingsService(sharedPrefs)),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: FastRetailView(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Manually activate modalDialog scope on manager
      container.read(posKeyboardManagerProvider.notifier).pushScope(PosKeyboardScope.modalDialog);
      expect(container.read(posKeyboardManagerProvider).isModalActive, isTrue);

      // Try pressing background shortcuts (like ? for guide)
      await tester.sendKeyEvent(LogicalKeyboardKey.slash);
      await tester.pumpAndSettle();

      // Guide dialog should not open because modal is active
      expect(find.text('Panduan Shortcut Keyboard (Fast Retail)'), findsNothing);

      // Pop modal scope
      container.read(posKeyboardManagerProvider.notifier).popScope(PosKeyboardScope.modalDialog);
      expect(container.read(posKeyboardManagerProvider).isModalActive, isFalse);
    });
  });
}
