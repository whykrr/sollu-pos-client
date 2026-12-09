import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/sync/data/sync_outbox_dao.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/supervisor_challenge_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';
import 'package:sollu_pos_client/features/shift/data/shift_repository.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/widgets/cash_movement_dialog.dart';
import 'package:sollu_pos_client/features/shift/presentation/widgets/shift_dialogs.dart';

class _FakeDioClient implements DioClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final testShift = Shift(
    id: 'shift-1',
    outletId: 'outlet-1',
    userId: 'user-1',
    shiftNumber: 1,
    openingCash: 100000,
    openingDiscrepancy: 0,
    retainedCash: 0,
    depositedCash: 0,
    openedAt: DateTime(2026, 12, 9, 8, 0),
    status: 'open',
    isOffline: true,
  );

  final testSummary = ShiftSummary(
    openingCash: 100000,
    cashSales: 50000,
    nonCashSales: 0,
    totalSales: 50000,
    cashIn: 20000,
    cashOut: 0,
    expectedCash: 170000,
    salesByPaymentMethod: const {'CASH': 50000},
    cashLogs: const [],
  );

  testWidgets(
    'CloseShiftDialog navigates all fields with Enter and closes with Esc',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final container = ProviderContainer(
        overrides: [
          activeShiftProvider.overrideWith((ref) => Stream.value(testShift)),
          shiftSummaryProvider(testShift.id)
              .overrideWith((ref) async => testSummary),
          blindCloseShiftProvider.overrideWithValue(false),
          retainedCashPolicyProvider.overrideWithValue('zero'),
          defaultRetainedCashAmountProvider.overrideWithValue(0.0),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => CloseShiftDialog.show(context),
                    child: const Text('Open Close Shift'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Close Shift'));
      await tester.pumpAndSettle();

      expect(find.byType(CloseShiftDialog), findsOneWidget);

      // 1. Initial focus is on Kas Aktual -> press Enter -> moves to retained_cash_field
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();

      final retainedEditable = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('retained_cash_field')),
          matching: find.byType(EditableText),
        ),
      );
      expect(retainedEditable.focusNode.hasFocus, isTrue);

      // 2. Press Enter on retained_cash_field -> moves to deposited_cash_field
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();

      final depositedEditable = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('deposited_cash_field')),
          matching: find.byType(EditableText),
        ),
      );
      expect(depositedEditable.focusNode.hasFocus, isTrue);

      // 3. Press Enter on deposited_cash_field -> moves to closing_note_field
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();

      final noteEditable = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('closing_note_field')),
          matching: find.byType(EditableText),
        ),
      );
      expect(noteEditable.focusNode.hasFocus, isTrue);

      // 4. Press Enter on closing_note_field -> moves focus to submit button
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      final submitBtnFocus = Focus.of(
        tester.element(find.text('Akhiri Shift & Rekonsiliasi (Ctrl+Enter)')),
      );
      expect(submitBtnFocus.hasPrimaryFocus || submitBtnFocus.hasFocus, isTrue);

      // 5. Press Esc -> closes CloseShiftDialog
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.byType(CloseShiftDialog), findsNothing);
    },
  );

  testWidgets(
    'CashMovementDialog bypasses SupervisorChallengeDialog for cash_out when enableSupervisorPinProvider is false',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await db.into(db.shifts).insert(
            ShiftsCompanion.insert(
              id: testShift.id,
              outletId: testShift.outletId,
              userId: testShift.userId,
              shiftNumber: testShift.shiftNumber,
              openingCash: testShift.openingCash,
              status: testShift.status,
              openedAt: Value(testShift.openedAt),
            ),
          );

      SharedPreferences.setMockInitialValues({});
      final sharedPrefs = await SharedPreferences.getInstance();

      final outboxDao = SyncOutboxDao(db);
      final repo = ShiftRepository(_FakeDioClient(), db, null, outboxDao);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPrefs),
          shiftRepositoryProvider.overrideWithValue(repo),
          activeShiftProvider.overrideWith((ref) => Stream.value(testShift)),
          enableSupervisorPinProvider.overrideWithValue(false),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => CashMovementDialog.show(context),
                  child: const Text('Open Cash Movement'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Cash Movement'));
      await tester.pumpAndSettle();

      // Switch to Kas Keluar (-)
      await tester.tap(find.text('Kas Keluar (-)'));
      await tester.pumpAndSettle();

      // Enter amount and submit
      await tester.enterText(find.byType(TextField).first, '15000');
      await tester.pump();
      await tester.tap(find.text('Simpan Kas Keluar (Enter)'));
      await tester.pumpAndSettle();

      // SupervisorChallengeDialog should NEVER appear
      expect(find.byType(SupervisorChallengeDialog), findsNothing);

      // Verify cash log persisted in local DB
      final logs = await db.select(db.shiftCashLogs).get();
      expect(logs, hasLength(1));
      expect(logs.first.type, 'cash_out');
      expect(logs.first.amount, 15000);
    },
  );

  test('ShiftRepository updateCashLog and deleteCashLog enqueue outbox operations', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await db.into(db.shifts).insert(
          ShiftsCompanion.insert(
            id: testShift.id,
            outletId: testShift.outletId,
            userId: testShift.userId,
            shiftNumber: testShift.shiftNumber,
            openingCash: testShift.openingCash,
            status: testShift.status,
            openedAt: Value(testShift.openedAt),
          ),
        );

    final outboxDao = SyncOutboxDao(db);
    final repo = ShiftRepository(_FakeDioClient(), db, null, outboxDao);

    await repo.addCashLog(
      shiftId: testShift.id,
      type: 'cash_in',
      amount: 50000,
      note: 'Awal',
    );

    final createdLogs = await db.select(db.shiftCashLogs).get();
    expect(createdLogs, hasLength(1));
    final logId = createdLogs.first.id;

    await repo.updateCashLog(
      logId: logId,
      shiftId: testShift.id,
      type: 'cash_out',
      amount: 30000,
      note: 'Diedit',
    );

    final updatedLogs = await db.select(db.shiftCashLogs).get();
    expect(updatedLogs, hasLength(1));
    expect(updatedLogs.first.type, 'cash_out');
    expect(updatedLogs.first.amount, 30000);
    expect(updatedLogs.first.note, 'Diedit');

    await repo.deleteCashLog(logId: logId, shiftId: testShift.id);
    final remainingLogs = await db.select(db.shiftCashLogs).get();
    expect(remainingLogs, isEmpty);

    final outboxEntries = await db.select(db.syncOutbox).get();
    expect(
      outboxEntries.map((e) => e.operationType).toList(),
      containsAllInOrder([
        'shift.cash_log',
        'shift.cash_log.update',
        'shift.cash_log.delete',
      ]),
    );
  });
}
