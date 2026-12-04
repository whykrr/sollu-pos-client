import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/providers/auto_sync_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/bootstrap_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/feature_gating_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/widgets/sync_progress_overlay.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/widgets/shift_dialogs.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_mode_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/realtime_provider.dart';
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
  @override
  void initState() {
    super.initState();
    // 1. Inisialisasi background sync bootstrap master data & karyawan
    ref.read(bootstrapProvider);

    // 2. Inisialisasi Reverb WebSocket Realtime Client
    ref.read(posReverbClientProvider);

    // 3. Shift Cashier Gating & Auto Prompt Dialog Buka Shift
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final featureGating = ref.read(featureGatingProvider);
      if (!featureGating.canUseShiftCashier()) return;

      final shiftRepository = ref.read(shiftRepositoryProvider);
      final activeShift = await shiftRepository.getActiveShift();
      if (activeShift == null && mounted) {
        OpenShiftDialog.show(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Watch auto-sync background worker
    ref.watch(autoSyncProvider);

    final featureGating = ref.watch(featureGatingProvider);
    final activeShiftAsync = ref.watch(activeShiftProvider);

    // Mandatory Shift Enforcement: Blocking Placeholder Screen
    if (featureGating.canUseShiftCashier() &&
        activeShiftAsync.asData?.value == null &&
        !activeShiftAsync.isLoading) {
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

    final posMode = ref.watch(posModeProvider);

    return Scaffold(
      body: Stack(
        children: [
          posMode == PosMode.fastRetail
              ? const FastRetailView()
              : const VisualTouchView(),

          // Floating Background Sync Progress Overlay
          const SyncProgressOverlay(),
        ],
      ),
    );
  }
}
