import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/services/pos_route_observer.dart';
import 'package:sollu_pos_client/features/shift/presentation/widgets/shift_dialogs.dart';

class _TestActiveEmployeeNotifier extends ActiveEmployeeNotifier {
  final Map<String, dynamic>? initialEmployee;

  _TestActiveEmployeeNotifier(this.initialEmployee);

  @override
  Map<String, dynamic>? build() => initialEmployee;
}

void main() {
  const loggedInEmployee = {
    'id': 'emp-1',
    'name': 'Budi Kasir',
    'role': 'Kasir',
    'is_root_user': false,
  };

  Widget buildTestApp({
    required String initialLocation,
    Map<String, dynamic>? employee = loggedInEmployee,
  }) {
    return ProviderScope(
      overrides: [
        activeEmployeeProvider.overrideWith(
          () => _TestActiveEmployeeNotifier(employee),
        ),
      ],
      child: Consumer(
        builder: (context, ref, _) {
          final posRouteObserver = ref.watch(posRouteObserverProvider);
          final router = GoRouter(
            initialLocation: initialLocation,
            observers: [posRouteObserver],
            routes: [
              GoRoute(
                path: '/pos',
                builder: (context, state) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () => OpenShiftDialog.show(context),
                      child: const Text('Open Shift Dialog'),
                    ),
                  ),
                ),
              ),
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => Scaffold(
                  body: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Dashboard Screen Destination'),
                        ElevatedButton(
                          onPressed: () => OpenShiftDialog.show(context),
                          child: const Text('Open Shift From Dashboard'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );

          return MaterialApp.router(routerConfig: router);
        },
      ),
    );
  }

  testWidgets(
    'OpenShiftDialog displays logged-in user as read-only text without dropdown',
    (tester) async {
      await tester.pumpWidget(buildTestApp(initialLocation: '/pos'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Shift Dialog'));
      await tester.pumpAndSettle();

      expect(find.byType(OpenShiftDialog), findsOneWidget);
      expect(find.text('Budi Kasir (Kasir)'), findsOneWidget);
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    },
  );

  testWidgets(
    'OpenShiftDialog Batal button from /pos redirects to /dashboard and closes dialog without observer error',
    (tester) async {
      await tester.pumpWidget(buildTestApp(initialLocation: '/pos'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Shift Dialog'));
      await tester.pumpAndSettle();

      expect(find.byType(OpenShiftDialog), findsOneWidget);
      expect(find.text('Batal (Ke Dashboard)'), findsOneWidget);

      await tester.tap(find.text('Batal (Ke Dashboard)'));
      await tester.pumpAndSettle();

      expect(find.text('Dashboard Screen Destination'), findsOneWidget);
      expect(find.byType(OpenShiftDialog), findsNothing);
    },
  );

  testWidgets(
    'OpenShiftDialog Escape key from /pos redirects to /dashboard and closes dialog without observer error',
    (tester) async {
      await tester.pumpWidget(buildTestApp(initialLocation: '/pos'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Shift Dialog'));
      await tester.pumpAndSettle();

      expect(find.byType(OpenShiftDialog), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.text('Dashboard Screen Destination'), findsOneWidget);
      expect(find.byType(OpenShiftDialog), findsNothing);
    },
  );

  testWidgets(
    'OpenShiftDialog Batal button from /dashboard closes dialog and stays on /dashboard',
    (tester) async {
      await tester.pumpWidget(buildTestApp(initialLocation: '/dashboard'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Shift From Dashboard'));
      await tester.pumpAndSettle();

      expect(find.byType(OpenShiftDialog), findsOneWidget);

      await tester.tap(find.text('Batal (Ke Dashboard)'));
      await tester.pumpAndSettle();

      expect(find.text('Dashboard Screen Destination'), findsOneWidget);
      expect(find.byType(OpenShiftDialog), findsNothing);
    },
  );
}
