import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/cart_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/hold_cart_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/promo_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/views/fast_retail/fast_retail_cockpit.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/cart_panel.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';

class _TestEmployeeNotifier extends ActiveEmployeeNotifier {
  @override
  Map<String, dynamic>? build() => {
        'id': 'emp-1',
        'name': 'Siti',
        'role': 'Kasir',
      };
}

class _TestCartNotifier extends CartNotifier {
  final List<CartItem> _items;
  _TestCartNotifier(this._items);

  @override
  List<CartItem> build() => _items;
}

class _TestDiscountNotifier extends AppliedDiscountNotifier {
  final AppliedDiscount? _discount;
  _TestDiscountNotifier(this._discount);

  @override
  AppliedDiscount? build() => _discount;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpCockpitAtSize(
    WidgetTester tester,
    Size windowSize,
  ) async {
    tester.view.physicalSize = windowSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final settingsService = OutletSettingsService(prefs);
    await settingsService.syncSettingsPayload(data: {
      'settings': {
        'active_features': ['crm'],
        'tax_percentage': 11,
        'service_charge_percentage': 5,
      },
      'outlet': {'id': 'out-1', 'name': 'Toko Uji'},
    });

    final sampleCartItem = CartItem(
      id: 'c-1',
      productId: 'p-1',
      productItemId: 'pi-1',
      inventoryItemId: 'inv-1',
      name: 'Kopi Susu Aren Jumbo Cup',
      variantCombination: 'Dingin • Less Sugar',
      price: 25000,
      qty: 3,
      barcode: '8991234567890',
    );

    final activeShift = Shift(
      id: 'shift-1',
      outletId: 'out-1',
      userId: 'emp-1',
      shiftNumber: 1,
      openingCash: 100000,
      openingDiscrepancy: 0,
      retainedCash: 0,
      depositedCash: 0,
      status: 'open',
      openedAt: DateTime(2026, 12, 5, 8, 0),
      isOffline: false,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          activeEmployeeProvider.overrideWith(() => _TestEmployeeNotifier()),
          activeShiftProvider.overrideWith((ref) => Stream.value(activeShift)),
          heldTransactionsStreamProvider.overrideWith((ref) => Stream.value([])),
          cartProvider.overrideWith(() => _TestCartNotifier([sampleCartItem])),
          appliedDiscountProvider.overrideWith(
            () => _TestDiscountNotifier(
              const AppliedDiscount(
                name: 'Promo Member',
                type: 'percentage',
                value: 10,
              ),
            ),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: const [
                Expanded(flex: 7, child: SizedBox.expand()),
                Expanded(flex: 3, child: FastRetailCockpit()),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'FastRetailCockpit keeps TOTAL TAGIHAN and BAYAR pinned and visible without scrolling at 1280x700',
    (tester) async {
      await pumpCockpitAtSize(tester, const Size(1280, 700));

      final grandTotalFinder = find.byKey(const Key('fast_retail_grand_total_card'));
      final payButtonFinder = find.byKey(const Key('fast_retail_pay_button'));

      expect(grandTotalFinder, findsOneWidget);
      expect(find.text('TOTAL TAGIHAN'), findsOneWidget);
      expect(payButtonFinder, findsOneWidget);

      final grandTotalRect = tester.getRect(grandTotalFinder);
      final payButtonRect = tester.getRect(payButtonFinder);

      expect(grandTotalRect.top, greaterThanOrEqualTo(0));
      expect(grandTotalRect.bottom, lessThanOrEqualTo(700));
      expect(payButtonRect.bottom, lessThanOrEqualTo(700));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'FastRetailCockpit keeps TOTAL TAGIHAN and BAYAR visible without overflow at compact 1024x580',
    (tester) async {
      await pumpCockpitAtSize(tester, const Size(1024, 580));

      final grandTotalFinder = find.byKey(const Key('fast_retail_grand_total_card'));
      final payButtonFinder = find.byKey(const Key('fast_retail_pay_button'));

      expect(grandTotalFinder, findsOneWidget);
      expect(payButtonFinder, findsOneWidget);

      final grandTotalRect = tester.getRect(grandTotalFinder);
      final payButtonRect = tester.getRect(payButtonFinder);

      expect(grandTotalRect.top, greaterThanOrEqualTo(0));
      expect(grandTotalRect.bottom, lessThanOrEqualTo(580));
      expect(payButtonRect.bottom, lessThanOrEqualTo(580));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CartPanel renders Total and BAYAR without overflow at compact 1024x580',
    (tester) async {
      tester.view.physicalSize = const Size(1024, 580);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final sampleCartItem = CartItem(
        id: 'c-1',
        productId: 'p-1',
        productItemId: 'pi-1',
        inventoryItemId: 'inv-1',
        name: 'Kopi Susu Aren',
        price: 25000,
        qty: 2,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            cartProvider.overrideWith(() => _TestCartNotifier([sampleCartItem])),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 7, child: SizedBox.expand()),
                  Expanded(flex: 3, child: CartPanel()),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final bayarFinder = find.text('BAYAR');
      expect(find.text('Total'), findsOneWidget);
      expect(bayarFinder, findsOneWidget);
      expect(tester.getRect(bayarFinder).bottom, lessThanOrEqualTo(580));
      expect(tester.takeException(), isNull);
    },
  );
}
