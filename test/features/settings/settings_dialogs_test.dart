import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
    'DeviceUnpairDialog avoids technical unpair jargon and uses >=48dp PIN boxes',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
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

      expect(find.text('Putuskan Perangkat dari Outlet'), findsOneWidget);
      expect(find.text('Diproses oleh: Supervisor (Supervisor)'), findsOneWidget);
      expect(find.text('Masukkan PIN Supervisor'), findsOneWidget);
      expect(find.textContaining('unpair'), findsNothing);
      expect(find.textContaining('sesi login'), findsNothing);

      final pinFields = find.byType(TextField);
      expect(pinFields, findsNWidgets(6));
      final firstBoxSize = tester.getSize(pinFields.first);
      expect(firstBoxSize.width, greaterThanOrEqualTo(48));
      expect(firstBoxSize.height, greaterThanOrEqualTo(48));
    },
  );
}
