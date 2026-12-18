import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/core/utils/currency_input_formatter.dart';
import 'package:sollu_pos_client/core/utils/supervisor_auth_proof_helper.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/supervisor_challenge_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/feature_gating_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/printer_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/widgets/shift_cash_log_history_list.dart';

/// Dialog Mutasi Kas Masuk & Kas Keluar (Cash Movement / Paid In & Paid Out)
/// Standar kasir ritel modern untuk penambahan modal, penukaran uang, pembayaran vendor, atau setor brankas.
class CashMovementDialog extends ConsumerStatefulWidget {
  const CashMovementDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => const CashMovementDialog(),
    );
  }

  @override
  ConsumerState<CashMovementDialog> createState() => _CashMovementDialogState();
}

class _CashMovementDialogState extends ConsumerState<CashMovementDialog> {
  int _activeTab = 0; // 0: Catat Mutasi, 1: Riwayat Shift
  String _type = 'cash_in'; // 'cash_in' | 'cash_out'
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _addQuickAmount(double amount) {
    final current = CurrencyInputFormatter.parse(_amountController.text);
    final next = current + amount;
    setState(() {
      _amountController.text = CurrencyInputFormatter.format(next.toInt());
    });
  }

  Future<void> _submit() async {
    final amount = CurrencyInputFormatter.parse(_amountController.text);
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan nominal kas yang valid (lebih dari Rp 0)'),
          backgroundColor: SolluColors.danger,
        ),
      );
      return;
    }

    final activeShift = await ref.read(shiftRepositoryProvider).getActiveShift();
    if (!mounted) return;
    if (activeShift == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Shift kasir belum aktif! Buka shift terlebih dahulu.'),
          backgroundColor: SolluColors.danger,
        ),
      );
      return;
    }

    final logId = const Uuid().v4();
    String? supervisorName;
    SupervisorAuthProof? supervisorProof;

    // Supervisor Authorization Guard untuk Kas Keluar (Paid Out) berdasarkan pengaturan Cloud
    final featureGating = ref.read(featureGatingProvider);
    final enableSupervisorPin = ref.read(enableSupervisorPinProvider);
    if (_type == 'cash_out' && enableSupervisorPin) {
      final auth = await SupervisorChallengeDialog.authorize(
        context,
        actionTitle: 'Otorisasi Kas Keluar (Paid Out)',
        requiredPermission: 'shift.cash_movement',
        proofAction: 'shift.cash_log',
        proofEntityId: logId,
      );

      if (!mounted) return;
      if (!auth.authorized) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Kas keluar dibatalkan: Otorisasi supervisor ditolak.'),
            backgroundColor: SolluColors.warning,
          ),
        );
        return;
      }
      supervisorName = auth.supervisorName;
      if (auth.supervisorId != null &&
          auth.authorizedAt != null &&
          auth.authProof != null) {
        supervisorProof = SupervisorAuthProof(
          supervisorId: auth.supervisorId!,
          supervisorName: auth.supervisorName,
          authorizedAtIso: auth.authorizedAt!,
          authProof: auth.authProof!,
        );
      }
    }

    setState(() => _isLoading = true);

    try {
      final activeEmployee = ref.read(activeEmployeeProvider);
      final noteText = _noteController.text.trim();
      final fullNote = supervisorName != null
          ? (noteText.isNotEmpty ? '$noteText (Spv: $supervisorName)' : 'Otorisasi: $supervisorName')
          : (noteText.isNotEmpty ? noteText : null);

      await ref.read(shiftRepositoryProvider).addCashLog(
            id: logId,
            shiftId: activeShift.id,
            type: _type,
            amount: amount,
            note: fullNote,
            actorUserId: activeEmployee?['id']?.toString(),
            supervisorProof: supervisorProof,
          );
      ref.invalidate(shiftSummaryProvider(activeShift.id));

      // Pemicu hardware: buka laci kasir jika fitur cash drawer aktif
      if (featureGating.canUseCashDrawer()) {
        openCashDrawerAction(ref: ref);
      }

      // Cetak slip bukti kas termal
      final cashierName = activeEmployee?['name']?.toString() ?? 'Kasir';

      printCashMovementSlipAction(
        ref: ref,
        shiftId: activeShift.id,
        type: _type,
        amount: amount,
        note: fullNote,
        cashierName: cashierName,
        supervisorName: supervisorName,
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _type == 'cash_in'
                  ? 'Kas masuk sebesar ${CurrencyFormatter.format(amount.toInt())} berhasil dicatat'
                  : 'Kas keluar sebesar ${CurrencyFormatter.format(amount.toInt())} berhasil dicatat',
            ),
            backgroundColor: SolluColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mencatat mutasi kas: $e'),
            backgroundColor: SolluColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeShift = ref.watch(activeShiftProvider).asData?.value;
    final historyCount = activeShift != null
        ? (ref.watch(shiftSummaryProvider(activeShift.id)).asData?.value.cashLogs.length ?? 0)
        : 0;

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final isAlt = HardwareKeyboard.instance.isAltPressed;
        if (isAlt && (event.logicalKey == LogicalKeyboardKey.digit1 || event.logicalKey == LogicalKeyboardKey.numpad1)) {
          setState(() => _type = 'cash_in');
          return KeyEventResult.handled;
        }
        if (isAlt && (event.logicalKey == LogicalKeyboardKey.digit2 || event.logicalKey == LogicalKeyboardKey.numpad2)) {
          setState(() => _type = 'cash_out');
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.escape) {
          Navigator.of(context).pop();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: SolluColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.point_of_sale_outlined,
                              color: SolluColors.primary,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Mutasi Kas Laci (Ctrl+M)',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: SolluColors.textDark,
                                  ),
                                ),
                                Text(
                                  'Pencatatan uang masuk & keluar kasir',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: SolluColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: const Icon(Icons.close, color: SolluColors.textMuted),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Tab Switcher: Catat Mutasi vs Riwayat Shift
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: SolluColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: SolluColors.neutral),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          key: const Key('cash_movement_tab_form'),
                          onTap: () => setState(() => _activeTab = 0),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _activeTab == 0 ? Colors.white : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Catat Mutasi',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: _activeTab == 0 ? SolluColors.primary : SolluColors.textMuted,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: InkWell(
                          key: const Key('cash_movement_tab_history'),
                          onTap: () => setState(() => _activeTab = 1),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _activeTab == 1 ? Colors.white : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              historyCount > 0 ? 'Riwayat Shift ($historyCount)' : 'Riwayat Shift',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: _activeTab == 1 ? SolluColors.primary : SolluColors.textMuted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                if (_activeTab == 1) ...[
                  if (activeShift == null)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Text(
                        'Shift kasir belum aktif.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: SolluColors.textMuted),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 360),
                      child: ShiftCashLogHistoryList(shiftId: activeShift.id),
                    ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Tutup (Esc)'),
                    ),
                  ),
                ] else ...[
                // Type Toggle (Kas Masuk vs Kas Keluar)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: SolluColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: SolluColors.neutral),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(() => _type = 'cash_in'),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _type == 'cash_in' ? Colors.white : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: _type == 'cash_in'
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.05),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.arrow_downward,
                                  size: 15,
                                  color: _type == 'cash_in' ? SolluColors.success : SolluColors.textMuted,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    'Kas Masuk (+)',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color: _type == 'cash_in' ? SolluColors.success : SolluColors.textMuted,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(() => _type = 'cash_out'),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _type == 'cash_out' ? Colors.white : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: _type == 'cash_out'
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.05),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.arrow_upward,
                                  size: 15,
                                  color: _type == 'cash_out' ? SolluColors.danger : SolluColors.textMuted,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    'Kas Keluar (-)',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color: _type == 'cash_out' ? SolluColors.danger : SolluColors.textMuted,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Nominal Input
                const Text(
                  'Nominal Kas',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: SolluColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _amountController,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [CurrencyInputFormatter()],
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _type == 'cash_in' ? SolluColors.success : SolluColors.danger,
                  ),
                  decoration: InputDecoration(
                    prefixText: 'Rp ',
                    hintText: '0',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 10),

                // Quick Presets (+20k, +50k, +100k, +500k)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildPresetChip('+Rp 20.000', 20000),
                    _buildPresetChip('+Rp 50.000', 50000),
                    _buildPresetChip('+Rp 100.000', 100000),
                    _buildPresetChip('+Rp 500.000', 500000),
                  ],
                ),
                const SizedBox(height: 16),

                // Note Input
                const Text(
                  'Keterangan / Alasan (Opsional)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: SolluColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _noteController,
                  decoration: InputDecoration(
                    hintText: _type == 'cash_in'
                        ? 'Contoh: Tambahan modal receh, tukar uang'
                        : 'Contoh: Beli es batu, galon, bayar sampah, setor brankas',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 24),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: SolluColors.neutral),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: const Text('Batal (Esc)'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: _type == 'cash_in' ? SolluColors.primary : SolluColors.danger,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : Text(
                                _type == 'cash_in' ? 'Simpan Kas Masuk (Enter)' : 'Simpan Kas Keluar (Enter)',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
                  ],
                ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPresetChip(String label, double amount) {
    return InkWell(
      onTap: () => _addQuickAmount(amount),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: SolluColors.background,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: SolluColors.neutral),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: SolluColors.textDark,
          ),
        ),
      ),
    );
  }
}
