import 'dart:async';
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
import 'package:sollu_pos_client/core/database/database_provider.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/services/secure_storage_service.dart';
import 'package:sollu_pos_client/core/sync/engine/sync_engine.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_status_button.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_refresh_button.dart';
import 'package:sollu_pos_client/features/auth/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/history/presentation/pages/history_screen.dart';
import 'package:sollu_pos_client/features/history/presentation/widgets/history_data_table.dart';
import 'package:sollu_pos_client/features/history/presentation/widgets/history_kpi_strip.dart';
import 'package:sollu_pos_client/features/history/presentation/widgets/transaction_detail_dialog.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/transaction_history_dialog.dart';

class _FakeSyncEngine implements SyncEngine {
  final List<String> retriedIds = [];

  @override
  SyncStatusState get state => const SyncStatusState();

  @override
  Future<SyncRunResult> syncNow({
    SyncTrigger trigger = SyncTrigger.manual,
    bool forcePull = false,
    List<String>? entities,
  }) async {
    return const SyncRunResult(success: true, pullSummary: '4 transaksi');
  }

  @override
  Future<SyncRunResult> retryItem(String keyOrEntityId) async {
    retriedIds.add(keyOrEntityId);
    return const SyncRunResult(success: true);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FixedSyncStatusNotifier extends SyncStatusNotifier {
  final SyncStatusState _initial;

  _FixedSyncStatusNotifier(this._initial);

  @override
  SyncStatusState build() => _initial;
}

class _FakeHttpClientAdapter implements HttpClientAdapter {
  ResponseBody Function(RequestOptions options)? handler;
  Future<ResponseBody> Function(RequestOptions options)? asyncHandler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (asyncHandler != null) {
      return asyncHandler!(options);
    }
    if (handler != null) {
      return handler!(options);
    }
    return ResponseBody.fromString(
      jsonEncode({
        'status': 'success',
        'data': {
          'transactions': [],
          'meta': {
            'current_page': 1,
            'last_page': 1,
            'per_page': 30,
            'total': 0,
            'has_more': false,
          },
        },
      }),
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
  late SharedPreferences prefs;
  late _FakeSyncEngine fakeSyncEngine;
  late _FakeHttpClientAdapter fakeAdapter;
  late DioClient dioClient;

  setUp(() async {
    dotenv.testLoad(
      mergeWith: const {
        'API_BASE_URL': 'https://api.test',
        'APP_NAME': 'Sollu POS',
        'ENABLE_LOGGING': 'false',
      },
    );
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({
      'auth_token': 'test-token',
      'device_uuid': 'dev-uuid',
      'hardware_signature': 'sig',
    });
    prefs = await SharedPreferences.getInstance();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    fakeSyncEngine = _FakeSyncEngine();
    fakeAdapter = _FakeHttpClientAdapter();
    dioClient = DioClient(SecureStorageService())
      ..dio.httpClientAdapter = fakeAdapter;

    // Seed payment methods
    await db.into(db.paymentMethods).insert(
          PaymentMethodsCompanion.insert(
            id: 'pm-cash',
            name: 'Tunai',
            type: 'cash',
            isSystem: const Value(true),
            isActive: const Value(true),
          ),
        );
    await db.into(db.paymentMethods).insert(
          PaymentMethodsCompanion.insert(
            id: 'pm-qris',
            name: 'QRIS',
            type: 'qris',
            isSystem: const Value(false),
            isActive: const Value(true),
          ),
        );

    // 1. Synced paid POS transaction
    await db.into(db.transactions).insert(
          TransactionsCompanion.insert(
            id: 'tx-1',
            outletId: 'outlet-1',
            channel: const Value('pos'),
            transactionNumber: 'TRX/2026.12.05/POS/0001',
            subtotal: 55000,
            discountAmount: const Value(5000),
            promoName: const Value('Diskon Pagi'),
            total: 50000,
            paymentStatus: 'paid',
            status: 'completed',
            isOffline: const Value(false),
            syncStatus: const Value('synced'),
            createdAt: Value(DateTime(2026, 12, 5, 10, 0)),
          ),
        );
    await db.into(db.transactionItems).insert(
          TransactionItemsCompanion.insert(
            id: 'txi-1',
            transactionId: 'tx-1',
            productName: 'Kopi Susu Gula Aren',
            price: 27500,
            qty: 2,
            subtotal: 55000,
          ),
        );
    await db.into(db.transactionPayments).insert(
          TransactionPaymentsCompanion.insert(
            id: 'txp-1',
            transactionId: 'tx-1',
            paymentMethodId: const Value('pm-cash'),
            amount: 50000,
            changeAmount: const Value(0),
          ),
        );

    // 2. Offline pending direct transaction
    await db.into(db.transactions).insert(
          TransactionsCompanion.insert(
            id: 'tx-2',
            outletId: 'outlet-1',
            channel: const Value('direct'),
            transactionNumber: 'TRX/2026.12.05/POS/0002',
            subtotal: 120000,
            total: 120000,
            paymentStatus: 'paid',
            status: 'completed',
            notes: const Value('Order meja 4'),
            isOffline: const Value(true),
            syncStatus: const Value('pending'),
            createdAt: Value(DateTime(2026, 12, 5, 11, 30)),
          ),
        );
    await db.into(db.transactionItems).insert(
          TransactionItemsCompanion.insert(
            id: 'txi-2',
            transactionId: 'tx-2',
            productName: 'Matcha Latte',
            price: 60000,
            qty: 2,
            subtotal: 120000,
          ),
        );
    await db.into(db.transactionPayments).insert(
          TransactionPaymentsCompanion.insert(
            id: 'txp-2',
            transactionId: 'tx-2',
            paymentMethodId: const Value('pm-qris'),
            amount: 120000,
            changeAmount: const Value(0),
          ),
        );

    // 3. Offline failed invoice transaction (different date)
    await db.into(db.transactions).insert(
          TransactionsCompanion.insert(
            id: 'tx-3',
            outletId: 'outlet-1',
            channel: const Value('invoice'),
            transactionNumber: 'TRX/2026.12.04/POS/0003',
            subtotal: 250000,
            total: 250000,
            paymentStatus: 'paid',
            status: 'completed',
            isOffline: const Value(true),
            syncStatus: const Value('failed'),
            lastSyncError: const Value('Server timeout'),
            createdAt: Value(DateTime(2026, 12, 4, 15, 0)),
          ),
        );
    await db.into(db.transactionItems).insert(
          TransactionItemsCompanion.insert(
            id: 'txi-3',
            transactionId: 'tx-3',
            productName: 'Croissant Butter',
            price: 50000,
            qty: 5,
            subtotal: 250000,
          ),
        );
    await db.into(db.transactionPayments).insert(
          TransactionPaymentsCompanion.insert(
            id: 'txp-3',
            transactionId: 'tx-3',
            paymentMethodId: const Value('pm-qris'),
            amount: 250000,
            changeAmount: const Value(0),
          ),
        );

    // 4. Voided synced POS transaction
    await db.into(db.transactions).insert(
          TransactionsCompanion.insert(
            id: 'tx-4',
            outletId: 'outlet-1',
            channel: const Value('pos'),
            transactionNumber: 'TRX/2026.12.05/POS/0004',
            subtotal: 30000,
            total: 30000,
            paymentStatus: 'paid',
            status: 'void',
            notes: const Value('[VOID] Alasan: Salah input item'),
            isOffline: const Value(false),
            syncStatus: const Value('synced'),
            createdAt: Value(DateTime(2026, 12, 5, 9, 0)),
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildTestApp() {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWithValue(prefs),
        syncEngineProvider.overrideWithValue(fakeSyncEngine),
        dioClientProvider.overrideWithValue(dioClient),
      ],
      child: const MaterialApp(
        home: HistoryScreen(),
      ),
    );
  }

  testWidgets(
    'Windows desktop (1280x800) renders HistoryScreen without overflow and uses non-technical Offline/Perlu Cek markers',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(HistoryKpiStrip), findsOneWidget);
      expect(find.byType(HistoryDataTable), findsOneWidget);

      expect(find.text('Riwayat Transaksi Penjualan'), findsOneWidget);
      expect(find.text('TRX/2026.12.05/POS/0001'), findsOneWidget);
      expect(find.text('TRX/2026.12.05/POS/0002'), findsOneWidget);
      expect(find.text('TRX/2026.12.04/POS/0003'), findsOneWidget);
      expect(find.text('TRX/2026.12.05/POS/0004'), findsOneWidget);

      // Column 'Status Sync' removed; non-technical badges shown instead
      expect(find.text('Status Sync'), findsNothing);
      expect(find.text('Offline'), findsOneWidget);
      expect(find.text('Perlu Cek'), findsOneWidget);

      expect(find.text('Menampilkan 4 transaksi'), findsOneWidget);
      expect(
        find.text(
          'Terdapat 2 transaksi yang belum terkirim ke server (tersimpan offline di perangkat).',
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
    },
  );

  testWidgets(
    'Mobile viewport (390x844) adapts HistoryScreen to touch cards without RenderFlex overflow',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(HistoryKpiStrip), findsOneWidget);
      expect(find.byType(HistoryDataTable), findsOneWidget);
      expect(find.text('TRX/2026.12.05/POS/0001'), findsOneWidget);
      expect(find.text('TRX/2026.12.05/POS/0002'), findsOneWidget);
      expect(find.text('Menampilkan 4 transaksi'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
    },
  );

  testWidgets(
    'Filters keep PaymentMethodSummary visible (date, search, channel, Status Kirim, segmented status), sorting, KPI tap, and TransactionDetailDialog work properly',
    (tester) async {
      tester.view.physicalSize = const Size(1366, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      // PaymentMethodSummary initially visible (plus row pills in Pembayaran column)
      expect(find.text('Pembayaran'), findsOneWidget);
      expect(find.text('Tunai'), findsWidgets);
      expect(find.text('QRIS'), findsWidgets);

      // 1. Search by transaction number -> PaymentMethodSummary remains visible for matched tx
      await tester.enterText(find.byType(TextField).first, '0001');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('TRX/2026.12.05/POS/0001'), findsOneWidget);
      expect(find.text('TRX/2026.12.05/POS/0002'), findsNothing);
      expect(find.text('Menampilkan 1 transaksi'), findsOneWidget);
      expect(find.text('Tunai'), findsWidgets);

      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(find.text('Menampilkan 4 transaksi'), findsOneWidget);

      // 2. Channel dropdown filter
      await tester.tap(find.text('Channel').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Invoice / PO').last);
      await tester.pumpAndSettle();
      expect(find.text('TRX/2026.12.04/POS/0003'), findsOneWidget);
      expect(find.text('TRX/2026.12.05/POS/0001'), findsNothing);
      expect(find.text('QRIS'), findsWidgets);

      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(find.text('Menampilkan 4 transaksi'), findsOneWidget);

      // 3. Status Kirim dropdown filter ('Perlu Cek')
      await tester.tap(find.text('Status Kirim').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Perlu Cek').last);
      await tester.pumpAndSettle();
      expect(find.text('TRX/2026.12.04/POS/0003'), findsOneWidget);
      expect(find.text('TRX/2026.12.05/POS/0002'), findsNothing);
      expect(find.text('Menampilkan 1 transaksi'), findsOneWidget);

      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();

      // 4. Date filter -> PaymentMethodSummary MUST remain visible (epoch fix!)
      final container = ProviderScope.containerOf(
        tester.element(find.byType(HistoryScreen)),
      );
      container
          .read(transactionFilterProvider.notifier)
          .setDate(DateTime(2026, 12, 4));
      await tester.pumpAndSettle();
      expect(find.text('TRX/2026.12.04/POS/0003'), findsOneWidget);
      expect(find.text('TRX/2026.12.05/POS/0001'), findsNothing);
      expect(find.text('Menampilkan 1 transaksi'), findsOneWidget);
      expect(find.text('QRIS'), findsWidgets);
      expect(find.text('Rp 250.000'), findsWidgets);

      await tester.tap(find.byTooltip('Hapus filter tanggal'));
      await tester.pumpAndSettle();
      expect(find.text('Menampilkan 4 transaksi'), findsOneWidget);

      // 5. Status Transaksi segmented filter ('Void' -> 'Lunas' -> 'Semua')
      await tester.tap(find.text('Void').first);
      await tester.pumpAndSettle();
      expect(find.text('TRX/2026.12.05/POS/0004'), findsOneWidget);
      expect(find.text('TRX/2026.12.05/POS/0001'), findsNothing);

      await tester.tap(find.text('Lunas').first);
      await tester.pumpAndSettle();
      expect(find.text('TRX/2026.12.05/POS/0001'), findsOneWidget);
      expect(find.text('TRX/2026.12.05/POS/0004'), findsNothing);
      expect(find.text('Menampilkan 3 transaksi'), findsOneWidget);
      expect(find.text('Tunai'), findsWidgets);
      expect(find.text('QRIS'), findsWidgets);

      await tester.tap(find.text('Semua').first);
      await tester.pumpAndSettle();
      expect(find.text('Menampilkan 4 transaksi'), findsOneWidget);

      // 5b. Payment Method dropdown filter ('Metode Bayar' -> 'QRIS') & summary chip toggle
      await tester.tap(find.text('Metode Bayar').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('QRIS').last);
      await tester.pumpAndSettle();
      expect(find.text('TRX/2026.12.05/POS/0002'), findsOneWidget);
      expect(find.text('TRX/2026.12.04/POS/0003'), findsOneWidget);
      expect(find.text('TRX/2026.12.05/POS/0001'), findsNothing);
      expect(find.text('Menampilkan 2 transaksi'), findsOneWidget);

      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(find.text('Menampilkan 4 transaksi'), findsOneWidget);

      // Click QRIS summary chip to toggle filter on, then click again to toggle off
      await tester.tap(find.text('QRIS').first);
      await tester.pumpAndSettle();
      expect(find.text('Menampilkan 2 transaksi'), findsOneWidget);
      await tester.tap(find.text('QRIS').first);
      await tester.pumpAndSettle();
      expect(find.text('Menampilkan 4 transaksi'), findsOneWidget);

      // 6. KPI Card click-to-filter ('Belum Terkirim', 'Transaksi Void', 'Total Penjualan')
      await tester.tap(find.text('Belum Terkirim'));
      await tester.pumpAndSettle();
      expect(find.text('TRX/2026.12.05/POS/0002'), findsOneWidget);
      expect(find.text('TRX/2026.12.04/POS/0003'), findsOneWidget);
      expect(find.text('TRX/2026.12.05/POS/0001'), findsNothing);
      expect(find.text('Menampilkan 2 transaksi'), findsOneWidget);

      await tester.tap(find.text('Transaksi Void'));
      await tester.pumpAndSettle();
      expect(find.text('TRX/2026.12.05/POS/0004'), findsOneWidget);
      expect(find.text('Menampilkan 1 transaksi'), findsOneWidget);

      await tester.tap(find.text('Total Penjualan'));
      await tester.pumpAndSettle();
      expect(find.text('Menampilkan 4 transaksi'), findsOneWidget);

      // 7. Table Column Sorting by 'Total'
      await tester.tap(find.text('Total'));
      await tester.pumpAndSettle();
      final yTx4Asc = tester.getTopLeft(find.text('TRX/2026.12.05/POS/0004')).dy;
      final yTx3Asc = tester.getTopLeft(find.text('TRX/2026.12.04/POS/0003')).dy;
      expect(yTx4Asc, lessThan(yTx3Asc));

      await tester.tap(find.text('Total'));
      await tester.pumpAndSettle();
      final yTx3Desc = tester.getTopLeft(find.text('TRX/2026.12.04/POS/0003')).dy;
      final yTx4Desc = tester.getTopLeft(find.text('TRX/2026.12.05/POS/0004')).dy;
      expect(yTx3Desc, lessThan(yTx4Desc));

      // 8. Open TransactionDetailDialog & verify actions
      await tester.tap(find.text('TRX/2026.12.05/POS/0002'));
      await tester.pumpAndSettle();
      expect(find.byType(TransactionDetailDialog), findsOneWidget);
      expect(find.text('2x Matcha Latte'), findsOneWidget);
      expect(find.text('Sinkron Ulang'), findsOneWidget);
      expect(find.text('Cetak Struk'), findsOneWidget);
      expect(find.text('Void Transaksi'), findsOneWidget);

      await tester.tap(find.text('Sinkron Ulang'));
      await tester.pumpAndSettle();
      expect(fakeSyncEngine.retriedIds, contains('tx-2'));
      expect(find.byType(TransactionDetailDialog), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
    },
  );

  testWidgets(
    'Hybrid remote fetch merges historical device transactions into local DB while protecting local offline rows',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      fakeAdapter.handler = (options) {
        return ResponseBody.fromString(
          jsonEncode({
            'status': 'success',
            'data': {
              'transactions': [
                {
                  'id': 'tx-remote-old',
                  'outlet_id': 'outlet-1',
                  'shift_id': 'shift-closed-old',
                  'channel': 'pos',
                  'type': 'walk_in',
                  'transaction_number': 'TRX/2026.11.15/POS/0099',
                  'subtotal': 180000,
                  'discount_amount': 0,
                  'tax_amount': 0,
                  'service_charge_amount': 0,
                  'shipping_fee': 0,
                  'total': 180000,
                  'payment_status': 'paid',
                  'status': 'completed',
                  'notes': 'Transaksi shift lama',
                  'created_at': DateTime(2026, 11, 15, 14, 0).toIso8601String(),
                  'items': [
                    {
                      'id': 'txi-remote-old',
                      'product_name': 'Kopi Tubruk',
                      'price': 90000,
                      'qty': 2,
                      'subtotal': 180000,
                      'modifiers': [],
                    },
                  ],
                  'payments': [
                    {
                      'id': 'txp-remote-old',
                      'payment_method_id': 'pm-cash',
                      'amount': 180000,
                      'change_amount': 0,
                    },
                  ],
                  'promos': [],
                },
                // Attempt to overwrite local offline pending tx-2 (must be ignored!)
                {
                  'id': 'tx-2',
                  'outlet_id': 'outlet-1',
                  'channel': 'direct',
                  'transaction_number': 'TRX/2026.12.05/POS/0002',
                  'subtotal': 999999,
                  'total': 999999,
                  'payment_status': 'paid',
                  'status': 'completed',
                  'created_at': DateTime(2026, 12, 5, 11, 30).toIso8601String(),
                  'items': [],
                  'payments': [],
                  'promos': [],
                },
              ],
              'meta': {
                'current_page': 1,
                'last_page': 2,
                'per_page': 30,
                'total': 2,
                'has_more': true,
              },
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      };

      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      // Remote historical transaction merged into local SQLite and visible
      expect(find.text('TRX/2026.11.15/POS/0099'), findsOneWidget);
      expect(find.text('Menampilkan 5 transaksi'), findsOneWidget);
      expect(find.text('Muat Riwayat Lainnya dari Cloud'), findsOneWidget);

      // Local offline pending tx-2 was NOT overwritten by remote payload
      final localTx2 = await (db.select(
        db.transactions,
      )..where((t) => t.id.equals('tx-2'))).getSingle();
      expect(localTx2.isOffline, isTrue);
      expect(localTx2.total, 120000);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
    },
  );

  testWidgets(
    'HistoryScreen removes redundant Sinkronisasi button and displays live sync timestamp from syncStatusProvider',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
            syncEngineProvider.overrideWithValue(fakeSyncEngine),
            dioClientProvider.overrideWithValue(dioClient),
            syncStatusProvider.overrideWith(
              () => _FixedSyncStatusNotifier(
                SyncStatusState(
                  isOnline: true,
                  lastSuccessSyncAt: DateTime.now(),
                ),
              ),
            ),
          ],
          child: const MaterialApp(home: HistoryScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SyncStatusButton), findsOneWidget);
      expect(find.text('Sinkronisasi'), findsNothing);
      expect(find.text('Sync: Baru saja'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
    },
  );

  testWidgets(
    'TransactionHistoryDialog and TransactionDetailDialog display payment methods including split payments',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Add a split-payment to tx-2 (QRIS + Tunai)
      await db.into(db.transactionPayments).insert(
            TransactionPaymentsCompanion.insert(
              id: 'txp-2-cash',
              transactionId: 'tx-2',
              paymentMethodId: const Value('pm-cash'),
              amount: 20000,
              changeAmount: const Value(0),
            ),
          );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
            syncEngineProvider.overrideWithValue(fakeSyncEngine),
            dioClientProvider.overrideWithValue(dioClient),
          ],
          child: const MaterialApp(
            home: Scaffold(body: TransactionHistoryDialog()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to 'Semua Hari Ini' tab
      await tester.tap(find.text('Semua Hari Ini'));
      await tester.pumpAndSettle();

      expect(find.text('Tunai'), findsWidgets);
      expect(find.text('QRIS + Tunai'), findsOneWidget);

      // Also verify TransactionDetailDialog renders split payment cleanly
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
            syncEngineProvider.overrideWithValue(fakeSyncEngine),
            dioClientProvider.overrideWithValue(dioClient),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: TransactionDetailDialog(transactionId: 'tx-2'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Metode: QRIS + Tunai'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
    },
  );

  testWidgets(
    'HistoryScreen renders reload button in toolbar and tapping it re-fetches remote history without triggering SyncEngine',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var remoteFetchCount = 0;
      Completer<void>? gate;
      fakeAdapter.asyncHandler = (options) async {
        remoteFetchCount++;
        final currentGate = gate;
        if (currentGate != null && !currentGate.isCompleted) {
          await currentGate.future;
        }
        return ResponseBody.fromString(
          jsonEncode({
            'status': 'success',
            'data': {
              'transactions': [],
              'meta': {
                'current_page': 1,
                'last_page': 1,
                'per_page': 30,
                'total': 0,
                'has_more': false,
              },
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      };

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
            syncEngineProvider.overrideWithValue(fakeSyncEngine),
            dioClientProvider.overrideWithValue(dioClient),
            syncStatusProvider.overrideWith(
              () => _FixedSyncStatusNotifier(
                const SyncStatusState(isOnline: true),
              ),
            ),
          ],
          child: const MaterialApp(home: HistoryScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(remoteFetchCount, 1);
      final refreshFinder = find.byType(SolluFilterRefreshButton);
      expect(refreshFinder, findsOneWidget);

      gate = Completer<void>();
      await tester.tap(refreshFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(remoteFetchCount, 2);
      expect(
        find.descendant(
          of: refreshFinder,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );

      gate.complete();
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: refreshFinder,
          matching: find.byIcon(Icons.refresh_rounded),
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
    },
  );
}
