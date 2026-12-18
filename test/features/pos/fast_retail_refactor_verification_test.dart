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
import 'package:sollu_pos_client/features/pos/presentation/views/fast_retail/fast_retail_cancel_cart_dialog.dart';
import 'package:sollu_pos_client/features/pos/presentation/views/fast_retail/fast_retail_checkout_dialog.dart';
import 'package:sollu_pos_client/features/pos/presentation/views/fast_retail/fast_retail_table_pane.dart';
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
  Transaction? lastCreatedTransaction;
  PaymentMethod? lastCreatedPaymentMethod;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<({Transaction transaction, TransactionDetailData detail})> createTransaction({
    String? shiftId,
    String? cashierId,
    String? customerId,
    required List<CartItem> items,
    required double subtotal,
    required double discountAmount,
    String? discountType,
    double? discountValue,
    String? promoName,
    String? promoId,
    required double taxAmount,
    double serviceChargeAmount = 0.0,
    required double total,
    PaymentMethod? paymentMethod,
    double? cashReceived,
    double? changeAmount,
    List<({
      String? paymentMethodId,
      double amount,
      double changeAmount,
      String? paymentReference,
    })>? multiPayments,
    String? notes,
    String outletId = 'default-outlet',
    String type = 'walk_in',
  }) async {
    final now = DateTime.now();
    final tx = Transaction(
      id: 'tx-test-999',
      outletId: outletId,
      shiftId: shiftId,
      customerId: customerId,
      channel: 'pos',
      type: type,
      transactionNumber: 'TRX-2026-999',
      subtotal: subtotal,
      discountAmount: discountAmount,
      discountType: discountType,
      discountValue: discountValue,
      promoName: promoName,
      taxAmount: taxAmount,
      serviceChargeAmount: serviceChargeAmount,
      shippingFee: 0.0,
      total: total,
      paymentStatus: 'paid',
      status: 'completed',
      notes: notes,
      isOffline: false,
      offlineId: null,
      syncStatus: 'synced',
      syncAttempts: 0,
      lastSyncError: null,
      lastSyncAttemptAt: null,
      dueDate: null,
      createdAt: now,
      updatedAt: now,
    );
    lastCreatedTransaction = tx;
    lastCreatedPaymentMethod = paymentMethod;

    final dummyDetail = TransactionDetailData(
      transaction: tx,
      items: const [],
      modifiersByItemId: const {},
      payments: const [],
      paymentMethod: paymentMethod,
    );

    return (transaction: tx, detail: dummyDetail);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences sharedPrefs;
  late FakeTransactionRepo fakeRepo;

  final sampleMethods = [
    PaymentMethod(
      id: 'method-cash',
      name: 'Tunai',
      type: 'cash',
      openCashDrawer: true,
      referencePolicy: 'optional',
      isSystem: true,
      isActive: true,
    ),
    PaymentMethod(
      id: 'method-qris-bca',
      name: 'QRIS BCA',
      type: 'qris',
      provider: 'BCA',
      openCashDrawer: false,
      referencePolicy: 'optional',
      isSystem: false,
      isActive: true,
    ),
    PaymentMethod(
      id: 'method-qris-dinamis',
      name: 'QRIS Dinamis',
      type: 'qris',
      provider: 'ShopeePay',
      openCashDrawer: false,
      referencePolicy: 'optional',
      isSystem: false,
      isActive: true,
    ),
  ];

  final sampleCartItem = CartItem(
    id: 'cart-1',
    productId: 'prod-1',
    productItemId: 'item-1',
    inventoryItemId: '',
    name: 'Kemeja Flannel Merah XL',
    price: 50000.0,
    qty: 2,
    barcode: '899001',
    sku: 'KFM-XL',
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    sharedPrefs = await SharedPreferences.getInstance();
    fakeRepo = FakeTransactionRepo();
  });

  group('Fast Retail Refactor: Table Pane & Column Cleanup', () {
    testWidgets('FastRetailTablePane does NOT render "Varian / Modifier" column', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final container = ProviderContainer();
      container.read(cartProvider.notifier).addItem(sampleCartItem);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: FastRetailTablePane(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Headers verification
      expect(find.text('No'), findsOneWidget);
      expect(find.text('Barcode / SKU'), findsOneWidget);
      expect(find.text('Nama Produk'), findsOneWidget);
      expect(find.text('Qty'), findsOneWidget);
      expect(find.text('Harga'), findsOneWidget);
      expect(find.text('Diskon'), findsOneWidget);
      expect(find.text('Subtotal'), findsOneWidget);

      // 'Varian / Modifier' header column is completely absent
      expect(find.text('Varian / Modifier'), findsNothing);

      // Product item name is displayed directly
      expect(find.text('Kemeja Flannel Merah XL'), findsOneWidget);
    });
  });

  group('Fast Retail Refactor: Checkout Dialog & Keyboard Operations', () {
    testWidgets('Checkout dialog has NO virtual numpad and input starts empty', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPrefs),
          posModeProvider.overrideWith(() => FakePosModeNotifier(PosMode.fastRetail)),
          activePaymentMethodsProvider.overrideWith((ref) => Stream.value(sampleMethods)),
          activeShiftProvider.overrideWith((ref) => Stream.value(null)),
          outletProfileProvider.overrideWithValue({'name': 'Outlet Retail'}),
          transactionRepositoryProvider.overrideWithValue(fakeRepo),
          outletSettingsServiceProvider.overrideWithValue(OutletSettingsService(sharedPrefs)),
        ],
      );
      container.read(cartProvider.notifier).addItem(sampleCartItem);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: FastRetailCheckoutDialog(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Total Tagihan is displayed: Rp 100.000 (2 * 50.000)
      expect(find.text('TOTAL TAGIHAN'), findsOneWidget);
      // Total Tagihan, template chip, and initial Kurang Pembayaran show Rp 100.000
      expect(find.text('Rp 100.000'), findsNWidgets(3));

      // NO virtual numpad buttons
      expect(find.widgetWithText(InkWell, 'DEL'), findsNothing);
      expect(find.widgetWithText(InkWell, 'PAS'), findsNothing);
      expect(find.widgetWithText(InkWell, '00'), findsNothing);

      // Input Uang Diterima starts EMPTY ('')
      final textFieldFinder = find.byType(TextField);
      expect(textFieldFinder, findsOneWidget);
      final textField = tester.widget<TextField>(textFieldFinder);
      expect(textField.controller?.text, isEmpty);

      // Kurang Pembayaran is shown because cash received is 0
      expect(find.text('Kurang Pembayaran'), findsOneWidget);

      // Press Space: Fills Uang Pas (Rp 100.000)
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();

      expect(textField.controller?.text, equals('100.000'));
      expect(find.text('Kembalian Pelanggan'), findsOneWidget);

      // Press Enter: Submits payment
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      // Success modal appears
      expect(find.text('Pembayaran Berhasil!'), findsOneWidget);
      expect(find.text('No. Transaksi: TRX-2026-999'), findsOneWidget);
      expect(find.text('Cetak Ulang (P)'), findsOneWidget);
      expect(find.text('Selesai (Enter)'), findsOneWidget);

      // Press Enter on success dialog: completes and closes
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
    });

    testWidgets('Switches to QRIS via Alt+2 and selects QRIS sub-option with ArrowDown', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPrefs),
          posModeProvider.overrideWith(() => FakePosModeNotifier(PosMode.fastRetail)),
          activePaymentMethodsProvider.overrideWith((ref) => Stream.value(sampleMethods)),
          activeShiftProvider.overrideWith((ref) => Stream.value(null)),
          outletProfileProvider.overrideWithValue({'name': 'Outlet Retail'}),
          transactionRepositoryProvider.overrideWithValue(fakeRepo),
          outletSettingsServiceProvider.overrideWithValue(OutletSettingsService(sharedPrefs)),
        ],
      );
      container.read(cartProvider.notifier).addItem(sampleCartItem);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: FastRetailCheckoutDialog(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Categories: Only Tunai and QRIS (Kartu and Transfer are absent from sampleMethods)
      expect(find.text('Tunai'), findsOneWidget);
      expect(find.text('QRIS'), findsOneWidget);
      expect(find.text('Kartu EDC'), findsNothing);
      expect(find.text('Transfer'), findsNothing);

      // Switch to QRIS using Alt+2
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();

      // QRIS sub-options are displayed as chips
      expect(find.widgetWithText(ChoiceChip, 'QRIS BCA'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'QRIS Dinamis'), findsOneWidget);

      // Navigate to second QRIS using ArrowDown
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();

      // Submit payment with Enter
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(fakeRepo.lastCreatedTransaction, isNotNull);
      expect(fakeRepo.lastCreatedPaymentMethod?.name, equals('QRIS Dinamis'));
    });
  });

  group('Fast Retail Refactor: Cancel Cart Dialog (Keyboard Operations)', () {
    testWidgets('FastRetailCancelCartDialog cancels with Escape key', (tester) async {
      bool? dialogResult;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  dialogResult = await FastRetailCancelCartDialog.show(ctx);
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Batalkan Transaksi?'), findsOneWidget);

      // Press Esc to dismiss
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.text('Batalkan Transaksi?'), findsNothing);
      expect(dialogResult, isFalse);
    });

    testWidgets('FastRetailCancelCartDialog confirms immediately with Enter key (default focus on Ya, Batalkan)', (tester) async {
      bool? dialogResult;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  dialogResult = await FastRetailCancelCartDialog.show(ctx);
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Batalkan Transaksi?'), findsOneWidget);

      // Default focus is already on 'Ya, Batalkan (Enter)'. Pressing Enter immediately confirms void!
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(find.text('Batalkan Transaksi?'), findsNothing);
      expect(dialogResult, isTrue);
    });

    testWidgets('FastRetailCancelCartDialog navigates to Batal via ArrowLeft and executes with Enter', (tester) async {
      bool? dialogResult;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  dialogResult = await FastRetailCancelCartDialog.show(ctx);
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Batalkan Transaksi?'), findsOneWidget);

      // Navigate to 'Batal' via ArrowLeft
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();

      // Press Enter to cancel
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(find.text('Batalkan Transaksi?'), findsNothing);
      expect(dialogResult, isFalse);
    });
  });

  group('Fast Retail Refactor: Scanning, Debounce & Zero-Interference Notification', () {
    testWidgets('Scanning item with variants directly adds to cart without VariantDialog and without SnackBar', (tester) async {
      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final variantItem = PosItem(
        id: 'prod-shirt-xl',
        name: 'Kemeja Flannel Merah XL',
        price: 75000.0,
        stock: 10,
        unit: 'pcs',
        productType: 'product',
        isActive: true,
        hasVariants: true,
        isProductMode: false,
        barcode: '899888777',
        sku: 'SHIRT-RED-XL',
        variantCombination: 'Merah, XL',
      );

      final fakePosRepo = FakePosRepo([variantItem]);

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

      // Enter barcode into omni-bar and submit
      final omniField = find.byType(TextField);
      expect(omniField, findsOneWidget);
      await tester.enterText(omniField, '899888777');
      await tester.pumpAndSettle();

      // Submit via Enter
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      // 1. Item directly added to cart
      final cart = container.read(cartProvider);
      expect(cart.length, equals(1));
      expect(cart.first.name, equals('Kemeja Flannel Merah XL'));
      expect(cart.first.qty, equals(1));

      // 2. NO VariantDialog appears
      expect(find.text('Pilih Varian'), findsNothing);

      // 3. NO green success SnackBar on scan
      expect(find.byType(SnackBar), findsNothing);

      // 4. Retail standard: Consecutive rapid scans of identical item increments quantity reliably (1 initial + 1 + 1 = 3)
      await tester.enterText(omniField, '899888777');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.enterText(omniField, '899888777');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      final updatedCart = container.read(cartProvider);
      expect(updatedCart.first.qty, equals(3));
    });

    testWidgets('Trailing Enter on empty omni-bar immediately after barcode scan does NOT trigger checkout', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final variantItem = PosItem(
        id: 'var-1',
        name: 'Kemeja Flannel Merah XL',
        price: 50000.0,
        stock: 10,
        unit: 'pcs',
        productType: 'product',
        isActive: true,
        hasVariants: true,
        isProductMode: false,
        barcode: '899888777',
        sku: 'SHIRT-RED-XL',
        variantCombination: 'Merah, XL',
      );

      final fakePosRepo = FakePosRepo([variantItem]);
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

      // Scan barcode (first Enter submits query)
      await tester.enterText(omniField, '899888777');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 30));

      // Trailing Enter from scanner suffix arrives immediately within 30ms on empty omni-bar
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      // Item added to cart and omni-bar cleared
      expect(container.read(cartProvider).length, equals(1));

      // Checkout dialog MUST NOT be opened by scanner trailing Enter within micro-window!
      expect(find.byType(FastRetailCheckoutDialog), findsNothing);

      // Advance clock past micro-window cooldown (> 150ms)
      await tester.pump(const Duration(milliseconds: 200));

      // Intentional manual Enter from cashier opens checkout
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      // Checkout dialog is now opened
      expect(find.byType(FastRetailCheckoutDialog), findsOneWidget);
    });

    testWidgets('Quick cash chips keyboard shortcuts & click do not lose Enter tender state', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeRepo = FakeTransactionRepo();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPrefs),
          posModeProvider.overrideWith(() => FakePosModeNotifier(PosMode.fastRetail)),
          activePaymentMethodsProvider.overrideWith((ref) => Stream.value(sampleMethods)),
          activeShiftProvider.overrideWith((ref) => Stream.value(null)),
          outletProfileProvider.overrideWithValue({'name': 'Outlet Retail'}),
          transactionRepositoryProvider.overrideWithValue(fakeRepo),
          outletSettingsServiceProvider.overrideWithValue(OutletSettingsService(sharedPrefs)),
        ],
      );
      container.read(cartProvider.notifier).addItem(sampleCartItem);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: FastRetailCheckoutDialog(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initial state: input empty
      final textFieldFinder = find.byType(TextField);
      final textField = tester.widget<TextField>(textFieldFinder);
      expect(textField.controller?.text, isEmpty);

      // Test ArrowDown navigation: Cycles to template nominal
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(textField.controller?.text, isNotEmpty);

      // Test F1 / Ctrl+1 shortcut
      await tester.sendKeyEvent(LogicalKeyboardKey.f1);
      await tester.pumpAndSettle();
      expect(textField.controller?.text, isNotEmpty);

      // Click template chip directly (e.g. chip containing 'Ctrl+1')
      final chipFinder = find.text('Ctrl+1');
      expect(chipFinder, findsOneWidget);
      await tester.tap(chipFinder);
      await tester.pumpAndSettle();

      // Test Uang Pas via Space
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(textField.controller?.text, equals('100.000'));

      // Press Enter to complete payment: Enter must NOT be trapped or swallowed!
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      // Payment completed successfully!
      expect(find.text('Pembayaran Berhasil!'), findsOneWidget);
      expect(fakeRepo.lastCreatedTransaction, isNotNull);
    });
  });
}
