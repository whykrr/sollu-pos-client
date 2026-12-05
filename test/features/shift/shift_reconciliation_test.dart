import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/models/printer_model.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/core/services/printer_service.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/shift/data/shift_repository.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/widgets/shift_dialogs.dart';

class _OfflineFakeDioClient implements DioClient {
  @override
  late final Dio dio = Dio();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CapturingDioClient implements DioClient {
  final String? returnedOpenShiftId;
  Map<String, dynamic>? lastClosePayload;

  _CapturingDioClient({this.returnedOpenShiftId});

  @override
  late final Dio dio = Dio()
    ..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.path.endsWith('/shifts/open')) {
            final reqData = Map<String, dynamic>.from(options.data as Map);
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'success': true,
                  'data': {
                    'id': returnedOpenShiftId ?? reqData['shift_id'],
                  },
                },
              ),
            );
            return;
          }
          if (options.path.endsWith('/shifts/close')) {
            lastClosePayload = Map<String, dynamic>.from(options.data as Map);
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {'success': true, 'data': {}},
              ),
            );
            return;
          }
          handler.reject(DioException(requestOptions: options));
        },
      ),
    );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestActiveEmployeeNotifier extends ActiveEmployeeNotifier {
  final Map<String, dynamic>? initialEmployee;
  _TestActiveEmployeeNotifier(this.initialEmployee);

  @override
  Map<String, dynamic>? build() => initialEmployee;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ShiftRepository Cash Reconciliation & Carry-Over', () {
    late AppDatabase db;
    late SharedPreferences prefs;
    late OutletSettingsService settingsService;
    late ShiftRepository repo;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      settingsService = OutletSettingsService(prefs);
      await settingsService.saveOutletProfile({
        'id': 'outlet-1',
        'name': 'Outlet Uji',
      });
      repo = ShiftRepository(_OfflineFakeDioClient(), db, settingsService);
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'closeShift persists retainedCash & depositedCash and openShift computes openingDiscrepancy from carry-over',
      () async {
        final shift1 = await repo.openShift(
          openingCash: 200000,
          userId: 'emp-1',
        );
        expect(shift1.outletId, equals('outlet-1'));

        await repo.closeShift(
          shiftId: shift1.id,
          closingCash: 1000000,
          expectedCash: 990000,
          totalSales: 790000,
          retainedCash: 300000,
          depositedCash: 700000,
          closingNote: 'Surplus 10rb receh',
        );

        final lastClosed = await repo.getLastClosedShift(outletId: 'outlet-1');
        expect(lastClosed, isNotNull);
        expect(lastClosed!.id, equals(shift1.id));
        expect(lastClosed.closingCash, equals(1000000));
        expect(lastClosed.retainedCash, equals(300000));
        expect(lastClosed.depositedCash, equals(700000));
        expect(lastClosed.closingNote, equals('Surplus 10rb receh'));

        // Open shift 2 with mismatch (expected 300k, counted 275k -> -25k)
        final shift2 = await repo.openShift(
          openingCash: 275000,
          userId: 'emp-2',
          previousShiftId: lastClosed.id,
          expectedOpeningCash: lastClosed.retainedCash,
          openingNote: 'Kurang 25rb saat serah terima',
        );

        expect(shift2.previousShiftId, equals(shift1.id));
        expect(shift2.expectedOpeningCash, equals(300000));
        expect(shift2.openingDiscrepancy, equals(-25000));
        expect(shift2.openingNote, equals('Kurang 25rb saat serah terima'));
      },
    );

    test(
      'openShift adopts server-returned UUID if different and closeShift sends shift context payload',
      () async {
        const serverAssignedId = '01999999-1111-7222-8333-444455556666';
        final capturingDio = _CapturingDioClient(
          returnedOpenShiftId: serverAssignedId,
        );
        final onlineRepo = ShiftRepository(capturingDio, db, settingsService);

        final opened = await onlineRepo.openShift(
          openingCash: 500000,
          userId: 'emp-1',
        );
        expect(opened.id, equals(serverAssignedId));
        expect(opened.isOffline, isFalse);

        await onlineRepo.closeShift(
          shiftId: opened.id,
          closingCash: 625000,
          expectedCash: 625000,
          totalSales: 125000,
          retainedCash: 500000,
          depositedCash: 125000,
        );

        expect(capturingDio.lastClosePayload?['shift_id'], equals(serverAssignedId));
        expect(capturingDio.lastClosePayload?['user_id'], equals('emp-1'));
        expect(capturingDio.lastClosePayload?['opening_cash'], equals(500000.0));
        expect(capturingDio.lastClosePayload?['opened_at'], isNotNull);
      },
    );
  });

  group('OutletSettingsService Shift Reconciliation Settings', () {
    test('blindCloseShift defaults to false when unset or missing', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = OutletSettingsService(prefs);

      await service.syncSettingsPayload(
        data: {
          'settings': {
            'tax_percentage': 10,
          },
        },
      );

      final saved = service.getOutletSettings();
      expect(saved?['blindCloseShift'], isFalse);
      expect(saved?['retainedCashPolicy'], equals('zero'));
      expect(saved?['defaultRetainedCashAmount'], equals(0.0));
    });

    test('parses retained_cash_policy, default_retained_cash_amount, and blind_close_shift', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = OutletSettingsService(prefs);

      await service.syncSettingsPayload(
        data: {
          'settings': {
            'retained_cash_policy': 'fixed',
            'default_retained_cash_amount': 350000,
            'blind_close_shift': true,
          },
        },
      );

      final saved = service.getOutletSettings();
      expect(saved?['retainedCashPolicy'], equals('fixed'));
      expect(saved?['defaultRetainedCashAmount'], equals(350000.0));
      expect(saved?['blindCloseShift'], isTrue);
    });
  });

  group('PrinterService Shift Report Thermal Receipt', () {
    test('prints actual closing cash, variance, deposited cash, retained cash, and note', () async {
      final printerService = PrinterService();
      final summary = ShiftSummary(
        openingCash: 200000,
        cashSales: 750000,
        nonCashSales: 250000,
        totalSales: 1000000,
        cashIn: 50000,
        cashOut: 0,
        expectedCash: 1000000,
        salesByPaymentMethod: {'Tunai': 750000, 'QRIS': 250000},
      );
      const config = PrinterConfig(
        name: 'Thermal 58',
        address: '00:11:22:33:44:55',
        paperSize: PrinterPaperSize.mm58,
      );

      final bytes = await printerService.generateShiftReportBytes(
        summary: summary,
        config: config,
        cashierName: 'Budi',
        closingCash: 990000,
        retainedCash: 300000,
        depositedCash: 690000,
        closingNote: 'Kurang 10rb receh',
        hideExpected: false,
      );

      final text = utf8.decode(bytes, allowMalformed: true);
      expect(text, contains('Ekspektasi Kas Laci'));
      expect(text, contains('Kas Aktual (Fisik)'));
      expect(text, contains('990.000'));
      expect(text, contains('Selisih Kas'));
      expect(text, contains('ALOKASI KAS AKHIR'));
      expect(text, contains('Kas Disetor'));
      expect(text, contains('690.000'));
      expect(text, contains('Ditahan (Modal Next)'));
      expect(text, contains('300.000'));
      expect(text, contains('Kurang 10rb receh'));
    });

    test('hideExpected suppresses expected cash and variance while keeping actual allocation', () async {
      final printerService = PrinterService();
      final summary = ShiftSummary(
        openingCash: 200000,
        cashSales: 500000,
        nonCashSales: 0,
        totalSales: 500000,
        cashIn: 0,
        cashOut: 0,
        expectedCash: 700000,
        salesByPaymentMethod: {'Tunai': 500000},
      );
      const config = PrinterConfig(
        name: 'Thermal 58',
        address: '00:11:22:33:44:55',
      );

      final bytes = await printerService.generateShiftReportBytes(
        summary: summary,
        config: config,
        closingCash: 700000,
        retainedCash: 200000,
        depositedCash: 500000,
        hideExpected: true,
      );

      final text = utf8.decode(bytes, allowMalformed: true);
      expect(text, isNot(contains('Ekspektasi Kas Laci')));
      expect(text, isNot(contains('Selisih Kas')));
      expect(text, contains('Kas Aktual (Fisik)'));
      expect(text, contains('Kas Disetor'));
      expect(text, contains('Ditahan (Modal Next)'));
    });
  });

  group('Shift Dialogs UI Interactions', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    testWidgets('OpenShiftDialog pre-fills retainedCash and shows handover discrepancy when edited', (tester) async {
      final lastShift = Shift(
        id: 'prev-shift-1',
        outletId: 'outlet-1',
        userId: 'emp-1',
        shiftNumber: 7,
        openingCash: 200000,
        openingDiscrepancy: 0,
        closingCash: 800000,
        retainedCash: 300000,
        depositedCash: 500000,
        expectedCash: 800000,
        totalSales: 600000,
        status: 'closed',
        openedAt: DateTime.now().subtract(const Duration(hours: 8)),
        closedAt: DateTime.now().subtract(const Duration(hours: 1)),
        isOffline: false,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            activeEmployeeProvider.overrideWith(
              () => _TestActiveEmployeeNotifier({
                'id': 'emp-2',
                'name': 'Siti',
                'role': 'Kasir',
                'is_root_user': false,
              }),
            ),
            lastClosedShiftProvider.overrideWith((ref) async => lastShift),
          ],
          child: const MaterialApp(
            home: Scaffold(body: OpenShiftDialog()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Modal bawaan dari saldo ditahan Shift #7'),
        findsOneWidget,
      );
      expect(find.widgetWithText(TextField, '300.000'), findsOneWidget);

      // Edit modal awal ke 250.000 -> selisih serah-terima -50.000 muncul
      await tester.enterText(
        find.widgetWithText(TextField, '300.000'),
        '250000',
      );
      await tester.pumpAndSettle();

      expect(find.text('Selisih Serah-Terima Modal:'), findsOneWidget);
      expect(find.textContaining('50.000'), findsWidgets);
      expect(find.text('Catatan Serah-Terima (Opsional)'), findsOneWidget);
    });

    testWidgets('CloseShiftDialog syncs retained & deposited cash and respects blindCloseShift', (tester) async {
      final service = OutletSettingsService(prefs);
      await service.syncSettingsPayload(
        data: {
          'settings': {
            'retained_cash_policy': 'fixed',
            'default_retained_cash_amount': 300000,
            'blind_close_shift': true,
          },
        },
      );

      final activeShift = Shift(
        id: 'open-shift-1',
        outletId: 'outlet-1',
        userId: 'emp-1',
        shiftNumber: 8,
        openingCash: 200000,
        openingDiscrepancy: 0,
        retainedCash: 0,
        depositedCash: 0,
        status: 'open',
        openedAt: DateTime.now().subtract(const Duration(hours: 5)),
        isOffline: false,
      );

      final summary = ShiftSummary(
        openingCash: 200000,
        cashSales: 800000,
        nonCashSales: 0,
        totalSales: 800000,
        cashIn: 0,
        cashOut: 0,
        expectedCash: 1000000,
        salesByPaymentMethod: {'Tunai': 800000},
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            activeShiftProvider.overrideWith((ref) => Stream.value(activeShift)),
            shiftSummaryProvider('open-shift-1').overrideWith((ref) async => summary),
          ],
          child: const MaterialApp(
            home: Scaffold(body: CloseShiftDialog()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Blind close hides expected cash & variance
      expect(find.text('Ekspektasi Kas di Laci'), findsNothing);
      expect(find.text('Selisih Kas:'), findsNothing);
      expect(
        find.textContaining('Mode Blind Close aktif'),
        findsOneWidget,
      );

      // Enter actual cash = 1.000.000 -> retained defaults to 300.000, deposited = 700.000
      final actualField = find.byType(TextField).first;
      await tester.enterText(actualField, '1000000');
      await tester.pumpAndSettle();

      final retainedTextField = tester.widget<TextField>(
        find.byKey(const Key('retained_cash_field')),
      );
      final depositedTextField = tester.widget<TextField>(
        find.byKey(const Key('deposited_cash_field')),
      );
      expect(retainedTextField.controller?.text, equals('300.000'));
      expect(depositedTextField.controller?.text, equals('700.000'));

      // Tap "Kosongkan (Rp 0)" chip -> retained becomes 0, deposited becomes 1.000.000
      await tester.ensureVisible(find.text('Kosongkan (Rp 0)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kosongkan (Rp 0)'));
      await tester.pumpAndSettle();

      expect(retainedTextField.controller?.text, equals('0'));
      expect(depositedTextField.controller?.text, equals('1.000.000'));

      // Edit deposited_cash_field -> 600.000 => retained becomes 400.000
      await tester.ensureVisible(find.byKey(const Key('deposited_cash_field')));
      await tester.enterText(
        find.byKey(const Key('deposited_cash_field')),
        '600000',
      );
      await tester.pumpAndSettle();

      expect(retainedTextField.controller?.text, equals('400.000'));
    });

    testWidgets('CloseShiftDialog displays separate Kas Masuk/Keluar and Detail button opens itemized cash log dialog', (tester) async {
      final activeShift = Shift(
        id: 'open-shift-cashlogs',
        outletId: 'outlet-1',
        userId: 'emp-1',
        shiftNumber: 9,
        openingCash: 200000,
        openingDiscrepancy: 0,
        retainedCash: 0,
        depositedCash: 0,
        status: 'open',
        openedAt: DateTime(2026, 12, 5, 8, 0),
        isOffline: false,
      );

      final summary = ShiftSummary(
        openingCash: 200000,
        cashSales: 500000,
        nonCashSales: 0,
        totalSales: 500000,
        cashIn: 75000,
        cashOut: 25000,
        expectedCash: 750000,
        salesByPaymentMethod: {'Tunai': 500000},
        cashLogs: [
          ShiftCashLog(
            id: 'cl-1',
            shiftId: 'open-shift-cashlogs',
            type: 'cash_in',
            amount: 75000,
            note: 'Modal receh pagi',
            createdAt: DateTime(2026, 12, 5, 9, 0),
            isOffline: true,
          ),
          ShiftCashLog(
            id: 'cl-2',
            shiftId: 'open-shift-cashlogs',
            type: 'cash_out',
            amount: 25000,
            note: 'Beli galon air',
            createdAt: DateTime(2026, 12, 5, 11, 15),
            isOffline: true,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            activeShiftProvider.overrideWith((ref) => Stream.value(activeShift)),
            shiftSummaryProvider('open-shift-cashlogs')
                .overrideWith((ref) async => summary),
          ],
          child: const MaterialApp(
            home: Scaffold(body: CloseShiftDialog()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kas Masuk (+)'), findsOneWidget);
      expect(find.text('+Rp 75.000'), findsOneWidget);
      expect(find.text('Kas Keluar (-)'), findsOneWidget);
      expect(find.text('-Rp 25.000'), findsOneWidget);
      expect(find.text('Detail (2)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('cash_movement_detail_button')));
      await tester.pumpAndSettle();

      expect(find.text('Rincian Kas Masuk & Keluar'), findsOneWidget);
      expect(find.text('Modal receh pagi'), findsOneWidget);
      expect(find.text('Beli galon air'), findsOneWidget);
    });

    test('calculateShiftSummary returns chronological cashLogs after addCashLog', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final settings = OutletSettingsService(prefs);
      final repo = ShiftRepository(_OfflineFakeDioClient(), db, settings);

      final shift = await repo.openShift(openingCash: 150000, userId: 'emp-1');
      await repo.addCashLog(
        shiftId: shift.id,
        type: 'cash_in',
        amount: 50000,
        note: 'Tambah kas awal',
      );
      await repo.addCashLog(
        shiftId: shift.id,
        type: 'cash_out',
        amount: 15000,
        note: 'Parkir kurir',
      );

      final summary = await repo.calculateShiftSummary(shift.id);
      expect(summary.cashIn, equals(50000));
      expect(summary.cashOut, equals(15000));
      expect(summary.expectedCash, equals(185000));
      expect(summary.cashLogs.length, equals(2));
      expect(summary.cashLogs.first.note, equals('Tambah kas awal'));
      expect(summary.cashLogs.last.note, equals('Parkir kurir'));
    });
  });
}
