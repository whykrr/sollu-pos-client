import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Scope fokus keyboard operasional Kasir Cepat (Fast Retail)
enum PosKeyboardScope {
  omniSearch,
  cartTable,
  modalDialog,
}

/// State immutable untuk PosKeyboardManager
@immutable
class PosKeyboardState {
  final List<PosKeyboardScope> stack;

  const PosKeyboardState({
    this.stack = const [PosKeyboardScope.omniSearch],
  });

  PosKeyboardScope get currentScope =>
      stack.isNotEmpty ? stack.last : PosKeyboardScope.omniSearch;

  bool get isModalActive => currentScope == PosKeyboardScope.modalDialog;
  bool get isOmniActive => currentScope == PosKeyboardScope.omniSearch;
  bool get isTableActive => currentScope == PosKeyboardScope.cartTable;

  PosKeyboardState copyWith({
    List<PosKeyboardScope>? stack,
  }) {
    return PosKeyboardState(
      stack: stack ?? this.stack,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PosKeyboardState &&
          runtimeType == other.runtimeType &&
          _listEquals(stack, other.stack);

  @override
  int get hashCode => stack.hashCode;

  static bool _listEquals(List<PosKeyboardScope> a, List<PosKeyboardScope> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Service Stack State Keyboard Operation
/// Mengelola stack fokus agar shortcut antarmuka tidak tumpang tindih (colliding)
/// dan menjamin modal dialog memegang kendali keyboard 100% tanpa kebocoran background.
class PosKeyboardManager extends Notifier<PosKeyboardState> {
  VoidCallback? _onRestoreOmniFocus;

  @override
  PosKeyboardState build() {
    return const PosKeyboardState();
  }

  /// Daftarkan callback untuk me-request focus ke omni-bar saat modal ditutup
  void registerOmniFocusCallback(VoidCallback? callback) {
    _onRestoreOmniFocus = callback;
  }

  /// Push scope baru ke puncak stack (misal saat dialog terbuka)
  void pushScope(PosKeyboardScope scope) {
    if (state.stack.isNotEmpty && state.stack.last == scope) return;
    state = state.copyWith(stack: [...state.stack, scope]);
  }

  /// Pop scope dari stack (misal saat dialog ditutup)
  void popScope([PosKeyboardScope? scope]) {
    final newStack = List<PosKeyboardScope>.from(state.stack);
    if (scope != null) {
      final index = newStack.lastIndexOf(scope);
      if (index != -1) {
        newStack.removeAt(index);
      }
    } else if (newStack.length > 1) {
      newStack.removeLast();
    }

    if (newStack.isEmpty) {
      newStack.add(PosKeyboardScope.omniSearch);
    }

    state = state.copyWith(stack: newStack);

    if (!state.isModalActive) {
      _onRestoreOmniFocus?.call();
    }
  }

  /// Mengubah base scope (omniSearch atau cartTable)
  void setBaseScope(PosKeyboardScope scope) {
    if (scope == PosKeyboardScope.modalDialog) {
      pushScope(scope);
      return;
    }

    final newStack = List<PosKeyboardScope>.from(state.stack);
    if (state.isModalActive) {
      // Jika modal sedang terbuka, perbarui scope dasar di bawah modal
      if (newStack.length > 1) {
        newStack[newStack.length - 2] = scope;
      } else {
        newStack.insert(0, scope);
      }
    } else {
      newStack.clear();
      newStack.add(scope);
    }
    state = state.copyWith(stack: newStack);
  }

  /// Force restore focus ke omni-bar
  void restoreOmniFocus() {
    _onRestoreOmniFocus?.call();
  }
}

final posKeyboardManagerProvider =
    NotifierProvider<PosKeyboardManager, PosKeyboardState>(
  PosKeyboardManager.new,
);
