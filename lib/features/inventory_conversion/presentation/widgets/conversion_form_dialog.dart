import 'dart:async';
import 'dart:math' as math;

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
  double? lockedRatio; // ratio = target / source when template selected

  _FormRowControllers(this.model)
    : sourceQtyCtrl = TextEditingController(
        text: StockConversionPdfService.formatQty(model.sourceQty),
      ),
      targetQtyCtrl = TextEditingController(
        text: StockConversionPdfService.formatQty(model.targetQty),
      );

  void syncFromModel() {
    sourceQtyCtrl.text = StockConversionPdfService.formatQty(model.sourceQty);
    targetQtyCtrl.text = StockConversionPdfService.formatQty(model.targetQty);
  }

  void dispose() {
    sourceQtyCtrl.dispose();
    targetQtyCtrl.dispose();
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
  final ScrollController _tableHorizontalScrollCtrl = ScrollController();
  final List<_FormRowControllers> _rows = [];

  bool _isCrossOutlet = false;
  String? _toOutletId;
  List<DestinationOutletModel> _destinationOutlets = const [];
  bool _allowCrossOutletFromServer = false;
  bool _isNotesExpanded = false;
  bool _isSubmitting = false;

  late final bool _initialIsCrossOutlet;
  late final String? _initialToOutletId;
  late final String _initialNotes;
  late final String _initialRowsSignature;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _notesCtrl.text = e.header.notes ?? '';
      _isNotesExpanded = _notesCtrl.text.trim().isNotEmpty;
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

    _initialIsCrossOutlet = _isCrossOutlet;
    _initialToOutletId = _toOutletId;
    _initialNotes = _notesCtrl.text;
    _initialRowsSignature = _computeRowsSignature();

    _notesCtrl.addListener(_onFieldChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadDestinationOutlets();
    });
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _notesCtrl.removeListener(_onFieldChanged);
    _notesCtrl.dispose();
    _tableHorizontalScrollCtrl.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  String _computeRowsSignature() {
    return _rows
        .map((r) {
          final m = r.model;
          return [
            m.templateId ?? '',
            m.isReversed ? '1' : '0',
            m.sourceInventoryItemId,
            m.targetInventoryItemId,
            m.sourceQty.toStringAsFixed(4),
            m.targetQty.toStringAsFixed(4),
            m.saveAsTemplate ? '1' : '0',
          ].join('|');
        })
        .join(';;');
  }

  bool get _isDirty {
    return _isCrossOutlet != _initialIsCrossOutlet ||
        (_toOutletId ?? '') != (_initialToOutletId ?? '') ||
        _notesCtrl.text != _initialNotes ||
        _computeRowsSignature() != _initialRowsSignature;
  }

  bool get _canAddRow {
    if (_isCrossOutlet && (_toOutletId == null || _toOutletId!.isEmpty)) {
      return false;
    }
    return true;
  }

  double get _grandTotalCost {
    return _rows.fold<double>(
      0.0,
      (sum, r) => sum + (r.model.estimatedTotalCost ?? 0.0),
    );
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
        _toOutletId = null;
      }
    });
  }

  void _clearAllRows() {
    for (final row in _rows) {
      row.dispose();
    }
    _rows.clear();
  }

  void _addRow() {
    if (!_canAddRow) return;
    setState(() {
      _rows.add(_FormRowControllers(ConversionFormLineItem()));
    });
  }

  void _removeRow(int index) {
    setState(() {
      final removed = _rows.removeAt(index);
      removed.dispose();
    });
  }

  void _setCrossOutlet(bool cross) {
    if (_isCrossOutlet == cross) return;
    setState(() {
      _isCrossOutlet = cross;
      _toOutletId = null;
      _clearAllRows();
    });
  }

  void _onDestinationOutletChanged(String? newId) {
    if (newId == _toOutletId) return;
    setState(() {
      _toOutletId = newId;
      _clearAllRows();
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

    _applyTemplateToRow(row, selected.template, selected.useReversed);
    setState(() {});
  }

  void _applyTemplateToRow(
    _FormRowControllers row,
    ConversionTemplateModel tpl,
    bool reversed,
  ) {
    final m = row.model;
    m.templateId = tpl.id;
    m.templateMeta = tpl;
    m.isReversed = reversed && tpl.isBidirectional;

    if (m.isReversed) {
      m.sourceInventoryItemId = tpl.targetInventoryItemId;
      m.sourceName = tpl.targetName;
      m.sourceCode = tpl.targetCode;
      m.sourceBarcode = tpl.targetBarcode;
      m.sourceUom = tpl.targetUom;
      m.currentSourceStock = tpl.targetAtFromStock > 0
          ? tpl.targetAtFromStock
          : tpl.targetCurrentStock;
      m.sourceAverageCost = tpl.targetAverageCost;

      m.targetInventoryItemId = tpl.sourceInventoryItemId;
      m.targetName = tpl.sourceName;
      m.targetCode = tpl.sourceCode;
      m.targetBarcode = tpl.sourceBarcode;
      m.targetUom = tpl.sourceUom;
      m.currentTargetStock = tpl.sourceAtToStock > 0
          ? tpl.sourceAtToStock
          : tpl.sourceCurrentStock;

      m.sourceQty = tpl.targetQty;
      m.targetQty = tpl.sourceQty;
    } else {
      m.sourceInventoryItemId = tpl.sourceInventoryItemId;
      m.sourceName = tpl.sourceName;
      m.sourceCode = tpl.sourceCode;
      m.sourceBarcode = tpl.sourceBarcode;
      m.sourceUom = tpl.sourceUom;
      m.currentSourceStock = tpl.sourceCurrentStock;
      m.sourceAverageCost = tpl.sourceAverageCost;

      m.targetInventoryItemId = tpl.targetInventoryItemId;
      m.targetName = tpl.targetName;
      m.targetCode = tpl.targetCode;
      m.targetBarcode = tpl.targetBarcode;
      m.targetUom = tpl.targetUom;
      m.currentTargetStock = tpl.targetCurrentStock;

      m.sourceQty = tpl.sourceQty;
      m.targetQty = tpl.targetQty;
    }

    m.saveAsTemplate = false;
    row.lockedRatio = m.sourceQty > 0 ? m.targetQty / m.sourceQty : null;
    row.syncFromModel();
  }

  void _clearTemplate(int index) {
    final row = _rows[index];
    setState(() {
      row.model.templateId = null;
      row.model.templateMeta = null;
      row.model.isReversed = false;
      row.lockedRatio = null;
    });
  }

  void _flipRow(int index) {
    final row = _rows[index];
    final tpl = row.model.templateMeta;
    if (tpl == null || !tpl.isBidirectional) return;
    _applyTemplateToRow(row, tpl, !row.model.isReversed);
    setState(() {});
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
      excludeItemId: null,
      selectedItemId: row.model.hasSource ? row.model.sourceInventoryItemId : null,
    );
    if (picked == null || !mounted) return;

    setState(() {
      row.model.templateId = null;
      row.model.templateMeta = null;
      row.model.isReversed = false;
      row.lockedRatio = null;
      row.model.sourceInventoryItemId = picked.inventoryItemId;
      row.model.sourceName = picked.name;
      row.model.sourceCode = picked.code;
      row.model.sourceBarcode = picked.barcode;
      row.model.sourceUom = picked.uom;
      row.model.currentSourceStock = picked.effectiveStock;
      row.model.sourceAverageCost = picked.averageCost;

      if (row.model.targetInventoryItemId == picked.inventoryItemId) {
        row.model.targetInventoryItemId = '';
        row.model.targetName = '';
        row.model.targetCode = null;
        row.model.targetBarcode = null;
        row.model.targetUom = 'Pcs';
        row.model.currentTargetStock = 0.0;
      }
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
      row.model.templateMeta = null;
      row.model.isReversed = false;
      row.lockedRatio = null;
      row.model.targetInventoryItemId = picked.inventoryItemId;
      row.model.targetName = picked.name;
      row.model.targetCode = picked.code;
      row.model.targetBarcode = picked.barcode;
      row.model.targetUom = picked.uom;
      row.model.currentTargetStock = picked.effectiveStock;
    });
  }

  Future<void> _handleCancel() async {
    if (_isSubmitting) return;
    if (!_isDirty) {
      Navigator.of(context).pop(false);
      return;
    }

    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Buang Perubahan?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Perubahan pada form konversi stok ini belum disimpan. Yakin ingin menutup?',
          style: TextStyle(fontSize: 13, color: SolluColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Lanjut Edit'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: SolluColors.danger,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            child: const Text('Ya, Tutup'),
          ),
        ],
      ),
    );

    if (discard == true && mounted) {
      Navigator.of(context).pop(false);
    }
  }

  Future<void> _submit({required bool isDraft}) async {
    if (_rows.isEmpty) return;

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

  String _activeFlowLabel(
    StockConversionMode mode,
    bool requiresSupervision,
  ) {
    final isReceipt = mode == StockConversionMode.withReceipt;
    if (requiresSupervision) {
      return isReceipt
          ? 'Draf → Ajukan → Approval → Terima → Selesai'
          : 'Draf → Ajukan → Approval → Selesai';
    }
    return isReceipt
        ? 'Draf → Terapkan → Terima → Selesai'
        : 'Draf → Terapkan → Selesai';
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
    final isReceiptMode = conversionMode == StockConversionMode.withReceipt;
    final activeFlowLabel = _activeFlowLabel(
      conversionMode,
      policy.requiresSupervisionOnSubmit,
    );
    final primaryActionLabel = policy.requiresSupervisionOnSubmit
        ? 'Ajukan Persetujuan'
        : 'Terapkan Konversi';
    final canSave = !_isSubmitting && _isDirty && _rows.isNotEmpty;

    return PopScope(
      canPop: !_isDirty && !_isSubmitting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleCancel();
        }
      },
      child: Dialog(
        backgroundColor: SolluColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080, maxHeight: 760),
          child: Column(
            children: [
              // Modal Header (matching PopUpPage.vue)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.existing != null
                            ? 'Edit Draf ${widget.existing!.header.conversionNumber}'
                            : 'Buat Konversi Stok',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: SolluColors.textDark,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _isSubmitting ? null : _handleCancel,
                      icon: const Icon(
                        Icons.close,
                        color: SolluColors.textMuted,
                      ),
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
                    // 1. Info Alur Aktif Banner
                    _buildActiveFlowBanner(
                      activeFlowLabel: activeFlowLabel,
                      isReceiptMode: isReceiptMode,
                    ),
                    const SizedBox(height: 12),

                    // 2. Pilihan Arah Outlet (jika Lintas Outlet aktif)
                    if (canCrossOutlet) ...[
                      _buildLocationSelector(),
                      const SizedBox(height: 12),
                    ],

                    // 3. Catatan & Info Tambahan (DisclosureSection)
                    _buildNotesDisclosure(),
                    const SizedBox(height: 14),

                    // 4. Daftar Barang Konversi
                    Container(
                      padding: const EdgeInsets.only(top: 12),
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(color: SolluColors.border),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildItemsHeader(),
                          const SizedBox(height: 10),
                          if (!_canAddRow)
                            _buildDashedEmptyBox(
                              message:
                                  'Pilih outlet tujuan terlebih dahulu untuk mulai memilih barang.',
                            )
                          else if (_rows.isEmpty)
                            _buildDashedEmptyBox(
                              message:
                                  'Belum ada baris konversi nih. Yuk, tambah baris pertamamu!',
                              actionButton: OutlinedButton.icon(
                                onPressed: _addRow,
                                icon: const Icon(Icons.add, size: 15),
                                label: const Text('Tambah Baris'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: SolluColors.textDark,
                                  side: const BorderSide(
                                    color: SolluColors.borderHover,
                                  ),
                                  minimumSize: const Size(0, 32),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            )
                          else
                            LayoutBuilder(
                              builder: (context, constraints) {
                                if (constraints.maxWidth >= 600) {
                                  return _buildDesktopItemsTable(
                                    maxWidth: constraints.maxWidth,
                                    canViewHpp: policy.canViewHpp,
                                  );
                                }
                                return _buildMobileItemsCards(
                                  canViewHpp: policy.canViewHpp,
                                );
                              },
                            ),

                          // 5. Ringkasan Nilai HPP (PSAK 14)
                          if (policy.canViewHpp && _rows.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            _buildHppSummaryBanner(),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Footer (Batal kiri, Simpan Draf + Primary kanan)
              const Divider(height: 1, color: SolluColors.border),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compactFooter = constraints.maxWidth < 460;
                    final cancelBtn = OutlinedButton(
                      onPressed: _isSubmitting ? null : _handleCancel,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: SolluColors.textDark,
                        side: const BorderSide(color: SolluColors.borderHover),
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('Batal'),
                    );

                    final draftBtn = OutlinedButton(
                      onPressed: canSave ? () => _submit(isDraft: true) : null,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: SolluColors.primary,
                        side: BorderSide(
                          color: canSave
                              ? SolluColors.primary
                              : SolluColors.border,
                        ),
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('Simpan Draf'),
                    );

                    final submitBtn = ElevatedButton.icon(
                      onPressed: canSave ? () => _submit(isDraft: false) : null,
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_circle_outline, size: 15),
                      label: Text(primaryActionLabel),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SolluColors.primary,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: SolluColors.border,
                        disabledForegroundColor: SolluColors.textMuted,
                        elevation: 0,
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );

                    if (compactFooter) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(child: draftBtn),
                              const SizedBox(width: 8),
                              Expanded(child: submitBtn),
                            ],
                          ),
                          const SizedBox(height: 8),
                          cancelBtn,
                        ],
                      );
                    }

                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        cancelBtn,
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            draftBtn,
                            const SizedBox(width: 8),
                            submitBtn,
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveFlowBanner({
    required String activeFlowLabel,
    required bool isReceiptMode,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: SolluColors.surfaceMuted,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SolluColors.border),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: [
          Text.rich(
            TextSpan(
              style: const TextStyle(
                fontSize: 12,
                color: SolluColors.textMuted,
              ),
              children: [
                const TextSpan(text: 'Alur dokumen aktif: '),
                TextSpan(
                  text: activeFlowLabel,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: SolluColors.textDark,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: isReceiptMode
                  ? const Color(0xFFF5F3FF)
                  : const Color(0xFFE0F2FE),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isReceiptMode
                    ? const Color(0xFFDDD6FE)
                    : const Color(0xFFBAE6FD),
              ),
            ),
            child: Text(
              isReceiptMode
                  ? 'Opsi 2: Konfirmasi Terima'
                  : 'Opsi 1: Langsung Selesai',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isReceiptMode
                    ? const Color(0xFF7C3AED)
                    : SolluColors.info,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationSelector() {
    Widget buildLocationCard({
      required bool selected,
      required String title,
      required String subtitle,
      required VoidCallback onTap,
    }) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: selected ? SolluColors.primaryTint : SolluColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? SolluColors.primary : SolluColors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: selected ? SolluColors.primary : SolluColors.textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  color: SolluColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Lokasi Konversi',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: SolluColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, constraints) {
            final cardIntra = buildLocationCard(
              selected: !_isCrossOutlet,
              title: 'Dalam Outlet yang Sama',
              subtitle:
                  'Pecah atau gabung stok langsung di satu outlet/gudang.',
              onTap: () => _setCrossOutlet(false),
            );
            final cardCross = buildLocationCard(
              selected: _isCrossOutlet,
              title: 'Lintas Outlet (Ke Cabang Lain)',
              subtitle:
                  'Potong kemasan besar di asal, masukkan barang eceran di outlet tujuan.',
              onTap: () => _setCrossOutlet(true),
            );

            if (constraints.maxWidth >= 520) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: cardIntra),
                  const SizedBox(width: 8),
                  Expanded(child: cardCross),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [cardIntra, const SizedBox(height: 8), cardCross],
            );
          },
        ),
        if (_isCrossOutlet) ...[
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: DropdownButtonFormField<String>(
              initialValue: _toOutletId,
              isDense: true,
              hint: const Text(
                'Pilih Outlet Tujuan...',
                style: TextStyle(fontSize: 12.5, color: SolluColors.textMuted),
              ),
              decoration: InputDecoration(
                labelText: 'Outlet Tujuan *',
                labelStyle: const TextStyle(fontSize: 12.5),
                filled: true,
                fillColor: SolluColors.surface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: SolluColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: SolluColors.border),
                ),
              ),
              items: _destinationOutlets
                  .map(
                    (o) => DropdownMenuItem(
                      value: o.id,
                      child: Text(o.name, style: const TextStyle(fontSize: 13)),
                    ),
                  )
                  .toList(),
              onChanged: _onDestinationOutletChanged,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildNotesDisclosure() {
    final hasNotes = _notesCtrl.text.trim().isNotEmpty;
    return Container(
      decoration: BoxDecoration(
        color: SolluColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SolluColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _isNotesExpanded = !_isNotesExpanded),
            borderRadius: BorderRadius.vertical(
              top: const Radius.circular(8),
              bottom: Radius.circular(_isNotesExpanded ? 0 : 8),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: SolluColors.surfaceMuted,
                borderRadius: BorderRadius.vertical(
                  top: const Radius.circular(7),
                  bottom: Radius.circular(_isNotesExpanded ? 0 : 7),
                ),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Catatan & Info Tambahan',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: SolluColors.textDark,
                      ),
                    ),
                  ),
                  Text(
                    hasNotes ? 'Ada catatan' : 'Opsional',
                    style: const TextStyle(
                      fontSize: 11,
                      color: SolluColors.textMuted,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    _isNotesExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    size: 18,
                    color: SolluColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
          if (_isNotesExpanded) ...[
            const Divider(height: 1, color: SolluColors.border),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Catatan Dokumen',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: SolluColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 2,
                    style: const TextStyle(fontSize: 12.5),
                    decoration: InputDecoration(
                      hintText:
                          'Tambahkan catatan operasional konversi stok ini...',
                      hintStyle: const TextStyle(
                        fontSize: 12,
                        color: SolluColors.textMuted,
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 9,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: SolluColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: SolluColors.border),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildItemsHeader() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final addBtn = ElevatedButton.icon(
          onPressed: _canAddRow ? _addRow : null,
          icon: const Icon(Icons.add, size: 15),
          label: const Text('Tambah Baris'),
          style: ElevatedButton.styleFrom(
            backgroundColor: SolluColors.primary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: SolluColors.border,
            disabledForegroundColor: SolluColors.textMuted,
            elevation: 0,
            minimumSize: const Size(0, 32),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        );

        const titleBlock = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Daftar Barang Konversi',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: SolluColors.textDark,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Pilih template rasio atau cari pasangan barang sumber dan barang tujuan berdasarkan nama, kode, atau barcode.',
              style: TextStyle(fontSize: 12, color: SolluColors.textMuted),
            ),
          ],
        );

        if (constraints.maxWidth < 540) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titleBlock,
              const SizedBox(height: 8),
              addBtn,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Expanded(child: titleBlock),
            const SizedBox(width: 12),
            addBtn,
          ],
        );
      },
    );
  }

  Widget _buildDashedEmptyBox({
    required String message,
    Widget? actionButton,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(
        color: SolluColors.surfaceMuted.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SolluColors.borderHover),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: SolluColors.textMuted),
          ),
          if (actionButton != null) ...[
            const SizedBox(height: 10),
            actionButton,
          ],
        ],
      ),
    );
  }

  Widget _buildDesktopItemsTable({
    required double maxWidth,
    required bool canViewHpp,
  }) {
    final minTableWidth = canViewHpp ? 1110.0 : 975.0;
    final tableWidth = math.max(maxWidth, minTableWidth);

    const headerStyle = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: SolluColors.textMuted,
    );

    Widget requiredLabel(String label) {
      return Text.rich(
        TextSpan(
          style: headerStyle,
          children: [
            TextSpan(text: '$label '),
            const TextSpan(
              text: '*',
              style: TextStyle(color: SolluColors.danger),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: SolluColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SolluColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Scrollbar(
        controller: _tableHorizontalScrollCtrl,
        thumbVisibility: tableWidth > maxWidth,
        child: SingleChildScrollView(
          controller: _tableHorizontalScrollCtrl,
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: tableWidth,
            child: Column(
              children: [
                // Table Header
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 9,
                  ),
                  decoration: const BoxDecoration(
                    color: SolluColors.surfaceMuted,
                    border: Border(
                      bottom: BorderSide(color: SolluColors.border),
                    ),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 34,
                        child: Text(
                          '#',
                          textAlign: TextAlign.center,
                          style: headerStyle,
                        ),
                      ),
                      const SizedBox(
                        width: 196,
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Text('Template (Opsional)', style: headerStyle),
                        ),
                      ),
                      Expanded(
                        flex: 22,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: requiredLabel('Barang Sumber'),
                        ),
                      ),
                      SizedBox(
                        width: 98,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: requiredLabel('Qty Sumber'),
                        ),
                      ),
                      Expanded(
                        flex: 22,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: requiredLabel('Barang Tujuan'),
                        ),
                      ),
                      SizedBox(
                        width: 98,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: requiredLabel('Qty Hasil'),
                        ),
                      ),
                      if (canViewHpp)
                        const SizedBox(
                          width: 138,
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6),
                            child: Text(
                              'Estimasi HPP Hasil',
                              textAlign: TextAlign.right,
                              style: headerStyle,
                            ),
                          ),
                        ),
                      const SizedBox(
                        width: 88,
                        child: Text(
                          'Simpan Preset',
                          textAlign: TextAlign.center,
                          style: headerStyle,
                        ),
                      ),
                      const SizedBox(
                        width: 44,
                        child: Text(
                          'Aksi',
                          textAlign: TextAlign.center,
                          style: headerStyle,
                        ),
                      ),
                    ],
                  ),
                ),

                // Rows
                for (int i = 0; i < _rows.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  _buildDesktopTableRow(i, canViewHpp: canViewHpp),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopTableRow(int index, {required bool canViewHpp}) {
    final row = _rows[index];
    final m = row.model;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // #
          SizedBox(
            width: 34,
            child: Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Text(
                '${index + 1}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: SolluColors.neutralMuted,
                ),
              ),
            ),
          ),

          // Template (Opsional) + Flip button
          SizedBox(
            width: 196,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  Expanded(
                    child: _CompactSelectorBox(
                      text: m.templateDisplayLabel,
                      placeholder: 'Pilih template...',
                      clearable: m.hasTemplate,
                      onTap: () => _pickTemplateForRow(index),
                      onClear: () => _clearTemplate(index),
                    ),
                  ),
                  if (m.canFlip) ...[
                    const SizedBox(width: 4),
                    Tooltip(
                      message: 'Balik arah konversi (Bidirectional)',
                      child: InkWell(
                        onTap: () => _flipRow(index),
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          width: 30,
                          height: 32,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: SolluColors.borderHover),
                            color: SolluColors.surface,
                          ),
                          child: const Icon(
                            Icons.swap_horiz,
                            size: 16,
                            color: SolluColors.textDark,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Barang Sumber *
          Expanded(
            flex: 22,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CompactSelectorBox(
                    text: m.sourceName,
                    placeholder: 'Pilih barang sumber...',
                    onTap: () => _pickSourceItem(index),
                  ),
                  if (m.hasSource)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text.rich(
                        TextSpan(
                          style: const TextStyle(
                            fontSize: 11,
                            color: SolluColors.textMuted,
                          ),
                          children: [
                            const TextSpan(text: 'Stok: '),
                            TextSpan(
                              text:
                                  '${StockConversionPdfService.formatQty(m.currentSourceStock)} ${m.sourceUom}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: SolluColors.textDark,
                              ),
                            ),
                            if (canViewHpp)
                              TextSpan(
                                text:
                                    ' • HPP: ${StockConversionPdfService.formatRupiah(m.sourceAverageCost ?? 0)}',
                              ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Qty Sumber *
          SizedBox(
            width: 98,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: _buildQtyInput(
                controller: row.sourceQtyCtrl,
                hint: '1',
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
              ),
            ),
          ),

          // Barang Tujuan *
          Expanded(
            flex: 22,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CompactSelectorBox(
                    text: m.targetName,
                    placeholder: 'Pilih barang tujuan...',
                    onTap: () => _pickTargetItem(index),
                  ),
                  if (m.hasTarget)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text.rich(
                        TextSpan(
                          style: const TextStyle(
                            fontSize: 11,
                            color: SolluColors.textMuted,
                          ),
                          children: [
                            const TextSpan(text: 'Stok Tujuan: '),
                            TextSpan(
                              text:
                                  '${StockConversionPdfService.formatQty(m.currentTargetStock)} ${m.targetUom}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: SolluColors.textDark,
                              ),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Qty Hasil *
          SizedBox(
            width: 98,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: _buildQtyInput(
                controller: row.targetQtyCtrl,
                hint: '24',
                onChanged: (v) {
                  final parsed = double.tryParse(v.replaceAll(',', '.')) ?? 0;
                  setState(() {
                    m.targetQty = parsed;
                    row.lockedRatio = null;
                  });
                },
              ),
            ),
          ),

          // Estimasi HPP Hasil
          if (canViewHpp)
            SizedBox(
              width: 138,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      StockConversionPdfService.formatRupiah(
                        m.estimatedTargetUnitCost ?? 0,
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: SolluColors.textDark,
                      ),
                    ),
                    Text(
                      'Total: ${StockConversionPdfService.formatRupiah(m.estimatedTotalCost ?? 0)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: SolluColors.neutralMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Simpan Preset
          SizedBox(
            width: 88,
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Center(
                child: !m.hasTemplate
                    ? SizedBox(
                        width: 44,
                        height: 26,
                        child: FittedBox(
                          fit: BoxFit.contain,
                          child: Switch.adaptive(
                            value: m.saveAsTemplate,
                            activeTrackColor: SolluColors.primary,
                            onChanged: (v) =>
                                setState(() => m.saveAsTemplate = v),
                          ),
                        ),
                      )
                    : const Text(
                        '-',
                        style: TextStyle(
                          fontSize: 11,
                          color: SolluColors.neutralMuted,
                        ),
                      ),
              ),
            ),
          ),

          // Aksi
          SizedBox(
            width: 44,
            child: Center(
              child: IconButton(
                tooltip: 'Hapus baris',
                onPressed: () => _removeRow(index),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: const Icon(
                  Icons.delete_outline,
                  size: 16,
                  color: SolluColors.neutralMuted,
                ),
                hoverColor: const Color(0xFFFEF2F2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileItemsCards({required bool canViewHpp}) {
    return Column(
      children: [
        for (int index = 0; index < _rows.length; index++) ...[
          _buildMobileRowCard(index, canViewHpp: canViewHpp),
          if (index < _rows.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildMobileRowCard(int index, {required bool canViewHpp}) {
    final row = _rows[index];
    final m = row.model;

    return Container(
      padding: const EdgeInsets.all(12),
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
              Text(
                '#${index + 1}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: SolluColors.textMuted,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Hapus baris',
                onPressed: () => _removeRow(index),
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.delete_outline,
                  size: 18,
                  color: SolluColors.danger,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Template (Opsional)',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: SolluColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: _CompactSelectorBox(
                  text: m.templateDisplayLabel,
                  placeholder: 'Pilih template...',
                  clearable: m.hasTemplate,
                  onTap: () => _pickTemplateForRow(index),
                  onClear: () => _clearTemplate(index),
                ),
              ),
              if (m.canFlip) ...[
                const SizedBox(width: 6),
                IconButton(
                  tooltip: 'Balik arah konversi (Bidirectional)',
                  onPressed: () => _flipRow(index),
                  icon: const Icon(Icons.swap_horiz, size: 18),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Barang Sumber *',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: SolluColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          _CompactSelectorBox(
            text: m.sourceName,
            placeholder: 'Pilih barang sumber...',
            onTap: () => _pickSourceItem(index),
          ),
          if (m.hasSource)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                'Stok: ${StockConversionPdfService.formatQty(m.currentSourceStock)} ${m.sourceUom}${canViewHpp ? ' • HPP: ${StockConversionPdfService.formatRupiah(m.sourceAverageCost ?? 0)}' : ''}',
                style: const TextStyle(
                  fontSize: 11,
                  color: SolluColors.textMuted,
                ),
              ),
            ),
          const SizedBox(height: 10),
          const Text(
            'Barang Tujuan *',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: SolluColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          _CompactSelectorBox(
            text: m.targetName,
            placeholder: 'Pilih barang tujuan...',
            onTap: () => _pickTargetItem(index),
          ),
          if (m.hasTarget)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                'Stok Tujuan: ${StockConversionPdfService.formatQty(m.currentTargetStock)} ${m.targetUom}',
                style: const TextStyle(
                  fontSize: 11,
                  color: SolluColors.textMuted,
                ),
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Qty Sumber *',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: SolluColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    _buildQtyInput(
                      controller: row.sourceQtyCtrl,
                      hint: '1',
                      onChanged: (v) {
                        final parsed =
                            double.tryParse(v.replaceAll(',', '.')) ?? 0;
                        setState(() {
                          m.sourceQty = parsed;
                          if (row.lockedRatio != null && parsed > 0) {
                            m.targetQty = double.parse(
                              (parsed * row.lockedRatio!).toStringAsFixed(4),
                            );
                            row.targetQtyCtrl.text =
                                StockConversionPdfService.formatQty(
                                  m.targetQty,
                                );
                          }
                        });
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Qty Hasil *',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: SolluColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    _buildQtyInput(
                      controller: row.targetQtyCtrl,
                      hint: '24',
                      onChanged: (v) {
                        final parsed =
                            double.tryParse(v.replaceAll(',', '.')) ?? 0;
                        setState(() {
                          m.targetQty = parsed;
                          row.lockedRatio = null;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (canViewHpp) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: SolluColors.surfaceMuted,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Estimasi HPP Hasil:',
                    style: TextStyle(
                      fontSize: 11,
                      color: SolluColors.textMuted,
                    ),
                  ),
                  Text(
                    '${StockConversionPdfService.formatRupiah(m.estimatedTargetUnitCost ?? 0)} (Total: ${StockConversionPdfService.formatRupiah(m.estimatedTotalCost ?? 0)})',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: SolluColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (!m.hasTemplate) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Simpan Preset',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: SolluColors.textDark,
                  ),
                ),
                SizedBox(
                  width: 44,
                  height: 26,
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: Switch.adaptive(
                      value: m.saveAsTemplate,
                      activeTrackColor: SolluColors.primary,
                      onChanged: (v) => setState(() => m.saveAsTemplate = v),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildQtyInput({
    required TextEditingController controller,
    required String hint,
    required ValueChanged<String> onChanged,
  }) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
      ],
      style: const TextStyle(fontSize: 12.5),
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: SolluColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: SolluColors.border),
        ),
      ),
    );
  }

  Widget _buildHppSummaryBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: SolluColors.surfaceMuted,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SolluColors.border),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          const Text(
            'Total Nilai Persediaan Keluar = Total Nilai Persediaan Masuk (PSAK 14)',
            style: TextStyle(fontSize: 12, color: SolluColors.textMuted),
          ),
          Text(
            StockConversionPdfService.formatRupiah(_grandTotalCost),
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: SolluColors.textDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactSelectorBox extends StatelessWidget {
  final String text;
  final String placeholder;
  final bool clearable;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _CompactSelectorBox({
    required this.text,
    required this.placeholder,
    this.clearable = false,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final hasValue = text.isNotEmpty;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: SolluColors.surface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: SolluColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                hasValue ? text : placeholder,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: hasValue ? SolluColors.textDark : SolluColors.textMuted,
                  fontWeight: hasValue ? FontWeight.w500 : FontWeight.normal,
                ),
              ),
            ),
            if (clearable && hasValue && onClear != null)
              InkWell(
                onTap: onClear,
                borderRadius: BorderRadius.circular(4),
                child: const Padding(
                  padding: EdgeInsets.all(2),
                  child: Icon(
                    Icons.close,
                    size: 14,
                    color: SolluColors.textMuted,
                  ),
                ),
              )
            else
              const Icon(
                Icons.keyboard_arrow_down,
                size: 16,
                color: SolluColors.textMuted,
              ),
          ],
        ),
      ),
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
                        final arrow = tpl.isBidirectional ? '⇄' : '→';
                        final ratioBadge = tpl.suggestedReversed
                            ? '${StockConversionPdfService.formatQty(tpl.targetQty)} $arrow ${StockConversionPdfService.formatQty(tpl.sourceQty)}'
                            : '${StockConversionPdfService.formatQty(tpl.sourceQty)} $arrow ${StockConversionPdfService.formatQty(tpl.targetQty)}';
                        final srcCode = tpl.suggestedReversed
                            ? (tpl.targetCode ?? '-')
                            : (tpl.sourceCode ?? '-');
                        final tgtCode = tpl.suggestedReversed
                            ? (tpl.sourceCode ?? '-')
                            : (tpl.targetCode ?? '-');
                        final srcStock = tpl.suggestedReversed
                            ? tpl.targetAtFromStock
                            : tpl.sourceCurrentStock;

                        return InkWell(
                          onTap: () => Navigator.of(context).pop(
                            _TemplatePickerSelection(
                              template: tpl,
                              useReversed: tpl.suggestedReversed,
                            ),
                          ),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: SolluColors.border),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              tpl.formatLabel(),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                                color: SolluColors.textDark,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF1F5F9),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              ratioBadge,
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: SolluColors.textDark,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              'Kode: $srcCode → $tgtCode',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                color: SolluColors.textMuted,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Stok asal: ${StockConversionPdfService.formatQty(srcStock)}',
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              color: SolluColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                if (tpl.isBidirectional) ...[
                                  const SizedBox(width: 4),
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
                                      size: 18,
                                      color: SolluColors.info,
                                    ),
                                  ),
                                ],
                              ],
                            ),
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
