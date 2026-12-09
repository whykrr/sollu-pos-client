import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/supervisor_challenge_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

/// Dialog untuk menangani ketersediaan stok minus dengan otorisasi supervisor SoD.
class PosStockSupervisorDialog extends StatelessWidget {
  final List<String> outOfStockItemNames;

  const PosStockSupervisorDialog({
    super.key,
    required this.outOfStockItemNames,
  });

  /// Helper untuk menampilkan dialog peringatan stok minus dan meminta otorisasi supervisor.
  /// Mengembalikan true jika diizinkan/diotorisasi supervisor, false jika dibatalkan.
  static Future<bool> show(
    BuildContext context, {
    required List<String> outOfStockItemNames,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PosStockSupervisorDialog(
        outOfStockItemNames: outOfStockItemNames,
      ),
    );
    return result ?? false;
  }

  /// Helper terpusat untuk pre-checkout stock guard.
  /// Mengembalikan true jika checkout aman dilanjutkan, false jika dibatalkan/ditolak.
  static Future<bool> checkAndAuthorizeIfNeeded(
    BuildContext context, {
    required WidgetRef ref,
    required List<dynamic> cart,
  }) async {
    final allowNegativeStock = ref.read(allowNegativeStockProvider);
    final enableSupervisorPin = ref.read(enableSupervisorPinProvider);
    if (allowNegativeStock || !enableSupervisorPin) {
      return true;
    }

    final posRepo = ref.read(posRepositoryProvider);
    final outOfStockItems = await posRepo.checkCartStockAvailability(cart);
    if (outOfStockItems.isEmpty) {
      return true;
    }

    if (!context.mounted) return false;
    return await show(
      context,
      outOfStockItemNames: outOfStockItems,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: SolluColors.warning.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                size: 44,
                color: SolluColors.warning,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Stok Tidak Cukup',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: SolluColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Sebagian item tidak memiliki stok fisik yang cukup. Penjualan membutuhkan otorisasi supervisor jika ingin melanjutkan (Bypass Stok Minus).',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: SolluColors.textMuted,
                height: 1.4,
              ),
            ),
            if (outOfStockItemNames.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                constraints: const BoxConstraints(maxHeight: 120),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: SolluColors.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: SolluColors.neutral),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: outOfStockItemNames.length,
                  separatorBuilder: (_, _) => const Divider(height: 8),
                  itemBuilder: (context, index) {
                    return Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          size: 16,
                          color: SolluColors.warning,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            outOfStockItemNames[index],
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: SolluColors.textDark,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SolluColors.textDark,
                      side: const BorderSide(color: SolluColors.neutral),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Batal',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      final challenge = await SupervisorChallengeDialog.authorize(
                        context,
                        actionTitle: 'Otorisasi Bypass Stok Minus',
                        requiredPermission: 'transaction.validation_supervision',
                      );

                      if (challenge.authorized && context.mounted) {
                        Navigator.of(context).pop(true);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SolluColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Otorisasi Supervisor',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
