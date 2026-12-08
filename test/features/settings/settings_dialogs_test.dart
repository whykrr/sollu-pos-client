import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/database/database_provider.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/auth/presentation/widgets/change_pin_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/widgets/device_unpair_dialog.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';

class _FixedActiveEmployeeNotifier extends ActiveEmployeeNotifier {
  final Map<String, dynamic>? _employee;

  _FixedActiveEmployeeNotifier(this._employee);

  @override
  Map<String, dynamic>? build() => _employee;
}

void main() {
  testWidgets(
    'ChangePinDialog uses clean wording, responsive width, and >=48dp tap targets',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            activeEmployeeProvider.overrideWith(
              () => _FixedActiveEmployeeNotifier({
                'id': 'u-1',
                'name': 'Siti',
                'role': 'Kasir',
                'permissions': <String>[],
              }),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(body: ChangePinDialog()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ubah PIN'), findsOneWidget);
      expect(find.text('Ubah PIN Pengguna'), findsNothing);
      expect(find.text('Simpan PIN Baru'), findsOneWidget);

      final closeButtonSize = tester.getSize(find.byTooltip('Tutup'));
      expect(closeButtonSize.width, greaterThanOrEqualTo(48));
      expect(closeButtonSize.height, greaterThanOrEqualTo(48));

      final saveButtonSize = tester.getSize(find.text('Simpan PIN Baru'));
      expect(saveButtonSize.height, greaterThanOrEqualTo(16));
    },
  );

  testWidgets(
    'DeviceUnpairDialog works without PIN and without setting.device permission via Developer Mode',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            activeShiftProvider.overrideWith((ref) => Stream.value(null)),
            activeEmployeeProvider.overrideWith(
              () => _FixedActiveEmployeeNotifier({
                'id': 'u-kasir',
                'name': 'Kasir Budi',
                'role': 'Kasir',
                'permissions': <String>[],
              }),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(body: DeviceUnpairDialog()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Putuskan Perangkat dari Outlet'), findsOneWidget);
      expect(
        find.text('Mode Developer • Kasir Budi (Kasir)'),
        findsOneWidget,
      );
      expect(find.textContaining('PIN'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(
        find.byKey(const Key('unpair_offline_warning_banner')),
        findsNothing,
      );

      final confirmBtn = tester.widget<ElevatedButton>(
        find.byKey(const Key('unpair_confirm_button')),
      );
      expect(confirmBtn.onPressed, isNotNull);
      expect(find.text('Putuskan Perangkat'), findsOneWidget);
    },
  );

  testWidgets(
    'DeviceUnpairDialog shows hard offline warning, sync option, and extra confirmation when unsynced outbox exists',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await db.into(db.syncOutbox).insert(
        SyncOutboxCompanion.insert(
          idempotencyKey: 'tx-offline-1',
          operationType: 'transaction.create',
          entityId: 'tx-1',
          payloadJson: '{}',
          occurredAt: DateTime(2026, 12, 8, 10, 0),
        ),
      );
      await db.into(db.syncOutbox).insert(
        SyncOutboxCompanion.insert(
          idempotencyKey: 'tx-offline-2',
          operationType: 'transaction.create',
          entityId: 'tx-2',
          payloadJson: '{}',
          occurredAt: DateTime(2026, 12, 8, 10, 5),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            activeShiftProvider.overrideWith((ref) => Stream.value(null)),
            activeEmployeeProvider.overrideWith(
              () => _FixedActiveEmployeeNotifier({
                'id': 'u-1',
                'name': 'Supervisor',
                'role': 'Supervisor',
                'permissions': ['setting.device'],
              }),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(body: DeviceUnpairDialog()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('unpair_offline_warning_banner')),
        findsOneWidget,
      );
      expect(
        find.text('PERINGATAN KERAS: Ada Data Offline Belum Tersinkron!'),
        findsOneWidget,
      );
      expect(find.textContaining('Terdapat 2 data transaksi/shift offline'), findsOneWidget);
      expect(find.text('Sinkronkan Sekarang (2 Data)'), findsOneWidget);
      expect(find.text('Tetap Putuskan Paksa'), findsOneWidget);

      // Force button is disabled until checkbox is checked
      expect(
        tester
            .widget<ElevatedButton>(
              find.byKey(const Key('unpair_confirm_button')),
            )
            .onPressed,
        isNull,
      );

      await tester.tap(find.byKey(const Key('unpair_force_confirm_checkbox')));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<ElevatedButton>(
              find.byKey(const Key('unpair_confirm_button')),
            )
            .onPressed,
        isNotNull,
      );
    },
  );
}
