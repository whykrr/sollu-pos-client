enum SyncPhase {
  idle,
  syncing,
  error,
}

enum SyncTrigger {
  manual,
  checkout,
  voidTx,
  shift,
  reverb,
  reconnect,
  heartbeat,
  fullResync,
  retry,
  startup,
}

class SyncStatusState {
  final SyncPhase phase;
  final String message;
  final int pendingCount;
  final int failedCount;
  final int quarantinedCount;
  final DateTime? lastSuccessSyncAt;
  final String? serverCursor;
  final String? lastError;
  final bool isOnline;
  final bool isReverbConnected;
  final bool isInitialSyncing;

  const SyncStatusState({
    this.phase = SyncPhase.idle,
    this.message = 'Siap',
    this.pendingCount = 0,
    this.failedCount = 0,
    this.quarantinedCount = 0,
    this.lastSuccessSyncAt,
    this.serverCursor,
    this.lastError,
    this.isOnline = true,
    this.isReverbConnected = false,
    this.isInitialSyncing = false,
  });

  bool get isSyncing => phase == SyncPhase.syncing;
  bool get hasFailed => failedCount > 0;
  bool get hasPending => pendingCount > 0;
  bool get hasQuarantined => quarantinedCount > 0;
  int get totalUnsynced => pendingCount + failedCount;

  SyncStatusState copyWith({
    SyncPhase? phase,
    String? message,
    int? pendingCount,
    int? failedCount,
    int? quarantinedCount,
    DateTime? lastSuccessSyncAt,
    String? serverCursor,
    String? lastError,
    bool clearError = false,
    bool? isOnline,
    bool? isReverbConnected,
    bool? isInitialSyncing,
  }) {
    return SyncStatusState(
      phase: phase ?? this.phase,
      message: message ?? this.message,
      pendingCount: pendingCount ?? this.pendingCount,
      failedCount: failedCount ?? this.failedCount,
      quarantinedCount: quarantinedCount ?? this.quarantinedCount,
      lastSuccessSyncAt: lastSuccessSyncAt ?? this.lastSuccessSyncAt,
      serverCursor: serverCursor ?? this.serverCursor,
      lastError: clearError ? null : (lastError ?? this.lastError),
      isOnline: isOnline ?? this.isOnline,
      isReverbConnected: isReverbConnected ?? this.isReverbConnected,
      isInitialSyncing: isInitialSyncing ?? this.isInitialSyncing,
    );
  }
}

class SyncPushBatchResult {
  final int appliedCount;
  final int duplicateCount;
  final int rejectedCount;
  final int updatedBalancesCount;
  final bool networkError;
  final String? errorMessage;

  const SyncPushBatchResult({
    this.appliedCount = 0,
    this.duplicateCount = 0,
    this.rejectedCount = 0,
    this.updatedBalancesCount = 0,
    this.networkError = false,
    this.errorMessage,
  });

  int get succeededCount => appliedCount + duplicateCount;
}

class SyncPullResult {
  final bool success;
  final String mode; // 'full' | 'delta' | 'skipped'
  final String? serverCursor;
  final String summary;
  final String? errorMessage;

  const SyncPullResult({
    required this.success,
    required this.mode,
    this.serverCursor,
    this.summary = '',
    this.errorMessage,
  });
}

class SyncRunResult {
  final bool success;
  final int pushedCount;
  final int failedCount;
  final String pullSummary;
  final int durationMs;
  final String? errorMessage;

  const SyncRunResult({
    required this.success,
    this.pushedCount = 0,
    this.failedCount = 0,
    this.pullSummary = '',
    this.durationMs = 0,
    this.errorMessage,
  });
}
