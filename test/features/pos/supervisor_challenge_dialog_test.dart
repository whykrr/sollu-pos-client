import 'package:bcrypt/bcrypt.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/employee_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/supervisor_challenge_dialog.dart';

void main() {
  testWidgets('SupervisorChallengeDialog multi-supervisor flow: Step 1 Select -> Step 2 Enter PIN -> 1-to-1 verification', (tester) async {
    final spvHashedPin1 = BCrypt.hashpw('123456', BCrypt.gensalt());
    final spvHashedPin2 = BCrypt.hashpw('654321', BCrypt.gensalt());

    final spv1 = Employee(
      id: 'spv-1',
      name: 'Sarah Supervisor',
      role: 'Supervisor',
      pin: spvHashedPin1,
      permissions: '["transaction.void", "shift.cash_movement"]',
      isRootUser: false,
    );

    final spv2 = Employee(
      id: 'spv-2',
      name: 'Budi Manager',
      role: 'Manager',
      pin: spvHashedPin2,
      permissions: '["transaction.void", "shift.cash_movement"]',
      isRootUser: false,
    );

    ({bool authorized, String? supervisorId, String? supervisorName, String? pin})? authResult;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          employeeListProvider.overrideWith((ref) => Future.value([spv1, spv2])),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  authResult = await SupervisorChallengeDialog.authorize(
                    context,
                    actionTitle: 'Void Transaksi',
                    requiredPermission: 'transaction.void',
                  );
                },
                child: const Text('Authorize Action'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Trigger Challenge Dialog
    await tester.tap(find.text('Authorize Action'));
    await tester.pumpAndSettle();

    expect(find.byType(SupervisorChallengeDialog), findsOneWidget);

    // Step 1: Explicit Supervisor Selection
    expect(find.text('Pilih Supervisor'), findsOneWidget);
    expect(find.text('Sarah Supervisor'), findsOneWidget);
    expect(find.text('Budi Manager'), findsOneWidget);

    // Navigate down to Budi Manager
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();

    // Press Enter to select Budi Manager
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    // Step 2: PIN Verification for Budi Manager
    expect(find.text('Masukkan PIN 6-Digit'), findsOneWidget);
    expect(find.text('Budi Manager'), findsOneWidget);
    expect(find.text('Ganti (Esc)'), findsOneWidget);

    // Enter Sarah's PIN ('123456') -> MUST FAIL because it verifies strictly 1-to-1 against Budi!
    for (final digit in ['1', '2', '3', '4', '5', '6']) {
      await tester.sendKeyEvent(LogicalKeyboardKey(digit.codeUnitAt(0)));
      await tester.pump(const Duration(milliseconds: 30));
    }
    await tester.pumpAndSettle();

    expect(find.text('PIN salah atau staf tidak memiliki hak otorisasi supervisi!'), findsOneWidget);

    // Now enter Budi's correct PIN ('654321')
    for (final digit in ['6', '5', '4', '3', '2', '1']) {
      await tester.sendKeyEvent(LogicalKeyboardKey(digit.codeUnitAt(0)));
      await tester.pump(const Duration(milliseconds: 30));
    }
    await tester.pumpAndSettle();

    // Dialog closes and returns authorized result for Budi Manager
    expect(find.byType(SupervisorChallengeDialog), findsNothing);
    expect(authResult, isNotNull);
    expect(authResult!.authorized, isTrue);
    expect(authResult!.supervisorId, equals('spv-2'));
    expect(authResult!.supervisorName, equals('Budi Manager'));
    expect(authResult!.pin, equals('654321'));
  });

  testWidgets('SupervisorChallengeDialog wrong 3 times triggers 30s lockout', (tester) async {
    final spvHashedPin = BCrypt.hashpw('654321', BCrypt.gensalt());

    final spv = Employee(
      id: 'spv-1',
      name: 'Sarah Supervisor',
      role: 'Supervisor',
      pin: spvHashedPin,
      permissions: '["transaction.void"]',
      isRootUser: false,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          employeeListProvider.overrideWith((ref) => Future.value([spv])),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => SupervisorChallengeDialog.authorize(
                  context,
                  actionTitle: 'Void Transaksi',
                  requiredPermission: 'transaction.void',
                ),
                child: const Text('Authorize Action'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Authorize Action'));
    await tester.pumpAndSettle();

    // Single supervisor: directly on Step 2 PIN entry
    expect(find.text('Masukkan PIN 6-Digit'), findsOneWidget);

    // Attempt 1
    for (final digit in ['1', '1', '1', '1', '1', '1']) {
      await tester.sendKeyEvent(LogicalKeyboardKey(digit.codeUnitAt(0)));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();
    expect(find.text('PIN salah atau staf tidak memiliki hak otorisasi supervisi!'), findsOneWidget);

    // Attempt 2
    for (final digit in ['2', '2', '2', '2', '2', '2']) {
      await tester.sendKeyEvent(LogicalKeyboardKey(digit.codeUnitAt(0)));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();
    expect(find.text('PIN salah atau staf tidak memiliki hak otorisasi supervisi!'), findsOneWidget);

    // Attempt 3 -> Lockout!
    for (final digit in ['3', '3', '3', '3', '3', '3']) {
      await tester.sendKeyEvent(LogicalKeyboardKey(digit.codeUnitAt(0)));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();

    expect(find.textContaining('Terlalu banyak percobaan salah. Terkunci'), findsOneWidget);
  });
}
