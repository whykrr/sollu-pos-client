import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/database/database_provider.dart';
import 'package:sollu_pos_client/core/providers/connectivity_provider.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';
import 'package:sollu_pos_client/core/providers/error_logging_provider.dart';
import 'package:sollu_pos_client/core/sync/services/sync_diagnostic_service.dart';
import 'package:sollu_pos_client/core/sync/data/sync_outbox_dao.dart';
import 'package:sollu_pos_client/core/sync/data/sync_pull_executor.dart';
import 'package:sollu_pos_client/core/sync/data/sync_push_executor.dart';
import 'package:sollu_pos_client/core/sync/engine/sync_engine.dart';
import 'package:sollu_pos_client/core/sync/engine/sync_reverb_trigger.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart'
    show activeEmployeeProvider;
import 'package:sollu_pos_client/features/auth/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/inventory_items/presentation/providers/inventory_item_providers.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';

final syncOutboxDaoProvider = Provider<SyncOutboxDao>((ref) {
  return SyncOutboxDao(ref.watch(databaseProvider));
});

final syncPushExecutorProvider = Provider<SyncPushExecutor>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  final db = ref.watch(databaseProvider);
  final dao = ref.watch(syncOutboxDaoProvider);
  return SyncPushExecutor(dioClient.dio, db, dao);
});

final syncPullExecutorProvider = Provider<SyncPullExecutor>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  final db = ref.watch(databaseProvider);
  final dao = ref.watch(syncOutboxDaoProvider);
  final settingsService = ref.watch(outletSettingsServiceProvider);
  final secureStorage = ref.watch(secureStorageProvider);
  return SyncPullExecutor(
    dioClient.dio,
    db,
    dao,
    settingsService,
    dioClient: dioClient,
    secureStorage: secureStorage,
  );
});

class SyncStatusNotifier extends Notifier<SyncStatusState> {
  @override
  SyncStatusState build() => const SyncStatusState();

  void update(SyncStatusState next) {
    state = next;
  }
}

final syncStatusProvider =
    NotifierProvider<SyncStatusNotifier, SyncStatusState>(
      SyncStatusNotifier.new,
    );

/// Single centralized SyncEngine instance for the entire POS app.
final Provider<SyncEngine> syncEngineProvider = Provider<SyncEngine>((ref) {
  final dao = ref.watch(syncOutboxDaoProvider);
  final pushExecutor = ref.watch(syncPushExecutorProvider);
  final pullExecutor = ref.watch(syncPullExecutorProvider);

  final engine = SyncEngine(
    outboxDao: dao,
    pushExecutor: pushExecutor,
    pullExecutor: pullExecutor,
    onStateChanged: (next) {
      Future.microtask(() {
        if (!ref.mounted) return;
        ref.read(syncStatusProvider.notifier).update(next);
      });
    },
    onDataRefreshed: () {
      Future.microtask(() {
        if (!ref.mounted) return;
        ref.invalidate(outletProfileProvider);
        ref.invalidate(outletSettingsProvider);
        ref.invalidate(posItemsProvider);
        ref.read(inventoryItemsRefreshTickProvider.notifier).bump();
        ref.invalidate(posCategoriesProvider);
        ref.invalidate(activePaymentMethodsProvider);
        ref.invalidate(unsyncedTransactionsCountProvider);
        ref.invalidate(failedTransactionsCountProvider);
        ref.invalidate(activeShiftProvider);
        ref.invalidate(lastClosedShiftProvider);
        ref.invalidate(shiftSummaryProvider);
        ref.invalidate(currentShiftTransactionsProvider);
        ref.invalidate(allTransactionsProvider);
        ref.invalidate(historyTransactionsProvider);
        ref.invalidate(transactionPaymentMethodsProvider);
        ref.invalidate(paymentMethodSummaryProvider);
        unawaited(
          ref
              .read(activeEmployeeProvider.notifier)
              .refreshFromLocalDb(ref.read(databaseProvider)),
        );
      });
    },
  );

  // Sync connectivity transitions into SyncEngine
  ref.listen<bool>(connectivityProvider, (prev, isOnline) {
    engine.updateConnectivity(isOnline);
  });

  ref.listen<AuthState>(authNotifierProvider, (prev, next) {
    if (next == AuthState.authenticated && prev != AuthState.authenticated) {
      unawaited(engine.runStartupSync());
    }
  });

  // Boot recovery & legacy backfill, plus immediate startup sync if already authenticated
  unawaited(() async {
    await engine.initialize();
    if (ref.read(authNotifierProvider) == AuthState.authenticated) {
      await engine.runStartupSync();
    }
  }());

  ref.onDispose(engine.dispose);
  return engine;
});

/// Lifecycle provider for lightweight Laravel Reverb nudge trigger.
final syncReverbTriggerProvider = Provider<SyncReverbTrigger>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  final engine = ref.watch(syncEngineProvider);
  final trigger = SyncReverbTrigger(dioClient.dio, engine);

  void syncConnectionWithAuth(AuthState auth, String? outletId) {
    if (auth == AuthState.authenticated &&
        outletId != null &&
        outletId.isNotEmpty) {
      trigger.connect(outletId: outletId);
    } else {
      trigger.disconnect();
    }
  }

  syncConnectionWithAuth(
    ref.read(authNotifierProvider),
    ref.read(currentOutletIdProvider),
  );

  ref.listen<AuthState>(authNotifierProvider, (_, next) {
    syncConnectionWithAuth(next, ref.read(currentOutletIdProvider));
  });

  ref.listen<String?>(currentOutletIdProvider, (_, nextOutletId) {
    syncConnectionWithAuth(ref.read(authNotifierProvider), nextOutletId);
  });

  ref.listen<bool>(connectivityProvider, (prev, isOnline) {
    if (isOnline) {
      trigger.onConnectivityRestored();
    }
  });

  ref.onDispose(trigger.dispose);
  return trigger;
});

/// Reactive broadcast stream of entity names from Reverb `pos.catalog.nudge` events.
final reverbEntityNudgeStreamProvider = StreamProvider<Set<String>>((ref) {
  final trigger = ref.watch(syncReverbTriggerProvider);
  return trigger.onEntitiesNudged;
});

/// Reactive stream of pending & failed outbox items for Sync Center UI.
final unsyncedOutboxStreamProvider = StreamProvider<List<SyncOutboxEntry>>((
  ref,
) {
  return ref.watch(syncOutboxDaoProvider).watchUnsyncedOutbox();
});

/// Reactive stream of last 20 sync activity logs for Sync Center UI.
final syncActivityLogsProvider = StreamProvider<List<SyncActivityLog>>((ref) {
  return ref.watch(syncOutboxDaoProvider).watchRecentLogs(limit: 20);
});

/// Reactive stream of authoritative server sync state (cursor & last sync time).
final syncStateStreamProvider = StreamProvider<SyncStateEntry?>((ref) {
  return ref.watch(syncOutboxDaoProvider).watchSyncState();
});

/// Reactive stream of all manageable outbox entries for Developer Mode Inspector.
final manageableOutboxStreamProvider = StreamProvider<List<SyncOutboxEntry>>((
  ref,
) {
  return ref.watch(syncOutboxDaoProvider).watchAllManageableOutbox();
});

/// Reactive count of quarantined outbox entries for Developer Mode badge.
final quarantinedOutboxCountProvider = StreamProvider<int>((ref) {
  return ref.watch(syncOutboxDaoProvider).watchQuarantinedCount();
});

/// Diagnostic bundle builder & 1-click error reporter for Developer Mode.
final syncDiagnosticServiceProvider = Provider<SyncDiagnosticService>((ref) {
  return SyncDiagnosticService(
    outboxDao: ref.watch(syncOutboxDaoProvider),
    errorLoggingService: ref.watch(errorLoggingServiceProvider),
    outletSettingsService: ref.watch(outletSettingsServiceProvider),
    secureStorage: ref.watch(secureStorageProvider),
  );
});
