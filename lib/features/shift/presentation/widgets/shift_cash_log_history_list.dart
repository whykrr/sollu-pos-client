import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/core/utils/currency_input_formatter.dart';
import 'package:sollu_pos_client/core/utils/supervisor_auth_proof_helper.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/supervisor_challenge_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';

/// Daftar riwayat mutasi kas pada shift aktif dengan dukungan Edit & Hapus
/// serta otorisasi supervisor opsional mengikuti pengaturan Cloud.
class ShiftCashLogHistoryList extends ConsumerWidget {
  final String shiftId;

  const ShiftCashLogHistoryList({
    super.key,
    required this.shiftId,
  });

  Future<({bool authorized, SupervisorAuthProof? proof})> _authorizeIfNeeded(
    BuildContext context,
    WidgetRef ref, {
    required String actionTitle,
    required String proofAction,
    required String logId,
  }) async {
    final enableSupervisorPin = ref.read(enableSupervisorPinProvider);
    if (!enableSupervisorPin) return (authorized: true, proof: null);

    final auth = await SupervisorChallengeDialog.authorize(
      context,
      actionTitle: actionTitle,
      requiredPermission: 'shift.cash_movement',
      proofAction: proofAction,
      proofEntityId: logId,
    );
    if (!context.mounted) return (authorized: false, proof: null);
    if (!auth.authorized) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aksi dibatalkan: Otorisasi supervisor ditolak.'),
          backgroundColor: SolluColors.warning,
        ),
      );
      return (authorized: false, proof: null);
    }
    SupervisorAuthProof? proof;
    if (auth.supervisorId != null &&
        auth.authorizedAt != null &&
        auth.authProof != null) {
      proof = SupervisorAuthProof(
        supervisorId: auth.supervisorId!,
        supervisorName: auth.supervisorName,
        authorizedAtIso: auth.authorizedAt!,
        authProof: auth.authProof!,
      );
    }
    return (authorized: true, proof: proof);
  }

  Future<void> _handleEdit(
    BuildContext context,
    WidgetRef ref,
    ShiftCashLog log,
  ) async {
    final authResult = await _authorizeIfNeeded(
      context,
      ref,
      actionTitle: 'Otorisasi Edit Mutasi Kas',
      proofAction: 'shift.cash_log.update',
      logId: log.id,
    );
    if (!authResult.authorized || !context.mounted) return;

    final updated = await showDialog<({String type, double amount, String? note})>(
      context: context,
      builder: (_) => _EditCashLogDialog(log: log),
    );
    if (updated == null || !context.mounted) return;

    try {
      final activeEmployee = ref.read(activeEmployeeProvider);
      await ref.read(shiftRepositoryProvider).updateCashLog(
            logId: log.id,
            shiftId: shiftId,
            type: updated.type,
            amount: updated.amount,
            note: updated.note,
            actorUserId: activeEmployee?['id']?.toString(),
            supervisorProof: authResult.proof,
          );
      ref.invalidate(shiftSummaryProvider(shiftId));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Catatan kas berhasil diperbarui'),
            backgroundColor: SolluColors.success,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memperbarui catatan kas: $e'),
            backgroundColor: SolluColors.danger,
          ),
        );
      }
    }
  }

  Future<void> _handleDelete(
    BuildContext context,
    WidgetRef ref,
    ShiftCashLog log,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Catatan Kas?'),
        content: Text(
          'Hapus ${log.type == 'cash_in' ? 'Kas Masuk' : 'Kas Keluar'} sebesar '
          '${CurrencyFormatter.format(log.amount.toInt())}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: SolluColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final authResult = await _authorizeIfNeeded(
      context,
      ref,
      actionTitle: 'Otorisasi Hapus Mutasi Kas',
      proofAction: 'shift.cash_log.delete',
      logId: log.id,
    );
    if (!authResult.authorized || !context.mounted) return;

    try {
      final activeEmployee = ref.read(activeEmployeeProvider);
      await ref.read(shiftRepositoryProvider).deleteCashLog(
            logId: log.id,
            shiftId: shiftId,
            actorUserId: activeEmployee?['id']?.toString(),
            supervisorProof: authResult.proof,
          );
      ref.invalidate(shiftSummaryProvider(shiftId));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Catatan kas berhasil dihapus'),
            backgroundColor: SolluColors.success,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menghapus catatan kas: $e'),
            backgroundColor: SolluColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(shiftSummaryProvider(shiftId));

    return summaryAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Text(
          'Gagal memuat riwayat kas: $err',
          style: const TextStyle(color: SolluColors.danger, fontSize: 13),
        ),
      ),
      data: (summary) {
        final logs = summary.cashLogs;
        if (logs.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.inbox_outlined,
                  size: 36,
                  color: SolluColors.textMuted,
                ),
                SizedBox(height: 8),
                Text(
                  'Belum ada catatan kas masuk atau keluar pada shift ini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: SolluColors.textMuted,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          itemCount: logs.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final log = logs[index];
            final isCashIn = log.type == 'cash_in';
            final accentColor =
                isCashIn ? SolluColors.success : SolluColors.danger;
            final timeStr =
                DateFormat('dd/MM HH:mm').format(log.createdAt.toLocal());
            final trimmedNote = log.note?.trim();

            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: SolluColors.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: SolluColors.neutral),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      isCashIn
                          ? Icons.arrow_downward_rounded
                          : Icons.arrow_upward_rounded,
                      size: 16,
                      color: accentColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              isCashIn ? 'Kas Masuk' : 'Kas Keluar',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: accentColor,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                timeStr,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: SolluColors.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          (trimmedNote != null && trimmedNote.isNotEmpty)
                              ? trimmedNote
                              : 'Tanpa keterangan',
                          style: TextStyle(
                            fontSize: 12,
                            color: (trimmedNote != null &&
                                    trimmedNote.isNotEmpty)
                                ? SolluColors.textDark
                                : SolluColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${isCashIn ? '+' : '-'}${CurrencyFormatter.format(log.amount.toInt())}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: accentColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            key: Key('edit_cash_log_${log.id}'),
                            tooltip: 'Edit',
                            onPressed: () => _handleEdit(context, ref, log),
                            icon: const Icon(
                              Icons.edit_outlined,
                              size: 16,
                              color: SolluColors.primary,
                            ),
                            padding: const EdgeInsets.all(4),
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 28,
                            ),
                          ),
                          IconButton(
                            key: Key('delete_cash_log_${log.id}'),
                            tooltip: 'Hapus',
                            onPressed: () => _handleDelete(context, ref, log),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 16,
                              color: SolluColors.danger,
                            ),
                            padding: const EdgeInsets.all(4),
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 28,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _EditCashLogDialog extends StatefulWidget {
  final ShiftCashLog log;

  const _EditCashLogDialog({required this.log});

  @override
  State<_EditCashLogDialog> createState() => _EditCashLogDialogState();
}

class _EditCashLogDialogState extends State<_EditCashLogDialog> {
  late String _type;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _type = widget.log.type;
    _amountController = TextEditingController(
      text: CurrencyInputFormatter.format(widget.log.amount.toInt()),
    );
    _noteController = TextEditingController(text: widget.log.note ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _save() {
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
    final note = _noteController.text.trim();
    Navigator.of(context).pop((
      type: _type,
      amount: amount,
      note: note.isNotEmpty ? note : null,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          Navigator.of(context).pop();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: AlertDialog(
        title: const Text('Edit Catatan Kas'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'cash_in', label: Text('Kas Masuk (+)')),
                  ButtonSegment(
                    value: 'cash_out',
                    label: Text('Kas Keluar (-)'),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (val) => setState(() => _type = val.first),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _amountController,
                autofocus: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [CurrencyInputFormatter()],
                decoration: const InputDecoration(
                  labelText: 'Nominal Kas',
                  prefixText: 'Rp ',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: 'Keterangan (Opsional)',
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (_) => _save(),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Batal (Esc)'),
          ),
          ElevatedButton(
            onPressed: _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: SolluColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Simpan (Enter)'),
          ),
        ],
      ),
    );
  }
}
