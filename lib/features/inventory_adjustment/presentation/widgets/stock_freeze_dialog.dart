import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/enums/stock_adjustment_enums.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/presentation/providers/stock_adjustment_providers.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

/// Manage Outlet Stock Freeze dialog — parity with `FreezeStockPopUp.vue` scoped to paired outlet.
class StockFreezeDialog extends ConsumerStatefulWidget {
  const StockFreezeDialog({super.key});

  static Future<bool?> show(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const StockFreezeDialog(),
    );
  }

  @override
  ConsumerState<StockFreezeDialog> createState() => _StockFreezeDialogState();
}

class _StockFreezeDialogState extends ConsumerState<StockFreezeDialog> {
  bool _isProcessing = false;

  Future<void> _handleToggle(bool nextFreeze) async {
    final outletName =
        ref.read(outletProfileProvider)?['name']?.toString() ?? 'Outlet ini';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          nextFreeze ? 'Konfirmasi Pembekuan' : 'Konfirmasi Pencairan',
        ),
        content: Text(
          nextFreeze
              ? 'Apakah Anda yakin ingin membekukan stok pada outlet $outletName? Penyesuaian stok akan diblokir hingga dicairkan kembali.'
              : 'Apakah Anda yakin ingin mencairkan stok pada outlet $outletName?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: nextFreeze
                  ? SolluColors.danger
                  : SolluColors.success,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            child: const Text('Ya, Lanjutkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final policy = ref.read(inventoryAdjustmentPolicyProvider);
    final auth = await authorizeInventoryAction(
      context,
      needsSupervisorPin: policy.needsSupervisorPinForFreeze,
      actionTitle: nextFreeze ? 'Bekukan Stok Outlet' : 'Cairkan Stok Outlet',
      requiredPermission: InventoryAdjustmentPermissions.validate,
    );
    if (!auth.authorized || !mounted) return;

    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString() ?? '';
    setState(() => _isProcessing = true);
    final res = await ref
        .read(stockAdjustmentRepositoryProvider)
        .toggleStockFreeze(
          freeze: nextFreeze,
          actorId: actorId,
          supervisorId: auth.supervisorId,
          supervisorPin: auth.supervisorPin,
        );
    if (!mounted) return;
    setState(() => _isProcessing = false);

    ref.invalidate(outletProfileProvider);
    ref.invalidate(outletSettingsProvider);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? SolluColors.success : SolluColors.danger,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isFrozen = ref.watch(isStockFrozenProvider);
    final outletName =
        ref.watch(outletProfileProvider)?['name']?.toString() ?? 'Outlet Aktif';

    return Dialog(
      backgroundColor: SolluColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Kelola Pembekuan Stok',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: SolluColors.textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: 20),
                    color: SolluColors.textMuted,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Pembekuan stok akan memblokir fitur penyesuaian stok pada outlet ini hingga stok dicairkan kembali.',
                style: TextStyle(fontSize: 12.5, color: SolluColors.textMuted),
              ),
              const SizedBox(height: 14),
              if (isFrozen) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: SolluColors.warning,
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Stok outlet saat ini sedang dibekukan. Transaksi penyesuaian stok tidak dapat dilakukan hingga dicairkan.',
                          style: TextStyle(
                            fontSize: 12,
                            color: SolluColors.textDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isFrozen
                      ? const Color(0xFFFEF2F2)
                      : SolluColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isFrozen
                        ? const Color(0xFFFECACA)
                        : SolluColors.border,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            outletName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: SolluColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                isFrozen
                                    ? Icons.lock_outline
                                    : Icons.lock_open_outlined,
                                size: 14,
                                color: isFrozen
                                    ? SolluColors.danger
                                    : SolluColors.success,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isFrozen ? 'Stok Dibekukan' : 'Stok Cair',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isFrozen
                                      ? SolluColors.danger
                                      : SolluColors.success,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (_isProcessing)
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      Switch.adaptive(
                        value: isFrozen,
                        activeTrackColor: SolluColors.danger,
                        onChanged: _handleToggle,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
