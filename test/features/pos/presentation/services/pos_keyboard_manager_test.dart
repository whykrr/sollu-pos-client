import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/features/pos/presentation/services/pos_keyboard_manager.dart';

void main() {
  group('PosKeyboardManager Tests', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    test('Initial scope is omniSearch and modal is inactive', () {
      final state = container.read(posKeyboardManagerProvider);
      expect(state.currentScope, equals(PosKeyboardScope.omniSearch));
      expect(state.isOmniActive, isTrue);
      expect(state.isTableActive, isFalse);
      expect(state.isModalActive, isFalse);
      expect(state.stack, equals([PosKeyboardScope.omniSearch]));
    });

    test('setBaseScope switches between omniSearch and cartTable', () {
      final notifier = container.read(posKeyboardManagerProvider.notifier);

      notifier.setBaseScope(PosKeyboardScope.cartTable);
      expect(
        container.read(posKeyboardManagerProvider).currentScope,
        equals(PosKeyboardScope.cartTable),
      );
      expect(container.read(posKeyboardManagerProvider).isTableActive, isTrue);
      expect(container.read(posKeyboardManagerProvider).isOmniActive, isFalse);

      notifier.setBaseScope(PosKeyboardScope.omniSearch);
      expect(
        container.read(posKeyboardManagerProvider).currentScope,
        equals(PosKeyboardScope.omniSearch),
      );
      expect(container.read(posKeyboardManagerProvider).isOmniActive, isTrue);
    });

    test('pushScope and popScope manage modal dialog lifecycle', () {
      final notifier = container.read(posKeyboardManagerProvider.notifier);
      bool restoredOmni = false;
      notifier.registerOmniFocusCallback(() {
        restoredOmni = true;
      });

      notifier.pushScope(PosKeyboardScope.modalDialog);
      expect(
        container.read(posKeyboardManagerProvider).currentScope,
        equals(PosKeyboardScope.modalDialog),
      );
      expect(container.read(posKeyboardManagerProvider).isModalActive, isTrue);

      notifier.popScope(PosKeyboardScope.modalDialog);
      expect(container.read(posKeyboardManagerProvider).isModalActive, isFalse);
      expect(
        container.read(posKeyboardManagerProvider).currentScope,
        equals(PosKeyboardScope.omniSearch),
      );
      expect(restoredOmni, isTrue);
    });

    test('Modal preserves underlying base scope', () {
      final notifier = container.read(posKeyboardManagerProvider.notifier);

      notifier.setBaseScope(PosKeyboardScope.cartTable);
      expect(container.read(posKeyboardManagerProvider).isTableActive, isTrue);

      notifier.pushScope(PosKeyboardScope.modalDialog);
      expect(container.read(posKeyboardManagerProvider).isModalActive, isTrue);

      notifier.popScope(PosKeyboardScope.modalDialog);
      expect(container.read(posKeyboardManagerProvider).isTableActive, isTrue);
    });
  });
}
