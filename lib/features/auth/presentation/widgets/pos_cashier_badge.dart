import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/enums/pos_shift_mode.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/pos_idle_lock_provider.dart';
import 'package:sollu_pos_client/features/auth/presentation/widgets/employee_login_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

/// Badge identitas kasir aktif untuk header POS (Fast Retail & Visual Touch).
/// Menyediakan aksi 1-klik "Ganti Kasir" & "Kunci Layar (Ctrl+L)" tanpa menutup shift/cart.
class PosCashierBadge extends ConsumerWidget {
  final bool compact;
  final bool showLockButton;

  const PosCashierBadge({
    super.key,
    this.compact = false,
    this.showLockButton = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeEmployee = ref.watch(activeEmployeeProvider);
    final shiftMode = ref.watch(shiftModeProvider);
    final name = activeEmployee?['name']?.toString().trim() ?? 'Pilih Kasir';
    final initials = name.isNotEmpty
        ? name
            .split(RegExp(r'\s+'))
            .where((part) => part.isNotEmpty)
            .take(2)
            .map((part) => part[0].toUpperCase())
            .join()
        : '?';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PopupMenuButton<String>(
          tooltip: 'Kasir Aktif: $name (${shiftMode.label})',
          offset: const Offset(0, 42),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: SolluColors.neutral),
          ),
          onSelected: (value) {
            if (value == 'switch') {
              EmployeeLoginDialog.show(context);
            } else if (value == 'lock') {
              ref.read(posLockProvider.notifier).lock();
            }
          },
          itemBuilder: (ctx) => [
            PopupMenuItem<String>(
              enabled: false,
              height: 44,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: SolluColors.textDark,
                    ),
                  ),
                  Text(
                    'Mode: ${shiftMode.label}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: SolluColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const PopupMenuDivider(height: 8),
            const PopupMenuItem<String>(
              value: 'switch',
              child: Row(
                children: [
                  Icon(Icons.switch_account_rounded, size: 18, color: SolluColors.primary),
                  SizedBox(width: 8),
                  Text('Ganti Kasir (PIN)', style: TextStyle(fontSize: 13)),
                ],
              ),
            ),
            const PopupMenuItem<String>(
              value: 'lock',
              child: Row(
                children: [
                  Icon(Icons.lock_outline_rounded, size: 18, color: SolluColors.warning),
                  SizedBox(width: 8),
                  Text('Kunci Layar (Ctrl+L)', style: TextStyle(fontSize: 13)),
                ],
              ),
            ),
          ],
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: shiftMode == PosShiftMode.dedicated
                    ? SolluColors.primary.withValues(alpha: 0.35)
                    : SolluColors.neutral,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 11,
                  backgroundColor: SolluColors.primary.withValues(alpha: 0.12),
                  child: Text(
                    initials,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: SolluColors.primary,
                    ),
                  ),
                ),
                if (!compact) ...[
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 110),
                    child: Text(
                      name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: SolluColors.textDark,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 4),
                const Icon(
                  Icons.arrow_drop_down_rounded,
                  size: 18,
                  color: SolluColors.textMuted,
                ),
              ],
            ),
          ),
        ),
        if (showLockButton) ...[
          const SizedBox(width: 6),
          Tooltip(
            message: 'Kunci Layar Kasir (Ctrl+L)',
            child: InkWell(
              onTap: () => ref.read(posLockProvider.notifier).lock(),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 36,
                width: 36,
                decoration: BoxDecoration(
                  color: SolluColors.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: SolluColors.warning.withValues(alpha: 0.35),
                  ),
                ),
                child: const Icon(
                  Icons.lock_outline_rounded,
                  size: 18,
                  color: SolluColors.warning,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
