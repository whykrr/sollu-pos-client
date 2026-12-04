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
            id: 'cat-retail',
            name: 'Retail Category',
            sortOrder: const Value(1),
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  group('PosRepository Catalog Filter Tests (is_available & is_active)', () {
    test('getCatalogProducts strictly filters is_available=true and is_active=true', () async {
      // Product 1: Valid active POS product
      await db.into(db.products).insert(
            ProductsCompanion.insert(
              id: 'prod-pos-active',
              name: 'Kopi Susu POS',
              categoryId: const Value('cat-retail'),
              price: const Value(18000.0),
              isAvailable: const Value(true),
              productType: const Value('basic'),
              unit: const Value('Cup'),
            ),
          );
      await db.into(db.productItems).insert(
            ProductItemsCompanion.insert(
              id: 'item-pos-active',
              productId: 'prod-pos-active',
              name: 'Kopi Susu POS Regular',
              isActive: const Value(true),
              unit: const Value('Cup'),
            ),
          );

      // Product 2: Valid active POS product (sellable=false from backend no longer disables POS item)
      await db.into(db.products).insert(
            ProductsCompanion.insert(
              id: 'prod-pos-nosellable',
              name: 'Item Khusus Kasir',
              categoryId: const Value('cat-retail'),
              price: const Value(25000.0),
              isAvailable: const Value(true),
              productType: const Value('basic'),
              unit: const Value('Pcs'),
            ),
          );
      await db.into(db.productItems).insert(
            ProductItemsCompanion.insert(
              id: 'item-pos-nosellable',
              productId: 'prod-pos-nosellable',
              name: 'Item Khusus Kasir',
              isActive: const Value(true),
              unit: const Value('Pcs'),
            ),
          );

      // Product 3: Hidden from POS (isAvailable = false, e.g. is_show = false)
      await db.into(db.products).insert(
            ProductsCompanion.insert(
              id: 'prod-wholesale-only',
              name: 'Barang Grosir B2B',
              categoryId: const Value('cat-retail'),
              price: const Value(100000.0),
              isAvailable: const Value(false),
              productType: const Value('basic'),
              unit: const Value('Dus'),
            ),
          );
      await db.into(db.productItems).insert(
            ProductItemsCompanion.insert(
              id: 'item-wholesale-only',
              productId: 'prod-wholesale-only',
              name: 'Barang Grosir B2B Dus',
              isActive: const Value(true),
              unit: const Value('Dus'),
            ),
          );

      // Product 4: Inactive item (isActive = false)
      await db.into(db.products).insert(
            ProductsCompanion.insert(
              id: 'prod-inactive',
              name: 'Item Nonaktif',
              categoryId: const Value('cat-retail'),
              price: const Value(15000.0),
              isAvailable: const Value(true),
              productType: const Value('basic'),
              unit: const Value('Pcs'),
            ),
          );
      await db.into(db.productItems).insert(
            ProductItemsCompanion.insert(
              id: 'item-inactive',
              productId: 'prod-inactive',
              name: 'Item Nonaktif',
              isActive: const Value(false),
              unit: const Value('Pcs'),
            ),
          );

      final catalogItems = await repository.getCatalogProducts().get();
      final itemIds = catalogItems.map((e) => e.productItemId).toList();

      expect(itemIds, contains('item-pos-active'));
      expect(itemIds, contains('item-pos-nosellable'));
      expect(itemIds, isNot(contains('item-wholesale-only')));
      expect(itemIds, isNot(contains('item-inactive')));
      expect(catalogItems.length, 2);
    });
  });
}
