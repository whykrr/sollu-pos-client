import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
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
import 'package:sollu_pos_client/core/sync/engine/sync_reverb_trigger.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/features/auth/data/auth_repository.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart'
    as auth_pres;
import 'package:sollu_pos_client/features/pos/presentation/pages/pos_layout.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_mode_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/bootstrap_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/feature_gating_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/widgets/device_unpair_dialog.dart';
import 'package:sollu_pos_client/features/shift/data/shift_repository.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';

class _ResponseSpec {
  final int statusCode;
  final Map<String, dynamic> body;

  const _ResponseSpec(this.body, {this.statusCode = 200});
}

class _ConfigurableAdapter implements HttpClientAdapter {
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

class _StaticConnectivityNotifier extends ConnectivityNotifier {
  @override
  bool build() => true;
}

class _FixedPosModeNotifier extends PosModeNotifier {
  @override
  PosMode build() => PosMode.fastRetail;
}

class _FixedSyncStatusNotifier extends SyncStatusNotifier {
  final SyncStatusState initial;
  _FixedSyncStatusNotifier(this.initial);

  @override
  SyncStatusState build() => initial;
}

class _NoopSyncEngine extends SyncEngine {
  _NoopSyncEngine({
    required super.outboxDao,
    required super.pushExecutor,
    required super.pullExecutor,
  });
}

class _FixedActiveEmployeeNotifier extends auth_pres.ActiveEmployeeNotifier {
  final Map<String, dynamic>? employee;
  _FixedActiveEmployeeNotifier(this.employee);

  @override
  Map<String, dynamic>? build() => employee;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late SharedPreferences prefs;
  late SecureStorageService secureStorage;
  late _ConfigurableAdapter adapter;
  late DioClient dioClient;
  late SyncOutboxDao outboxDao;
  late OutletSettingsService settingsService;
  late SyncPullExecutor pullExecutor;
  late SyncPushExecutor pushExecutor;
  late ShiftRepository shiftRepo;
  late AuthRepository authRepo;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.testLoad(
      mergeWith: {
        'API_BASE_URL': 'http://api.sollu.test',
        'APP_NAME': 'Sollu POS',
      },
    );
    SharedPreferences.setMockInitialValues({
      'outlet_profile': jsonEncode({
        'id': 'outlet-1',
        'name': 'Outlet Pusat',
      }),
    });
    prefs = await SharedPreferences.getInstance();

    db = AppDatabase.forTesting(NativeDatabase.memory());
    secureStorage = SecureStorageService();
    adapter = _ConfigurableAdapter();
    dioClient = DioClient(secureStorage)..dio.httpClientAdapter = adapter;
    outboxDao = SyncOutboxDao(db);
    settingsService = OutletSettingsService(prefs);
    pullExecutor = SyncPullExecutor(
      dioClient.dio,
      db,
      outboxDao,
      settingsService,
      dioClient: dioClient,
      secureStorage: secureStorage,
    );
    pushExecutor = SyncPushExecutor(dioClient.dio, db, outboxDao);
    shiftRepo = ShiftRepository(
      dioClient,
      db,
      settingsService,
      outboxDao,
      null,
      secureStorage,
    );
    authRepo = AuthRepository(
      dioClient,
      DeviceInfoService(secureStorage),
      secureStorage,
      db,
      prefs,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('Shift Device Binding & Recovery', () {
    test(
      'openShift records outlet_device_id & closeShift includes closed_by in Drift and Outbox',
      () async {
        await secureStorage.saveOutletDeviceInfo(
          id: 'device-01',
          name: 'Kasir Depan',
        );

        final shift = await shiftRepo.openShift(
          outletId: 'outlet-1',
          userId: 'cashier-1',
          openingCash: 200000,
        );

        expect(shift.outletDeviceId, equals('device-01'));
        expect(shift.outletDeviceName, equals('Kasir Depan'));

        final queuedOpen = await outboxDao.watchUnsyncedOutbox().first;
        expect(queuedOpen.length, equals(1));
        final openPayload =
            jsonDecode(queuedOpen.first.payloadJson) as Map<String, dynamic>;
        expect(openPayload['outlet_device_id'], equals('device-01'));

        await shiftRepo.closeShift(
          shiftId: shift.id,
          closingCash: 250000,
          expectedCash: 250000,
          totalSales: 50000,
          retainedCash: 100000,
          closedByUserId: 'spv-1',
        );

        final closedLocal = await (db.select(db.shifts)
              ..where((t) => t.id.equals(shift.id)))
            .getSingle();
        expect(closedLocal.status, equals('closed'));
        expect(closedLocal.closedBy, equals('spv-1'));
        expect(closedLocal.outletDeviceId, equals('device-01'));

        final allOutbox = await outboxDao.watchUnsyncedOutbox().first;
        expect(allOutbox.length, equals(2));
        final closePayload =
            jsonDecode(allOutbox.last.payloadJson) as Map<String, dynamic>;
        expect(closePayload['closed_by'], equals('spv-1'));
        expect(closePayload['outlet_device_id'], equals('device-01'));
      },
    );

    test(
      'full pull after local wipe restores open shift, cash logs, transactions graph, and last closed shift idempotently',
      () async {
        String? capturedHasActiveShift;
        String? capturedFull;

        final fullSnapshotResponse = {
          'data': {
            'mode': 'full',
            'server_cursor': '2026-12-05T10:00:00Z',
            'snapshot': {
              'device': {
                'id': 'device-01',
                'device_name': 'Kasir Depan',
                'device_type': 'pos_terminal',
              },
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
              'payment_methods': [
                {
                  'id': 'pm-cash',
                  'name': 'Tunai',
                  'type': 'cash',
                  'is_system': true,
                  'is_active': true,
                },
                {
                  'id': 'pm-qris',
                  'name': 'QRIS',
                  'type': 'qris',
                  'is_system': false,
                  'is_active': true,
                },
              ],
              'employees': [
                {
                  'id': 'cashier-1',
                  'name': 'Budi Kasir',
                  'email': 'budi@sollu.test',
                  'role': 'Kasir',
                },
              ],
              'promos': [],
              'customers': [],
              'last_closed_shift': {
                'id': 'shift-prev',
                'outlet_id': 'outlet-1',
                'outlet_device_id': 'device-01',
                'outlet_device_name': 'Kasir Depan',
                'user_id': 'cashier-1',
                'closed_by': 'cashier-1',
                'shift_number': '4',
                'opening_cash': 100000,
                'closing_cash': 300000,
                'retained_cash': 75000,
                'deposited_cash': 225000,
                'expected_cash': 300000,
                'total_sales': 200000,
                'status': 'closed',
                'opened_at': '2026-12-04T08:00:00Z',
                'closed_at': '2026-12-04T20:00:00Z',
              },
              'active_shift': {
                'id': 'shift-active-1',
                'outlet_id': 'outlet-1',
                'outlet_device_id': 'device-01',
                'outlet_device_name': 'Kasir Depan',
                'user_id': 'cashier-1',
                'previous_shift_id': 'shift-prev',
                'shift_number': 'SH-20261205-005',
                'opening_cash': 150000,
                'expected_opening_cash': 75000,
                'opening_discrepancy': 75000,
                'status': 'open',
                'opened_at': '2026-12-05T08:00:00Z',
                'cash_logs': [
                  {
                    'id': 'log-1',
                    'shift_id': 'shift-active-1',
                    'type': 'cash_in',
                    'amount': 25000,
                    'note': 'Uang kembalian',
                    'created_at': '2026-12-05T08:30:00Z',
                  },
                ],
                'transactions': [
                  {
                    'id': 'tx-1',
                    'outlet_id': 'outlet-1',
                    'shift_id': 'shift-active-1',
                    'channel': 'pos',
                    'type': 'walk_in',
                    'transaction_number': 'POS-0001',
                    'subtotal': 45000,
                    'discount_amount': 5000,
                    'promo_name': 'Promo Pagi',
                    'total': 40000,
                    'payment_status': 'paid',
                    'status': 'completed',
                    'created_at': '2026-12-05T09:00:00Z',
                    'items': [
                      {
                        'id': 'item-1',
                        'product_name': 'Kopi Susu',
                        'price': 20000,
                        'qty': 2,
                        'subtotal': 45000,
                        'modifiers': [
                          {
                            'modifier_option_id': 'mod-opt-1',
                            'modifier_name': 'Extra Shot',
                            'price': 5000,
                            'qty': 1,
                          },
                        ],
                      },
                    ],
                    'payments': [
                      {
                        'id': 'pay-1',
                        'payment_method_id': 'pm-cash',
                        'amount': 50000,
                        'change_amount': 10000,
                        'paid_at': '2026-12-05T09:00:00Z',
                      },
                    ],
                    'promos': [
                      {
                        'id': 'tx-promo-1',
                        'promo_id': 'deleted-promo-id',
                        'promo_name': 'Promo Pagi',
                        'discount_type': 'fixed',
                        'discount_value': 5000,
                        'discount_amount': 5000,
                      },
                    ],
                  },
                ],
              },
            },
          },
        };

        adapter.onRequest = (options) async {
          capturedHasActiveShift =
              options.queryParameters['has_active_shift']?.toString();
          capturedFull = options.queryParameters['full']?.toString();
          return _ResponseSpec(fullSnapshotResponse);
        };

        final result = await pullExecutor.pull(full: true);
        expect(result.success, isTrue);
        expect(capturedFull, equals('1'));
        expect(capturedHasActiveShift, equals('0'));

        expect(await secureStorage.getOutletDeviceId(), equals('device-01'));
        expect(
          await secureStorage.getOutletDeviceName(),
          equals('Kasir Depan'),
        );

        final activeShift = await shiftRepo.getActiveShift();
        expect(activeShift, isNotNull);
        expect(activeShift!.id, equals('shift-active-1'));
        expect(activeShift.outletDeviceId, equals('device-01'));
        expect(activeShift.shiftNumber, equals(5));
        expect(activeShift.isOffline, isFalse);

        final prevShift = await shiftRepo.getLastClosedShift(
          outletId: 'outlet-1',
        );
        expect(prevShift?.id, equals('shift-prev'));
        expect(prevShift?.retainedCash, equals(75000.0));

        // Verify full shift graph & ShiftSummary math: 150k + 40k (net cash) + 25k cash_in = 215k
        final summary = await shiftRepo.calculateShiftSummary('shift-active-1');
        expect(summary.openingCash, equals(150000.0));
        expect(summary.cashSales, equals(40000.0));
        expect(summary.cashIn, equals(25000.0));
        expect(summary.expectedCash, equals(215000.0));

        final mods = await db.select(db.transactionItemModifiers).get();
        expect(mods.length, equals(1));
        expect(mods.first.modifierName, equals('Extra Shot'));

        final promos = await db.select(db.transactionPromos).get();
        expect(promos.length, equals(1));
        expect(promos.first.promoId, isNull); // Deleted master promo FK-safe

        // Idempotent second pull leaves exact same counts & sends has_active_shift=1
        await pullExecutor.pull(full: true);
        expect(capturedHasActiveShift, equals('1'));
        expect((await db.select(db.transactionItems).get()).length, equals(1));
        expect((await db.select(db.transactionItemModifiers).get()).length, equals(1));
      },
    );

    test(
      'recovery never reopens a shift with pending local shift.close, and delta applies Backoffice force close',
      () async {
        // Case A: Local shift is closed offline (waiting push), server still sends active_shift
        final shift = await shiftRepo.openShift(
          outletId: 'outlet-1',
          userId: 'cashier-1',
          openingCash: 100000,
        );
        await shiftRepo.closeShift(
          shiftId: shift.id,
          closingCash: 100000,
          expectedCash: 100000,
          totalSales: 0,
        );
        await outboxDao.saveServerCursor(
          serverCursor: '2026-12-05T10:00:00Z',
          isFullSync: false,
        );

        adapter.onRequest = (options) async => _ResponseSpec({
              'data': {
                'mode': 'delta',
                'server_cursor': '2026-12-05T10:05:00Z',
                'changes': {
                  'active_shift': {
                    'id': shift.id,
                    'outlet_id': 'outlet-1',
                    'user_id': 'cashier-1',
                    'shift_number': '1',
                    'opening_cash': 100000,
                    'status': 'open',
                  },
                },
                'deletions': {},
              },
            });

        await pullExecutor.pull();
        final afterPullA = await (db.select(db.shifts)
              ..where((t) => t.id.equals(shift.id)))
            .getSingle();
        expect(afterPullA.status, equals('closed'));

        // Case B: No pending outbox close -> Backoffice force close arrives in changes.shifts
        await db.delete(db.syncOutbox).go();
        await (db.update(db.shifts)..where((t) => t.id.equals(shift.id)))
            .write(const ShiftsCompanion(status: Value('open')));

        adapter.onRequest = (options) async => _ResponseSpec({
              'data': {
                'mode': 'delta',
                'server_cursor': '2026-12-05T10:10:00Z',
                'changes': {
                  'shifts': [
                    {
                      'id': shift.id,
                      'outlet_id': 'outlet-1',
                      'user_id': 'cashier-1',
                      'closed_by': 'spv-1',
                      'shift_number': '1',
                      'opening_cash': 100000,
                      'closing_cash': 120000,
                      'retained_cash': 50000,
                      'deposited_cash': 70000,
                      'expected_cash': 120000,
                      'total_sales': 20000,
                      'status': 'closed',
                      'closing_note': '[TUTUP PAKSA BACKOFFICE] Tablet rusak',
                      'closed_at': '2026-12-05T10:09:00Z',
                    },
                  ],
                },
                'deletions': {},
              },
            });

        await pullExecutor.pull();
        final forceClosed = await (db.select(db.shifts)
              ..where((t) => t.id.equals(shift.id)))
            .getSingle();
        expect(forceClosed.status, equals('closed'));
        expect(forceClosed.closedBy, equals('spv-1'));
        expect(
          forceClosed.closingNote,
          equals('[TUTUP PAKSA BACKOFFICE] Tablet rusak'),
        );
      },
    );
  });

  group('Auth Startup Resiliency & Unpair Guards', () {
    test(
      'verifyStartupAuth distinguishes unreachable server from 401 DEVICE_UNPAIRED and preserves local DB',
      () async {
        await secureStorage.saveToken('token-abc');
        await secureStorage.saveDeviceUuid('dev-uuid-1');
        await DeviceInfoService(secureStorage).getOrCreateHardwareSignature();
        await shiftRepo.openShift(
          outletId: 'outlet-1',
          userId: 'cashier-1',
          openingCash: 100000,
        );

        // 1. Server unreachable / 503 -> DeviceAuthCheckResult.unreachable
        adapter.onRequest = (options) async => const _ResponseSpec(
              {'message': 'Service Unavailable'},
              statusCode: 503,
            );
        expect(
          await authRepo.verifyStartupAuth(),
          equals(DeviceAuthCheckResult.unreachable),
        );
        expect(await shiftRepo.getActiveShift(), isNotNull);

        // 2. Server returns 401 DEVICE_UNPAIRED -> DeviceAuthCheckResult.unpaired
        adapter.onRequest = (options) async => const _ResponseSpec(
              {'error_code': 'DEVICE_UNPAIRED', 'message': 'Unpaired'},
              statusCode: 401,
            );
        expect(
          await authRepo.verifyStartupAuth(),
          equals(DeviceAuthCheckResult.unpaired),
        );

        // disconnect(clearDatabase: false) clears ONLY token, preserving DB & device UUID
        await authRepo.disconnect(clearDatabase: false);
        expect(await secureStorage.getToken(), isNull);
        expect(await secureStorage.getDeviceUuid(), equals('dev-uuid-1'));
        expect(await shiftRepo.getActiveShift(), isNotNull);
      },
    );

    test(
      'connectDevice stores outletDeviceId/name and unpairDevice throws OpenShiftUnpairException on 409',
      () async {
        adapter.onRequest = (options) async {
          if (options.path.contains('device/connect')) {
            return const _ResponseSpec({
              'data': {
                'token': 'sanctum-token-1',
                'device': {
                  'id': 'device-99',
                  'name': 'Kasir Garden',
                  'type': 'pos_terminal',
                },
              },
            });
          }
          return const _ResponseSpec(
            {
              'success': false,
              'error_code': 'OPEN_SHIFT_EXISTS',
              'message': 'Shift masih terbuka',
              'data': {'shift_id': 'sh-1', 'shift_number': '1'},
            },
            statusCode: 409,
          );
        };

        final ok = await authRepo.connectDevice('12345678');
        expect(ok, isTrue);
        expect(await secureStorage.getToken(), equals('sanctum-token-1'));
        expect(await secureStorage.getOutletDeviceId(), equals('device-99'));
        expect(await secureStorage.getOutletDeviceName(), equals('Kasir Garden'));

        await expectLater(
          () => authRepo.unpairDevice(userId: 'user-1'),
          throwsA(isA<OpenShiftUnpairException>()),
        );
        expect(await secureStorage.getToken(), equals('sanctum-token-1'));
      },
    );
  });

  group('UI Recovery & Unpair Blockers', () {
    testWidgets(
      'PosLayout holds recovery state without Shift Kasir Belum Dibuka while isInitialSyncing is true',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final noopEngine = _NoopSyncEngine(
          outboxDao: outboxDao,
          pushExecutor: pushExecutor,
          pullExecutor: pullExecutor,
        );
        final noopTrigger = SyncReverbTrigger(dioClient.dio, noopEngine);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              connectivityProvider.overrideWith(_StaticConnectivityNotifier.new),
              shiftRepositoryProvider.overrideWithValue(shiftRepo),
              activeShiftProvider.overrideWith((ref) => Stream.value(null)),
              posModeProvider.overrideWith(_FixedPosModeNotifier.new),
              featureGatingProvider.overrideWith(
                (ref) => FeatureGatingService(
                  activeFeatures: const ['pos', 'shift_cashier'],
                ),
              ),
              bootstrapProvider.overrideWith(
                (ref) => Future.value(
                  BootstrapResult(isOnline: true, hasActiveShift: false),
                ),
              ),
              syncStatusProvider.overrideWith(
                () => _FixedSyncStatusNotifier(
                  const SyncStatusState(
                    phase: SyncPhase.syncing,
                    isInitialSyncing: true,
                  ),
                ),
              ),
              syncEngineProvider.overrideWithValue(noopEngine),
              syncReverbTriggerProvider.overrideWithValue(noopTrigger),
            ],
            child: const MaterialApp(home: PosLayout()),
          ),
        );

        await tester.pump();
        await tester.pump();
        expect(find.text('Memulihkan Status Shift...'), findsOneWidget);
        expect(find.text('Shift Kasir Belum Dibuka'), findsNothing);

        // Flush Drift's internal StreamQueryStore.markAsClosed 0ms teardown timer
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets(
      'DeviceUnpairDialog blocks PIN entry when an active local shift exists',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final openShift = Shift(
          id: 'sh-open-7',
          outletId: 'outlet-1',
          userId: 'u-1',
          shiftNumber: 7,
          openingCash: 100000,
          openingDiscrepancy: 0,
          retainedCash: 0,
          depositedCash: 0,
          status: 'open',
          openedAt: DateTime(2026, 12, 5, 8, 0),
          isOffline: true,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              activeShiftProvider.overrideWith(
                (ref) => Stream.value(openShift),
              ),
              auth_pres.activeEmployeeProvider.overrideWith(
                () => _FixedActiveEmployeeNotifier({
                  'id': 'u-1',
                  'name': 'Supervisor',
                  'role': 'Supervisor',
                  'permissions': ['setting.device'],
                }),
              ),
            ],
            child: const MaterialApp(home: Scaffold(body: DeviceUnpairDialog())),
          ),
        );

        await tester.pump();
        await tester.pump();
        expect(find.textContaining('Shift #7 masih terbuka'), findsOneWidget);
        expect(find.text('Buka Kasir untuk Tutup Shift'), findsOneWidget);
        expect(find.text('Masukkan PIN Supervisor'), findsNothing);
      },
    );
  });
}
