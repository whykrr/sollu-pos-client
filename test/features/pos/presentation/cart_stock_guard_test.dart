import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/features/cart/domain/cart_item.dart';
import 'package:sollu_pos_client/features/pos/data/pos_repository.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/pos_stock_supervisor_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late PosRepository posRepo;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    posRepo = PosRepository(db);

    await db.into(db.products).insert(
          ProductsCompanion.insert(
            id: 'prod-snack',
            name: 'Keripik Singkong',
            price: const Value(15000.0),
            isAvailable: const Value(true),
            trackInventory: const Value(true),
          ),
        );

    await db.into(db.productItems).insert(
          ProductItemsCompanion.insert(
            id: 'item-snack',
            productId: 'prod-snack',
            name: 'Keripik Singkong Pedas',
            isActive: const Value(true),
            trackInventory: const Value(true),
          ),
        );

    await db.into(db.inventories).insert(
          InventoriesCompanion.insert(
            id: 'inv-snack',
            productId: 'prod-snack',
            productItemId: const Value('item-snack'),
            name: 'Keripik Singkong Pedas',
            stock: const Value(0.0), // Zero stock
            trackInventory: const Value(true),
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  group('PosStockSupervisorDialog & Pre-Checkout Stock Guard Tests', () {
    testWidgets('allows checkout immediately when allowNegativeStock is true', (tester) async {
      bool? result;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            allowNegativeStockProvider.overrideWithValue(true),
            posRepositoryProvider.overrideWithValue(posRepo),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, child) {
                  return ElevatedButton(
                    onPressed: () async {
                      final cartItem = CartItem(
                        id: 'cart-1',
                        productId: 'prod-snack',
                        productItemId: 'item-snack',
                        inventoryItemId: 'inv-snack',
                        name: 'Keripik Singkong Pedas',
                        price: 15000.0,
                        qty: 1,
                        trackInventory: true,
                      );
                      result = await PosStockSupervisorDialog.checkAndAuthorizeIfNeeded(
                        context,
                        ref: ref,
                        cart: [cartItem],
                      );
                    },
                    child: const Text('Checkout'),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Checkout'));
      await tester.pumpAndSettle();

      expect(result, true);
      expect(find.byType(PosStockSupervisorDialog), findsNothing);
    });

    testWidgets('shows supervisor dialog when allowNegativeStock is false and stock is 0, cancel returns false', (tester) async {
      bool? result;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            allowNegativeStockProvider.overrideWithValue(false),
            posRepositoryProvider.overrideWithValue(posRepo),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, child) {
                  return ElevatedButton(
                    onPressed: () async {
                      final cartItem = CartItem(
                        id: 'cart-1',
                        productId: 'prod-snack',
                        productItemId: 'item-snack',
                        inventoryItemId: 'inv-snack',
                        name: 'Keripik Singkong Pedas',
                        price: 15000.0,
                        qty: 1,
                        trackInventory: true,
                      );
                      result = await PosStockSupervisorDialog.checkAndAuthorizeIfNeeded(
                        context,
                        ref: ref,
                        cart: [cartItem],
                      );
                    },
                    child: const Text('Checkout'),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Checkout'));
      await tester.pumpAndSettle();

      expect(find.byType(PosStockSupervisorDialog), findsOneWidget);
      expect(find.text('Stok Tidak Cukup'), findsOneWidget);
      expect(find.text('Keripik Singkong Pedas'), findsOneWidget);

      // Tap Batal
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(result, false);
      expect(find.byType(PosStockSupervisorDialog), findsNothing);
    });
  });
}
