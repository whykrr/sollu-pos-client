import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/database/database_provider.dart';
import 'package:sollu_pos_client/core/enums/pos_discount_mode.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/providers/connectivity_provider.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/services/device_info_service.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/core/services/secure_storage_service.dart';
import 'package:sollu_pos_client/core/sync/data/sync_outbox_dao.dart';
import 'package:sollu_pos_client/core/sync/data/sync_pull_executor.dart';
import 'package:sollu_pos_client/core/sync/data/sync_push_executor.dart';
import 'package:sollu_pos_client/core/sync/engine/sync_engine.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/features/auth/data/auth_repository.dart';
import 'package:sollu_pos_client/features/auth/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/pos/data/pos_repository.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/cart_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/views/fast_retail/fast_retail_header.dart';
import 'package:sollu_pos_client/features/pos/presentation/views/fast_retail/fast_retail_search_dropdown.dart';
import 'package:sollu_pos_client/features/pos/presentation/views/fast_retail/fast_retail_table_pane.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/pos_extra_dialogs.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';

class _ResponseSpec {
  final int statusCode = 200;
  final Map<String, dynamic> body;

  const _ResponseSpec(this.body);
}

class _FakeHttpAdapter implements HttpClientAdapter {
  Future<_ResponseSpec> Function(RequestOptions options)? onRequest;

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
    final spec = await handler(options);
    return ResponseBody.fromString(
      jsonEncode(spec.body),
      spec.statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FakePosRepository extends PosRepository {
  final List<PosItem> items;

  _FakePosRepository(super.db, this.items);

  @override
  Future<List<PosItem>> searchItems(String query, {int limit = 8}) async {
    final page = await searchItemsPaginated(query, limit: limit, offset: 0);
    return page.items;
  }

  @override
  Future<PosSearchPageResult> searchItemsPaginated(
    String query, {
    int limit = 25,
    int offset = 0,
  }) async {
    final q = query.trim().toLowerCase();
    final matched = items
        .where((i) => i.name.toLowerCase().contains(q))
        .toList();
    final pageItems = matched.skip(offset).take(limit).toList();
    return PosSearchPageResult(
      items: pageItems,
      totalCount: matched.length,
      hasMore: offset + pageItems.length < matched.length,
    );
  }

  @override
  Future<PosItem?> findExactItemByBarcodeOrSku(String query) async {
    final q = query.trim();
    for (final item in items) {
      if (item.barcode == q || item.sku == q) {
        return item;
      }
    }
    return null;
  }
}

class _OnlineConnectivityNotifier extends ConnectivityNotifier {
  @override
  bool build() => true;
}

class _FixedSyncStatusNotifier extends SyncStatusNotifier {
  @override
  SyncStatusState build() => const SyncStatusState(isOnline: true);
}

class _NoopSyncEngine extends SyncEngine {
  _NoopSyncEngine({
    required super.outboxDao,
    required super.pushExecutor,
    required super.pullExecutor,
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.testLoad(
      mergeWith: {
        'API_BASE_URL': 'http://api.sollu.test',
        'APP_NAME': 'Sollu POS',
      },
    );
  });

  group('PosDiscountMode & OutletSettingsService', () {
    test('OutletSettingsService parses pos_discount_mode and falls back to both', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = OutletSettingsService(prefs);

      await service.syncSettingsPayload(
        data: {
          'settings': {
            'pos_discount_mode': 'percentage',
          },
        },
      );
      expect(
        PosDiscountMode.fromValue(service.getOutletSettings()?['posDiscountMode']),
        PosDiscountMode.percentage,
      );

      await service.syncSettingsPayload(
        data: {
          'settings': {
            'pos_discount_mode': 'fixed',
          },
        },
      );
      expect(
        PosDiscountMode.fromValue(service.getOutletSettings()?['posDiscountMode']),
        PosDiscountMode.fixed,
      );

      await service.syncSettingsPayload(
        data: {
          'settings': {
            'pos_discount_mode': 'unexpected',
          },
        },
      );
      expect(
        PosDiscountMode.fromValue(service.getOutletSettings()?['posDiscountMode']),
        PosDiscountMode.both,
      );
    });
  });

  group('Handshake Rejection & Re-pairing Wipe', () {
    test(
      'handleSessionRevoked sets needsWipeOnRepair, and connectDevice wipes operational data before fullResync while keeping hardware prefs',
      () async {
        SharedPreferences.setMockInitialValues({
          'outlet_profile': jsonEncode({'id': 'old-outlet', 'name': 'Old Outlet'}),
          'outlet_settings': jsonEncode({'posDiscountMode': 'fixed'}),
          'last_sync_at': '2026-12-01T00:00:00Z',
          'sollu_saved_printer_config': '{"name":"TM-T82"}',
          'is_developer_mode': true,
        });
        final prefs = await SharedPreferences.getInstance();
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);

        // Seed existing operational DB data (shift + outbox)
        await db.into(db.shifts).insert(
          ShiftsCompanion.insert(
            id: 'old-shift-1',
            outletId: 'old-outlet',
            userId: 'old-user',
            shiftNumber: 1,
            openingCash: 100000,
            status: 'open',
          ),
        );
        await db.into(db.syncOutbox).insert(
          SyncOutboxCompanion.insert(
            idempotencyKey: 'stale-op-1',
            operationType: 'transaction.create',
            entityId: 'old-tx-1',
            payloadJson: '{}',
            occurredAt: DateTime(2026, 12, 1, 10),
          ),
        );

        final secureStorage = SecureStorageService();
        await secureStorage.saveToken('old-token');

        final adapter = _FakeHttpAdapter();
        bool pushCalledWithStaleOps = false;
        adapter.onRequest = (options) async {
          if (options.path.contains('device/connect')) {
            return const _ResponseSpec({
              'data': {
                'token': 'new-token-123',
                'device': {'id': 'new-dev-1', 'name': 'Kasir Baru'},
              },
            });
          }
          if (options.path.contains('sync/push')) {
            pushCalledWithStaleOps = true;
            return const _ResponseSpec({'data': {'results': []}});
          }
          if (options.path.contains('sync/pull')) {
            return const _ResponseSpec({
              'data': {
                'mode': 'full',
                'server_cursor': '2026-12-08T10:00:00Z',
                'snapshot': {
                  'outlet': {'id': 'new-outlet', 'name': 'New Outlet'},
                  'settings': {'pos_discount_mode': 'both'},
                  'product_categories': [],
                  'products': [],
                  'outlet_products': [],
                  'product_items': [],
                  'variant_groups': [],
                  'variant_group_options': [],
                  'product_item_variant_group_options': [],
                  'inventory_item_variant_group_options': [],
                  'modifier_groups': [],
                  'product_modifier_groups': [],
                  'modifier_options': [],
                  'product_prices': [],
                  'inventory_items': [],
                  'inventory_balances': [],
                  'payment_methods': [],
                  'employees': [],
                  'promos': [],
                  'customers': [],
                },
              },
            });
          }
          return const _ResponseSpec({'data': null});
        };

        final dioClient = DioClient(secureStorage)..dio.httpClientAdapter = adapter;
        final outboxDao = SyncOutboxDao(db);
        final settingsService = OutletSettingsService(prefs);
        final syncEngine = SyncEngine(
          outboxDao: outboxDao,
          pushExecutor: SyncPushExecutor(dioClient.dio, db, outboxDao),
          pullExecutor: SyncPullExecutor(
            dioClient.dio,
            db,
            outboxDao,
            settingsService,
            dioClient: dioClient,
            secureStorage: secureStorage,
          ),
        );
        addTearDown(syncEngine.dispose);

        final authRepo = AuthRepository(
          dioClient,
          DeviceInfoService(secureStorage),
          secureStorage,
          db,
          prefs,
        );

        final container = ProviderContainer(
          overrides: [
            connectivityProvider.overrideWith(_OnlineConnectivityNotifier.new),
            databaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
            secureStorageProvider.overrideWithValue(secureStorage),
            dioClientProvider.overrideWithValue(dioClient),
            authRepositoryProvider.overrideWithValue(authRepo),
            syncEngineProvider.overrideWithValue(syncEngine),
          ],
        );
        addTearDown(container.dispose);

        // 1. Handshake rejection / 401 sets needsWipeOnRepair and keeps DB temporarily
        await container
            .read(authNotifierProvider.notifier)
            .handleSessionRevoked(message: 'Ditolak server');

        expect(container.read(authNotifierProvider), AuthState.unauthenticated);
        expect(authRepo.needsWipeOnRepair, isTrue);
        expect(await db.select(db.shifts).get(), isNotEmpty);

        // 2. Re-pair with OTP wipes old DB + operational cache BEFORE fullResync
        await container
            .read(authNotifierProvider.notifier)
            .connectDevice('12345678');

        expect(container.read(authNotifierProvider), AuthState.authenticated);
        expect(authRepo.needsWipeOnRepair, isFalse);
        expect(pushCalledWithStaleOps, isFalse);
        expect(await db.select(db.shifts).get(), isEmpty);
        expect(await db.select(db.syncOutbox).get(), isEmpty);
        expect(
          jsonDecode(prefs.getString('outlet_profile')!)['id'],
          equals('new-outlet'),
        );
        // Local hardware & developer prefs preserved
        expect(
          prefs.getString('sollu_saved_printer_config'),
          equals('{"name":"TM-T82"}'),
        );
        expect(prefs.getBool('is_developer_mode'), isTrue);
      },
    );
  });

  group('Desktop Cashier Pointer & Focus UX', () {
    testWidgets(
      'FastRetailHeader search dropdown item is clickable with pointer and passes multiplier',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);

        final testItem = PosItem(
          id: 'item-1',
          productItemId: 'pi-1',
          name: 'Air Mineral 600ml',
          price: 5000,
          stock: 20,
          unit: 'Pcs',
          isActive: true,
          isProductMode: true,
          trackInventory: true,
        );

        PosItem? pickedItem;
        int? pickedMult;
        final searchCtrl = TextEditingController();
        final searchFocus = FocusNode();
        addTearDown(() {
          searchCtrl.dispose();
          searchFocus.dispose();
        });

        final outboxDao = SyncOutboxDao(db);
        final dioClient = DioClient(SecureStorageService())
          ..dio.httpClientAdapter = _FakeHttpAdapter();
        final noopEngine = _NoopSyncEngine(
          outboxDao: outboxDao,
          pushExecutor: SyncPushExecutor(dioClient.dio, db, outboxDao),
          pullExecutor: SyncPullExecutor(
            dioClient.dio,
            db,
            outboxDao,
            OutletSettingsService(prefs),
            dioClient: dioClient,
            secureStorage: SecureStorageService(),
          ),
        );
        addTearDown(noopEngine.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              databaseProvider.overrideWithValue(db),
              posRepositoryProvider.overrideWithValue(
                _FakePosRepository(db, [testItem]),
              ),
              connectivityProvider.overrideWith(
                _OnlineConnectivityNotifier.new,
              ),
              syncStatusProvider.overrideWith(_FixedSyncStatusNotifier.new),
              syncEngineProvider.overrideWithValue(noopEngine),
              activeShiftProvider.overrideWith((ref) => Stream.value(null)),
              currentShiftTransactionsProvider.overrideWith(
                (ref) => Stream.value([]),
              ),
            ],
            child: MaterialApp(
              home: Scaffold(
                appBar: FastRetailHeader(
                  searchController: searchCtrl,
                  searchFocusNode: searchFocus,
                  onFocusTable: () {},
                  onBarcodeOrSearchSubmit: (_, _) {},
                  onItemPickedFromDropdown: (item) => pickedItem = item,
                  onItemPickedWithMultiplier: (item, mult) {
                    pickedItem = item;
                    pickedMult = mult;
                  },
                  onEmptyEnterCheckout: () {},
                  onClearCartRequested: () {},
                  onBackToDashboard: () {},
                ),
                body: const SizedBox.shrink(),
              ),
            ),
          ),
        );

        // Focus omni-bar and type multiplier + query
        await tester.tap(find.byType(TextField));
        await tester.pump();
        await tester.enterText(find.byType(TextField), '3*Air');
        // Wait past 150ms search debounce
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pump();

        expect(find.byType(FastRetailSearchDropdown), findsOneWidget);
        expect(find.text('Air Mineral 600ml'), findsOneWidget);

        // Click item using pointer (tap): TextFieldTapRegion prevents premature unfocus
        await tester.tap(find.text('Air Mineral 600ml'));
        await tester.pump();

        expect(pickedItem?.id, equals('item-1'));
        expect(pickedMult, equals(3));
        expect(find.byType(FastRetailSearchDropdown), findsNothing);
      },
    );

    testWidgets(
      'FastRetailTablePane hides row selection highlight when unfocused, shows highlight when focused',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final tableFocus = FocusNode();
        final omniFocus = FocusNode();
        addTearDown(() {
          tableFocus.dispose();
          omniFocus.dispose();
        });

        final container = ProviderContainer();
        addTearDown(container.dispose);
        container.read(cartProvider.notifier).addItem(
              CartItem(
                id: 'c1',
                productId: 'p1',
                inventoryItemId: 'inv-1',
                name: 'Kopi Susu Gula Aren',
                price: 18000,
                qty: 1,
              ),
            );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              home: Scaffold(
                body: Column(
                  children: [
                    TextField(focusNode: omniFocus, autofocus: true),
                    Expanded(
                      child: FastRetailTablePane(
                        focusNode: tableFocus,
                        omniFocusNode: omniFocus,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Focus is in omni-bar -> table is unfocused -> focus banner hidden
        expect(tableFocus.hasFocus, isFalse);
        expect(find.textContaining('Fokus Daftar Keranjang'), findsNothing);

        // Request focus to table -> focus banner and active highlight appear
        tableFocus.requestFocus();
        await tester.pumpAndSettle();

        expect(tableFocus.hasFocus, isTrue);
        expect(find.textContaining('Fokus Daftar Keranjang'), findsOneWidget);
      },
    );
  });

  group('Item Detail & Bill Discount Keyboard + PosDiscountMode', () {
    testWidgets(
      'EditCartItemDialog supports fast keyboard navigation (Tab, Alt+1/2, Enter, Esc) and PosDiscountMode',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({
          'outlet_settings': jsonEncode({'posDiscountMode': 'both'}),
        });
        final prefs = await SharedPreferences.getInstance();

        int? savedQty;
        String? savedDiscType;
        double? savedDiscVal;
        String? savedNotes;

        final cartItem = CartItem(
          id: 'c1',
          productId: 'p1',
          inventoryItemId: 'inv-1',
          name: 'Teh Tarik',
          price: 15000,
          qty: 2,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: EditCartItemDialog(
                  item: cartItem,
                  onSaved: (qty, discType, discVal, notes) {
                    savedQty = qty;
                    savedDiscType = discType;
                    savedDiscVal = discVal;
                    savedNotes = notes;
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Qty field starts focused with value '2'
        await tester.enterText(
          find.byKey(const Key('edit_item_qty_field')),
          '5',
        );
        await tester.pump();

        // Tab to Discount field, Alt+1 selects percentage (%)
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
        await tester.pump();

        await tester.enterText(
          find.byKey(const Key('edit_item_discount_field')),
          '10',
        );
        await tester.pump();

        // Tab to Notes field
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.enterText(
          find.byKey(const Key('edit_item_notes_field')),
          'Es sedikit',
        );
        await tester.pump();

        // Enter submits
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(savedQty, equals(5));
        expect(savedDiscType, equals('percentage'));
        expect(savedDiscVal, equals(10.0));
        expect(savedNotes, equals('Es sedikit'));
      },
    );

    testWidgets(
      'DiscountDialog enforces PosDiscountMode.fixed',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({
          'outlet_settings': jsonEncode({'posDiscountMode': 'fixed'}),
        });
        final prefs = await SharedPreferences.getInstance();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              activePromosProvider.overrideWith((ref) => Stream.value([])),
            ],
            child: const MaterialApp(
              home: Scaffold(body: DiscountDialog()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('discount_type_percentage')), findsNothing);
        expect(find.byKey(const Key('discount_type_fixed')), findsOneWidget);
        expect(find.text('Mode outlet: Hanya Rupiah (Rp)'), findsOneWidget);
      },
    );

    testWidgets(
      'EditCartItemDialog enforces PosDiscountMode.percentage and closes on Escape',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({
          'outlet_settings': jsonEncode({'posDiscountMode': 'percentage'}),
        });
        final prefsPct = await SharedPreferences.getInstance();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefsPct),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: EditCartItemDialog(
                  item: CartItem(
                    id: 'c1',
                    productId: 'p1',
                    inventoryItemId: 'inv-1',
                    name: 'Matcha Latte',
                    price: 25000,
                    qty: 1,
                  ),
                  onSaved: (_, _, _, _) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('edit_item_type_percentage')), findsOneWidget);
        expect(find.byKey(const Key('edit_item_type_fixed')), findsNothing);
        expect(find.text('Hanya Persen (%)'), findsOneWidget);

        // Escape closes EditCartItemDialog cleanly
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.byType(EditCartItemDialog), findsNothing);
      },
    );
  });
}
