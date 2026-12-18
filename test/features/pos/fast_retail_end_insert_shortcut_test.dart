import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sollu_pos_client/core/providers/connectivity_provider.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/features/pos/data/pos_repository.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/cart_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/services/pos_keyboard_manager.dart';
import 'package:sollu_pos_client/features/pos/presentation/views/fast_retail/fast_retail_checkout_dialog.dart';
import 'package:sollu_pos_client/features/pos/presentation/views/fast_retail/fast_retail_view.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/bootstrap_provider.dart';

class _FakeConnectivityNotifier extends ConnectivityNotifier {
  @override
  bool build() => true;
}

class _FakePosRepository implements PosRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<List<PosItem>> searchItems(String query, {int limit = 10}) async => [];

  @override
  Future<PosSearchPageResult> searchItemsPaginated(
    String query, {
    int limit = 25,
    int offset = 0,
  }) async =>
      const PosSearchPageResult(items: [], totalCount: 0, hasMore: false);

  @override
  Future<PosItem?> findItemByBarcodeOrSku(String code) async => null;

  @override
  Future<PosItem?> findExactItemByBarcodeOrSku(String code) async => null;

  @override
  Future<List<String>> checkCartStockAvailability(List<dynamic> cart) async =>
      [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences sharedPrefs;

  setUpAll(() async {
    dotenv.testLoad(mergeWith: {
      'API_BASE_URL': 'https://api.test',
      'APP_NAME': 'Sollu POS',
    });
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    sharedPrefs = await SharedPreferences.getInstance();
  });

  List<Override> buildOverrides() {
    return [
      sharedPreferencesProvider.overrideWithValue(sharedPrefs),
      connectivityProvider.overrideWith(_FakeConnectivityNotifier.new),
      posRepositoryProvider.overrideWithValue(_FakePosRepository()),
      bootstrapProvider.overrideWith(
        (ref) async => BootstrapResult(isOnline: true, hasActiveShift: true),
      ),
    ];
  }

  testWidgets(
    'End triggers checkout from any focus (including omni-bar with text) unless modal is active; Insert focuses omni-bar',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final container = ProviderContainer(overrides: buildOverrides());
      addTearDown(container.dispose);

      container.read(cartProvider.notifier).addItem(
        CartItem(
          id: 'c-end-1',
          productId: 'prod-indomie',
          name: 'Indomie Goreng Spesial',
          price: 3500.0,
          qty: 1,
        ),
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: FastRetailView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Move focus to table via ArrowDown on empty omni-bar, then press Insert -> omni-bar focused
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.insert);
      await tester.pumpAndSettle();

      final omniEditable = tester.widget<EditableText>(
        find.byType(EditableText).first,
      );
      expect(omniEditable.focusNode.hasFocus, isTrue);

      // 2. Type text into omni-bar and press End -> opens FastRetailCheckoutDialog
      await tester.enterText(find.byType(TextField).first, 'indomie');
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(FastRetailCheckoutDialog), findsOneWidget);

      // 3. Close dialog and push modalDialog scope -> End must NOT open checkout
      Navigator.of(tester.element(find.byType(FastRetailCheckoutDialog))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(FastRetailCheckoutDialog), findsNothing);

      container
          .read(posKeyboardManagerProvider.notifier)
          .pushScope(PosKeyboardScope.modalDialog);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(FastRetailCheckoutDialog), findsNothing);
    },
  );
}
