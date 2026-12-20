import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';

void main() {
  test('Drift schema v24 adds cashier tracking columns and backfills from shifts', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    // Seed employee, shift, transaction (with null cashierId/Name), and cash log (with null userId)
    await db.into(db.employees).insert(
          EmployeesCompanion.insert(
            id: 'emp-opener',
            name: 'Kasir Pembuka',
          ),
        );

    await db.into(db.shifts).insert(
          ShiftsCompanion.insert(
            id: 'shift-1',
            outletId: 'outlet-1',
            userId: 'emp-opener',
            shiftNumber: 1,
            openingCash: 100000,
            status: 'open',
          ),
        );

    await db.into(db.transactions).insert(
          TransactionsCompanion.insert(
            id: 'tx-legacy',
            outletId: 'outlet-1',
            shiftId: const Value('shift-1'),
            transactionNumber: 'TRX-LEG-001',
            subtotal: 50000,
            total: 50000,
            paymentStatus: 'paid',
            status: 'completed',
          ),
        );

    await db.into(db.shiftCashLogs).insert(
          ShiftCashLogsCompanion.insert(
            id: 'log-legacy',
            shiftId: 'shift-1',
            type: 'cash_in',
            amount: 25000,
          ),
        );

    // Simulate running v23 -> v24 upgrade backfill SQL directly on existing rows
    await db.migration.onUpgrade(db.createMigrator(), 23, 24);

    final tx = await (db.select(db.transactions)
          ..where((t) => t.id.equals('tx-legacy')))
        .getSingle();
    final log = await (db.select(db.shiftCashLogs)
          ..where((l) => l.id.equals('log-legacy')))
        .getSingle();

    expect(tx.cashierId, 'emp-opener');
    expect(tx.cashierName, 'Kasir Pembuka');
    expect(log.userId, 'emp-opener');
    expect(db.schemaVersion, greaterThanOrEqualTo(24));
  });
}
