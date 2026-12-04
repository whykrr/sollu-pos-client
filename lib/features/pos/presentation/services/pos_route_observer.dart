import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'pos_keyboard_manager.dart';

/// Observer rute navigasi untuk otomatis mendeteksi dialog/modal
/// dan mengisolasi keyboard state melalui PosKeyboardManager.
class PosRouteObserver extends NavigatorObserver {
  final Ref ref;

  PosRouteObserver(this.ref);

  bool _isModalRoute(Route<dynamic>? route) {
    if (route == null) return false;
    return route is PopupRoute ||
        route is DialogRoute ||
        route is ModalBottomSheetRoute ||
        route.runtimeType.toString().contains('DialogRoute') ||
        route.runtimeType.toString().contains('ModalBottomSheetRoute') ||
        route.runtimeType.toString().contains('PopupRoute');
  }

  void _scheduleScopeUpdate(VoidCallback action) {
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.idle) {
      action();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => action());
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    if (_isModalRoute(route)) {
      _scheduleScopeUpdate(() {
        ref.read(posKeyboardManagerProvider.notifier).pushScope(PosKeyboardScope.modalDialog);
      });
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    if (_isModalRoute(route)) {
      _scheduleScopeUpdate(() {
        ref.read(posKeyboardManagerProvider.notifier).popScope(PosKeyboardScope.modalDialog);
      });
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    if (_isModalRoute(route)) {
      _scheduleScopeUpdate(() {
        ref.read(posKeyboardManagerProvider.notifier).popScope(PosKeyboardScope.modalDialog);
      });
    }
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    if (_isModalRoute(oldRoute)) {
      _scheduleScopeUpdate(() {
        ref.read(posKeyboardManagerProvider.notifier).popScope(PosKeyboardScope.modalDialog);
      });
    }
    if (_isModalRoute(newRoute)) {
      _scheduleScopeUpdate(() {
        ref.read(posKeyboardManagerProvider.notifier).pushScope(PosKeyboardScope.modalDialog);
      });
    }
  }
}

final posRouteObserverProvider = Provider<PosRouteObserver>((ref) {
  return PosRouteObserver(ref);
});
