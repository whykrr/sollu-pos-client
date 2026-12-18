import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/supervisor_auth_proof_helper.dart';
import 'package:sollu_pos_client/features/auth/presentation/widgets/employee_login_dialog.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/supervisor_challenge_dialog.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/widgets/shift_dialogs.dart';

/// Strict Lock Gate untuk mode `Dedicated Shift`:
/// Jika shift aktif di perangkat milik Kasir A dan yang sedang masuk adalah Kasir B,
/// layar kasir dikunci hingga Kasir A menutup shift atau Supervisor melakukan Tutup Paksa.
class DedicatedShiftLockOverlay extends ConsumerWidget {
  final Shift activeShift;
  final String? activeEmployeeName;

  const DedicatedShiftLockOverlay({
    super.key,
    required this.activeShift,
    this.activeEmployeeName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ownerNameAsync = ref.watch(cashierNameProvider(activeShift.userId));
    final ownerName = ownerNameAsync.asData?.value ?? 'Kasir Sebelumnya';

    return Scaffold(
      backgroundColor: SolluColors.background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            width: 500,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: SolluColors.neutral),
            ),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: SolluColors.danger.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_off_outlined,
                  size: 44,
                  color: SolluColors.danger,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Mode Dedicated Shift Aktif',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: SolluColors.textDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Shift #${activeShift.shiftNumber} milik $ownerName masih terbuka di perangkat ini. '
                'Pada mode Dedicated Shift, Anda (${activeEmployeeName ?? 'Kasir lain'}) tidak dapat bertransaksi '
                'sebelum shift tersebut ditutup.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: SolluColors.textMuted,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final switched = await EmployeeLoginDialog.show(
                      context,
                      preselectedEmployeeId: activeShift.userId,
                    );
                    if (switched == true && context.mounted) {
                      CloseShiftDialog.show(context);
                    }
                  },
                  icon: const Icon(Icons.switch_account_rounded),
                  label: Text(
                    'Masuk sebagai $ownerName untuk Tutup Shift',
                    style: const TextStyle(fontWeight: FontWeight.bold),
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
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final auth = await SupervisorChallengeDialog.authorize(
                      context,
                      actionTitle: 'Otorisasi Tutup Paksa Shift #${activeShift.shiftNumber}',
                      requiredPermission: 'transaction.validation_supervision',
                      excludeEmployeeId: activeShift.userId,
                      allowOwnerBypass: true,
                      proofAction: 'shift.force_close',
                      proofEntityId: activeShift.id,
                    );
                    if (!auth.authorized || !context.mounted) return;

                    final reason = await _promptForceCloseReason(context);
                    if (reason == null || !context.mounted) return;

                    final proof = (auth.supervisorId != null &&
                            auth.authorizedAt != null &&
                            auth.authProof != null)
                        ? SupervisorAuthProof(
                            supervisorId: auth.supervisorId!,
                            supervisorName: auth.supervisorName,
                            authorizedAtIso: auth.authorizedAt!,
                            authProof: auth.authProof!,
                          )
                        : null;

                    CloseShiftDialog.show(
                      context,
                      isForceClose: true,
                      forceClosedReason: reason,
                      supervisorProof: proof,
                    );
                  },
                  icon: const Icon(Icons.admin_panel_settings_outlined),
                  label: const Text(
                    'Tutup Paksa Shift (PIN Supervisor)',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SolluColors.danger,
                    side: BorderSide(color: SolluColors.danger.withValues(alpha: 0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => context.go('/dashboard'),
                child: const Text('Kembali ke Dashboard (Akses Non-POS)'),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Future<String?> _promptForceCloseReason(BuildContext context) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Alasan Tutup Paksa Shift'),
        content: SizedBox(
          width: 380,
          child: TextField(
            controller: controller,
            autofocus: true,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Contoh: Kasir sebelumnya mendadak pulang tanpa tutup shift',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.length < 3) return;
              Navigator.of(ctx).pop(text);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: SolluColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Lanjut Tutup Shift'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }
}
