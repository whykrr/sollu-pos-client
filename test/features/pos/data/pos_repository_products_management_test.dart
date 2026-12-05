import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/features/pos/data/pos_repository.dart';

void main() {
  late AppDatabase db;
  late PosRepository repository;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repository = PosRepository(db);

    await db.into(db.productCategories).insert(
          ProductCategoriesCompanion.insert(
            id: 'cat-1',
            name: 'Minuman',
            sortOrder: const Value(1),
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'watchAllVariantItems returns both active and inactive items while getCatalogProducts strictly returns active only',
    () async {
      // Active product + active item
      await db.into(db.products).insert(
            ProductsCompanion.insert(
              id: 'prod-1',
              name: 'Kopi Susu',
              categoryId: const Value('cat-1'),
              price: const Value(18000.0),
              isAvailable: const Value(true),
              trackInventory: const Value(true),
            ),
          );
      await db.into(db.productItems).insert(
            ProductItemsCompanion.insert(
              id: 'pi-1',
              productId: 'prod-1',
              name: 'Kopi Susu Regular',
              variantCombination: const Value('Regular'),
              sku: const Value('KPI-REG'),
              barcode: const Value('8990001'),
              trackInventory: const Value(true),
              isActive: const Value(true),
            ),
          );
      await db.into(db.inventories).insert(
            InventoriesCompanion.insert(
              id: 'inv-1',
              productId: 'prod-1',
              productItemId: const Value('pi-1'),
              name: 'Kopi Susu Regular',
              stock: const Value(12.0),
              trackInventory: const Value(true),
              isActive: const Value(true),
            ),
          );
      // Local reservation -2 => effective stock 10
      await db.into(db.localStockReservations).insert(
            LocalStockReservationsCompanion.insert(
              id: 'res-1',
              outboxKey: 'outbox-1',
              inventoryItemId: 'inv-1',
              deltaQty: -2.0,
            ),
          );

      // Inactive variant on active parent
      await db.into(db.productItems).insert(
            ProductItemsCompanion.insert(
              id: 'pi-2',
              productId: 'prod-1',
              name: 'Kopi Susu Large',
              variantCombination: const Value('Large'),
              sku: const Value('KPI-LRG'),
              trackInventory: const Value(true),
              isActive: const Value(false),
            ),
          );

      // Inactive parent product
      await db.into(db.products).insert(
            ProductsCompanion.insert(
              id: 'prod-2',
              name: 'Teh Tarik',
              categoryId: const Value('cat-1'),
              price: const Value(15000.0),
              isAvailable: const Value(false),
            ),
          );
      await db.into(db.productItems).insert(
            ProductItemsCompanion.insert(
              id: 'pi-3',
              productId: 'prod-2',
              name: 'Teh Tarik',
              isActive: const Value(true),
            ),
          );

      final catalogItems = await repository.getCatalogProducts().get();
      expect(catalogItems.map((e) => e.id).toList(), ['pi-1']);

      final allManagementItems = await repository.watchAllVariantItems().first;
      expect(allManagementItems.length, 3);

      final activeItem = allManagementItems.firstWhere((e) => e.id == 'pi-1');
      expect(activeItem.isActive, isTrue);
      expect(activeItem.stock, 10.0);

      final inactiveVariant = allManagementItems.firstWhere((e) => e.id == 'pi-2');
      expect(inactiveVariant.isActive, isFalse);

      final inactiveParentItem =
          allManagementItems.firstWhere((e) => e.id == 'pi-3');
      expect(inactiveParentItem.isActive, isFalse);

      // Re-enabling pi-3 also activates parent prod-2 so it becomes effectiveActive
      await repository.toggleInventoryActiveStatus('pi-3', true, false);
      final refreshed = await repository.watchAllVariantItems().first;
      expect(refreshed.firstWhere((e) => e.id == 'pi-3').isActive, isTrue);
    },
  );

  test('getProductDetail resolves category, variants, reservations, and modifiers', () async {
    await db.into(db.products).insert(
          ProductsCompanion.insert(
            id: 'prod-detail',
            name: 'Matcha Latte',
            categoryId: const Value('cat-1'),
            price: const Value(24000.0),
            isAvailable: const Value(true),
            hasVariants: const Value(true),
            hasModifiers: const Value(true),
            trackInventory: const Value(true),
          ),
        );
    await db.into(db.productItems).insert(
          ProductItemsCompanion.insert(
            id: 'pi-detail-1',
            productId: 'prod-detail',
            name: 'Matcha Latte Iced',
            variantCombination: const Value('Iced'),
            sku: const Value('MTC-ICE'),
            trackInventory: const Value(true),
            isActive: const Value(true),
          ),
        );
    await db.into(db.modifierGroups).insert(
          ModifierGroupsCompanion.insert(
            id: 'mg-1',
            name: 'Extra Topping',
            type: const Value('checkbox'),
            minSelected: const Value(0),
            maxSelected: const Value(2),
          ),
        );
    await db.into(db.productModifierGroups).insert(
          ProductModifierGroupsCompanion.insert(
            productId: 'prod-detail',
            modifierGroupId: 'mg-1',
          ),
        );
    await db.into(db.modifierOptions).insert(
          ModifierOptionsCompanion.insert(
            id: 'mo-1',
            modifierGroupId: 'mg-1',
            name: 'Oat Milk',
            price: const Value(6000.0),
          ),
        );

    final items = await repository.watchAllVariantItems().first;
    final detail = await repository.getProductDetail(items.first);

    expect(detail, isNotNull);
    expect(detail!.categoryName, 'Minuman');
    expect(detail.variants.length, 1);
    expect(detail.variants.first.sku, 'MTC-ICE');
    expect(detail.modifierGroups.length, 1);
    expect(detail.modifierGroups.first.name, 'Extra Topping');
    expect(detail.modifierGroups.first.options.first.name, 'Oat Milk');
  });

  test(
    'watchAllVariantItems and getCatalogProducts deduplicate orphaned product_prices and multiple inventories',
    () async {
      await db.into(db.products).insert(
            ProductsCompanion.insert(
              id: 'prod-milk-tea',
              name: 'Milk Tea',
              categoryId: const Value('cat-1'),
              sku: const Value('PRD001'),
              price: const Value(25000.0),
              isAvailable: const Value(true),
              trackInventory: const Value(false),
            ),
          );
      await db.into(db.productItems).insert(
            ProductItemsCompanion.insert(
              id: 'pi-milk-tea',
              productId: 'prod-milk-tea',
              name: 'Milk Tea',
              sku: const Value('PRD001'),
              barcode: const Value('899123456001'),
              trackInventory: const Value(false),
              isActive: const Value(true),
            ),
          );
      // Simulate duplicate orphaned base prices + item price
      await db.into(db.productPrices).insert(
            ProductPricesCompanion.insert(
              id: '01a23ed2-old-uuid',
              productId: 'prod-milk-tea',
              amount: const Value(25000.0),
            ),
          );
      await db.into(db.productPrices).insert(
            ProductPricesCompanion.insert(
              id: '01a242bb-new-uuid',
              productId: 'prod-milk-tea',
              amount: const Value(27000.0),
            ),
          );
      // Simulate duplicate inventories rows for the same single product
      await db.into(db.inventories).insert(
            InventoriesCompanion.insert(
              id: 'inv-stale',
              productId: 'prod-milk-tea',
              name: '',
              trackInventory: const Value(false),
              isActive: const Value(false),
            ),
          );
      await db.into(db.inventories).insert(
            InventoriesCompanion.insert(
              id: 'inv-linked',
              productId: 'prod-milk-tea',
              productItemId: const Value('pi-milk-tea'),
              name: 'Milk Tea',
              trackInventory: const Value(false),
              isActive: const Value(true),
            ),
          );

      final allItems = await repository.watchAllVariantItems().first;
      final catalogItems = await repository.getCatalogProducts().get();

      expect(allItems.where((e) => e.id == 'pi-milk-tea').length, 1);
      expect(catalogItems.where((e) => e.id == 'pi-milk-tea').length, 1);
    },
  );
}
