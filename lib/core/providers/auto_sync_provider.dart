import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/providers/connectivity_provider.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/sync_provider.dart';
import 'package:sollu_pos_client/features/settings/data/sync_coordinator_service.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/employee_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

enum AutoSyncStatus { idle, syncing, success, error }

class AutoSyncState {
  final AutoSyncStatus status;
  final String? message;

  const AutoSyncState({this.status = AutoSyncStatus.idle, this.message});

  AutoSyncState copyWith({AutoSyncStatus? status, String? message}) {
    return AutoSyncState(
      status: status ?? this.status,
      message: message ?? this.message,
    );
  }
}

class AutoSyncNotifier extends Notifier<AutoSyncState> {
  Timer? _timer;

  @override
  AutoSyncState build() {
    // Schedule initial check
    Future.microtask(() => _checkAndSync());

    // Listen to network connectivity changes for Strict Reconnection Pipeline
    ref.listen<bool>(connectivityProvider, (previous, current) {
      if (previous == false && current == true) {
        debugPrint('[AutoSync] Network reconnected. Executing Strict Reconnection Pipeline...');
        _onReconnected();
      }
    });

    // Setup heartbeat periodic delta check every 10 minutes
    _timer = Timer.periodic(const Duration(minutes: 10), (_) {
      _checkAndSync();
    });

    ref.onDispose(() {
      _timer?.cancel();
    });

    return const AutoSyncState();
  }

  /// Strict Reconnection Pipeline:
  /// Fase 1: Outbound (Shift, Cash Log -> Transaksi Batch)
  /// Fase 2: Inbound (Penyelarasan Stok & Data Katalog Master)
  Future<void> _onReconnected() async {
    if (state.status == AutoSyncStatus.syncing) return;

    state = state.copyWith(
      status: AutoSyncStatus.syncing,
      message: 'Jaringan terhubung kembali. Menyinkronkan data...',
    );

    try {
      final syncCoordinator = ref.read(syncCoordinatorServiceProvider);
      final lastSync = ref.read(lastSyncProvider);
      final result = await syncCoordinator.synchronizeAll(forceFullMaster: lastSync == null);

      await ref.read(lastSyncProvider.notifier).updateWithTimestamp(result.syncedAt);
      ref.invalidate(employeeListProvider);
      ref.invalidate(outletSettingsProvider);
      ref.invalidate(outletProfileProvider);

      state = state.copyWith(
        status: result.hasFailures ? AutoSyncStatus.error : AutoSyncStatus.success,
        message: result.userFriendlyMessage,
      );

      Timer(const Duration(seconds: 3), () {
        if (state.status == AutoSyncStatus.success) {
          state = state.copyWith(status: AutoSyncStatus.idle);
        }
      });
    } catch (e) {
      debugPrint('[AutoSync] Error during reconnection pipeline: $e');
      state = state.copyWith(
        status: AutoSyncStatus.error,
        message: 'Gagal menyinkronkan data saat terhubung kembali: $e',
      );
      Timer(const Duration(seconds: 5), () {
        if (state.status == AutoSyncStatus.error) {
          state = state.copyWith(status: AutoSyncStatus.idle);
        }
      });
    }
  }

  Future<void> _checkAndSync() async {
    if (state.status == AutoSyncStatus.syncing) return;

    final isOnline = ref.read(connectivityProvider);
    if (!isOnline) return;

    final lastSync = ref.read(lastSyncProvider);
    if (lastSync == null) {
      await forceSync();
      return;
    }

    state = state.copyWith(
      status: AutoSyncStatus.syncing,
      message: 'Memeriksa pembaruan data...',
    );

    try {
      final syncCoordinator = ref.read(syncCoordinatorServiceProvider);
      final result = await syncCoordinator.synchronizeAll();

      await ref.read(lastSyncProvider.notifier).updateWithTimestamp(result.syncedAt);
      ref.invalidate(employeeListProvider);
      ref.invalidate(outletSettingsProvider);
      ref.invalidate(outletProfileProvider);

      state = state.copyWith(
        status: result.hasFailures ? AutoSyncStatus.error : AutoSyncStatus.success,
        message: result.userFriendlyMessage,
      );

      Timer(const Duration(seconds: 3), () {
        if (state.status == AutoSyncStatus.success) {
          state = state.copyWith(status: AutoSyncStatus.idle);
        }
      });
    } catch (e) {
      debugPrint('[AutoSync] Heartbeat sync error: $e');
      state = state.copyWith(
        status: AutoSyncStatus.idle,
      );
    }
  }

  /// Manual Sync Trigger yang terhubung ke Unified Sync Coordinator
  Future<SyncSummaryResult> syncAll({bool forceFullMaster = false}) async {
    if (state.status == AutoSyncStatus.syncing) {
      throw Exception('Sinkronisasi sedang berlangsung. Mohon tunggu.');
    }

    state = state.copyWith(
      status: AutoSyncStatus.syncing,
      message: 'Menyinkronkan transaksi dan pembaruan data...',
    );

    try {
      final syncCoordinator = ref.read(syncCoordinatorServiceProvider);
      final result = await syncCoordinator.synchronizeAll(forceFullMaster: forceFullMaster);

      await ref.read(lastSyncProvider.notifier).updateWithTimestamp(result.syncedAt);
      ref.invalidate(employeeListProvider);
      ref.invalidate(outletSettingsProvider);
      ref.invalidate(outletProfileProvider);

      state = state.copyWith(
        status: result.hasFailures ? AutoSyncStatus.error : AutoSyncStatus.success,
        message: result.userFriendlyMessage,
      );

      Timer(const Duration(seconds: 3), () {
        if (state.status == AutoSyncStatus.success) {
          state = state.copyWith(status: AutoSyncStatus.idle);
        }
      });
      return result;
    } catch (e) {
      state = state.copyWith(
        status: AutoSyncStatus.error,
        message: 'Sinkronisasi gagal: $e',
      );
      Timer(const Duration(seconds: 5), () {
        if (state.status == AutoSyncStatus.error) {
          state = state.copyWith(status: AutoSyncStatus.idle);
        }
      });
      rethrow;
    }
  }

  /// Memaksa Initial Sync Snapshot (misal saat bootstrapping atau manual refresh di UI)
  Future<void> forceSync() async {
    if (state.status == AutoSyncStatus.syncing) return;

    state = state.copyWith(
      status: AutoSyncStatus.syncing,
      message: 'Menyinkronkan data...',
    );

    try {
      final syncRepository = ref.read(syncRepositoryProvider);
      await syncRepository.syncMasterData();

      // Update the timestamp
      await ref.read(lastSyncProvider.notifier).updateTimestamp();

      // Invalidate employee list so UI reflects newly synced employees
      ref.invalidate(employeeListProvider);
      ref.invalidate(outletSettingsProvider);
      ref.invalidate(outletProfileProvider);

      state = state.copyWith(
        status: AutoSyncStatus.success,
        message: 'Sinkronisasi selesai.',
      );

      // Auto dismiss success state after 3 seconds
      Timer(const Duration(seconds: 3), () {
        if (state.status == AutoSyncStatus.success) {
          state = state.copyWith(status: AutoSyncStatus.idle);
        }
      });
    } catch (e) {
      state = state.copyWith(
        status: AutoSyncStatus.error,
        message: 'Sinkronisasi gagal: $e',
      );

      // Auto dismiss error state after 5 seconds
      Timer(const Duration(seconds: 5), () {
        if (state.status == AutoSyncStatus.error) {
          state = state.copyWith(status: AutoSyncStatus.idle);
        }
      });
    }
  }

  /// Trigger delta sync secara langsung (misal saat sinyal WebSocket Reverb diterima)
  Future<void> triggerDeltaSync({List<String>? entities}) async {
    if (state.status == AutoSyncStatus.syncing) return;

    try {
      final lastSync = ref.read(lastSyncProvider);
      if (lastSync == null) {
        await forceSync();
        return;
      }

      final deltaService = ref.read(deltaSyncServiceProvider);
      final syncedAt = await deltaService.syncDeltaCatalog(entities: entities);
      await ref.read(lastSyncProvider.notifier).updateWithTimestamp(syncedAt);
      ref.invalidate(outletSettingsProvider);
      ref.invalidate(outletProfileProvider);
    } catch (e) {
      debugPrint('[AutoSync] Error triggering delta sync: $e');
    }
  }

  void dismiss() {
    state = state.copyWith(status: AutoSyncStatus.idle);
  }
}

final autoSyncProvider = NotifierProvider<AutoSyncNotifier, AutoSyncState>(
  AutoSyncNotifier.new,
);
