import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/pos_extra_dialogs.dart';

void main() {
  testWidgets('CustomerDialog allows typing phone number starting with 0 without closing as Walk-in', (tester) async {
    final mockCustomer = const Customer(
      id: 'cust-1',
      name: 'Rudi Habibie',
      phone: '081234567890',
      code: 'MBR-001',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          customersProvider.overrideWith((ref) => Stream.value([mockCustomer])),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => CustomerDialog.show(context),
                child: const Text('Open Customer Dialog'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open CustomerDialog
    await tester.tap(find.text('Open Customer Dialog'));
    await tester.pumpAndSettle();

    expect(find.byType(CustomerDialog), findsOneWidget);

    // Type '0' in the search field
    await tester.enterText(find.byType(TextField), '0');
    await tester.pumpAndSettle();

    // If the bug exists, pressing 0 in key event will pop the dialog.
    // Also test sending physical key event for '0':
    await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
    await tester.pumpAndSettle();

    // Dialog MUST NOT close as Walk-in when typing in search field!
    expect(find.byType(CustomerDialog), findsOneWidget);
    expect(find.text('Rudi Habibie'), findsOneWidget);
  });

  testWidgets('CustomerDialog ArrowDown moves focus to list, where 0 selects Walk-in', (tester) async {
    final mockCustomer = const Customer(
      id: 'cust-1',
      name: 'Rudi Habibie',
      phone: '081234567890',
      code: 'MBR-001',
    );

    Customer? selectedResult;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          customersProvider.overrideWith((ref) => Stream.value([mockCustomer])),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  selectedResult = await CustomerDialog.show(context);
                },
                child: const Text('Open Customer Dialog'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open CustomerDialog
    await tester.tap(find.text('Open Customer Dialog'));
    await tester.pumpAndSettle();

    expect(find.byType(CustomerDialog), findsOneWidget);

    // Press ArrowDown to leave search field and move to list
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();

    // Now in list: press 0 to select Walk-in
    await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
    await tester.pumpAndSettle();

    // Dialog should be closed, and result is null (Walk-in)
    expect(find.byType(CustomerDialog), findsNothing);
    expect(selectedResult, isNull);
  });
}

