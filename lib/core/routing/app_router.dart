import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:sollu_pos_client/features/auth/presentation/pages/splash_screen.dart';
import 'package:sollu_pos_client/features/auth/presentation/pages/login_screen.dart';
import 'package:sollu_pos_client/features/auth/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/dashboard/presentation/pages/dashboard_screen.dart';
import 'package:sollu_pos_client/features/document_draft/domain/document_draft_models.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/pages/draft_center_screen.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/presentation/pages/stock_adjustments_screen.dart';
import 'package:sollu_pos_client/features/inventory_conversion/presentation/pages/stock_conversions_screen.dart';
import 'package:sollu_pos_client/features/inventory_transfer/presentation/pages/stock_transfers_screen.dart';
import 'package:sollu_pos_client/features/pos/presentation/pages/pos_layout.dart';
import 'package:sollu_pos_client/features/history/presentation/pages/history_screen.dart';

import 'package:sollu_pos_client/features/settings/presentation/pages/settings_screen.dart';
import 'package:sollu_pos_client/features/settings/presentation/pages/printer_settings_screen.dart';
import 'package:sollu_pos_client/features/inventory_items/presentation/pages/inventory_items_screen.dart';
import 'package:sollu_pos_client/features/pos/presentation/pages/checkout_screen.dart';
import 'package:sollu_pos_client/features/pos/presentation/services/pos_route_observer.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

class _AuthRouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final posRouteObserver = ref.watch(posRouteObserverProvider);
  final refreshNotifier = _AuthRouterRefreshNotifier();

  ref.listen<AuthState>(authNotifierProvider, (_, _) {
    refreshNotifier.notify();
  });
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    observers: [posRouteObserver],
    redirect: (context, state) {
      final authState = ref.read(authNotifierProvider);
      final location = state.matchedLocation;

      if (authState == AuthState.initial || authState == AuthState.loading) {
        return null;
      }

      if (authState == AuthState.unauthenticated ||
          authState == AuthState.error) {
        return location == '/login' ? null : '/login';
      }

      if (authState == AuthState.authenticated) {
        if (location == '/login' || location == '/splash') {
          return '/dashboard';
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/dashboard',
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const DashboardScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      GoRoute(
        path: '/pos',
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const PosLayout(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      GoRoute(
        path: '/checkout',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final initialMethodType = extra?['initialMethodType'] as String?;
          return CustomTransitionPage(
            child: CheckoutScreen(initialMethodType: initialMethodType),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
          );
        },
      ),
      GoRoute(
        path: '/history',
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const HistoryScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      GoRoute(
        path: '/settings',
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const SettingsScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
        routes: [
          GoRoute(
            path: 'printer',
            pageBuilder: (context, state) => CustomTransitionPage(
              child: const PrinterSettingsScreen(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                    return FadeTransition(opacity: animation, child: child);
                  },
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/inventory-items',
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const InventoryItemsScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      GoRoute(
        path: '/products',
        redirect: (_, _) => '/inventory-items',
      ),
      GoRoute(
        path: '/drafts',
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const DraftCenterScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      ),
      GoRoute(
        path: '/stock-adjustments',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final resumeDraft = extra?['resumeDraft'] as DocumentDraftItem?;
          return CustomTransitionPage(
            child: StockAdjustmentsScreen(initialDraft: resumeDraft),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
          );
        },
      ),
      GoRoute(
        path: '/stock-conversions',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final resumeDraft = extra?['resumeDraft'] as DocumentDraftItem?;
          return CustomTransitionPage(
            child: StockConversionsScreen(initialDraft: resumeDraft),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
          );
        },
      ),
      GoRoute(
        path: '/stock-transfers',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final resumeDraft = extra?['resumeDraft'] as DocumentDraftItem?;
          return CustomTransitionPage(
            child: StockTransfersScreen(initialDraft: resumeDraft),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
          );
        },
      ),
    ],
  );
});
