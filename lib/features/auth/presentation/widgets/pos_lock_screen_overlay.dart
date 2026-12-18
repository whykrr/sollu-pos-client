import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/pos_idle_lock_provider.dart';
import 'package:sollu_pos_client/features/auth/presentation/widgets/employee_login_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';

/// Overlay kunci layar penuh di atas layar POS.
/// Menjaga keranjang & shift aktif tetap aman sambil memaksa masuk dengan PIN pribadi.
class PosLockScreenOverlay extends ConsumerWidget {
  const PosLockScreenOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lockState = ref.watch(posLockProvider);
    final activeEmployee = ref.watch(activeEmployeeProvider);
    final activeShift = ref.watch(activeShiftProvider).asData?.value;
    final shiftMode = ref.watch(shiftModeProvider);

    final lastUserName = activeEmployee?['name']?.toString() ?? 'Kasir';

    return Positioned.fill(
      child: Material(
        color: SolluColors.textDark.withValues(alpha: 0.92),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              width: 420,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: SolluColors.neutral),
              ),
              child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: SolluColors.warning.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_rounded,
                    size: 40,
                    color: SolluColors.warning,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Layar Kasir Terkunci',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: SolluColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  lockState.lockReason ??
                      'Masukkan PIN pribadi Anda untuk membuka kembali layar kasir.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: SolluColors.textMuted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: SolluColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: SolluColors.neutral),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sesi sebelumnya: $lastUserName',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: SolluColors.textDark,
                        ),
                      ),
                      if (activeShift != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Shift aktif #${activeShift.shiftNumber} • Mode: ${shiftMode.label}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: SolluColors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final loggedIn = await EmployeeLoginDialog.show(
                        context,
                        barrierDismissible: true,
                      );
                      if (loggedIn == true) {
                        ref.read(posLockProvider.notifier).unlock();
                      }
                    },
                    icon: const Icon(Icons.pin_rounded),
                    label: const Text(
                      'Buka dengan PIN Pribadi',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SolluColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Jangan pernah meminjamkan PIN kepada kasir lain.',
                  style: TextStyle(
                    fontSize: 11,
                    color: SolluColors.textMuted,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
          ),
        ),
      ),
    );
  }
}
