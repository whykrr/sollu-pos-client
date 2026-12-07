import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/enums/stock_conversion_enums.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/presentation/providers/stock_adjustment_providers.dart'
    show authorizeInventoryAction;
import 'package:sollu_pos_client/features/inventory_conversion/data/stock_conversion_pdf_service.dart';
import 'package:sollu_pos_client/features/inventory_conversion/domain/stock_conversion_models.dart';
import 'package:sollu_pos_client/features/inventory_conversion/presentation/providers/stock_conversion_providers.dart';

class _ReceiveLineDraft {
  final String itemId;
  final String sourceName;
  final double sourceQty;
  final String sourceUom;
  final String targetName;
  final String? targetCode;
  final double targetQty;
  final String targetUom;
  final TextEditingController qtyCtrl;
  final TextEditingController reasonCtrl;

  _ReceiveLineDraft({
    required this.itemId,
    required this.sourceName,
    required this.sourceQty,
    required this.sourceUom,
    required this.targetName,
    this.targetCode,
    required this.targetQty,
    required this.targetUom,
  }) : qtyCtrl = TextEditingController(
         text: StockConversionPdfService.formatQty(targetQty),
       ),
       reasonCtrl = TextEditingController();

  double get qtyReceived =>
      double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? 0.0;

  double get difference => (targetQty - qtyReceived).clamp(0.0, targetQty);

  void dispose() {
    qtyCtrl.dispose();
    reasonCtrl.dispose();
  }
}

/// Receipt confirmation modal for `waiting_receipt` conversions — 1:1 parity with `ConversionReceivePopUp.vue`.
class ConversionReceiveDialog extends ConsumerStatefulWidget {
  final StockConversionWithItems conversion;

  const ConversionReceiveDialog({super.key, required this.conversion});

  static Future<bool?> show(
    BuildContext context, {
    required StockConversionWithItems conversion,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ConversionReceiveDialog(conversion: conversion),
    );
  }

  @override
  ConsumerState<ConversionReceiveDialog> createState() =>
      _ConversionReceiveDialogState();
}

class _ConversionReceiveDialogState
    extends ConsumerState<ConversionReceiveDialog> {
  late final List<_ReceiveLineDraft> _lines;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _lines = widget.conversion.items
        .map(
          (i) => _ReceiveLineDraft(
            itemId: i.id,
            sourceName: i.sourceName,
            sourceQty: i.sourceQty,
            sourceUom: i.sourceUom,
            targetName: i.targetName,
            targetCode: i.targetCode,
            targetQty: i.targetQty,
            targetUom: i.targetUom,
          ),
        )
        .toList();
  }

  @override
  void dispose() {
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    for (final line in _lines) {
      if (line.qtyReceived < 0 || line.qtyReceived > line.targetQty + 0.0001) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Qty diterima untuk ${line.targetName} harus antara 0 dan ${StockConversionPdfService.formatQty(line.targetQty)}.',
            ),
            backgroundColor: SolluColors.danger,
          ),
        );
        return;
      }
    }

    final policy = ref.read(inventoryConversionPolicyProvider);
    final actorId = policy.activeEmployeeId;
    if (actorId == null || actorId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sesi kasir tidak valid.'),
          backgroundColor: SolluColors.danger,
        ),
      );
      return;
    }

    final needsPin = policy.needsSupervisorPinForReceive(widget.conversion.header);
    final auth = await authorizeInventoryAction(
      context,
      needsSupervisorPin: needsPin,
      actionTitle: 'Otorisasi Konfirmasi Penerimaan',
      requiredPermission: InventoryConversionPermissions.receive,
      excludeEmployeeId: policy.isBlockedBySelfReceiveSod(widget.conversion.header)
          ? actorId
          : null,
      allowOwnerBypass: policy.sodSettings.allowOwnerBypass,
    );
    if (!auth.authorized || !mounted) return;

    setState(() => _isSubmitting = true);

    final result = await ref
        .read(stockConversionRepositoryProvider)
        .receiveConversion(
          conversionId: widget.conversion.header.id,
          actorId: actorId,
          supervisorId: auth.supervisorId,
          supervisorPin: auth.supervisorPin,
          receivedItems: _lines
              .map(
                (l) => {
                  'id': l.itemId,
                  'qty_received': l.qtyReceived,
                  if (l.difference > 0.0001 &&
                      l.reasonCtrl.text.trim().isNotEmpty)
                    'difference_reason': l.reasonCtrl.text.trim(),
                },
              )
              .toList(),
        );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor: result.success ? SolluColors.success : SolluColors.danger,
      ),
    );

    if (result.success) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.conversion.header;

    return Dialog(
      backgroundColor: SolluColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 740, maxHeight: 640),
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Konfirmasi Penerimaan Barang',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: SolluColors.textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close, color: SolluColors.textMuted),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: SolluColors.border),

            // Content
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: SolluColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: SolluColors.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Nomor Dokumen',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: SolluColors.textMuted,
                                ),
                              ),
                              Text(
                                h.conversionNumber,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: SolluColors.textDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Rute Outlet',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: SolluColors.textMuted,
                                ),
                              ),
                              Text(
                                h.isCrossOutlet
                                    ? '${h.fromOutletName ?? '-'} → ${h.toOutletName ?? '-'}'
                                    : '${h.fromOutletName ?? '-'} (Dalam Outlet)',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: SolluColors.textDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final line in _lines) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: SolluColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: SolluColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      line.targetName,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                        color: SolluColors.textDark,
                                      ),
                                    ),
                                    Text(
                                      'Dari: ${line.sourceName} (${StockConversionPdfService.formatQty(line.sourceQty)} ${line.sourceUom}) • Target: ${StockConversionPdfService.formatQty(line.targetQty)} ${line.targetUom}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: SolluColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (line.difference > 0.0001)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF2F2),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: const Color(0xFFFECACA),
                                    ),
                                  ),
                                  child: Text(
                                    'Selisih -${StockConversionPdfService.formatQty(line.difference)}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: SolluColors.danger,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              SizedBox(
                                width: 150,
                                child: TextField(
                                  controller: line.qtyCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'[0-9.,]'),
                                    ),
                                  ],
                                  onChanged: (_) => setState(() {}),
                                  decoration: InputDecoration(
                                    labelText: 'Qty Diterima (${line.targetUom})',
                                    isDense: true,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: line.reasonCtrl,
                                  enabled: line.difference > 0.0001,
                                  decoration: InputDecoration(
                                    labelText: line.difference > 0.0001
                                        ? 'Alasan Selisih'
                                        : 'Sesuai target',
                                    hintText: 'Contoh: pecah/susut di jalan',
                                    isDense: true,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Footer
            const Divider(height: 1, color: SolluColors.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Row(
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
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_circle_outline, size: 16),
                    label: const Text('Konfirmasi Terima Barang'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SolluColors.success,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size(0, 38),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
