import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/network/api_endpoints.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/services/error_logging_service.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/core/services/secure_storage_service.dart';
import 'package:sollu_pos_client/core/sync/data/sync_outbox_dao.dart';
import 'package:sollu_pos_client/core/sync/data/sync_pull_executor.dart';
import 'package:sollu_pos_client/core/sync/data/sync_push_executor.dart';
import 'package:sollu_pos_client/core/sync/engine/sync_engine.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/services/sync_diagnostic_service.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/pos/data/pos_repository.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

class _FakeDioClient extends Fake implements DioClient {
  @override
  final Dio dio;
  _FakeDioClient(this.dio);
}

class _FakeHttpAdapter implements HttpClientAdapter {
  Future<Map<String, dynamic>> Function(RequestOptions options)? onRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final handler = onRequest;
    if (handler == null) {
      throw StateError('No handler configured for ${options.path}');
    }
    final body = await handler(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late AppDatabase db;
  late Dio dio;
  late _FakeHttpAdapter fakeAdapter;
  late SyncOutboxDao outboxDao;
  late OutletSettingsService settingsService;
  late SyncPushExecutor pushExecutor;
  late SyncPullExecutor pullExecutor;
  late SyncEngine engine;
  late PosRepository posRepo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    db = AppDatabase.forTesting(NativeDatabase.memory());
    fakeAdapter = _FakeHttpAdapter();
    dio = Dio(BaseOptions(baseUrl: 'http://api.sollu.test'))
      ..httpClientAdapter = fakeAdapter;
    outboxDao = SyncOutboxDao(db);
    settingsService = OutletSettingsService(prefs);
    pushExecutor = SyncPushExecutor(dio, db, outboxDao);
    pullExecutor = SyncPullExecutor(dio, db, outboxDao, settingsService);
    engine = SyncEngine(
      outboxDao: outboxDao,
      pushExecutor: pushExecutor,
      pullExecutor: pullExecutor,
    );
    posRepo = PosRepository(db);

    // Seed 1 product + productItem + inventory (server stock = 10)
    await db.into(db.products).insert(
          ProductsCompanion.insert(
            id: 'prod-1',
            name: 'Kopi Susu',
            price: const Value(20000),
            isAvailable: const Value(true),
            trackInventory: const Value(true),
          ),
        );
    await db.into(db.productItems).insert(
          ProductItemsCompanion.insert(
            id: 'pitem-1',
            productId: 'prod-1',
            name: 'Kopi Susu',
            trackInventory: const Value(true),
            isActive: const Value(true),
          ),
        );
    await db.into(db.inventories).insert(
          InventoriesCompanion.insert(
            id: 'inv-1',
            productId: 'prod-1',
            productItemId: const Value('pitem-1'),
            name: 'Kopi Susu',
            trackInventory: const Value(true),
            stock: const Value(10.0),
          ),
        );
  });

  tearDown(() async {
    engine.dispose();
    await db.close();
  });

  test(
    'Effective Local Stock stays accurate across offline sale, mid-offline server pull, and push completion (anti-drift)',
    () async {
      // 1. Offline sale of 2 pcs → enqueue outbox + local stock reservation (-2)
      await outboxDao.enqueueOperation(
        idempotencyKey: 'tx-create-1',
        operationType: 'transaction.create',
        entityId: 'tx-1',
        payload: {'offline_id': 'tx-1', 'total': 40000},
        stockReservations: const [
          StockReservationInput(inventoryItemId: 'inv-1', deltaQty: -2.0),
        ],
      );

      // Server stock is untouched (10), Effective Stock shown to cashier is 8
      final rawInv = await (db.select(db.inventories)
            ..where((i) => i.id.equals('inv-1')))
          .getSingle();
      expect(rawInv.stock, 10.0);

      var catalog = await posRepo.getCatalogProducts().get();
      expect(catalog.first.stock, 8.0);

      // 2. Backoffice adds +5 stock (server_stock becomes 15) and client pulls delta BEFORE tx-1 is pushed
      await outboxDao.saveServerCursor(serverCursor: '2026-12-05T00:00:00Z');
      fakeAdapter.onRequest = (options) async {
        if (options.path == ApiEndpoints.syncV2Pull) {
          return {
            'success': true,
            'data': {
              'mode': 'delta',
              'server_cursor': '2026-12-05T00:05:00Z',
              'changes': {
                'inventory_balances': [
                  {'inventory_item_id': 'inv-1', 'current_stock': 15.0},
                ],
              },
              'deletions': {},
              'settings': {},
            },
          };
        }
        return {
          'success': true,
          'data': {
            'results': [
              {
                'idempotency_key': 'tx-create-1',
                'type': 'transaction.create',
                'entity_id': 'tx-1',
                'status': 'applied',
              },
            ],
            'updated_inventory_balances': [
              {'inventory_item_id': 'inv-1', 'current_stock': 13.0},
            ],
          },
        };
      };

      final pullRes = await pullExecutor.pull(entities: ['inventory_balance']);
      expect(pullRes.success, isTrue);

      // Effective Stock MUST be 15 - 2 = 13 (NOT overwritten to 15!)
      catalog = await posRepo.getCatalogProducts().get();
      expect(catalog.first.stock, 13.0);

      // 3. Now push tx-1 → server deducts 2 from 15 and returns authoritative balance 13
      final pushRes = await pushExecutor.pushPendingOutbox();
      expect(pushRes.appliedCount, 1);
      expect(pushRes.updatedBalancesCount, 1);

      // Reservation cleared, server stock updated to 13, Effective Stock remains 13 with zero flicker!
      final remainingReservations = await db.select(db.localStockReservations).get();
      expect(remainingReservations, isEmpty);

      catalog = await posRepo.getCatalogProducts().get();
      expect(catalog.first.stock, 13.0);
    },
  );

  test(
    'Offline void restores Effective Local Stock via positive reservation and cancels out unpushed sale',
    () async {
      await outboxDao.enqueueOperation(
        idempotencyKey: 'tx-create-2',
        operationType: 'transaction.create',
        entityId: 'tx-2',
        payload: {'offline_id': 'tx-2'},
        stockReservations: const [
          StockReservationInput(inventoryItemId: 'inv-1', deltaQty: -3.0),
        ],
      );

      var catalog = await posRepo.getCatalogProducts().get();
      expect(catalog.first.stock, 7.0);

      // Void offline (+3.0)
      await outboxDao.enqueueOperation(
        idempotencyKey: 'tx-void-2',
        operationType: 'transaction.void',
        entityId: 'tx-2',
        payload: {'transaction_id': 'tx-2', 'reason': 'Salah input'},
        stockReservations: const [
          StockReservationInput(inventoryItemId: 'inv-1', deltaQty: 3.0),
        ],
      );

      catalog = await posRepo.getCatalogProducts().get();
      expect(catalog.first.stock, 10.0);
    },
  );

  test(
    'SyncEngine executes strict Push-First then Pull-Second, isolates per-item failures, and uses server-only cursor',
    () async {
      final callOrder = <String>[];

      await outboxDao.enqueueOperation(
        idempotencyKey: 'op-1',
        operationType: 'shift.open',
        entityId: 'shift-1',
        payload: {'shift_id': 'shift-1'},
      );
      await outboxDao.enqueueOperation(
        idempotencyKey: 'op-2',
        operationType: 'shift.cash_log',
        entityId: 'log-bad',
        payload: {'shift_id': 'missing'},
      );

      fakeAdapter.onRequest = (options) async {
        if (options.path == ApiEndpoints.syncV2Push) {
          callOrder.add('push');
          return {
            'success': true,
            'data': {
              'results': [
                {
                  'idempotency_key': 'op-1',
                  'type': 'shift.open',
                  'entity_id': 'shift-1',
                  'status': 'applied',
                },
                {
                  'idempotency_key': 'op-2',
                  'type': 'shift.cash_log',
                  'entity_id': 'log-bad',
                  'status': 'rejected',
                  'error_code': 'VALIDATION_ERROR',
                  'error_message': 'Shift tidak ditemukan',
                },
              ],
              'updated_inventory_balances': [],
            },
          };
        }
        callOrder.add('pull');
        return {
          'success': true,
          'data': {
            'mode': 'full',
            'server_cursor': '2026-12-05T01:23:45Z',
            'snapshot': {'products': [], 'inventory_items': []},
          },
        };
      };

      final runRes = await engine.syncNow(trigger: SyncTrigger.manual);

      // Strict Push-First → Pull-Second
      expect(callOrder, ['push', 'pull']);
      expect(runRes.pushedCount, 1);
      expect(runRes.failedCount, 1);

      // op-1 is synced, op-2 is failed with clear error message
      final outbox = await db.select(db.syncOutbox).get();
      final op1 = outbox.firstWhere((e) => e.idempotencyKey == 'op-1');
      final op2 = outbox.firstWhere((e) => e.idempotencyKey == 'op-2');
      expect(op1.status, 'synced');
      expect(op2.status, 'failed');
      expect(op2.lastErrorMessage, 'Shift tidak ditemukan');

      // Cursor is strictly server's value
      final state = await outboxDao.getSyncState();
      expect(state?.serverCursor, '2026-12-05T01:23:45Z');

      // Activity log recorded for Sync Center diagnostics
      final logs = await db.select(db.syncActivityLogs).get();
      expect(logs.length, 1);
      expect(logs.first.triggerSource, 'manual');
      expect(logs.first.status, 'partial');
    },
  );

  test(
    'backfillLegacyOfflineData migrates legacy v15 offline shifts and transactions idempotently',
    () async {
      await db.into(db.shifts).insert(
            ShiftsCompanion.insert(
              id: 'legacy-shift-1',
              outletId: 'outlet-1',
              userId: 'user-1',
              shiftNumber: 1,
              openingCash: 100000,
              status: 'open',
              isOffline: const Value(true),
            ),
          );
      await db.into(db.transactions).insert(
            TransactionsCompanion.insert(
              id: 'legacy-tx-1',
              outletId: 'outlet-1',
              transactionNumber: 'TRX-OLD-1',
              subtotal: 20000,
              total: 20000,
              paymentStatus: 'paid',
              status: 'completed',
              isOffline: const Value(true),
              syncStatus: const Value('pending'),
            ),
          );

      final migrated1 = await outboxDao.backfillLegacyOfflineData();
      expect(migrated1, 2);

      // Second call is idempotent (0 duplicates)
      final migrated2 = await outboxDao.backfillLegacyOfflineData();
      expect(migrated2, 0);

      final outbox = await db.select(db.syncOutbox).get();
      expect(outbox.length, 2);
      expect(
        outbox.map((e) => e.operationType),
        containsAll(['shift.open', 'transaction.create']),
      );
    },
  );

  test(
    'Delta pull replaces orphaned product_prices, removes inactive inventories (Option A), and syncs variant/modifier deltas',
    () async {
      // Seed an orphaned old base price + inactive inventory_item for prod-1
      await db.into(db.productPrices).insert(
            ProductPricesCompanion.insert(
              id: 'old-uuid-price',
              productId: 'prod-1',
              amount: const Value(20000.0),
            ),
          );
      await db.into(db.productPrices).insert(
            ProductPricesCompanion.insert(
              id: 'price-item-pitem-1',
              productId: 'prod-1',
              productItemId: const Value('pitem-1'),
              inventoryItemId: const Value('inv-1'),
              amount: const Value(20000.0),
            ),
          );

      await outboxDao.saveServerCursor(serverCursor: '2026-12-05T00:00:00Z');
      fakeAdapter.onRequest = (options) async {
        return {
          'success': true,
          'data': {
            'mode': 'delta',
            'server_cursor': '2026-12-05T00:10:00Z',
            'changes': {
              'products': [
                {
                  'id': 'prod-1',
                  'name': 'Kopi Susu',
                  'is_show': true,
                  'is_available': true,
                  'has_variant': false,
                  'has_modifier': true,
                  'track_inventory': false,
                },
              ],
              'product_items': [
                {
                  'id': 'pitem-1',
                  'product_id': 'prod-1',
                  'name': 'Kopi Susu',
                  'track_inventory': false,
                  'is_active': true,
                  'inventory_item': {
                    'id': 'inv-1',
                    'product_item_id': 'pitem-1',
                    'name': 'Kopi Susu',
                    'is_active': false,
                  },
                },
              ],
              'prices': [
                {
                  'id': 'price-base-prod-1',
                  'product_id': 'prod-1',
                  'product_item_id': null,
                  'inventory_item_id': null,
                  'amount': 25000.0,
                },
              ],
              'variant_groups': [],
              'variant_group_options': [],
              'product_item_variant_group_options': [],
              'product_modifier_groups': [
                {'product_id': 'prod-1', 'modifier_group_id': 'mg-1'},
              ],
              'modifier_groups': [
                {
                  'id': 'mg-1',
                  'name': 'Gula',
                  'selection_type': 'radio',
                  'max_select': 1,
                  'is_required': false,
                },
              ],
              'modifier_options': [
                {
                  'id': 'mo-1',
                  'modifier_group_id': 'mg-1',
                  'name': 'Less Sugar',
                  'additional_price': 0.0,
                },
              ],
            },
            'deletions': {},
            'settings': {},
          },
        };
      };

      final res = await pullExecutor.pull();
      expect(res.success, isTrue);

      // 1. Old orphaned prices are replaced cleanly by price-base-prod-1
      final prices = await (db.select(db.productPrices)
            ..where((t) => t.productId.equals('prod-1')))
          .get();
      expect(prices.length, 1);
      expect(prices.first.id, 'price-base-prod-1');
      expect(prices.first.amount, 25000.0);

      // 2. Inactive inventory_item (track_inventory = false) is removed (Option A)
      final invs = await (db.select(db.inventories)
            ..where((t) => t.id.equals('inv-1')))
          .get();
      expect(invs, isEmpty);

      // 3. Variant & modifier deltas applied and PosRepository returns single row
      final modLinks = await (db.select(db.productModifierGroups)
            ..where((t) => t.productId.equals('prod-1')))
          .get();
      expect(modLinks.length, 1);
      expect(modLinks.first.modifierGroupId, 'mg-1');

      final catalog = await posRepo.getCatalogProducts().get();
      expect(catalog.where((e) => e.id == 'pitem-1').length, 1);
      expect(catalog.firstWhere((e) => e.id == 'pitem-1').price, 25000.0);
    },
  );

  test(
    'Partial price delta preserves variants/modifiers, modifier delta purges stale options, and Option A preserves reserved inventory',
    () async {
      // Seed product prod-2 with variants, modifiers, and 2 inventories (one with reservation, one without)
      await db.into(db.products).insert(
            ProductsCompanion.insert(
              id: 'prod-2',
              name: 'Milk Tea',
              hasVariants: const Value(true),
              hasModifiers: const Value(true),
              trackInventory: const Value(true),
            ),
          );
      await db.into(db.productItems).insert(
            ProductItemsCompanion.insert(
              id: 'pitem-2a',
              productId: 'prod-2',
              name: 'Milk Tea - Regular',
              variantCombination: const Value('Regular'),
              trackInventory: const Value(false),
            ),
          );
      await db.into(db.variantGroups).insert(
            VariantGroupsCompanion.insert(
              id: 'vg-1',
              productId: 'prod-2',
              name: 'Ukuran',
            ),
          );
      await db.into(db.variantGroupOptions).insert(
            VariantGroupOptionsCompanion.insert(
              id: 'vgo-1',
              variantGroupId: 'vg-1',
              name: 'Regular',
            ),
          );
      await db.into(db.productItemVariantGroupOptions).insert(
            ProductItemVariantGroupOptionsCompanion.insert(
              productItemId: 'pitem-2a',
              variantGroupOptionId: 'vgo-1',
            ),
          );
      await db.into(db.modifierGroups).insert(
            ModifierGroupsCompanion.insert(id: 'mg-1', name: 'Topping'),
          );
      await db.into(db.productModifierGroups).insert(
            ProductModifierGroupsCompanion.insert(
              productId: 'prod-2',
              modifierGroupId: 'mg-1',
            ),
          );
      await db.into(db.modifierOptions).insert(
            ModifierOptionsCompanion.insert(
              id: 'mo-old',
              modifierGroupId: 'mg-1',
              name: 'Boba Lama',
              price: const Value(3000.0),
            ),
          );
      await db.into(db.inventories).insert(
            InventoriesCompanion.insert(
              id: 'inv-reserved',
              productId: 'prod-2',
              productItemId: const Value('pitem-2a'),
              name: 'Milk Tea - Regular',
              stock: const Value(10.0),
            ),
          );
      await db.into(db.inventories).insert(
            InventoriesCompanion.insert(
              id: 'inv-free',
              productId: 'prod-2',
              productItemId: const Value('pitem-2b'),
              name: 'Milk Tea - Free',
              stock: const Value(5.0),
            ),
          );
      await db.into(db.localStockReservations).insert(
            LocalStockReservationsCompanion.insert(
              id: 'lsr-1',
              outboxKey: 'k-res-1',
              inventoryItemId: 'inv-reserved',
              deltaQty: -2.0,
            ),
          );

      await outboxDao.saveServerCursor(serverCursor: '2026-12-05T00:00:00Z');

      // 1. Price-only delta omits variant_groups & product_modifier_groups -> local graph MUST stay intact
      fakeAdapter.onRequest = (options) async {
        return {
          'success': true,
          'data': {
            'mode': 'delta',
            'server_cursor': '2026-12-05T00:05:00Z',
            'changes': {
              'products': [
                {
                  'id': 'prod-2',
                  'name': 'Milk Tea',
                  'is_show': true,
                  'is_available': true,
                  'has_variant': true,
                  'has_modifier': true,
                  'track_inventory': false,
                },
              ],
              'prices': [
                {
                  'id': 'price-base-prod-2',
                  'product_id': 'prod-2',
                  'amount': 27000.0,
                },
              ],
            },
            'deletions': {},
            'settings': {},
          },
        };
      };

      final pricePull = await pullExecutor.pull(entities: ['product_price']);
      expect(pricePull.success, isTrue);
      expect(
        await (db.select(db.variantGroups)
              ..where((t) => t.productId.equals('prod-2')))
            .get(),
        hasLength(1),
      );
      expect(
        await (db.select(db.productModifierGroups)
              ..where((t) => t.productId.equals('prod-2')))
            .get(),
        hasLength(1),
      );

      // 2. Modifier update purges stale mo-old + Option A preserves inv-reserved while deleting inv-free
      fakeAdapter.onRequest = (options) async {
        return {
          'success': true,
          'data': {
            'mode': 'delta',
            'server_cursor': '2026-12-05T00:10:00Z',
            'changes': {
              'product_items': [
                {
                  'id': 'pitem-2a',
                  'product_id': 'prod-2',
                  'name': 'Milk Tea - Regular',
                  'track_inventory': false,
                  'is_active': true,
                  'inventory_item': {
                    'id': 'inv-reserved',
                    'product_item_id': 'pitem-2a',
                    'name': 'Milk Tea - Regular',
                    'is_active': false,
                  },
                },
                {
                  'id': 'pitem-2b',
                  'product_id': 'prod-2',
                  'name': 'Milk Tea - Free',
                  'track_inventory': false,
                  'is_active': true,
                  'inventory_item': {
                    'id': 'inv-free',
                    'product_item_id': 'pitem-2b',
                    'name': 'Milk Tea - Free',
                    'is_active': false,
                  },
                },
              ],
              'modifier_groups': [
                {
                  'id': 'mg-1',
                  'name': 'Topping',
                  'selection_type': 'multi',
                  'max_select': 2,
                  'is_required': false,
                },
              ],
              'modifier_options': [
                {
                  'id': 'mo-new',
                  'modifier_group_id': 'mg-1',
                  'name': 'Cheese Foam Baru',
                  'additional_price': 6000.0,
                },
              ],
            },
            'deletions': {},
            'settings': {},
          },
        };
      };

      final modPull = await pullExecutor.pull();
      expect(modPull.success, isTrue);

      final modOpts = await (db.select(db.modifierOptions)
            ..where((t) => t.modifierGroupId.equals('mg-1')))
          .get();
      expect(modOpts.length, 1);
      expect(modOpts.first.id, 'mo-new');

      final reservedInv = await (db.select(db.inventories)
            ..where((t) => t.id.equals('inv-reserved')))
          .getSingleOrNull();
      expect(reservedInv, isNotNull);
      expect(reservedInv!.isActive, isFalse);
      expect(reservedInv.trackInventory, isFalse);

      final freeInv = await (db.select(db.inventories)
            ..where((t) => t.id.equals('inv-free')))
          .getSingleOrNull();
      expect(freeInv, isNull);
    },
  );

  test(
    'schedulePush updates sync_states.lastSuccessSyncAt without altering serverCursor',
    () async {
      await outboxDao.saveServerCursor(serverCursor: '2026-12-05T01:00:00Z');
      // Overwrite lastSuccessSyncAt to an older timestamp so we can observe update
      final oldTime = DateTime(2026, 12, 1, 10, 0);
      await (db.update(db.syncStates)
            ..where((t) => t.key.equals(SyncOutboxDao.cursorKey)))
          .write(SyncStatesCompanion(lastSuccessSyncAt: Value(oldTime)));

      await outboxDao.enqueueOperation(
        idempotencyKey: 'tx-push-only-1',
        operationType: 'transaction.create',
        entityId: 'tx-push-1',
        payload: {'offline_id': 'tx-push-1', 'total': 20000},
      );

      fakeAdapter.onRequest = (options) async {
        expect(options.path, ApiEndpoints.syncV2Push);
        return {
          'success': true,
          'data': {
            'results': [
              {'idempotency_key': 'tx-push-only-1', 'status': 'applied'},
            ],
            'updated_inventory_balances': [],
          },
        };
      };

      final res = await engine.schedulePush(trigger: SyncTrigger.checkout);
      expect(res.success, isTrue);
      expect(res.pushedCount, 1);

      final stateAfter = await outboxDao.getSyncState();
      expect(stateAfter, isNotNull);
      expect(stateAfter!.serverCursor, '2026-12-05T01:00:00Z');
      expect(stateAfter.lastSuccessSyncAt, isNotNull);
      expect(stateAfter.lastSuccessSyncAt!.isAfter(oldTime), isTrue);
      expect(engine.state.lastSuccessSyncAt, stateAfter.lastSuccessSyncAt);
    },
  );

  test(
    'syncSettingsPayload disables tax_included_in_price and rounding_enabled when cloud sets false',
    () async {
      await settingsService.syncSettingsPayload(
        data: {
          'settings': {
            'tax_included_in_price': true,
            'rounding_enabled': true,
          },
        },
      );
      expect(settingsService.getOutletSettings()?['taxIncludedInPrice'], isTrue);
      expect(settingsService.getOutletSettings()?['roundingEnabled'], isTrue);

      await settingsService.syncSettingsPayload(
        data: {
          'settings': {
            'tax_included_in_price': false,
            'rounding_enabled': false,
          },
        },
      );
      expect(settingsService.getOutletSettings()?['taxIncludedInPrice'], isFalse);
      expect(settingsService.getOutletSettings()?['roundingEnabled'], isFalse);
    },
  );

  test(
    'OutletSettingsService notifies reactive Riverpod providers on applyInventoryPolicySnapshot',
    () async {
      final container = ProviderContainer(
        overrides: [
          outletSettingsServiceProvider.overrideWithValue(settingsService),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(isStockFrozenProvider), isFalse);
      expect(container.read(inventorySodSettingsProvider).enabled, isFalse);

      await settingsService.applyInventoryPolicySnapshot({
        'is_stock_frozen': true,
        'enable_supervisor_pin': true,
        'inventory_sod': {
          'enabled': true,
          'allow_owner_bypass': false,
          'rules': {'stock_adjustment': true},
        },
        'inventory_transfer': {'transfer_mode': 'two_step', 'show_hpp': false},
        'inventory_conversion': {
          'workflow_mode': 'with_receipt',
          'allow_cross_outlet': true,
          'show_hpp': false,
        },
      });
      await Future<void>.delayed(Duration.zero);

      expect(container.read(isStockFrozenProvider), isTrue);
      expect(container.read(inventorySodSettingsProvider).enabled, isTrue);
      expect(container.read(inventorySodSettingsProvider).allowOwnerBypass, isFalse);
      expect(container.read(inventoryTransferSettingsProvider).isTwoStepMode, isTrue);
      expect(container.read(inventoryConversionSettingsProvider).isWithReceiptMode, isTrue);
    },
  );

  test(
    'SyncEngine coalesces full-delta syncNow with targeted reverb nudge without dropping full entities',
    () async {
      await outboxDao.saveServerCursor(serverCursor: '2026-12-05T01:00:00Z');
      final pullEntitiesCalls = <String?>[];
      final firstPullGate = Completer<void>();

      fakeAdapter.onRequest = (options) async {
        if (options.path == ApiEndpoints.syncV2Pull) {
          final entitiesParam = options.queryParameters['entities']?.toString();
          pullEntitiesCalls.add(entitiesParam);
          if (pullEntitiesCalls.length == 1) {
            await firstPullGate.future;
          }
        }
        return {
          'success': true,
          'data': {
            'mode': 'delta',
            'server_cursor': '2026-12-05T02:00:00Z',
            'changes': {},
            'deletions': {},
            'settings': {},
          },
        };
      };

      final firstSync = engine.syncNow(trigger: SyncTrigger.manual);
      await Future<void>.delayed(Duration.zero);
      // Queue targeted nudge AND full-delta sync while firstSync is running
      await engine.syncNow(trigger: SyncTrigger.reverb, entities: ['product']);
      await engine.syncNow(trigger: SyncTrigger.manual);

      firstPullGate.complete();
      await firstSync;
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(pullEntitiesCalls.length, 2);
      expect(pullEntitiesCalls[1], isNull);
    },
  );

  test(
    'ActiveEmployeeNotifier.refreshFromLocalDb updates permissions in-place and logs out when removed',
    () async {
      await db.into(db.employees).insert(
        EmployeesCompanion.insert(
          id: 'emp-1',
          name: 'Budi',
          role: const Value('Kasir'),
          permissions: Value(jsonEncode(['pos.view'])),
          isRootUser: const Value(false),
          isOwner: const Value(false),
        ),
      );

      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(activeEmployeeProvider.notifier).login({
        'id': 'emp-1',
        'name': 'Budi',
        'role': 'Kasir',
        'is_root_user': false,
        'is_owner': false,
        'permissions': ['pos.view'],
      });

      // Cloud updates employee role & permissions in local DB
      await (db.update(db.employees)..where((t) => t.id.equals('emp-1'))).write(
        EmployeesCompanion(
          role: const Value('Supervisor'),
          permissions: Value(jsonEncode(['pos.view', 'transaction.validation_supervision'])),
        ),
      );

      await container.read(activeEmployeeProvider.notifier).refreshFromLocalDb(db);
      final updated = container.read(activeEmployeeProvider);
      expect(updated, isNotNull);
      expect(updated!['role'], 'Supervisor');
      expect(updated['permissions'], contains('transaction.validation_supervision'));

      // Insert another employee so table is non-empty, then delete emp-1 (deactivated)
      await db.into(db.employees).insert(
        EmployeesCompanion.insert(
          id: 'emp-2',
          name: 'Siti',
        ),
      );
      await (db.delete(db.employees)..where((t) => t.id.equals('emp-1'))).go();

      await container.read(activeEmployeeProvider.notifier).refreshFromLocalDb(db);
      expect(container.read(activeEmployeeProvider), isNull);
    },
  );

  test(
    'Outbox DLQ tracking, quarantine releases reservations, restore/edit/delete work end-to-end',
    () async {
      await outboxDao.enqueueOperation(
        idempotencyKey: 'op-stuck-1',
        operationType: 'transaction.void',
        entityId: 'tx-stuck-1',
        payload: {'transaction_id': 'tx-stuck-1', 'supervisor_pin': '123456'},
        occurredAt: DateTime.utc(2026, 12, 20, 1, 0),
        stockReservations: const [
          StockReservationInput(inventoryItemId: 'inv-1', deltaQty: -3.0),
        ],
      );

      final entry = (await outboxDao.watchAllManageableOutbox().first).first;

      // Server rejects with dead_letter_id + trace_id + AUTHORIZATION_ERROR (non-retryable)
      await outboxDao.markOperationRejected(
        entry: entry,
        errorCode: 'AUTHORIZATION_ERROR',
        errorMessage: 'Supervisor tidak valid',
        serverDeadLetterId: 'dlq-srv-001',
        traceId: 'trace-srv-001',
        retryable: false,
      );

      var rows = await outboxDao.watchAllManageableOutbox().first;
      expect(rows.length, 1);
      expect(rows.first.status, 'failed');
      expect(rows.first.serverDeadLetterId, 'dlq-srv-001');
      expect(rows.first.lastTraceId, 'trace-srv-001');
      expect(rows.first.nextRetryAt, isNull); // Permanent failure

      // Quarantine releases local_stock_reservations and clears failed count
      final resBefore = await outboxDao.getReservationsForOutboxKey('op-stuck-1');
      expect(resBefore.length, 1);

      await engine.quarantineItem(
        'op-stuck-1',
        note: 'Escalated to backend dev',
      );
      expect(await outboxDao.getQuarantinedCount(), 1);
      expect(await outboxDao.getReservationsForOutboxKey('op-stuck-1'), isEmpty);

      rows = await outboxDao.watchAllManageableOutbox().first;
      expect(rows.first.status, 'quarantined');
      expect(rows.first.quarantineNote, 'Escalated to backend dev');

      // Restore back to pending
      await engine.restoreFromQuarantine('op-stuck-1');
      expect(await outboxDao.getQuarantinedCount(), 0);
      rows = await outboxDao.watchAllManageableOutbox().first;
      expect(rows.first.status, 'pending');
      expect(rows.first.attempts, 0);

      // Edit JSON payload & retry resets status to pending
      await engine.updatePayloadAndRetry(
        'op-stuck-1',
        jsonEncode({'transaction_id': 'tx-stuck-1', 'reason': 'Fixed'}),
      );
      rows = await outboxDao.watchAllManageableOutbox().first;
      expect(rows.first.status, 'pending');
      expect(jsonDecode(rows.first.payloadJson)['reason'], 'Fixed');

      // Permanent delete removes row
      await engine.deleteOutboxItemPermanently('op-stuck-1');
      expect(await outboxDao.watchAllManageableOutbox().first, isEmpty);
    },
  );

  test(
    'SyncDiagnosticService recursively redacts sensitive credentials in payloads',
    () {
      final svc = SyncDiagnosticService(
        outboxDao: outboxDao,
        errorLoggingService: ErrorLoggingService(_FakeDioClient(dio)),
        outletSettingsService: settingsService,
        secureStorage: SecureStorageService(),
      );

      final sanitized = svc.sanitizeJsonValue({
        'transaction_id': 'tx-1',
        'supervisor_pin': '998877',
        'nested': {
          'pin': '123456',
          'password': 'secret',
          'token': 'abc',
          'access_token': 'def',
          'authorization': 'Bearer xyz',
          'hardware_signature': 'hw-sig',
          'safe_field': 'ok',
        },
        'list': [
          {'PIN': '111111', 'amount': 50000},
        ],
      }) as Map<String, dynamic>;

      expect(sanitized['transaction_id'], 'tx-1');
      expect(sanitized['supervisor_pin'], '[REDACTED]');
      final nested = sanitized['nested'] as Map<String, dynamic>;
      expect(nested['pin'], '[REDACTED]');
      expect(nested['password'], '[REDACTED]');
      expect(nested['token'], '[REDACTED]');
      expect(nested['access_token'], '[REDACTED]');
      expect(nested['authorization'], '[REDACTED]');
      expect(nested['hardware_signature'], '[REDACTED]');
      expect(nested['safe_field'], 'ok');
      final list = sanitized['list'] as List;
      expect((list.first as Map)['PIN'], '[REDACTED]');
      expect((list.first as Map)['amount'], 50000);
    },
  );
}
