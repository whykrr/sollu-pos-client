import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_status_button.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/auth/presentation/widgets/pos_cashier_badge.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/cart_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/hold_cart_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/views/fast_retail/fast_retail_cockpit.dart';
import 'package:sollu_pos_client/features/pos/presentation/views/fast_retail/fast_retail_header.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';

class _TestEmployeeNotifier extends ActiveEmployeeNotifier {
  final String _name;
  _TestEmployeeNotifier([this._name = 'Budi Santoso']);

  @override
  Map<String, dynamic>? build() => {
        'id': 'emp-1',
        'name': _name,
        'role': 'Kasir',
      };
}

class _TestCartNotifier extends CartNotifier {
  final List<CartItem> _items;
  _TestCartNotifier(this._items);

  @override
  List<CartItem> build() => _items;
}

class _FakeSyncStatusNotifier extends SyncStatusNotifier {
  @override
  SyncStatusState build() => const SyncStatusState(isOnline: true);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    dotenv.testLoad(fileInput: 'API_BASE_URL=http://api.sollu.test');
  });

  Future<SharedPreferences> createPrefs({
    List<String> activeFeatures = const [],
    String shiftMode = 'shared_drawer',
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final service = OutletSettingsService(prefs);
    await service.syncSettingsPayload(data: {
      'settings': {
        'active_features': activeFeatures,
        'shift_mode': shiftMode,
      },
      'outlet': {'id': 'out-1', 'name': 'Toko Uji'},
    });
    return prefs;
  }

  Transaction sampleTx(String id) => Transaction(
        id: id,
        outletId: 'out-1',
        channel: 'pos',
        type: 'walk_in',
        transactionNumber: 'TRX-$id',
        subtotal: 25000,
        discountAmount: 0,
        taxAmount: 0,
        serviceChargeAmount: 0,
        shippingFee: 0,
        total: 25000,
        paymentStatus: 'paid',
        status: 'completed',
        isOffline: false,
        syncStatus: 'synced',
        syncAttempts: 0,
        createdAt: DateTime(2026, 12, 19, 9, 0),
        updatedAt: DateTime(2026, 12, 19, 9, 0),
      );

  Shift sampleShift() => Shift(
        id: 'shift-2',
        outletId: 'out-1',
        userId: 'emp-1',
        shiftNumber: 2,
        openingCash: 100000,
        openingDiscrepancy: 0,
        retainedCash: 0,
        depositedCash: 0,
        status: 'open',
        openedAt: DateTime(2026, 12, 19, 8, 0),
        isOffline: false,
      );

  HeldTransaction sampleHeld(String id) => HeldTransaction(
        id: id,
        outletId: 'out-1',
        holdLabel: 'Meja $id',
        subtotal: 10000,
        discountAmount: 0,
        taxAmount: 0,
        serviceChargeAmount: 0,
        total: 10000,
        cartPayload: '[]',
        heldAt: DateTime(2026, 12, 19, 8, 30),
        createdAt: DateTime(2026, 12, 19, 8, 30),
      );

  testWidgets(
    'FastRetailHeader keeps only 3 right controls, adaptive logo, and wide omnibar',
    (tester) async {
      final prefs = await createPrefs(
        activeFeatures: ['shift_cashier', 'cash_drawer'],
      );
      final searchCtrl = TextEditingController();
      final focusNode = FocusNode();
      addTearDown(() {
        searchCtrl.dispose();
        focusNode.dispose();
      });

      // Wide viewport (>= 1280px): wordmark logo
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      var reprintCount = 0;
      var drawerCount = 0;
      var guideCount = 0;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            activeEmployeeProvider.overrideWith(() => _TestEmployeeNotifier()),
            syncStatusProvider.overrideWith(_FakeSyncStatusNotifier.new),
            currentShiftTransactionsProvider.overrideWith(
              (ref) => Stream.value([sampleTx('1'), sampleTx('2')]),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              appBar: FastRetailHeader(
                searchController: searchCtrl,
                searchFocusNode: focusNode,
                onFocusTable: () {},
                onBarcodeOrSearchSubmit: (_, _) {},
                onItemPickedFromDropdown: (_) {},
                onEmptyEnterCheckout: () {},
                onClearCartRequested: () {},
                onBackToDashboard: () {},
                onReprintLastReceipt: () => reprintCount++,
                onOpenCashDrawer: () => drawerCount++,
                onOpenGuide: () => guideCount++,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Adaptive wide logo
      expect(find.byKey(const Key('fast_retail_logo_wide')), findsOneWidget);
      expect(find.byKey(const Key('fast_retail_logo_compact')), findsNothing);

      // Exactly the 3 compact right controls
      expect(find.byType(SyncStatusButton), findsOneWidget);
      expect(find.byType(PosCashierBadge), findsOneWidget);
      expect(find.byKey(const Key('fast_retail_header_menu_button')), findsOneWidget);

      // Removed cluttered controls from top bar
      expect(find.text('Online'), findsNothing);
      expect(find.text('Offline'), findsNothing);
      expect(find.textContaining('Shift #'), findsNothing);
      expect(find.text('Kas'), findsNothing);
      expect(find.textContaining('Riwayat ('), findsNothing);
      expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);

      // Overflow menu contains enterprise actions & triggers callbacks
      await tester.tap(find.byKey(const Key('fast_retail_header_menu_button')));
      await tester.pumpAndSettle();
      expect(find.text('Riwayat Transaksi'), findsOneWidget);
      expect(find.text('Mutasi Kas'), findsOneWidget);
      expect(find.text('Cetak Ulang Struk'), findsOneWidget);
      expect(find.text('Buka Laci Kasir'), findsOneWidget);
      expect(find.text('Panduan Keyboard'), findsOneWidget);

      await tester.tap(find.text('Cetak Ulang Struk'));
      await tester.pumpAndSettle();
      expect(reprintCount, 1);

      await tester.tap(find.byKey(const Key('fast_retail_header_menu_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buka Laci Kasir'));
      await tester.pumpAndSettle();
      expect(drawerCount, 1);

      await tester.tap(find.byKey(const Key('fast_retail_header_menu_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Panduan Keyboard'));
      await tester.pumpAndSettle();
      expect(guideCount, 1);

      // Narrow viewport (< 1280px): compact logo & generous omnibar
      tester.view.physicalSize = const Size(1024, 700);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('fast_retail_logo_compact')), findsOneWidget);
      expect(find.byKey(const Key('fast_retail_logo_wide')), findsNothing);
      final omniWidth = tester.getSize(find.byType(TextField)).width;
      expect(omniWidth, greaterThanOrEqualTo(600));
    },
  );

  testWidgets(
    'FastRetailHeader hides shift & drawer menu items for micro outlets',
    (tester) async {
      final prefs = await createPrefs(activeFeatures: []);
      final searchCtrl = TextEditingController();
      final focusNode = FocusNode();
      addTearDown(() {
        searchCtrl.dispose();
        focusNode.dispose();
      });

      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            activeEmployeeProvider.overrideWith(() => _TestEmployeeNotifier()),
            syncStatusProvider.overrideWith(_FakeSyncStatusNotifier.new),
            currentShiftTransactionsProvider.overrideWith(
              (ref) => Stream.value(<Transaction>[]),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              appBar: FastRetailHeader(
                searchController: searchCtrl,
                searchFocusNode: focusNode,
                onFocusTable: () {},
                onBarcodeOrSearchSubmit: (_, _) {},
                onItemPickedFromDropdown: (_) {},
                onEmptyEnterCheckout: () {},
                onClearCartRequested: () {},
                onBackToDashboard: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('fast_retail_header_menu_button')));
      await tester.pumpAndSettle();

      expect(find.text('Riwayat Transaksi'), findsOneWidget);
      expect(find.text('Cetak Ulang Struk'), findsOneWidget);
      expect(find.text('Panduan Keyboard'), findsOneWidget);
      expect(find.text('Mutasi Kas'), findsNothing);
      expect(find.text('Buka Laci Kasir'), findsNothing);
    },
  );

  testWidgets(
    'FastRetailCockpit displays Shift header, 3x3 vertical deck tiles, badges, and triggers callbacks',
    (tester) async {
      final prefs = await createPrefs(
        activeFeatures: ['shift_cashier', 'crm'],
        shiftMode: 'dedicated',
      );
      tester.view.physicalSize = const Size(1280, 760);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final sampleItem = CartItem(
        id: 'c-1',
        productId: 'p-1',
        productItemId: 'pi-1',
        inventoryItemId: 'inv-1',
        name: 'Teh Botol',
        price: 5000,
        qty: 2,
      );

      var historyTapped = false;
      var cashTapped = false;
      var reprintTapped = false;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            activeEmployeeProvider.overrideWith(() => _TestEmployeeNotifier()),
            activeShiftProvider.overrideWith((ref) => Stream.value(sampleShift())),
            heldTransactionsStreamProvider.overrideWith(
              (ref) => Stream.value([sampleHeld('1'), sampleHeld('2')]),
            ),
            currentShiftTransactionsProvider.overrideWith(
              (ref) => Stream.value([sampleTx('101')]),
            ),
            cartProvider.overrideWith(() => _TestCartNotifier([sampleItem])),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Expanded(flex: 7, child: SizedBox.expand()),
                  Expanded(
                    flex: 3,
                    child: FastRetailCockpit(
                      onHistory: () => historyTapped = true,
                      onCashMovement: () => cashTapped = true,
                      onReprint: () => reprintTapped = true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Shift header replaces static KASIR AKTIF & stale clock
      expect(find.text('Shift #2'), findsOneWidget);
      expect(find.text('Dedicated Shift'), findsOneWidget);
      expect(find.byKey(const Key('fast_retail_shift_action_button')), findsOneWidget);
      expect(find.text('Tutup Shift'), findsOneWidget);
      expect(find.text('KASIR AKTIF'), findsNothing);
      expect(find.textContaining('WIB'), findsNothing);

      // All 9 vertical tiles rendered
      for (final keyName in [
        'deck_tile_hold',
        'deck_tile_recall',
        'deck_tile_discount',
        'deck_tile_history',
        'deck_tile_cash',
        'deck_tile_reprint',
        'deck_tile_delete',
        'deck_tile_cancel',
        'deck_tile_guide',
      ]) {
        expect(find.byKey(Key(keyName)), findsOneWidget);
      }

      // Badge counts rendered on Recall (2) and Riwayat (1)
      expect(find.descendant(of: find.byKey(const Key('deck_tile_recall')), matching: find.text('2')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('deck_tile_history')), matching: find.text('1')), findsOneWidget);

      await tester.tap(find.byKey(const Key('deck_tile_history')));
      await tester.tap(find.byKey(const Key('deck_tile_cash')));
      await tester.tap(find.byKey(const Key('deck_tile_reprint')));
      expect(historyTapped, isTrue);
      expect(cashTapped, isTrue);
      expect(reprintTapped, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'FastRetailCockpit hides Shift action and Kas tile for micro outlets and reflows row 2',
    (tester) async {
      final prefs = await createPrefs(activeFeatures: []);
      tester.view.physicalSize = const Size(1024, 580);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            activeEmployeeProvider.overrideWith(() => _TestEmployeeNotifier('Sari')),
            activeShiftProvider.overrideWith((ref) => Stream.value(null)),
            heldTransactionsStreamProvider.overrideWith((ref) => Stream.value([])),
            currentShiftTransactionsProvider.overrideWith(
              (ref) => Stream.value(<Transaction>[]),
            ),
            cartProvider.overrideWith(() => _TestCartNotifier([])),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 7, child: SizedBox.expand()),
                  Expanded(flex: 3, child: FastRetailCockpit()),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('fast_retail_shift_action_button')), findsNothing);
      expect(find.text('Sari'), findsOneWidget);
      expect(find.byKey(const Key('deck_tile_cash')), findsNothing);
      expect(find.byKey(const Key('deck_tile_history')), findsOneWidget);
      expect(find.byKey(const Key('deck_tile_reprint')), findsOneWidget);

      // Row 2 reflows evenly across both remaining tiles
      final historyWidth = tester.getSize(find.byKey(const Key('deck_tile_history'))).width;
      final reprintWidth = tester.getSize(find.byKey(const Key('deck_tile_reprint'))).width;
      final holdWidth = tester.getSize(find.byKey(const Key('deck_tile_hold'))).width;
      expect(historyWidth, closeTo(reprintWidth, 0.5));
      expect(historyWidth, greaterThan(holdWidth));
      expect(tester.takeException(), isNull);
    },
  );
}
