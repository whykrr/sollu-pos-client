import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/feature_gating_provider.dart';
import 'package:sollu_pos_client/features/shift/data/shift_repository.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/widgets/cash_movement_dialog.dart';

class MockShiftRepo implements ShiftRepository {
  final Shift? activeShift;
  final List<({String shiftId, String type, double amount, String? note})> recordedCashLogs = [];

  MockShiftRepo({this.activeShift});

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<Shift?> getActiveShift() async => activeShift;

  @override
  Future<ShiftCashLog> addCashLog({
    required String shiftId,
    required String type,
    required double amount,
    String? note,
  }) async {
    recordedCashLogs.add((shiftId: shiftId, type: type, amount: amount, note: note));
    return ShiftCashLog(
      id: 'log-1',
      shiftId: shiftId,
      type: type,
      amount: amount,
      note: note,
      createdAt: DateTime.now(),
      isOffline: false,
    );
  }
}

void main() {
  late SharedPreferences sharedPrefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    sharedPrefs = await SharedPreferences.getInstance();
  });

  testWidgets('CashMovementDialog preset chips (+20k, +50k, +100k, +500k) accumulate correctly', (tester) async {
    final mockShift = Shift(
      id: 'shift-100',
      outletId: 'out-1',
      userId: 'user-1',
      shiftNumber: 1,
      openingCash: 200000,
      openingDiscrepancy: 0,
      closingCash: null,
      retainedCash: 0,
      depositedCash: 0,
      expectedCash: null,
      totalSales: null,
      status: 'open',
      openedAt: DateTime.now(),
      closedAt: null,
      isOffline: false,
    );

    final mockShiftRepo = MockShiftRepo(activeShift: mockShift);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPrefs),
          shiftRepositoryProvider.overrideWithValue(mockShiftRepo),
          featureGatingProvider.overrideWith((ref) => const FeatureGatingService(activeFeatures: ['pos', 'shift'])),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: CashMovementDialog(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mutasi Kas Laci (Ctrl+M)'), findsOneWidget);

    // Tap +20k chip
    await tester.tap(find.text('+Rp 20.000'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '20.000'), findsOneWidget);

    // Tap +50k chip -> 70.000
    await tester.tap(find.text('+Rp 50.000'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '70.000'), findsOneWidget);

    // Tap +100k chip -> 170.000
    await tester.tap(find.text('+Rp 100.000'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '170.000'), findsOneWidget);

    // Tap +500k chip -> 670.000 (verifies the bug fix where 50k was mistakenly added!)
    await tester.tap(find.text('+Rp 500.000'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '670.000'), findsOneWidget);

    // Submit Kas Masuk
    await tester.tap(find.text('Simpan Kas Masuk (Enter)'));
    await tester.pumpAndSettle();

    expect(mockShiftRepo.recordedCashLogs.length, equals(1));
    expect(mockShiftRepo.recordedCashLogs.first.amount, equals(670000.0));
    expect(mockShiftRepo.recordedCashLogs.first.type, equals('cash_in'));
  });

  testWidgets('CashMovementDialog Alt+1 and Alt+2 toggles Kas Masuk and Kas Keluar', (tester) async {
    final mockShift = Shift(
      id: 'shift-100',
      outletId: 'out-1',
      userId: 'user-1',
      shiftNumber: 1,
      openingCash: 200000,
      openingDiscrepancy: 0,
      closingCash: null,
      retainedCash: 0,
      depositedCash: 0,
      expectedCash: null,
      totalSales: null,
      status: 'open',
      openedAt: DateTime.now(),
      closedAt: null,
      isOffline: false,
    );

    final mockShiftRepo = MockShiftRepo(activeShift: mockShift);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPrefs),
          shiftRepositoryProvider.overrideWithValue(mockShiftRepo),
          featureGatingProvider.overrideWith((ref) => const FeatureGatingService(activeFeatures: ['pos', 'shift'])),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: CashMovementDialog(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Default is Kas Masuk
    expect(find.text('Simpan Kas Masuk (Enter)'), findsOneWidget);

    // Press Alt + 2 -> toggles to Kas Keluar
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await tester.pumpAndSettle();

    expect(find.text('Simpan Kas Keluar (Enter)'), findsOneWidget);

    // Press Alt + 1 -> toggles back to Kas Masuk
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await tester.pumpAndSettle();

    expect(find.text('Simpan Kas Masuk (Enter)'), findsOneWidget);
  });
}
