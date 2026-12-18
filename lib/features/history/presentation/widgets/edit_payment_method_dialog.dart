import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/core/utils/currency_input_formatter.dart';
import 'package:sollu_pos_client/core/utils/supervisor_auth_proof_helper.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/pos/data/transaction_repository.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/utils/payment_method_ux_helper.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/supervisor_challenge_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';

class _EditablePaymentLine {
  String paymentMethodId;
  final TextEditingController amountCtrl;
  final TextEditingController changeCtrl;
  final TextEditingController refCtrl;

  _EditablePaymentLine({
    required this.paymentMethodId,
    required double amount,
    required double changeAmount,
    String? reference,
  })  : amountCtrl = TextEditingController(
          text: amount > 0 ? CurrencyInputFormatter.format(amount.round()) : '',
        ),
        changeCtrl = TextEditingController(
          text: changeAmount > 0
              ? CurrencyInputFormatter.format(changeAmount.round())
              : '0',
        ),
        refCtrl = TextEditingController(text: reference ?? '');

  double get amount => _parseCurrency(amountCtrl.text);
  double get changeAmount => _parseCurrency(changeCtrl.text);

  static double _parseCurrency(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    return double.tryParse(digits) ?? 0.0;
  }

  void dispose() {
    amountCtrl.dispose();
    changeCtrl.dispose();
    refCtrl.dispose();
  }
}

/// Dialog koreksi metode pembayaran untuk transaksi selesai pada Shift Aktif (`open`).
/// Mendukung single & split payment, validasi referensi wajib, alasan koreksi wajib,
/// dan otorisasi Supervisor zero-plaintext HMAC bila `enable_supervisor_pin` aktif.
class EditPaymentMethodDialog extends ConsumerStatefulWidget {
  final String transactionId;

  const EditPaymentMethodDialog({
    super.key,
    required this.transactionId,
  });

  static Future<bool?> show(
    BuildContext context, {
    required String transactionId,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => EditPaymentMethodDialog(transactionId: transactionId),
    );
  }

  @override
  ConsumerState<EditPaymentMethodDialog> createState() =>
      _EditPaymentMethodDialogState();
}

class _EditPaymentMethodDialogState
    extends ConsumerState<EditPaymentMethodDialog> {
  static const List<String> _quickReasons = [
    'Salah klik Tunai / QRIS',
    'Pelanggan ganti metode bayar',
    'Salah pilih mesin EDC / Bank',
  ];

  final List<_EditablePaymentLine> _lines = [];
  final TextEditingController _reasonCtrl = TextEditingController();
  bool _initialized = false;
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    for (final line in _lines) {
      line.dispose();
    }
    _reasonCtrl.dispose();
    super.dispose();
  }

  void _initFromDetail(TransactionDetailData detail, List<PaymentMethod> methods) {
    if (_initialized || methods.isEmpty) return;
    _initialized = true;
    final defaultMethodId = methods.first.id;
    if (detail.payments.isEmpty) {
      _lines.add(
        _EditablePaymentLine(
          paymentMethodId: defaultMethodId,
          amount: detail.transaction.total,
          changeAmount: 0,
        ),
      );
    } else {
      for (final p in detail.payments) {
        final methodId = (p.paymentMethodId != null &&
                methods.any((m) => m.id == p.paymentMethodId))
            ? p.paymentMethodId!
            : defaultMethodId;
        _lines.add(
          _EditablePaymentLine(
            paymentMethodId: methodId,
            amount: p.amount,
            changeAmount: p.changeAmount,
            reference: p.paymentReference,
          ),
        );
      }
    }
  }

  PaymentMethod? _findMethod(List<PaymentMethod> methods, String id) {
    for (final m in methods) {
      if (m.id == id) return m;
    }
    return null;
  }

  double _computeNetTotal(List<PaymentMethod> methods) {
    double sum = 0.0;
    for (final line in _lines) {
      final pm = _findMethod(methods, line.paymentMethodId);
      final isCash = PaymentMethodUxHelper.isCashMethod(pm);
      final chg = isCash ? line.changeAmount : 0.0;
      sum += (line.amount - chg).clamp(0.0, line.amount);
    }
    return sum;
  }

  Future<void> _submit(
    TransactionDetailData detail,
    List<PaymentMethod> methods,
  ) async {
    setState(() => _error = null);
    final reason = _reasonCtrl.text.trim();
    if (reason.isEmpty) {
      setState(() => _error = 'Alasan koreksi wajib diisi.');
      return;
    }

    final expected = detail.transaction.total;
    final netSum = _computeNetTotal(methods);
    if ((netSum - expected).abs() > 0.01) {
      setState(
        () => _error =
            'Total pembayaran bersih (${CurrencyFormatter.format(netSum.round())}) '
            'harus sama dengan total transaksi (${CurrencyFormatter.format(expected.round())}).',
      );
      return;
    }

    for (final line in _lines) {
      final pm = _findMethod(methods, line.paymentMethodId);
      if (pm == null) {
        setState(() => _error = 'Metode pembayaran tidak valid.');
        return;
      }
      if (pm.referencePolicy.toLowerCase() == 'mandatory' &&
          line.refCtrl.text.trim().isEmpty) {
        setState(
          () => _error = 'Nomor referensi wajib diisi untuk ${pm.name}.',
        );
        return;
      }
    }

    final activeEmployee = ref.read(activeEmployeeProvider);
    final actorUserId = activeEmployee?['id']?.toString();
    final enableSupervisorPin = ref.read(enableSupervisorPinProvider);
    final isRoot = activeEmployee?.isRootUser ?? false;

    SupervisorAuthProof? supervisorProof;
    if (enableSupervisorPin && !isRoot) {
      final auth = await SupervisorChallengeDialog.authorize(
        context,
        actionTitle: 'Otorisasi Koreksi Metode Pembayaran',
        requiredPermission: 'transaction.validation_supervision',
        excludeEmployeeId: detail.transaction.cashierId,
        allowOwnerBypass: true,
        proofAction: 'transaction.payment_update',
        proofEntityId: detail.transaction.id,
      );
      if (!mounted) return;
      if (!auth.authorized) {
        setState(() => _error = 'Otorisasi supervisor dibatalkan atau ditolak.');
        return;
      }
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

    setState(() => _isSaving = true);
    try {
      final payloads = _lines.map((line) {
        final pm = _findMethod(methods, line.paymentMethodId)!;
        final isCash = PaymentMethodUxHelper.isCashMethod(pm);
        final hideRef = pm.referencePolicy.toLowerCase() == 'hidden';
        return (
          paymentMethodId: line.paymentMethodId,
          amount: line.amount,
          changeAmount: isCash ? line.changeAmount : 0.0,
          paymentReference: hideRef ? null : line.refCtrl.text.trim(),
        );
      }).toList();

      final result = await ref
          .read(transactionRepositoryProvider)
          .updateTransactionPayments(
            transactionId: detail.transaction.id,
            payments: payloads,
            reason: reason,
            actorUserId: actorUserId,
            supervisorProof: supervisorProof,
          );

      if (!mounted) return;
      if (result.success) {
        if (detail.transaction.shiftId != null) {
          ref.invalidate(shiftSummaryProvider(detail.transaction.shiftId!));
        }
        ref.invalidate(transactionDetailProvider(detail.transaction.id));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: SolluColors.success,
          ),
        );
        Navigator.of(context).pop(true);
      } else {
        setState(() {
          _error = result.message;
          _isSaving = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Gagal menyimpan perubahan: $e';
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(transactionDetailProvider(widget.transactionId));
    final methodsAsync = ref.watch(activePaymentMethodsProvider);
    final splitSettings = ref.watch(splitPaymentSettingsProvider);

    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: SolluColors.neutral),
      ),
      title: const Row(
        children: [
          Icon(Icons.swap_horiz_rounded, color: SolluColors.primary),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Ubah Metode Pembayaran',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: detailAsync.when(
          loading: () => const SizedBox(
            height: 120,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text('Gagal memuat transaksi: $e'),
          data: (detail) {
            if (detail == null) {
              return const Text('Data transaksi tidak ditemukan.');
            }
            return methodsAsync.when(
              loading: () => const SizedBox(
                height: 120,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text('Gagal memuat metode pembayaran: $e'),
              data: (methods) {
                _initFromDetail(detail, methods);
                final expected = detail.transaction.total;
                final netSum = _computeNetTotal(methods);
                final isMatched = (netSum - expected).abs() <= 0.01;
                final maxLines = splitSettings.canUseSplitTender
                    ? (splitSettings.maxPayments ?? 10)
                    : 1;

                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: SolluColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: SolluColors.border),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              detail.transaction.transactionNumber,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              CurrencyFormatter.format(expected.round()),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: SolluColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      ..._lines.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final line = entry.value;
                        final pm = _findMethod(methods, line.paymentMethodId);
                        final isCash = PaymentMethodUxHelper.isCashMethod(pm);
                        final refPolicy =
                            pm?.referencePolicy.toLowerCase() ?? 'optional';

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: SolluColors.neutral),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      initialValue: line.paymentMethodId,
                                      decoration: const InputDecoration(
                                        labelText: 'Metode Baru',
                                        isDense: true,
                                        border: OutlineInputBorder(),
                                      ),
                                      items: methods
                                          .map(
                                            (m) => DropdownMenuItem<String>(
                                              value: m.id,
                                              child: Text(m.name),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (val) {
                                        if (val == null) return;
                                        setState(() {
                                          line.paymentMethodId = val;
                                          final nextPm =
                                              _findMethod(methods, val);
                                          if (!PaymentMethodUxHelper.isCashMethod(
                                            nextPm,
                                          )) {
                                            line.changeCtrl.text = '0';
                                            if (_lines.length == 1) {
                                              line.amountCtrl.text =
                                                  CurrencyInputFormatter.format(
                                                expected.round(),
                                              );
                                            }
                                          }
                                        });
                                      },
                                    ),
                                  ),
                                  if (_lines.length > 1) ...[
                                    const SizedBox(width: 8),
                                    IconButton(
                                      tooltip: 'Hapus baris',
                                      onPressed: () {
                                        setState(() {
                                          line.dispose();
                                          _lines.removeAt(idx);
                                        });
                                      },
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: SolluColors.danger,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: line.amountCtrl,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [CurrencyInputFormatter()],
                                      onChanged: (_) => setState(() {}),
                                      decoration: const InputDecoration(
                                        labelText: 'Nominal (Rp)',
                                        isDense: true,
                                        border: OutlineInputBorder(),
                                      ),
                                    ),
                                  ),
                                  if (isCash) ...[
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: TextField(
                                        controller: line.changeCtrl,
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [
                                          CurrencyInputFormatter(),
                                        ],
                                        onChanged: (_) => setState(() {}),
                                        decoration: const InputDecoration(
                                          labelText: 'Kembalian (Rp)',
                                          isDense: true,
                                          border: OutlineInputBorder(),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (refPolicy != 'hidden') ...[
                                const SizedBox(height: 10),
                                TextField(
                                  controller: line.refCtrl,
                                  decoration: InputDecoration(
                                    labelText: refPolicy == 'mandatory'
                                        ? 'No. Referensi *'
                                        : 'No. Referensi (Opsional)',
                                    isDense: true,
                                    border: const OutlineInputBorder(),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      }),
                      if (_lines.length < maxLines)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () {
                              final rem = (expected - netSum).clamp(0.0, expected);
                              setState(() {
                                _lines.add(
                                  _EditablePaymentLine(
                                    paymentMethodId: methods.first.id,
                                    amount: rem,
                                    changeAmount: 0,
                                  ),
                                );
                              });
                            },
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('Tambah Metode (Split)'),
                          ),
                        ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Bersih:',
                            style: TextStyle(fontSize: 12, color: SolluColors.textMuted),
                          ),
                          Text(
                            CurrencyFormatter.format(netSum.round()),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: isMatched
                                  ? SolluColors.success
                                  : SolluColors.danger,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Alasan Koreksi *',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _quickReasons
                            .map(
                              (r) => ActionChip(
                                label: Text(r, style: const TextStyle(fontSize: 11)),
                                onPressed: () =>
                                    setState(() => _reasonCtrl.text = r),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _reasonCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          hintText: 'Tuliskan alasan perubahan metode pembayaran...',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: SolluColors.danger.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: SolluColors.danger.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            _error!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: SolluColors.danger,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _isSaving
              ? null
              : () {
                  final detail = detailAsync.asData?.value;
                  final methods = methodsAsync.asData?.value;
                  if (detail != null && methods != null && methods.isNotEmpty) {
                    _submit(detail, methods);
                  }
                },
          style: ElevatedButton.styleFrom(
            backgroundColor: SolluColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text(
                  'Simpan Perubahan',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
        ),
      ],
    );
  }
}
