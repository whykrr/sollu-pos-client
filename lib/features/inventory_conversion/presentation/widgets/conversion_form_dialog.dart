import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/enums/stock_conversion_enums.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_search.dart';
import 'package:sollu_pos_client/features/inventory_conversion/data/stock_conversion_pdf_service.dart';
import 'package:sollu_pos_client/features/inventory_conversion/domain/stock_conversion_models.dart';
import 'package:sollu_pos_client/features/inventory_conversion/presentation/providers/stock_conversion_providers.dart';
import 'package:sollu_pos_client/features/inventory_conversion/presentation/widgets/conversion_item_picker_dialog.dart';

class _FormRowControllers {
  final ConversionFormLineItem model;
  final TextEditingController sourceQtyCtrl;
  final TextEditingController targetQtyCtrl;
  final TextEditingController notesCtrl;
  double? lockedRatio; // ratio = target / source when template selected

  _FormRowControllers(this.model)
    : sourceQtyCtrl = TextEditingController(
        text: StockConversionPdfService.formatQty(model.sourceQty),
      ),
      targetQtyCtrl = TextEditingController(
        text: StockConversionPdfService.formatQty(model.targetQty),
      ),
      notesCtrl = TextEditingController(text: model.notes);

  void syncFromModel() {
    sourceQtyCtrl.text = StockConversionPdfService.formatQty(model.sourceQty);
    targetQtyCtrl.text = StockConversionPdfService.formatQty(model.targetQty);
    notesCtrl.text = model.notes;
  }

  void dispose() {
    sourceQtyCtrl.dispose();
    targetQtyCtrl.dispose();
    notesCtrl.dispose();
  }
}

/// Create / Edit Draft Stock Conversion modal — 1:1 parity with `ConversionFormPopUp.vue`.
class ConversionFormDialog extends ConsumerStatefulWidget {
  final StockConversionWithItems? existing;

  const ConversionFormDialog({super.key, this.existing});

  static Future<bool?> show(
    BuildContext context, {
    StockConversionWithItems? existing,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ConversionFormDialog(existing: existing),
    );
  }

  @override
  ConsumerState<ConversionFormDialog> createState() =>
      _ConversionFormDialogState();
}

class _ConversionFormDialogState extends ConsumerState<ConversionFormDialog> {
  final TextEditingController _notesCtrl = TextEditingController();
  final List<_FormRowControllers> _rows = [];

  bool _isCrossOutlet = false;
  String? _toOutletId;
  List<DestinationOutletModel> _destinationOutlets = const [];
  bool _allowCrossOutletFromServer = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _notesCtrl.text = e.header.notes ?? '';
      _isCrossOutlet = e.header.isCrossOutlet;
      _toOutletId = e.header.isCrossOutlet ? e.header.toOutletId : null;
      for (final item in e.items) {
        final line = ConversionFormLineItem(
          templateId: item.templateId,
          sourceInventoryItemId: item.sourceInventoryItemId,
          sourceName: item.sourceName,
          sourceCode: item.sourceCode,
          sourceBarcode: item.sourceBarcode,
          sourceUom: item.sourceUom,
          currentSourceStock: item.currentSourceStock ?? 0.0,
          sourceAverageCost: item.currentSourceCost ?? item.sourceUnitCost,
          targetInventoryItemId: item.targetInventoryItemId,
          targetName: item.targetName,
          targetCode: item.targetCode,
          targetBarcode: item.targetBarcode,
          targetUom: item.targetUom,
          currentTargetStock: item.currentTargetStock ?? 0.0,
          sourceQty: item.sourceQty,
          targetQty: item.targetQty,
          notes: item.notes ?? '',
        );
        _rows.add(_FormRowControllers(line));
      }
    }
    if (_rows.isEmpty) {
      _rows.add(_FormRowControllers(ConversionFormLineItem()));
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadDestinationOutlets();
    });
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> _loadDestinationOutlets() async {
    final policy = ref.read(inventoryConversionPolicyProvider);
    if (!policy.conversionSettings.allowCrossOutlet) return;

    final actorId = policy.activeEmployeeId;
    final res = await ref
        .read(stockConversionRepositoryProvider)
        .fetchDestinationOutlets(actorId: actorId);

    if (!mounted) return;
    setState(() {
      _allowCrossOutletFromServer = res.allowCrossOutlet;
      _destinationOutlets = res.outlets;
      if (_isCrossOutlet &&
          _toOutletId != null &&
          !_destinationOutlets.any((o) => o.id == _toOutletId)) {
        _toOutletId =
            _destinationOutlets.isNotEmpty ? _destinationOutlets.first.id : null;
      }
    });
  }

  void _addRow() {
    setState(() {
      _rows.add(_FormRowControllers(ConversionFormLineItem()));
    });
  }

  void _removeRow(int index) {
    if (_rows.length <= 1) return;
    setState(() {
      final removed = _rows.removeAt(index);
      removed.dispose();
    });
  }

  void _toggleCrossOutlet(bool cross) {
    if (_isCrossOutlet == cross) return;
    setState(() {
      _isCrossOutlet = cross;
      if (cross) {
        _toOutletId =
            _destinationOutlets.isNotEmpty ? _destinationOutlets.first.id : null;
      } else {
        _toOutletId = null;
      }
      // Clear target items when destination outlet changes to enforce strict catalog filter
      for (final row in _rows) {
        row.model.templateId = null;
        row.model.targetInventoryItemId = '';
        row.model.targetName = '';
        row.model.targetCode = null;
        row.model.targetBarcode = null;
        row.model.targetUom = 'Pcs';
        row.model.currentTargetStock = 0.0;
        row.lockedRatio = null;
      }
    });
  }

  void _onDestinationOutletChanged(String? newId) {
    if (newId == _toOutletId) return;
    setState(() {
      _toOutletId = newId;
      for (final row in _rows) {
        row.model.templateId = null;
        row.model.targetInventoryItemId = '';
        row.model.targetName = '';
        row.model.targetCode = null;
        row.model.targetBarcode = null;
        row.model.targetUom = 'Pcs';
        row.model.currentTargetStock = 0.0;
        row.lockedRatio = null;
      }
    });
  }

  Future<void> _pickTemplateForRow(int index) async {
    final row = _rows[index];
    final currentOutletId =
        ref.read(stockConversionRepositoryProvider).currentOutletId;
    final targetOutletId = _isCrossOutlet ? _toOutletId : currentOutletId;

    final selected = await _TemplatePickerModal.show(
      context,
      toOutletId: targetOutletId,
    );
    if (selected == null || !mounted) return;

    final tpl = selected.template;
    final reversed = selected.useReversed;

    setState(() {
      row.model.templateId = tpl.id;
      if (reversed) {
        row.model.sourceInventoryItemId = tpl.targetInventoryItemId;
        row.model.sourceName = tpl.targetName;
        row.model.sourceCode = tpl.targetCode;
        row.model.sourceBarcode = tpl.targetBarcode;
        row.model.sourceUom = tpl.targetUom;
        row.model.currentSourceStock = tpl.targetAtFromStock > 0
            ? tpl.targetAtFromStock
            : tpl.targetCurrentStock;
        row.model.sourceAverageCost = tpl.targetAverageCost;

        row.model.targetInventoryItemId = tpl.sourceInventoryItemId;
        row.model.targetName = tpl.sourceName;
        row.model.targetCode = tpl.sourceCode;
        row.model.targetBarcode = tpl.sourceBarcode;
        row.model.targetUom = tpl.sourceUom;
        row.model.currentTargetStock = tpl.sourceAtToStock > 0
            ? tpl.sourceAtToStock
            : tpl.sourceCurrentStock;

        row.model.sourceQty = tpl.targetQty;
        row.model.targetQty = tpl.sourceQty;
      } else {
        row.model.sourceInventoryItemId = tpl.sourceInventoryItemId;
        row.model.sourceName = tpl.sourceName;
        row.model.sourceCode = tpl.sourceCode;
        row.model.sourceBarcode = tpl.sourceBarcode;
        row.model.sourceUom = tpl.sourceUom;
        row.model.currentSourceStock = tpl.sourceCurrentStock;
        row.model.sourceAverageCost = tpl.sourceAverageCost;

        row.model.targetInventoryItemId = tpl.targetInventoryItemId;
        row.model.targetName = tpl.targetName;
        row.model.targetCode = tpl.targetCode;
        row.model.targetBarcode = tpl.targetBarcode;
        row.model.targetUom = tpl.targetUom;
        row.model.currentTargetStock = tpl.targetCurrentStock;

        row.model.sourceQty = tpl.sourceQty;
        row.model.targetQty = tpl.targetQty;
      }
      row.model.saveAsTemplate = false;
      row.lockedRatio = row.model.sourceQty > 0
          ? row.model.targetQty / row.model.sourceQty
          : null;
      row.syncFromModel();
    });
  }

  Future<void> _pickSourceItem(int index) async {
    final row = _rows[index];
    final currentOutletId =
        ref.read(stockConversionRepositoryProvider).currentOutletId;

    final picked = await ConversionItemPickerDialog.show(
      context,
      title: 'Pilih Barang Sumber',
      role: 'source',
      targetOutletId: currentOutletId,
      excludeItemId:
          !_isCrossOutlet && row.model.hasTarget ? row.model.targetInventoryItemId : null,
      selectedItemId: row.model.hasSource ? row.model.sourceInventoryItemId : null,
    );
    if (picked == null || !mounted) return;

    setState(() {
      row.model.templateId = null;
      row.lockedRatio = null;
      row.model.sourceInventoryItemId = picked.inventoryItemId;
      row.model.sourceName = picked.name;
      row.model.sourceCode = picked.code;
      row.model.sourceBarcode = picked.barcode;
      row.model.sourceUom = picked.uom;
      row.model.currentSourceStock = picked.effectiveStock;
      row.model.sourceAverageCost = picked.averageCost;
    });
  }

  Future<void> _pickTargetItem(int index) async {
    final row = _rows[index];
    if (_isCrossOutlet && (_toOutletId == null || _toOutletId!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih Outlet Tujuan terlebih dahulu.'),
          backgroundColor: SolluColors.warning,
        ),
      );
      return;
    }

    final currentOutletId =
        ref.read(stockConversionRepositoryProvider).currentOutletId;
    final targetOutletId = _isCrossOutlet ? _toOutletId : currentOutletId;

    final picked = await ConversionItemPickerDialog.show(
      context,
      title: _isCrossOutlet
          ? 'Pilih Barang Tujuan (Katalog Outlet Tujuan)'
          : 'Pilih Barang Tujuan',
      role: 'target',
      targetOutletId: targetOutletId,
      excludeItemId: row.model.hasSource ? row.model.sourceInventoryItemId : null,
      selectedItemId: row.model.hasTarget ? row.model.targetInventoryItemId : null,
    );
    if (picked == null || !mounted) return;

    setState(() {
      row.model.templateId = null;
      row.lockedRatio = null;
      row.model.targetInventoryItemId = picked.inventoryItemId;
      row.model.targetName = picked.name;
      row.model.targetCode = picked.code;
      row.model.targetBarcode = picked.barcode;
      row.model.targetUom = picked.uom;
      row.model.currentTargetStock = picked.effectiveStock;
    });
  }

  Future<void> _submit({required bool isDraft}) async {
    if (_isCrossOutlet && (_toOutletId == null || _toOutletId!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih Outlet Tujuan untuk konversi lintas outlet.'),
          backgroundColor: SolluColors.danger,
        ),
      );
      return;
    }

    for (int i = 0; i < _rows.length; i++) {
      final m = _rows[i].model;
      if (!m.hasSource || !m.hasTarget) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Baris ${i + 1}: Pilih Barang Sumber dan Barang Tujuan.',
            ),
            backgroundColor: SolluColors.danger,
          ),
        );
        return;
      }
      if (m.sourceInventoryItemId == m.targetInventoryItemId) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Baris ${i + 1}: Barang Sumber dan Barang Tujuan tidak boleh sama.',
            ),
            backgroundColor: SolluColors.danger,
          ),
        );
        return;
      }
      if (m.sourceQty <= 0 || m.targetQty <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Baris ${i + 1}: Kuantitas sumber dan hasil harus lebih dari 0.',
            ),
            backgroundColor: SolluColors.danger,
          ),
        );
        return;
      }
      m.notes = _rows[i].notesCtrl.text;
    }

    final policy = ref.read(inventoryConversionPolicyProvider);
    final emp = policy.activeEmployee;
    final actorId = emp?['id']?.toString() ?? '';
    final actorName = emp?['name']?.toString() ?? 'Kasir';
    if (actorId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sesi kasir tidak valid.'),
          backgroundColor: SolluColors.danger,
        ),
      );
      return;
    }

    final destOutlet = _isCrossOutlet
        ? _destinationOutlets.where((o) => o.id == _toOutletId).firstOrNull
        : null;
    final conversionMode = StockConversionMode.fromValue(
      policy.conversionSettings.workflowMode,
    );

    setState(() => _isSubmitting = true);
    final repo = ref.read(stockConversionRepositoryProvider);

    final result = widget.existing != null
        ? await repo.updateDraftConversion(
            conversionId: widget.existing!.header.id,
            actorId: actorId,
            actorName: actorName,
            toOutletId: _isCrossOutlet ? _toOutletId : null,
            toOutletName: destOutlet?.name,
            isDraft: isDraft,
            requiresSupervision: policy.requiresSupervisionOnSubmit,
            conversionMode: conversionMode,
            canViewHpp: policy.canViewHpp,
            items: _rows.map((r) => r.model).toList(),
            notes: _notesCtrl.text,
          )
        : await repo.createConversion(
            actorId: actorId,
            actorName: actorName,
            toOutletId: _isCrossOutlet ? _toOutletId : null,
            toOutletName: destOutlet?.name,
            isDraft: isDraft,
            requiresSupervision: policy.requiresSupervisionOnSubmit,
            conversionMode: conversionMode,
            canViewHpp: policy.canViewHpp,
            items: _rows.map((r) => r.model).toList(),
            notes: _notesCtrl.text,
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
    final policy = ref.watch(inventoryConversionPolicyProvider);
    final canCrossOutlet =
        policy.conversionSettings.allowCrossOutlet &&
        (_allowCrossOutletFromServer || _destinationOutlets.isNotEmpty);
    final conversionMode = StockConversionMode.fromValue(
      policy.conversionSettings.workflowMode,
    );

    final submitLabel = policy.requiresSupervisionOnSubmit
        ? 'Ajukan Persetujuan'
        : (conversionMode == StockConversionMode.withReceipt
              ? 'Terapkan Konversi'
              : 'Terapkan & Selesai');

    return Dialog(
      backgroundColor: SolluColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880, maxHeight: 720),
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.existing != null
                              ? 'Ubah Draf Konversi Stok'
                              : 'Buat Konversi Stok Baru',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: SolluColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Alur aktif dari Cloud: ${conversionMode.label}${policy.requiresSupervisionOnSubmit ? ' • Wajib Persetujuan Supervisor' : ''}',
                          style: const TextStyle(
                            fontSize: 11.5,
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
                    icon: const Icon(Icons.close, color: SolluColors.textMuted),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: SolluColors.border),

            // Body
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Outlet Scope & Destination Selector (if cross-outlet enabled)
                  if (canCrossOutlet) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: SolluColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: SolluColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tujuan Konversi',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: SolluColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              ChoiceChip(
                                label: const Text('Dalam Outlet Sendiri'),
                                selected: !_isCrossOutlet,
                                onSelected: (_) => _toggleCrossOutlet(false),
                              ),
                              ChoiceChip(
                                label: const Text('Lintas Outlet (Kirim)'),
                                selected: _isCrossOutlet,
                                onSelected: (_) => _toggleCrossOutlet(true),
                              ),
                              if (_isCrossOutlet)
                                SizedBox(
                                  width: 260,
                                  child: DropdownButtonFormField<String>(
                                    initialValue: _toOutletId,
                                    isDense: true,
                                    decoration: InputDecoration(
                                      labelText: 'Outlet Tujuan *',
                                      filled: true,
                                      fillColor: SolluColors.surface,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    items: _destinationOutlets
                                        .map(
                                          (o) => DropdownMenuItem(
                                            value: o.id,
                                            child: Text(o.name),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: _onDestinationOutletChanged,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Line items
                  for (int i = 0; i < _rows.length; i++)
                    _buildLineCard(i, policy),

                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: _addRow,
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Tambah Baris Konversi'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: SolluColors.primary,
                        side: const BorderSide(color: SolluColors.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Document Notes
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Catatan Dokumen (Opsional)',
                      hintText: 'Contoh: Pecah stok dus untuk etalase kasir',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Footer
            const Divider(height: 1, color: SolluColors.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(false),
                    child: const Text('Batal'),
                  ),
                  OutlinedButton.icon(
                    onPressed:
                        _isSubmitting ? null : () => _submit(isDraft: true),
                    icon: const Icon(Icons.save_outlined, size: 16),
                    label: const Text('Simpan Draf'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SolluColors.textDark,
                      side: const BorderSide(color: SolluColors.border),
                      minimumSize: const Size(0, 38),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed:
                        _isSubmitting ? null : () => _submit(isDraft: false),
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
                    label: Text(submitLabel),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SolluColors.primary,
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

  Widget _buildLineCard(int index, InventoryConversionAccessPolicy policy) {
    final row = _rows[index];
    final m = row.model;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SolluColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SolluColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top bar: Baris # + Pilih Template + Hapus Baris
          Row(
            children: [
              Text(
                'Baris Konversi #${index + 1}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: SolluColors.textDark,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _pickTemplateForRow(index),
                icon: const Icon(Icons.auto_awesome_outlined, size: 15),
                label: Text(
                  m.templateId != null ? 'Ganti Template' : 'Pilih Template',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              if (_rows.length > 1)
                IconButton(
                  tooltip: 'Hapus Baris',
                  onPressed: () => _removeRow(index),
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: SolluColors.danger,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),

          // Source & Target Item pickers
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 600;
              final srcBox = _buildItemPickerBox(
                label: 'Barang Sumber *',
                name: m.sourceName,
                code: m.sourceCode,
                uom: m.sourceUom,
                stock: m.hasSource ? m.currentSourceStock : null,
                placeholder: 'Pilih barang sumber...',
                onTap: () => _pickSourceItem(index),
              );
              final tgtBox = _buildItemPickerBox(
                label: 'Barang Tujuan *',
                name: m.targetName,
                code: m.targetCode,
                uom: m.targetUom,
                stock: m.hasTarget ? m.currentTargetStock : null,
                placeholder: 'Pilih barang tujuan...',
                onTap: () => _pickTargetItem(index),
              );
              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: srcBox),
                    const Padding(
                      padding: EdgeInsets.only(top: 28, left: 10, right: 10),
                      child: Icon(
                        Icons.arrow_forward,
                        size: 18,
                        color: SolluColors.primary,
                      ),
                    ),
                    Expanded(child: tgtBox),
                  ],
                );
              }
              return Column(
                children: [srcBox, const SizedBox(height: 10), tgtBox],
              );
            },
          ),
          const SizedBox(height: 12),

          // Qty Sumber, Qty Hasil, Ratio badge, Notes
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: row.sourceQtyCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  onChanged: (v) {
                    final parsed = double.tryParse(v.replaceAll(',', '.')) ?? 0;
                    setState(() {
                      m.sourceQty = parsed;
                      if (row.lockedRatio != null && parsed > 0) {
                        m.targetQty = double.parse(
                          (parsed * row.lockedRatio!).toStringAsFixed(4),
                        );
                        row.targetQtyCtrl.text =
                            StockConversionPdfService.formatQty(m.targetQty);
                      }
                    });
                  },
                  decoration: InputDecoration(
                    labelText: 'Qty Sumber (${m.sourceUom}) *',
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
                  controller: row.targetQtyCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  onChanged: (v) {
                    final parsed = double.tryParse(v.replaceAll(',', '.')) ?? 0;
                    setState(() {
                      m.targetQty = parsed;
                      row.lockedRatio = null;
                    });
                  },
                  decoration: InputDecoration(
                    labelText: 'Qty Hasil (${m.targetUom}) *',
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
                  controller: row.notesCtrl,
                  decoration: InputDecoration(
                    labelText: 'Catatan Baris',
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),

          // Preview Stok + Conditional HPP + Simpan sebagai Template
          if (m.isComplete) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: SolluColors.surfaceMuted,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Wrap(
                spacing: 14,
                runSpacing: 4,
                children: [
                  Text(
                    'Rasio: 1 ${m.sourceUom} = ${StockConversionPdfService.formatQty(m.ratio)} ${m.targetUom}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: SolluColors.info,
                    ),
                  ),
                  Text(
                    'Stok Sumber: ${StockConversionPdfService.formatQty(m.currentSourceStock)} → ${StockConversionPdfService.formatQty(m.projectedSourceStock)} ${m.sourceUom}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: m.projectedSourceStock < -0.0001
                          ? SolluColors.danger
                          : SolluColors.textDark,
                    ),
                  ),
                  Text(
                    'Stok Tujuan: ${StockConversionPdfService.formatQty(m.currentTargetStock)} → ${StockConversionPdfService.formatQty(m.projectedTargetStock)} ${m.targetUom}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: SolluColors.success,
                    ),
                  ),
                  if (policy.canViewHpp && m.estimatedTotalCost != null) ...[
                    Text(
                      'Nilai Pokok Sumber: ${StockConversionPdfService.formatRupiah(m.estimatedTotalCost)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: SolluColors.textDark,
                      ),
                    ),
                    Text(
                      'Est. HPP / ${m.targetUom}: ${StockConversionPdfService.formatRupiah(m.estimatedTargetUnitCost)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: SolluColors.primary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (m.templateId == null)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: m.saveAsTemplate,
                onChanged: (v) => setState(() => m.saveAsTemplate = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                  'Simpan pasangan & rasio ini sebagai template konversi',
                  style: TextStyle(fontSize: 12, color: SolluColors.textDark),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildItemPickerBox({
    required String label,
    required String name,
    String? code,
    required String uom,
    double? stock,
    required String placeholder,
    required VoidCallback onTap,
  }) {
    final hasValue = name.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: SolluColors.textDark,
          ),
        ),
        const SizedBox(height: 4),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: SolluColors.border),
              color: SolluColors.surface,
            ),
            child: Row(
              children: [
                Expanded(
                  child: hasValue
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: SolluColors.textDark,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'Kode: ${code ?? '-'} • Stok: ${StockConversionPdfService.formatQty(stock)} $uom',
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: SolluColors.textMuted,
                              ),
                            ),
                          ],
                        )
                      : Text(
                          placeholder,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: SolluColors.textMuted,
                          ),
                        ),
                ),
                const Icon(
                  Icons.search,
                  size: 16,
                  color: SolluColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TemplatePickerSelection {
  final ConversionTemplateModel template;
  final bool useReversed;
  const _TemplatePickerSelection({
    required this.template,
    this.useReversed = false,
  });
}

class _TemplatePickerModal extends ConsumerStatefulWidget {
  final String? toOutletId;

  const _TemplatePickerModal({this.toOutletId});

  static Future<_TemplatePickerSelection?> show(
    BuildContext context, {
    String? toOutletId,
  }) {
    return showDialog<_TemplatePickerSelection>(
      context: context,
      barrierDismissible: true,
      builder: (_) => _TemplatePickerModal(toOutletId: toOutletId),
    );
  }

  @override
  ConsumerState<_TemplatePickerModal> createState() =>
      _TemplatePickerModalState();
}

class _TemplatePickerModalState extends ConsumerState<_TemplatePickerModal> {
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;
  String _search = '';
  bool _isLoading = true;
  String? _error;
  List<ConversionTemplateModel> _templates = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load('');
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load(String q) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final actorId = ref.read(inventoryConversionPolicyProvider).activeEmployeeId;
      final res = await ref
          .read(stockConversionRepositoryProvider)
          .fetchTemplates(
            actorId: actorId,
            search: q,
            filterByOutlet: true,
            toOutletId: widget.toOutletId,
            isActive: true,
            limit: 30,
          );
      if (mounted) {
        setState(() {
          _templates = res;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Gagal memuat template dari server.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: SolluColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 540),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 10, 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Pilih Template Rasio Konversi',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: SolluColors.textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: SolluColors.border),
            Padding(
              padding: const EdgeInsets.all(12),
              child: SolluFilterSearch(
                controller: _searchCtrl,
                value: _search,
                placeholder: 'Cari template atau barang...',
                onChanged: (v) {
                  setState(() => _search = v);
                  _debounce?.cancel();
                  _debounce = Timer(
                    const Duration(milliseconds: 280),
                    () => _load(v),
                  );
                },
                onClear: () {
                  _searchCtrl.clear();
                  setState(() => _search = '');
                  _load('');
                },
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(
                      child: Text(
                        _error!,
                        style: const TextStyle(color: SolluColors.textMuted),
                      ),
                    )
                  : _templates.isEmpty
                  ? const Center(
                      child: Text(
                        'Tidak ada template yang sesuai untuk outlet ini.',
                        style: TextStyle(color: SolluColors.textMuted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      itemCount: _templates.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, idx) {
                        final tpl = _templates[idx];
                        return Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: SolluColors.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () => Navigator.of(context).pop(
                                    _TemplatePickerSelection(
                                      template: tpl,
                                      useReversed: tpl.suggestedReversed,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tpl.displayTitle,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: SolluColors.textDark,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        tpl.suggestedReversed
                                            ? '${StockConversionPdfService.formatQty(tpl.targetQty)} ${tpl.targetUom} ${tpl.targetName} → ${StockConversionPdfService.formatQty(tpl.sourceQty)} ${tpl.sourceUom} ${tpl.sourceName} (Dibalik)'
                                            : '${StockConversionPdfService.formatQty(tpl.sourceQty)} ${tpl.sourceUom} ${tpl.sourceName} → ${StockConversionPdfService.formatQty(tpl.targetQty)} ${tpl.targetUom} ${tpl.targetName}',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: SolluColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (tpl.isBidirectional)
                                IconButton(
                                  tooltip: 'Gunakan Arah Sebaliknya (⇄)',
                                  onPressed: () => Navigator.of(context).pop(
                                    _TemplatePickerSelection(
                                      template: tpl,
                                      useReversed: !tpl.suggestedReversed,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.swap_horiz,
                                    color: SolluColors.info,
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
