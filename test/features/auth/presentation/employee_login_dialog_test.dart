import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/employee_provider.dart';
import 'package:sollu_pos_client/features/auth/presentation/widgets/employee_login_dialog.dart';

void main() {
  Widget buildTestDialog(List<Employee> employees) {
    return ProviderScope(
      overrides: [
        employeeListProvider.overrideWith((ref) => Future.value(employees)),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: EmployeeLoginDialog(),
        ),
      ),
    );
  }

  testWidgets('displays "Belum ada PIN" badge and disables tap/Enter for employees without PIN', (tester) async {
    const empWithoutPinNull = Employee(
      id: 'emp-1',
      name: 'Andi Tanpa Pin',
      role: 'Kasir',
      isRootUser: false,
      pin: null,
    );
    const empWithoutPinEmpty = Employee(
      id: 'emp-2',
      name: 'Budi Pin Kosong',
      role: 'Kasir',
      isRootUser: false,
      pin: '   ',
    );
    const empWithPin = Employee(
      id: 'emp-3',
      name: 'Cici Punya Pin',
      role: 'Kasir',
      isRootUser: false,
      pin: '123456',
    );

    await tester.pumpWidget(
      buildTestDialog([empWithoutPinNull, empWithoutPinEmpty, empWithPin]),
    );
    await tester.pumpAndSettle();

    // Two employees without PIN should show the badge
    expect(find.text('Belum ada PIN'), findsNWidgets(2));
    expect(find.text('Pilih Karyawan'), findsOneWidget);

    // Tapping an employee without PIN does not open PIN verification screen
    await tester.tap(find.text('Andi Tanpa Pin'));
    await tester.pumpAndSettle();
    expect(find.text('Masukkan PIN Kasir'), findsNothing);
    expect(find.text('Pilih Karyawan'), findsOneWidget);

    // Pressing Enter while highlighted on employee without PIN does not open PIN screen
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Masukkan PIN Kasir'), findsNothing);

    // Tapping an employee with PIN opens PIN verification screen
    await tester.tap(find.text('Cici Punya Pin'));
    await tester.pumpAndSettle();
    expect(find.text('Masukkan PIN Kasir'), findsOneWidget);
  });
}
