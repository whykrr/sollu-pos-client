import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/enums/pos_shift_mode.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

class PosLockState {
  final bool isLocked;
  final String? lockReason;
  final DateTime? lockedAt;

  const PosLockState({
    this.isLocked = false,
    this.lockReason,
    this.lockedAt,
  });

  PosLockState copyWith({
    bool? isLocked,
    String? lockReason,
    DateTime? lockedAt,
    bool clearReason = false,
  }) {
    return PosLockState(
      isLocked: isLocked ?? this.isLocked,
      lockReason: clearReason ? null : (lockReason ?? this.lockReason),
      lockedAt: clearReason ? null : (lockedAt ?? this.lockedAt),
    );
  }
}

/// Mengelola status kunci layar POS (Manual `Ctrl+L`, Idle timeout, atau Setelah Transaksi).
/// Keranjang belanja & shift aktif tetap utuh saat layar terkunci.
class PosLockNotifier extends Notifier<PosLockState> {
  Timer? _idleTimer;

  @override
  PosLockState build() {
    final policy = ref.watch(idleLockPolicyProvider);
    final minutes = ref.watch(idleLockTimeoutMinutesProvider);
    ref.onDispose(() {
      _idleTimer?.cancel();
    });
    _scheduleIdleTimer(
      isLocked: false,
      policy: policy,
      timeoutMinutes: minutes,
    );
    return const PosLockState();
  }

  void _scheduleIdleTimer({
    required bool isLocked,
    PosIdleLockPolicy? policy,
    int? timeoutMinutes,
  }) {
    _idleTimer?.cancel();
    if (isLocked) return;

    final resolvedPolicy = policy ?? ref.read(idleLockPolicyProvider);
    if (resolvedPolicy != PosIdleLockPolicy.afterIdle) return;

    final int minutes =
        timeoutMinutes ?? ref.read<int>(idleLockTimeoutMinutesProvider);
    _idleTimer = Timer(Duration(minutes: minutes), () {
      lock(reason: 'Layar otomatis dikunci setelah $minutes menit tidak aktif.');
    });
  }

  void registerActivity() {
    if (state.isLocked) return;
    _scheduleIdleTimer(isLocked: false);
  }

  void lock({String? reason}) {
    _idleTimer?.cancel();
    state = PosLockState(
      isLocked: true,
      lockReason: reason ?? 'Layar POS terkunci. Masukkan PIN pribadi Anda untuk melanjutkan.',
      lockedAt: DateTime.now(),
    );
  }

  void lockAfterTransactionIfNeeded() {
    final policy = ref.read(idleLockPolicyProvider);
    if (policy == PosIdleLockPolicy.afterTransaction) {
      lock(
        reason:
            'Kebijakan keamanan aktif: masukkan PIN kasir untuk melanjutkan transaksi berikutnya.',
      );
    }
  }

  void unlock() {
    state = const PosLockState(isLocked: false);
    _scheduleIdleTimer(isLocked: false);
  }
}

final posLockProvider = NotifierProvider<PosLockNotifier, PosLockState>(
  PosLockNotifier.new,
);
