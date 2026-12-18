import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/enums/pos_shift_mode.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/pos_idle_lock_provider.dart';
import 'package:sollu_pos_client/features/auth/presentation/widgets/pos_lock_screen_overlay.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/bootstrap_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/feature_gating_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/widgets/dedicated_shift_lock_overlay.dart';
import 'package:sollu_pos_client/features/shift/presentation/widgets/shift_dialogs.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_mode_provider.dart';
import '../views/fast_retail/fast_retail_view.dart';
import '../views/visual_touch/visual_touch_view.dart';

import 'package:go_router/go_router.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';

/// Clean Root Router & Orchestrator untuk Dual Mode POS Sollu (Fast Retail vs Visual Touch)
class PosLayout extends ConsumerStatefulWidget {
  const PosLayout({super.key});

  @override
  ConsumerState<PosLayout> createState() => _PosLayoutState();
}

class _PosLayoutState extends ConsumerState<PosLayout> {
  bool _hasPromptedOpenShift = false;

  Future<void> _promptOpenShiftIfNeeded() async {
    if (_hasPromptedOpenShift || !mounted) return;
    final featureGating = ref.read(featureGatingProvider);
    if (!featureGating.canUseShiftCashier()) return;

    final activeShift = await ref.read(shiftRepositoryProvider).getActiveShift();
    if (activeShift == null && mounted && !_hasPromptedOpenShift) {
      _hasPromptedOpenShift = true;
      OpenShiftDialog.show(context);
    }
  }

  @override
  void initState() {
    super.initState();
    // 1. Inisialisasi background sync bootstrap master data & karyawan
    ref.read(bootstrapProvider);

    // 2. Inisialisasi SyncEngine V2 & Reverb Nudge Trigger
    ref.read(syncEngineProvider);
    ref.read(syncReverbTriggerProvider);

    // 3. Shift Cashier Gating & Auto Prompt Dialog Buka Shift (tunggu sync awal selesai jika sedang berjalan)
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final syncState = ref.read(syncStatusProvider);
      if (syncState.isInitialSyncing || syncState.isSyncing) return;
      await _promptOpenShiftIfNeeded();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Watch centralized SyncEngine V2 status & prompt open shift only after initial recovery finishes
    final syncState = ref.watch(syncStatusProvider);
    ref.listen<SyncStatusState>(syncStatusProvider, (prev, next) {
      final wasBusy =
          (prev?.isInitialSyncing ?? false) || (prev?.isSyncing ?? false);
      final isBusy = next.isInitialSyncing || next.isSyncing;
      if (wasBusy && !isBusy && !_hasPromptedOpenShift && mounted) {
        _promptOpenShiftIfNeeded();
      }
    });

    final featureGating = ref.watch(featureGatingProvider);
    final activeShiftAsync = ref.watch(activeShiftProvider);

    // Mandatory Shift Enforcement: Hold UI gently while initial shift recovery is syncing
    if (featureGating.canUseShiftCashier() &&
        activeShiftAsync.asData?.value == null &&
        !activeShiftAsync.isLoading) {
      if (syncState.isInitialSyncing || syncState.isSyncing) {
        return Scaffold(
          backgroundColor: SolluColors.background,
          body: Center(
            child: Container(
              width: 440,
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: SolluColors.neutral),
              ),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  ),
                  SizedBox(height: 20),
                  Text(
                    'Memulihkan Status Shift...',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: SolluColors.textDark,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Sedang memeriksa apakah perangkat ini memiliki shift kasir terbuka di server.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: SolluColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      return Scaffold(
        backgroundColor: SolluColors.background,
        body: Center(
          child: Container(
            width: 480,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: SolluColors.neutral),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: SolluColors.warning.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_clock_outlined,
                    size: 48,
                    color: SolluColors.warning,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Shift Kasir Belum Dibuka',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: SolluColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Anda harus membuka shift kasir sebelum dapat mengakses antarmuka penjualan dan memproses transaksi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: SolluColors.textMuted,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => context.go('/dashboard'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          side: const BorderSide(color: SolluColors.neutral),
                        ),
                        child: const Text('Kembali ke Dashboard'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => OpenShiftDialog.show(context),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: SolluColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Buka Shift Sekarang',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    final activeShift = activeShiftAsync.asData?.value;
    final shiftMode = ref.watch(shiftModeProvider);
    final activeEmployee = ref.watch(activeEmployeeProvider);
    final lockState = ref.watch(posLockProvider);

    // Strict Lock Gate untuk mode Dedicated Shift (1 Shift = 1 Kasir):
    // Jika shift aktif milik Kasir A dan yang sedang masuk adalah Kasir B, kunci layar POS.
    if (featureGating.canUseShiftCashier() &&
        shiftMode == PosShiftMode.dedicated &&
        activeShift != null &&
        activeEmployee != null &&
        activeShift.userId != activeEmployee['id']?.toString()) {
      return DedicatedShiftLockOverlay(
        activeShift: activeShift,
        activeEmployeeName: activeEmployee['name']?.toString(),
      );
    }

    final posMode = ref.watch(posModeProvider);

    return Listener(
      onPointerDown: (_) => ref.read(posLockProvider.notifier).registerActivity(),
      onPointerSignal: (_) => ref.read(posLockProvider.notifier).registerActivity(),
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyL, control: true): () =>
              ref.read(posLockProvider.notifier).lock(),
          const SingleActivator(LogicalKeyboardKey.keyL, meta: true): () =>
              ref.read(posLockProvider.notifier).lock(),
        },
        child: Focus(
          autofocus: false,
          onKeyEvent: (_, _) {
            ref.read(posLockProvider.notifier).registerActivity();
            return KeyEventResult.ignored;
          },
          child: Stack(
            children: [
              Scaffold(
                body: posMode == PosMode.fastRetail
                    ? const FastRetailView()
                    : const VisualTouchView(),
              ),
              if (lockState.isLocked) const PosLockScreenOverlay(),
            ],
          ),
        ),
      ),
    );
  }
}
