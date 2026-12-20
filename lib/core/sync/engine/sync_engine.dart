import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:sollu_pos_client/core/sync/data/sync_outbox_dao.dart';
import 'package:sollu_pos_client/core/sync/data/sync_pull_executor.dart';
import 'package:sollu_pos_client/core/sync/data/sync_push_executor.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';

/// Single-Pipe Centralized Sync Engine for Sollu POS Client.
///
/// Guarantees:
/// 1. Single Mutex Lock: no two sync operations can race.
/// 2. Strict Push-First → Pull-Second ordering: local outbox is always drained before pulling.
/// 3. Coalesced pending-trigger replay: triggers arriving during an active sync are queued and replayed once.
/// 4. Server-only cursor: local device clock is NEVER written as a sync watermark.
class SyncEngine {
  final SyncOutboxDao _outboxDao;
  final SyncPushExecutor _pushExecutor;
  final SyncPullExecutor _pullExecutor;
  final void Function(SyncStatusState)? _onStateChanged;
  final void Function()? _onDataRefreshed;

  SyncStatusState _state = const SyncStatusState();
  SyncStatusState get state => _state;

  bool _isRunning = false;
  bool _initialized = false;
  bool _startupSyncStarted = false;
  bool _pendingReplay = false;
  bool _pendingReplayNeedsPull = false;
  bool _pendingReplayPullAll = false;
  final Set<String> _pendingReplayEntities = {};
  Timer? _heartbeatTimer;

  SyncEngine({
    required this._outboxDao,
    required this._pushExecutor,
    required this._pullExecutor,
    this._onStateChanged,
    this._onDataRefreshed,
  });

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    // 1. Recover any rows stuck in 'syncing' from an abrupt kill
    await _outboxDao.recoverStuckSyncingRows();
    // 2. Non-destructive backfill of any legacy v15 offline shifts/transactions
    await _outboxDao.backfillLegacyOfflineData();
    // 3. Hydrate initial state from DB
    await _refreshCountsAndState();

    // 4. Lightweight fallback heartbeat (every 8 minutes)
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(minutes: 8), (_) {
      if (!_state.isOnline) return;
      // If Reverb is healthy and nothing is pending, skip unnecessary server load
      if (_state.isReverbConnected && _state.pendingCount == 0) return;
      unawaited(syncNow(trigger: SyncTrigger.heartbeat));
    });
  }

  void updateConnectivity(bool isOnline) {
    final wasOffline = !_state.isOnline;
    _emit(_state.copyWith(isOnline: isOnline));
    if (wasOffline && isOnline) {
      unawaited(syncNow(trigger: SyncTrigger.reconnect));
    }
  }

  void updateReverbStatus(bool connected) {
    _emit(_state.copyWith(isReverbConnected: connected));
  }

  /// Stops background heartbeat without clearing local outbox/sync state
  /// (used when device auth token is revoked so offline data survives).
  void pauseOnAuthRevoked() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _pendingReplay = false;
    _emit(_state.copyWith(isReverbConnected: false));
  }

  /// Schedules a lightweight push-only cycle (e.g., immediately after checkout, void, or shift).
  /// Push response already carries authoritative `updated_inventory_balances`, avoiding extra pull load.
  Future<SyncRunResult> schedulePush({
    SyncTrigger trigger = SyncTrigger.checkout,
  }) {
    return _execute(
      trigger: trigger,
      push: true,
      pull: false,
      fullPull: false,
      ignoreBackoff: true,
    );
  }

  /// Runs a full Push → Pull cycle (used by physical SyncStatusButton, Reverb nudge, reconnect, heartbeat).
  Future<SyncRunResult> syncNow({
    SyncTrigger trigger = SyncTrigger.manual,
    List<String>? entities,
  }) {
    return _execute(
      trigger: trigger,
      push: true,
      pull: true,
      fullPull: false,
      entities: entities,
      ignoreBackoff: trigger == SyncTrigger.manual || trigger == SyncTrigger.reconnect,
    );
  }

  /// Runs an initial push/pull sync cycle on app boot while flagging
  /// `isInitialSyncing` so POS UI can wait before prompting for a new shift.
  Future<SyncRunResult> runStartupSync() async {
    if (_startupSyncStarted) {
      return const SyncRunResult(success: true, pullSummary: 'Startup synced');
    }
    _startupSyncStarted = true;
    if (!_initialized) {
      await initialize();
    }

    _emit(_state.copyWith(isInitialSyncing: true));
    try {
      return await syncNow(trigger: SyncTrigger.startup);
    } finally {
      _emit(_state.copyWith(isInitialSyncing: false));
    }
  }

  /// Runs Push → Full Master Snapshot Pull (without touching local transactions/outbox).
  Future<SyncRunResult> fullResync({
    SyncTrigger trigger = SyncTrigger.fullResync,
  }) async {
    _emit(_state.copyWith(isInitialSyncing: true));
    try {
      return await _execute(
        trigger: trigger,
        push: true,
        pull: true,
        fullPull: true,
        ignoreBackoff: true,
      );
    } finally {
      _startupSyncStarted = true;
      _emit(_state.copyWith(isInitialSyncing: false));
    }
  }

  /// Resets a single failed outbox item and triggers immediate push.
  Future<SyncRunResult> retryItem(String keyOrEntityId) async {
    await _outboxDao.retryItem(keyOrEntityId);
    await _refreshCountsAndState();
    return _execute(
      trigger: SyncTrigger.retry,
      push: true,
      pull: false,
      fullPull: false,
      ignoreBackoff: true,
    );
  }

  /// Resets all failed outbox items and triggers immediate push.
  Future<SyncRunResult> retryAllFailed() async {
    await _outboxDao.retryAllFailed();
    await _refreshCountsAndState();
    return _execute(
      trigger: SyncTrigger.retry,
      push: true,
      pull: true,
      fullPull: false,
      ignoreBackoff: true,
    );
  }

  /// Quarantines a stuck outbox item, releasing its stock reservations and clearing error badges.
  Future<void> quarantineItem(
    String idempotencyKey, {
    required String note,
  }) async {
    await _outboxDao.quarantineItem(idempotencyKey, note: note);
    await _refreshCountsAndState();
    _onDataRefreshed?.call();
  }

  /// Restores a quarantined outbox item back to `pending` and triggers push immediately.
  Future<SyncRunResult> restoreFromQuarantine(String idempotencyKey) async {
    await _outboxDao.restoreFromQuarantine(idempotencyKey);
    await _refreshCountsAndState();
    return _execute(
      trigger: SyncTrigger.retry,
      push: true,
      pull: false,
      fullPull: false,
      ignoreBackoff: true,
    );
  }

  /// Patches an outbox entry's JSON payload and retries push immediately.
  Future<SyncRunResult> updatePayloadAndRetry(
    String idempotencyKey,
    String newPayloadJson,
  ) async {
    await _outboxDao.updatePayloadAndRetry(idempotencyKey, newPayloadJson);
    await _refreshCountsAndState();
    return _execute(
      trigger: SyncTrigger.retry,
      push: true,
      pull: false,
      fullPull: false,
      ignoreBackoff: true,
    );
  }

  /// Permanently removes an outbox entry and its local stock reservations.
  Future<void> deleteOutboxItemPermanently(String idempotencyKey) async {
    await _outboxDao.deleteOutboxItemPermanently(idempotencyKey);
    await _refreshCountsAndState();
    _onDataRefreshed?.call();
  }

  Future<void> resetStateOnUnpair() async {
    _startupSyncStarted = false;
    await _outboxDao.clearSyncState();
    _emit(const SyncStatusState());
  }

  Future<SyncRunResult> _execute({
    required SyncTrigger trigger,
    required bool push,
    required bool pull,
    required bool fullPull,
    List<String>? entities,
    bool ignoreBackoff = false,
  }) async {
    if (_isRunning) {
      // Coalesce concurrent requests instead of dropping or racing
      _pendingReplay = true;
      if (pull) {
        _pendingReplayNeedsPull = true;
        if (entities == null || entities.isEmpty) {
          _pendingReplayPullAll = true;
        } else {
          _pendingReplayEntities.addAll(entities);
        }
      }
      return const SyncRunResult(
        success: true,
        pullSummary: 'Antre di SyncEngine',
      );
    }

    _isRunning = true;
    final sw = Stopwatch()..start();

    _emit(
      _state.copyWith(
        phase: SyncPhase.syncing,
        message: fullPull
            ? 'Sinkronisasi penuh...'
            : (pull ? 'Menyinkronkan data...' : 'Mengirim antrean...'),
        clearError: true,
      ),
    );

    SyncPushBatchResult pushResult = const SyncPushBatchResult();
    SyncPullResult pullResult = const SyncPullResult(
      success: true,
      mode: 'skipped',
    );

    try {
      // PHASE 1: STRICT PUSH-FIRST (FIFO Outbox)
      if (push) {
        pushResult = await _pushExecutor.pushPendingOutbox(
          ignoreBackoff: ignoreBackoff,
        );
      }

      // PHASE 2: PULL-SECOND (skip pull if push hit network offline)
      if (pull && !pushResult.networkError) {
        pullResult = await _pullExecutor.pull(
          full: fullPull,
          entities: entities,
        );
      }

      sw.stop();
      final bool hasError =
          pushResult.networkError ||
          pushResult.rejectedCount > 0 ||
          !pullResult.success;
      final String? errorMessage =
          pushResult.errorMessage ?? pullResult.errorMessage;
      final String logStatus = !hasError
          ? 'success'
          : (pushResult.succeededCount > 0 || pullResult.success
                ? 'partial'
                : 'failed');

      // Record diagnostic log (only skip noise if heartbeat found 0 push & 0 changes)
      final bool shouldLog =
          trigger != SyncTrigger.heartbeat ||
          pushResult.succeededCount > 0 ||
          hasError ||
          pullResult.summary != 'Delta: tidak ada perubahan';

      if (shouldLog) {
        await _outboxDao.recordActivityLog(
          triggerSource: trigger.name,
          status: logStatus,
          pushedCount: pushResult.succeededCount,
          failedCount: pushResult.rejectedCount,
          pulledSummary: pullResult.summary,
          durationMs: sw.elapsedMilliseconds,
          errorMessage: errorMessage,
        );
      }

      if (!hasError) {
        final bool didPullWithCursor =
            pull &&
            pullResult.success &&
            pullResult.serverCursor != null &&
            pullResult.serverCursor!.isNotEmpty;
        final bool didPushOnlySuccess = !pull && pushResult.succeededCount > 0;
        final bool didPullWithoutCursor =
            pull &&
            pullResult.success &&
            (pullResult.serverCursor == null ||
                pullResult.serverCursor!.isEmpty);
        if (!didPullWithCursor &&
            (didPushOnlySuccess || didPullWithoutCursor)) {
          await _outboxDao.touchLastSuccessSyncAt();
        }
      }

      await _refreshCountsAndState(
        overridePhase: hasError ? SyncPhase.error : SyncPhase.idle,
        overrideError: errorMessage,
        clearError: !hasError,
      );

      if (pushResult.succeededCount > 0 || pullResult.success) {
        _onDataRefreshed?.call();
      }

      return SyncRunResult(
        success: !hasError,
        pushedCount: pushResult.succeededCount,
        failedCount: pushResult.rejectedCount,
        pullSummary: pullResult.summary,
        durationMs: sw.elapsedMilliseconds,
        errorMessage: errorMessage,
      );
    } catch (e) {
      sw.stop();
      final errMsg = e.toString();
      debugPrint('[SyncEngine] Unexpected error: $errMsg');
      try {
        await _outboxDao.recordActivityLog(
          triggerSource: trigger.name,
          status: 'failed',
          pushedCount: pushResult.succeededCount,
          failedCount: pushResult.rejectedCount,
          pulledSummary: '',
          durationMs: sw.elapsedMilliseconds,
          errorMessage: errMsg,
        );
      } catch (logErr) {
        debugPrint('[SyncEngine] Failed to record activity log: $logErr');
      }
      try {
        await _refreshCountsAndState(
          overridePhase: SyncPhase.error,
          overrideError: errMsg,
        );
      } catch (stateErr) {
        debugPrint('[SyncEngine] Failed to refresh sync state: $stateErr');
        _emit(
          _state.copyWith(
            phase: SyncPhase.error,
            message: 'Gagal sinkron',
            lastError: errMsg,
          ),
        );
      }
      return SyncRunResult(
        success: false,
        durationMs: sw.elapsedMilliseconds,
        errorMessage: errMsg,
      );
    } finally {
      _isRunning = false;
      if (_pendingReplay) {
        final replayPull = _pendingReplayNeedsPull;
        final replayEntities =
            (_pendingReplayPullAll || _pendingReplayEntities.isEmpty)
                ? null
                : _pendingReplayEntities.toList();
        _pendingReplay = false;
        _pendingReplayNeedsPull = false;
        _pendingReplayPullAll = false;
        _pendingReplayEntities.clear();

        unawaited(
          _execute(
            trigger: SyncTrigger.reverb,
            push: true,
            pull: replayPull,
            fullPull: false,
            entities: replayEntities,
          ),
        );
      }
    }
  }

  Future<void> _refreshCountsAndState({
    SyncPhase? overridePhase,
    String? overrideError,
    bool clearError = false,
  }) async {
    final unsynced = await _outboxDao.watchUnsyncedOutbox().first;
    final pendingCount = unsynced
        .where((e) => e.status == 'pending' || e.status == 'syncing')
        .length;
    final failedCount = unsynced.where((e) => e.status == 'failed').length;
    final quarantinedCount = await _outboxDao.getQuarantinedCount();
    final syncState = await _outboxDao.getSyncState();

    final resolvedPhase =
        overridePhase ??
        (failedCount > 0 ? SyncPhase.error : SyncPhase.idle);

    _emit(
      _state.copyWith(
        phase: resolvedPhase,
        message: failedCount > 0
            ? '$failedCount gagal sinkron'
            : (pendingCount > 0 ? '$pendingCount menunggu sinkron' : 'Tersinkron'),
        pendingCount: pendingCount,
        failedCount: failedCount,
        quarantinedCount: quarantinedCount,
        lastSuccessSyncAt: syncState?.lastSuccessSyncAt,
        serverCursor: syncState?.serverCursor,
        lastError: clearError ? null : (overrideError ?? syncState?.lastError),
        clearError: clearError && failedCount == 0,
      ),
    );
  }

  void _emit(SyncStatusState next) {
    _state = next;
    _onStateChanged?.call(next);
  }

  void dispose() {
    _heartbeatTimer?.cancel();
  }
}
