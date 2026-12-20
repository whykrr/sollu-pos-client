import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';

void main() {
  test('Drift schema v25 exposes DLQ/quarantine outbox and inventory cost/type columns', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    expect(db.schemaVersion, 25);

    final outboxCols = await db.customSelect('PRAGMA table_info(sync_outbox)').get();
    final outboxColNames = outboxCols.map((r) => r.read<String>('name')).toSet();
    expect(
      outboxColNames,
      containsAll([
        'server_dead_letter_id',
        'last_trace_id',
        'quarantined_at',
        'quarantine_note',
      ]),
    );

    final invCols = await db.customSelect('PRAGMA table_info(inventories)').get();
    final invColNames = invCols.map((r) => r.read<String>('name')).toSet();
    expect(
      invColNames,
      containsAll([
        'last_purchase_cost',
        'last_purchased_at',
        'total_value',
        'item_type',
        'category_name',
      ]),
    );

    // Confirm round-trip write/read on new columns
    final now = DateTime.utc(2026, 12, 20, 1, 0);
    await db.into(db.syncOutbox).insert(
          SyncOutboxCompanion.insert(
            idempotencyKey: 'dlq-test-key',
            operationType: 'transaction.void',
            entityId: 'tx-1',
            payloadJson: '{}',
            occurredAt: now,
            serverDeadLetterId: const Value('dlq-uuid-123'),
            lastTraceId: const Value('trace-uuid-456'),
            quarantinedAt: Value(now),
            quarantineNote: const Value('Isolated for dev'),
          ),
        );

    final entry = await (db.select(db.syncOutbox)
          ..where((t) => t.idempotencyKey.equals('dlq-test-key')))
        .getSingle();
    expect(entry.serverDeadLetterId, 'dlq-uuid-123');
    expect(entry.lastTraceId, 'trace-uuid-456');
    expect(entry.quarantineNote, 'Isolated for dev');
  });
}
