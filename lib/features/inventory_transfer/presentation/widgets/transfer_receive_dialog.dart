import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/enums/stock_transfer_enums.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/presentation/providers/stock_adjustment_providers.dart'
    show authorizeInventoryAction;
import 'package:sollu_pos_client/features/inventory_transfer/data/stock_transfer_pdf_service.dart';
import 'package:sollu_pos_client/features/inventory_transfer/domain/stock_transfer_models.dart';
import 'package:sollu_pos_client/features/inventory_transfer/presentation/providers/stock_transfer_providers.dart';

class _ReceiveLine {
  final String itemId;
  final String name;
  final String? sku;
  final String uom;
  final double qtySent;
  final TextEditingController qtyCtrl;
  final TextEditingController reasonCtrl;

  _ReceiveLine({
    required this.itemId,
    required this.name,
    this.sku,
    required this.uom,
    required this.qtySent,
  }) : qtyCtrl = TextEditingController(
         text: StockTransferPdfService.formatQty(qtySent),
       ),
       reasonCtrl = TextEditingController();

  double get qtyReceived =>
      double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? 0.0;

  double get difference => (qtySent - qtyReceived).clamp(0.0, qtySent);

  void dispose() {
    qtyCtrl.dispose();
    reasonCtrl.dispose();
  }
}

/// Receipt confirmation modal for `in_transit` transfers — 1:1 parity with `TransferReceiveForm.vue`.
class TransferReceiveDialog extends ConsumerStatefulWidget {
  final StockTransferWithItems transfer;

  const TransferReceiveDialog({super.key, required this.transfer});

  static Future<bool?> show(
    BuildContext context, {
    required StockTransferWithItems transfer,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => TransferReceiveDialog(transfer: transfer),
    );
  }

  @override
  ConsumerState<TransferReceiveDialog> createState() =>
      _TransferReceiveDialogState();
}

class _TransferReceiveDialogState extends ConsumerState<TransferReceiveDialog> {
  late final List<_ReceiveLine> _lines;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _lines = widget.transfer.items
        .map(
          (i) => _ReceiveLine(
            itemId: i.id,
            name: i.name,
            sku: i.sku,
            uom: i.uom,
            qtySent: i.qty,
          ),
        )
        .toList();
  }

  @override
  void dispose() {
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    for (final l in _lines) {
      if (l.qtyReceived < 0 || l.qtyReceived > l.qtySent + 0.0001) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Qty diterima untuk ${l.name} harus antara 0 dan ${StockTransferPdfService.formatQty(l.qtySent)}.',
            ),
            backgroundColor: SolluColors.danger,
          ),
        );
        return;
      }
    }

    final policy = ref.read(inventoryTransferPolicyProvider);
    final auth = await authorizeInventoryAction(
      context,
      needsSupervisorPin: policy.needsSupervisorPinForReceive(
        widget.transfer.header,
      ),
      actionTitle: 'Otorisasi Penerimaan Mutasi Stok',
      requiredPermission: InventoryTransferPermissions.receive,
      excludeEmployeeId: policy.isBlockedBySelfReceiveSod(widget.transfer.header)
          ? policy.activeEmployeeId
          : null,
      allowOwnerBypass: policy.sodSettings.allowOwnerBypass,
    );
    if (!auth.authorized || !mounted) return;

    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString();
    if (actorId == null) return;

    setState(() => _isSubmitting = true);
    final res = await ref
        .read(stockTransferRepositoryProvider)
        .receiveTransfer(
          id: widget.transfer.header.id,
          actorId: actorId,
          supervisorId: auth.supervisorId,
          supervisorPin: auth.supervisorPin,
          items: _lines
              .map(
                (l) => (
                  itemId: l.itemId,
                  qtyReceived: l.qtyReceived,
                  differenceReason: l.difference > 0 ? l.reasonCtrl.text : null,
                ),
              )
              .toList(),
        );

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (res.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.message),
          backgroundColor: SolluColors.success,
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.message),
          backgroundColor: SolluColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalDiff = _lines.fold<double>(0.0, (s, l) => s + l.difference);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: SolluColors.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 740, maxHeight: 620),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Terima Barang Mutasi (${widget.transfer.header.transferNumber})',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: SolluColors.textDark,
                          ),
                        ),
                        Text(
                          'Dari: ${widget.transfer.header.fromOutletName ?? '-'}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: SolluColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ],
              ),
              if (totalDiff > 0) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Text(
                    'Perhatian: Terdapat selisih ${StockTransferPdfService.formatQty(totalDiff)} unit antara qty dikirim dan diterima fisik.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: SolluColors.textDark,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Expanded(
                child: ListView.separated(
                  itemCount: _lines.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, idx) {
                    final line = _lines[idx];
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: SolluColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: SolluColors.border),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      line.name,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      'Dikirim: ${StockTransferPdfService.formatQty(line.qtySent)} ${line.uom}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: SolluColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(
                                width: 125,
                                child: TextField(
                                  controller: line.qtyCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  onChanged: (_) => setState(() {}),
                                  decoration: InputDecoration(
                                    labelText: 'Qty Diterima',
                                    isDense: true,
                                    filled: true,
                                    fillColor: Colors.white,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              SizedBox(
                                width: 70,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Text(
                                      'Selisih',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: SolluColors.textMuted,
                                      ),
                                    ),
                                    Text(
                                      StockTransferPdfService.formatQty(
                                        line.difference,
                                      ),
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
                                        color: line.difference > 0
                                            ? SolluColors.danger
                                            : SolluColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (line.difference > 0) ...[
                            const SizedBox(height: 8),
                            TextField(
                              controller: line.reasonCtrl,
                              decoration: InputDecoration(
                                labelText: 'Alasan Selisih (Rusak/Hilang)',
                                isDense: true,
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(false),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _isSubmitting ? null : _submit,
                    icon: const Icon(Icons.check_circle_outline, size: 17),
                    label: Text(
                      _isSubmitting ? 'Menyimpan...' : 'Konfirmasi Penerimaan',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SolluColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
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
}
