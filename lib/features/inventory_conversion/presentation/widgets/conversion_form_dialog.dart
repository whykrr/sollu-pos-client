import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/enums/document_draft_enums.dart';
import 'package:sollu_pos_client/core/enums/stock_conversion_enums.dart';
import 'package:sollu_pos_client/core/enums/stock_initiation_type.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_search.dart';
import 'package:sollu_pos_client/core/widgets/inventory/initiation_type_selector.dart';
import 'package:sollu_pos_client/features/document_draft/domain/document_draft_models.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/providers/document_draft_providers.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/widgets/pos_draft_dirty_guard_dialog.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/widgets/pos_draft_form_footer.dart';
import 'package:sollu_pos_client/features/inventory_conversion/data/stock_conversion_pdf_service.dart';
import 'package:sollu_pos_client/features/inventory_conversion/domain/stock_conversion_models.dart';
import 'package:sollu_pos_client/features/inventory_conversion/presentation/providers/stock_conversion_providers.dart';
import 'package:sollu_pos_client/features/inventory_conversion/presentation/widgets/conversion_item_picker_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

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

class _MultiLineControllers {
  final ConversionFormMultiLine model;
  final TextEditingController qtyCtrl;
  final TextEditingController factorCtrl;

  _MultiLineControllers(this.model)
    : qtyCtrl = TextEditingController(
        text: StockConversionPdfService.formatQty(model.qty),
      ),
      factorCtrl = TextEditingController(
        text: StockConversionPdfService.formatQty(model.conversionFactor ?? 1.0),
      );

  void syncFromModel() {
    qtyCtrl.text = StockConversionPdfService.formatQty(model.qty);
    factorCtrl.text = StockConversionPdfService.formatQty(
      model.conversionFactor ?? 1.0,
    );
  }

  void dispose() {
    qtyCtrl.dispose();
    factorCtrl.dispose();
  }
}

/// Create / Edit Draft Stock Conversion modal — 1:1 parity with `ConversionFormPopUp.vue`.
class ConversionFormDialog extends ConsumerStatefulWidget {
  final StockConversionWithItems? existing;
  final DocumentDraftItem? initialDraft;

  const ConversionFormDialog({super.key, this.existing, this.initialDraft});

  static Future<bool?> show(
    BuildContext context, {
    StockConversionWithItems? existing,
    DocumentDraftItem? initialDraft,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ConversionFormDialog(
        existing: existing,
        initialDraft: initialDraft,
      ),
    );
  }

  @override
  ConsumerState<ConversionFormDialog> createState() =>
      _ConversionFormDialogState();
}

class _ConversionFormDialogState extends ConsumerState<ConversionFormDialog> {
  final TextEditingController _notesCtrl = TextEditingController();
  final TextEditingController _batchMultiplierCtrl = TextEditingController(
    text: '1',
  );
  final TextEditingController _multiTemplateNameCtrl = TextEditingController();
  final ScrollController _tableHorizontalScrollCtrl = ScrollController();
  final List<_FormRowControllers> _rows = [];
  final List<_MultiLineControllers> _multiSources = [];
  final List<_MultiLineControllers> _multiTargets = [];

  StockConversionType _conversionType = StockConversionType.oneToOne;
  StockConversionAllocationMethod _allocationMethod =
      StockConversionAllocationMethod.conversionFactor;
  String? _multiTemplateId;
  String _multiTemplateLabel = '';
  bool _applyBatchMultiplier = false;
  bool _saveMultiAsTemplate = false;

  bool _isCrossOutlet = false;
  StockInitiationType _initiationType = StockInitiationType.push;
  String? _toOutletId;
  List<DestinationOutletModel> _destinationOutlets = const [];
  bool _allowCrossOutletFromServer = false;
  bool _isNotesExpanded = false;
  bool _isSubmitting = false;
  bool _isSavingDraft = false;
  String? _activeDraftId;
  String? _draftToOutletName;

  bool get _isPull => _isCrossOutlet && _initiationType.isPull;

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
      _initiationType = e.initiationTypeEnum;
      _toOutletId = e.header.isCrossOutlet
          ? (_initiationType.isPull
                ? e.header.fromOutletId
                : e.header.toOutletId)
          : null;
      _conversionType = e.typeEnum;
      _allocationMethod =
          e.allocationMethodEnum ??
          StockConversionAllocationMethod.conversionFactor;
      _multiTemplateId = e.header.templateId;

      if (_conversionType == StockConversionType.oneToOne) {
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
      } else {
        for (final line in e.sourceLines) {
          _multiSources.add(
            _MultiLineControllers(
              ConversionFormMultiLine(
                inventoryItemId: line.inventoryItemId,
                name: line.name,
                code: line.code,
                barcode: line.barcode,
                uom: line.uom,
                currentStock: line.currentStock ?? 0.0,
                averageCost: line.currentCost ?? line.unitCost,
                sellingPrice: line.referencePrice ?? 0.0,
                qty: line.qty,
                baseQty: line.qty,
                conversionFactor: line.conversionFactor,
                notes: line.notes ?? '',
              ),
            ),
          );
        }
        for (final line in e.targetLines) {
          _multiTargets.add(
            _MultiLineControllers(
              ConversionFormMultiLine(
                inventoryItemId: line.inventoryItemId,
                name: line.name,
                code: line.code,
                barcode: line.barcode,
                uom: line.uom,
                currentStock: line.currentStock ?? 0.0,
                averageCost: line.currentCost ?? line.unitCost,
                sellingPrice: line.referencePrice ?? 0.0,
                qty: line.qty,
                baseQty: line.qty,
                conversionFactor: line.conversionFactor ?? 1.0,
                notes: line.notes ?? '',
              ),
            ),
          );
        }
        _ensureMultiMinRows();
      }
    } else if (widget.initialDraft != null) {
      final draft = widget.initialDraft!;
      _activeDraftId = draft.id;
      final p = draft.payload;
      _notesCtrl.text = p['notes']?.toString() ?? '';
      _isNotesExpanded = _notesCtrl.text.trim().isNotEmpty;
      _isCrossOutlet = p['is_cross_outlet'] == true;
      _initiationType = StockInitiationType.fromValue(
        p['initiation_type']?.toString(),
      );
      final toId = (_initiationType.isPull
              ? p['from_outlet_id']
              : (p['target_outlet_id'] ?? p['to_outlet_id']))
          ?.toString();
      _toOutletId = (toId != null && toId.isNotEmpty) ? toId : null;
      _draftToOutletName = (_initiationType.isPull
              ? p['from_outlet_name']
              : p['to_outlet_name'])
          ?.toString();
      if (_toOutletId != null &&
          _toOutletId !=
              ref.read(stockConversionRepositoryProvider).currentOutletId) {
        _isCrossOutlet = true;
      }
      _conversionType = StockConversionType.fromValue(
        (p['conversion_type'] ?? p['mode'])?.toString(),
      );
      _allocationMethod = StockConversionAllocationMethod.fromValue(
        p['allocation_method']?.toString(),
      );
      _multiTemplateId = p['template_id']?.toString();
      _saveMultiAsTemplate = p['save_as_template'] == true;
      _multiTemplateNameCtrl.text = p['template_name']?.toString() ?? '';

      if (_conversionType == StockConversionType.oneToOne) {
        final rawItems = p['items'];
        if (rawItems is List) {
          for (final entry in rawItems.whereType<Map>()) {
            _rows.add(
              _FormRowControllers(
                ConversionFormLineItem(
                  templateId: entry['template_id']?.toString(),
                  sourceInventoryItemId:
                      entry['source_inventory_item_id']?.toString() ?? '',
                  sourceName: entry['source_name']?.toString() ?? '',
                  sourceCode: entry['source_code']?.toString(),
                  sourceBarcode: entry['source_barcode']?.toString(),
                  sourceUom: entry['source_uom']?.toString() ?? 'Pcs',
                  currentSourceStock:
                      (entry['current_source_stock'] as num?)?.toDouble() ??
                      0.0,
                  sourceAverageCost: (entry['source_average_cost'] as num?)
                      ?.toDouble(),
                  targetInventoryItemId:
                      entry['target_inventory_item_id']?.toString() ?? '',
                  targetName: entry['target_name']?.toString() ?? '',
                  targetCode: entry['target_code']?.toString(),
                  targetBarcode: entry['target_barcode']?.toString(),
                  targetUom: entry['target_uom']?.toString() ?? 'Pcs',
                  currentTargetStock:
                      (entry['current_target_stock'] as num?)?.toDouble() ??
                      0.0,
                  sourceQty: (entry['source_qty'] as num?)?.toDouble() ?? 1.0,
                  targetQty: (entry['target_qty'] as num?)?.toDouble() ?? 1.0,
                  notes: entry['notes']?.toString() ?? '',
                ),
              ),
            );
          }
        }
      } else {
        final rawInputs = p['input_items'];
        if (rawInputs is List) {
          for (final entry in rawInputs.whereType<Map>()) {
            final qty = (entry['qty'] as num?)?.toDouble() ?? 1.0;
            _multiSources.add(
              _MultiLineControllers(
                ConversionFormMultiLine(
                  inventoryItemId: entry['inventory_item_id']?.toString() ?? '',
                  name: entry['name']?.toString() ?? '',
                  code: entry['code']?.toString(),
                  barcode: entry['barcode']?.toString(),
                  uom: entry['uom']?.toString() ?? 'Pcs',
                  currentStock:
                      (entry['current_stock'] as num?)?.toDouble() ?? 0.0,
                  averageCost: (entry['average_cost'] as num?)?.toDouble(),
                  sellingPrice:
                      (entry['selling_price'] as num?)?.toDouble() ?? 0.0,
                  qty: qty,
                  baseQty: qty,
                  conversionFactor: (entry['conversion_factor'] as num?)
                      ?.toDouble(),
                  notes: entry['notes']?.toString() ?? '',
                ),
              ),
            );
          }
        }
        final rawOutputs = p['output_items'];
        if (rawOutputs is List) {
          for (final entry in rawOutputs.whereType<Map>()) {
            final qty = (entry['qty'] as num?)?.toDouble() ?? 1.0;
            _multiTargets.add(
              _MultiLineControllers(
                ConversionFormMultiLine(
                  inventoryItemId: entry['inventory_item_id']?.toString() ?? '',
                  name: entry['name']?.toString() ?? '',
                  code: entry['code']?.toString(),
                  barcode: entry['barcode']?.toString(),
                  uom: entry['uom']?.toString() ?? 'Pcs',
                  currentStock:
                      (entry['current_stock'] as num?)?.toDouble() ?? 0.0,
                  averageCost: (entry['average_cost'] as num?)?.toDouble(),
                  sellingPrice:
                      (entry['selling_price'] as num?)?.toDouble() ?? 0.0,
                  qty: qty,
                  baseQty: qty,
                  conversionFactor:
                      (entry['conversion_factor'] as num?)?.toDouble() ?? 1.0,
                  notes: entry['notes']?.toString() ?? '',
                ),
              ),
            );
          }
        }
        _ensureMultiMinRows();
      }
    }

    _initialIsCrossOutlet = _isCrossOutlet;
    _initialToOutletId = _toOutletId;
    _initialNotes = _notesCtrl.text;
    _initialRowsSignature = _computeRowsSignature();

    _notesCtrl.addListener(_onFieldChanged);
    _batchMultiplierCtrl.addListener(_onBatchMultiplierChanged);
    _multiTemplateNameCtrl.addListener(_onFieldChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadDestinationOutlets();
    });
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  void _onBatchMultiplierChanged() {
    if (!_applyBatchMultiplier) return;
    final mult =
        double.tryParse(_batchMultiplierCtrl.text.replaceAll(',', '.')) ?? 0;
    if (mult > 0) {
      for (final s in _multiSources) {
        s.model.qty = s.model.baseQty * mult;
        s.qtyCtrl.text = StockConversionPdfService.formatQty(s.model.qty);
      }
      for (final t in _multiTargets) {
        t.model.qty = t.model.baseQty * mult;
        t.qtyCtrl.text = StockConversionPdfService.formatQty(t.model.qty);
      }
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _notesCtrl.removeListener(_onFieldChanged);
    _batchMultiplierCtrl.removeListener(_onBatchMultiplierChanged);
    _multiTemplateNameCtrl.removeListener(_onFieldChanged);
    _notesCtrl.dispose();
    _batchMultiplierCtrl.dispose();
    _multiTemplateNameCtrl.dispose();
    _tableHorizontalScrollCtrl.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    _disposeMultiLines();
    super.dispose();
  }

  void _disposeMultiLines() {
    for (final s in _multiSources) {
      s.dispose();
    }
    for (final t in _multiTargets) {
      t.dispose();
    }
    _multiSources.clear();
    _multiTargets.clear();
  }

  void _ensureMultiMinRows() {
    if (_conversionType == StockConversionType.manyToOne) {
      while (_multiSources.length < 2) {
        _multiSources.add(_MultiLineControllers(ConversionFormMultiLine()));
      }
      if (_multiTargets.isEmpty) {
        _multiTargets.add(_MultiLineControllers(ConversionFormMultiLine()));
      }
    } else if (_conversionType == StockConversionType.oneToMany) {
      if (_multiSources.isEmpty) {
        _multiSources.add(_MultiLineControllers(ConversionFormMultiLine()));
      }
      while (_multiTargets.length < 2) {
        _multiTargets.add(
          _MultiLineControllers(ConversionFormMultiLine(conversionFactor: 1.0)),
        );
      }
    }
  }

  String _computeRowsSignature() {
    final oneToOneSig = _rows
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
    final multiSrcSig = _multiSources
        .map(
          (s) =>
              '${s.model.inventoryItemId}|${s.model.qty.toStringAsFixed(4)}|${s.model.notes}',
        )
        .join(',');
    final multiTgtSig = _multiTargets
        .map(
          (t) =>
              '${t.model.inventoryItemId}|${t.model.qty.toStringAsFixed(4)}|${(t.model.conversionFactor ?? 0).toStringAsFixed(4)}',
        )
        .join(',');
    return '${_conversionType.value}::${_allocationMethod.value}::${_multiTemplateId ?? ''}::${_saveMultiAsTemplate ? '1' : '0'}::${_multiTemplateNameCtrl.text}::$oneToOneSig::$multiSrcSig::$multiTgtSig';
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
    if (_conversionType == StockConversionType.oneToOne) {
      return _rows.fold<double>(
        0.0,
        (sum, r) => sum + (r.model.estimatedTotalCost ?? 0.0),
      );
    }
    return _multiSources.fold<double>(
      0.0,
      (sum, s) => sum + (s.model.estimatedTotalCost ?? 0.0),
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
    _disposeMultiLines();
    _multiTemplateId = null;
    _multiTemplateLabel = '';
    if (_conversionType != StockConversionType.oneToOne) {
      _ensureMultiMinRows();
    }
  }

  void _setConversionType(StockConversionType nextType) {
    if (_conversionType == nextType) return;
    setState(() {
      _conversionType = nextType;
      _multiTemplateId = null;
      _multiTemplateLabel = '';
      _applyBatchMultiplier = false;
      _batchMultiplierCtrl.text = '1';
      if (nextType != StockConversionType.oneToOne) {
        _disposeMultiLines();
        _ensureMultiMinRows();
      }
    });
  }

  Future<void> _pickMultiItem({
    required bool isSource,
    required int index,
  }) async {
    final targetList = isSource ? _multiSources : _multiTargets;
    if (index < 0 || index >= targetList.length) return;

    final picked = await ConversionItemPickerDialog.show(
      context,
      title: isSource
          ? (_isPull
                ? 'Pilih Barang Sumber (Stok Gudang)'
                : 'Pilih Barang Sumber')
          : 'Pilih Barang Hasil',
      role: isSource ? 'source' : 'target',
      targetOutletId: isSource
          ? (_isPull ? _toOutletId : null)
          : (_isPull
                ? ref.read(stockConversionRepositoryProvider).currentOutletId
                : (_isCrossOutlet ? _toOutletId : null)),
      initiationType: isSource && _isPull
          ? StockInitiationType.pull
          : StockInitiationType.push,
      selectedItemId: targetList[index].model.inventoryItemId,
    );
    if (picked == null || !mounted) return;

    final oppositeList = isSource ? _multiTargets : _multiSources;
    if (oppositeList.any(
      (l) => l.model.inventoryItemId == picked.inventoryItemId,
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Barang yang sama tidak bisa menjadi sumber dan hasil sekaligus.',
          ),
          backgroundColor: SolluColors.danger,
        ),
      );
      return;
    }

    if (targetList.asMap().entries.any(
      (e) =>
          e.key != index && e.value.model.inventoryItemId == picked.inventoryItemId,
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Barang ini sudah ada di daftar ${isSource ? 'sumber' : 'hasil'}.',
          ),
          backgroundColor: SolluColors.danger,
        ),
      );
      return;
    }

    setState(() {
      final m = targetList[index].model;
      m.inventoryItemId = picked.inventoryItemId;
      m.name = picked.name;
      m.code = picked.code;
      m.barcode = picked.barcode;
      m.uom = picked.uom;
      m.currentStock = isSource ? picked.availableStock : picked.effectiveStock;
      m.averageCost = picked.averageCost;
      m.sellingPrice = picked.sellingPrice;
    });

    if (_conversionType == StockConversionType.oneToMany &&
        _allocationMethod == StockConversionAllocationMethod.conversionFactor) {
      await _resolveAutoConversionFactors();
    }
  }

  Future<void> _resolveAutoConversionFactors() async {
    if (_multiSources.isEmpty) return;
    final sourceId = _multiSources.first.model.inventoryItemId;
    final targetIds = _multiTargets
        .map((t) => t.model.inventoryItemId)
        .where((id) => id.isNotEmpty)
        .toList();
    if (sourceId.isEmpty || targetIds.isEmpty) return;

    final actorId = ref.read(inventoryConversionPolicyProvider).activeEmployeeId;
    final factors = await ref
        .read(stockConversionRepositoryProvider)
        .resolveConversionFactors(
          actorId: actorId,
          sourceInventoryItemId: sourceId,
          targetInventoryItemIds: targetIds,
        );
    if (!mounted || factors.isEmpty) return;

    setState(() {
      for (final t in _multiTargets) {
        final resolved = factors[t.model.inventoryItemId];
        if (resolved != null && resolved > 0) {
          t.model.conversionFactor = resolved;
          t.model.autoFactor = true;
          t.factorCtrl.text = StockConversionPdfService.formatQty(resolved);
        }
      }
    });
  }

  Future<void> _pickMultiTemplate() async {
    final currentOutletId =
        ref.read(stockConversionRepositoryProvider).currentOutletId;
    final sourceOutletId = _isPull ? _toOutletId : currentOutletId;
    final targetOutletId = _isPull
        ? currentOutletId
        : (_isCrossOutlet ? _toOutletId : currentOutletId);

    final selected = await _TemplatePickerModal.show(
      context,
      fromOutletId: sourceOutletId,
      toOutletId: targetOutletId,
      templateType: _conversionType,
    );
    if (selected == null || !mounted) return;
    _applyMultiTemplate(selected.template);
  }

  void _applyMultiTemplate(ConversionTemplateModel tpl) {
    final mult = _applyBatchMultiplier
        ? (double.tryParse(_batchMultiplierCtrl.text.replaceAll(',', '.')) ??
              1.0)
        : 1.0;
    final safeMult = mult > 0 ? mult : 1.0;

    setState(() {
      _multiTemplateId = tpl.id;
      _multiTemplateLabel = tpl.displayTitle;
      if (tpl.templateType == StockConversionType.oneToMany &&
          tpl.allocationMethod != null) {
        _allocationMethod = tpl.allocationMethod!;
      }

      _disposeMultiLines();
      for (final s in tpl.sourceLines) {
        _multiSources.add(
          _MultiLineControllers(
            ConversionFormMultiLine(
              inventoryItemId: s.inventoryItemId,
              name: s.name,
              code: s.code,
              barcode: s.barcode,
              uom: s.uom,
              currentStock: s.currentStock,
              averageCost: s.averageCost,
              sellingPrice: s.sellingPrice,
              baseQty: s.qty,
              qty: s.qty * safeMult,
            ),
          ),
        );
      }
      for (final t in tpl.targetLines) {
        _multiTargets.add(
          _MultiLineControllers(
            ConversionFormMultiLine(
              inventoryItemId: t.inventoryItemId,
              name: t.name,
              code: t.code,
              barcode: t.barcode,
              uom: t.uom,
              currentStock: t.currentStock,
              averageCost: t.averageCost,
              sellingPrice: t.sellingPrice,
              baseQty: t.qty,
              qty: t.qty * safeMult,
              conversionFactor: t.conversionFactor ?? 1.0,
            ),
          ),
        );
      }
      _ensureMultiMinRows();
    });

    if (_conversionType == StockConversionType.oneToMany &&
        _allocationMethod == StockConversionAllocationMethod.conversionFactor &&
        tpl.targetLines.any((l) => l.conversionFactor == null)) {
      _resolveAutoConversionFactors();
    }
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
    if (widget.existing != null || _isCrossOutlet == cross) return;
    setState(() {
      _isCrossOutlet = cross;
      if (!cross) {
        _initiationType = StockInitiationType.push;
      }
      _toOutletId = null;
      _clearAllRows();
    });
  }

  void _setInitiationType(StockInitiationType type) {
    if (widget.existing != null || _initiationType == type) return;
    setState(() {
      _initiationType = type;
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
    final sourceOutletId = _isPull ? _toOutletId : currentOutletId;
    final targetOutletId = _isPull
        ? currentOutletId
        : (_isCrossOutlet ? _toOutletId : currentOutletId);

    final selected = await _TemplatePickerModal.show(
      context,
      fromOutletId: sourceOutletId,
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
      title: _isPull
          ? 'Pilih Barang Sumber (Stok Gudang)'
          : 'Pilih Barang Sumber',
      role: 'source',
      targetOutletId: _isPull ? _toOutletId : currentOutletId,
      initiationType: _isPull
          ? StockInitiationType.pull
          : StockInitiationType.push,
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
      row.model.currentSourceStock = picked.availableStock;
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
    final targetOutletId = _isPull
        ? currentOutletId
        : (_isCrossOutlet ? _toOutletId : currentOutletId);

    final picked = await ConversionItemPickerDialog.show(
      context,
      title: _isPull
          ? 'Pilih Barang Tujuan (Toko Peminta)'
          : (_isCrossOutlet
                ? 'Pilih Barang Tujuan (Katalog Outlet Tujuan)'
                : 'Pilih Barang Tujuan'),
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
    if (_isSubmitting || _isSavingDraft) return;
    if (!_isDirty || widget.existing != null) {
      Navigator.of(context).pop(false);
      return;
    }

    final action = await PosDraftDirtyGuardDialog.show(context);
    if (!mounted) return;
    if (action == PosDraftDirtyAction.discard) {
      Navigator.of(context).pop(false);
    } else if (action == PosDraftDirtyAction.saveDraft) {
      await _saveToDraftCenter(closeOnSuccess: true);
    }
  }

  Future<void> _saveToDraftCenter({bool closeOnSuccess = true}) async {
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

    final outletId = ref.read(stockConversionRepositoryProvider).currentOutletId;
    final destOutlet = _isCrossOutlet
        ? _destinationOutlets.where((o) => o.id == _toOutletId).firstOrNull
        : null;
    final payload = <String, dynamic>{
      'outlet_id': outletId,
      'initiation_type': _isPull ? 'pull' : 'push',
      'from_outlet_id': _isPull ? _toOutletId : outletId,
      if (_isPull) 'from_outlet_name': destOutlet?.name ?? _draftToOutletName,
      'target_outlet_id': _isPull
          ? outletId
          : (_isCrossOutlet ? _toOutletId : outletId),
      'to_outlet_id': _isPull
          ? outletId
          : (_isCrossOutlet ? _toOutletId : outletId),
      'to_outlet_name': _isPull
          ? null
          : (destOutlet?.name ?? _draftToOutletName),
      'is_cross_outlet': _isCrossOutlet,
      'conversion_type': _conversionType.value,
      'mode': _conversionType.value,
      'allocation_method': _allocationMethod.value,
      'template_id': _multiTemplateId,
      'save_as_template': _saveMultiAsTemplate,
      'template_name': _multiTemplateNameCtrl.text.trim(),
      'notes': _notesCtrl.text.trim(),
      'items': _rows
          .map(
            (r) => {
              'template_id': r.model.templateId,
              'source_inventory_item_id': r.model.sourceInventoryItemId,
              'source_name': r.model.sourceName,
              'source_code': r.model.sourceCode,
              'source_barcode': r.model.sourceBarcode,
              'source_uom': r.model.sourceUom,
              'current_source_stock': r.model.currentSourceStock,
              'source_average_cost': r.model.sourceAverageCost,
              'target_inventory_item_id': r.model.targetInventoryItemId,
              'target_name': r.model.targetName,
              'target_code': r.model.targetCode,
              'target_barcode': r.model.targetBarcode,
              'target_uom': r.model.targetUom,
              'current_target_stock': r.model.currentTargetStock,
              'source_qty': r.model.sourceQty,
              'target_qty': r.model.targetQty,
              'notes': r.model.notes,
            },
          )
          .toList(),
      'input_items': _multiSources
          .where((s) => s.model.hasItem)
          .map(
            (s) => {
              'inventory_item_id': s.model.inventoryItemId,
              'name': s.model.name,
              'code': s.model.code,
              'barcode': s.model.barcode,
              'uom': s.model.uom,
              'current_stock': s.model.currentStock,
              'average_cost': s.model.averageCost,
              'selling_price': s.model.sellingPrice,
              'qty': s.model.qty,
              'conversion_factor': s.model.conversionFactor,
              'notes': s.model.notes,
            },
          )
          .toList(),
      'output_items': _multiTargets
          .where((t) => t.model.hasItem)
          .map(
            (t) => {
              'inventory_item_id': t.model.inventoryItemId,
              'name': t.model.name,
              'code': t.model.code,
              'barcode': t.model.barcode,
              'uom': t.model.uom,
              'current_stock': t.model.currentStock,
              'average_cost': t.model.averageCost,
              'selling_price': t.model.sellingPrice,
              'qty': t.model.qty,
              'conversion_factor': t.model.conversionFactor,
              'notes': t.model.notes,
            },
          )
          .toList(),
    };

    setState(() => _isSavingDraft = true);
    final res = await ref
        .read(documentDraftRepositoryProvider)
        .saveDraft(
          existingDraftId: _activeDraftId,
          actorId: actorId,
          actorName: actorName,
          documentType: PosDraftDocumentType.stockConversion,
          payload: payload,
        );
    if (!mounted) return;
    setState(() => _isSavingDraft = false);
    if (res.success) {
      _activeDraftId = res.draft?.id ?? _activeDraftId;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.message),
          backgroundColor: res.queuedOffline
              ? SolluColors.info
              : SolluColors.success,
        ),
      );
      if (closeOnSuccess) {
        Navigator.of(context).pop(true);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.message),
          backgroundColor: SolluColors.danger,
        ),
      );
    }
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

    if (_conversionType == StockConversionType.oneToOne) {
      if (_rows.isEmpty) return;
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
    } else {
      final minSources = _conversionType == StockConversionType.manyToOne ? 2 : 1;
      final minTargets = _conversionType == StockConversionType.oneToMany ? 2 : 1;

      final validSources = _multiSources
          .where((s) => s.model.hasItem)
          .map((s) => s.model)
          .toList();
      final validTargets = _multiTargets
          .where((t) => t.model.hasItem)
          .map((t) => t.model)
          .toList();

      if (validSources.length < minSources) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _conversionType == StockConversionType.manyToOne
                  ? 'Pilih minimal 2 barang sumber untuk konversi Banyak-ke-1.'
                  : 'Pilih barang induk sumber terlebih dahulu.',
            ),
            backgroundColor: SolluColors.danger,
          ),
        );
        return;
      }
      if (validTargets.length < minTargets) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _conversionType == StockConversionType.oneToMany
                  ? 'Pilih minimal 2 pecahan hasil untuk konversi 1-ke-Banyak.'
                  : 'Pilih barang hasil bundling terlebih dahulu.',
            ),
            backgroundColor: SolluColors.danger,
          ),
        );
        return;
      }
      if (validSources.any((s) => s.qty <= 0) ||
          validTargets.any((t) => t.qty <= 0)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Semua kuantitas barang sumber dan hasil harus > 0.'),
            backgroundColor: SolluColors.danger,
          ),
        );
        return;
      }
      if (_conversionType == StockConversionType.oneToMany &&
          _allocationMethod == StockConversionAllocationMethod.conversionFactor &&
          validTargets.any(
            (t) => t.conversionFactor == null || t.conversionFactor! <= 0,
          )) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Semua faktor rasio (1 : X) pada pecahan hasil harus lebih dari 0.',
            ),
            backgroundColor: SolluColors.danger,
          ),
        );
        return;
      }
    }

    final allowNegative = ref.read(allowNegativeStockProvider);
    if (!isDraft && !allowNegative) {
      final demanded = <String, ({double qty, double avail, String name, String uom})>{};
      if (_conversionType == StockConversionType.oneToOne) {
        for (final row in _rows) {
          final m = row.model;
          if (!m.hasSource) continue;
          final prev = demanded[m.sourceInventoryItemId];
          demanded[m.sourceInventoryItemId] = (
            qty: (prev?.qty ?? 0.0) + m.sourceQty,
            avail: prev?.avail ?? m.currentSourceStock,
            name: m.sourceName,
            uom: m.sourceUom,
          );
        }
      } else {
        for (final s in _multiSources) {
          final m = s.model;
          if (!m.hasItem) continue;
          final prev = demanded[m.inventoryItemId];
          demanded[m.inventoryItemId] = (
            qty: (prev?.qty ?? 0.0) + m.qty,
            avail: prev?.avail ?? m.currentStock,
            name: m.name,
            uom: m.uom,
          );
        }
      }
      for (final entry in demanded.values) {
        if (entry.qty > entry.avail + 0.0001) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Stok tidak cukup untuk ${entry.name}! Tersedia ${StockConversionPdfService.formatQty(entry.avail)} ${entry.uom}, diminta ${StockConversionPdfService.formatQty(entry.qty)} ${entry.uom}.',
              ),
              backgroundColor: SolluColors.danger,
            ),
          );
          return;
        }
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
    final isForcedReceipt = policy.requiresForcedReceiptForDestination(
      destOutlet,
    );
    final conversionMode = isForcedReceipt
        ? StockConversionMode.withReceipt
        : StockConversionMode.fromValue(policy.conversionSettings.workflowMode);

    final validMultiSources = _multiSources
        .where((s) => s.model.hasItem)
        .map((s) => s.model)
        .toList();
    final validMultiTargets = _multiTargets
        .where((t) => t.model.hasItem)
        .map((t) => t.model)
        .toList();

    setState(() => _isSubmitting = true);
    final repo = ref.read(stockConversionRepositoryProvider);

    final result = widget.existing != null
        ? await repo.updateDraftConversion(
            conversionId: widget.existing!.header.id,
            actorId: actorId,
            actorName: actorName,
            fromOutletIdOverride: _isPull ? _toOutletId : null,
            toOutletId: !_isPull && _isCrossOutlet ? _toOutletId : null,
            toOutletName: _isPull ? null : destOutlet?.name,
            initiationType: _isPull
                ? StockInitiationType.pull
                : StockInitiationType.push,
            isDraft: isDraft,
            requiresSupervision: policy.requiresSupervisionOnSubmit,
            conversionMode: conversionMode,
            canViewHpp: policy.canViewHpp,
            conversionType: _conversionType,
            allocationMethod: _conversionType == StockConversionType.oneToMany
                ? _allocationMethod
                : null,
            templateId: _multiTemplateId,
            saveAsTemplate: _saveMultiAsTemplate,
            templateName: _multiTemplateNameCtrl.text.trim(),
            items: _rows.map((r) => r.model).toList(),
            sources: validMultiSources,
            targets: validMultiTargets,
            notes: _notesCtrl.text,
          )
        : await repo.createConversion(
            actorId: actorId,
            actorName: actorName,
            fromOutletIdOverride: _isPull ? _toOutletId : null,
            toOutletId: !_isPull && _isCrossOutlet ? _toOutletId : null,
            toOutletName: _isPull ? null : destOutlet?.name,
            initiationType: _isPull
                ? StockInitiationType.pull
                : StockInitiationType.push,
            isDraft: isDraft,
            requiresSupervision: policy.requiresSupervisionOnSubmit,
            conversionMode: conversionMode,
            canViewHpp: policy.canViewHpp,
            conversionType: _conversionType,
            allocationMethod: _conversionType == StockConversionType.oneToMany
                ? _allocationMethod
                : null,
            templateId: _multiTemplateId,
            saveAsTemplate: _saveMultiAsTemplate,
            templateName: _multiTemplateNameCtrl.text.trim(),
            items: _rows.map((r) => r.model).toList(),
            sources: validMultiSources,
            targets: validMultiTargets,
            notes: _notesCtrl.text,
            draftId: _activeDraftId,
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
    final selectedDestOutlet = _isCrossOutlet && _toOutletId != null
        ? _destinationOutlets.where((o) => o.id == _toOutletId).firstOrNull
        : null;
    final isForcedReceipt =
        policy.requiresForcedReceiptForDestination(selectedDestOutlet) &&
        policy.conversionSettings.isDirectMode;
    final conversionMode =
        policy.requiresForcedReceiptForDestination(selectedDestOutlet)
        ? StockConversionMode.withReceipt
        : StockConversionMode.fromValue(policy.conversionSettings.workflowMode);
    final isReceiptMode = conversionMode == StockConversionMode.withReceipt;
    final activeFlowLabel = _activeFlowLabel(
      conversionMode,
      policy.requiresSupervisionOnSubmit,
    );
    final isRevisingRejected =
        widget.existing?.statusEnum == StockConversionStatus.rejected;
    final primaryActionLabel = _isPull
        ? (isRevisingRejected ? 'Ajukan Ulang Permintaan' : 'Kirim Permintaan')
        : (isRevisingRejected
              ? (policy.requiresSupervisionOnSubmit
                    ? 'Ajukan Ulang'
                    : 'Revisi & Terapkan')
              : (policy.requiresSupervisionOnSubmit
                    ? 'Ajukan Persetujuan'
                    : 'Terapkan Konversi'));
    final hasAnyLines = _conversionType == StockConversionType.oneToOne
        ? _rows.isNotEmpty
        : (_multiSources.any((s) => s.model.hasItem) &&
              _multiTargets.any((t) => t.model.hasItem));
    final canSave = !_isSubmitting && _isDirty && hasAnyLines;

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
                            ? (isRevisingRejected
                                  ? 'Revisi ${widget.existing!.header.conversionNumber}'
                                  : 'Edit Draf ${widget.existing!.header.conversionNumber}')
                            : (_activeDraftId != null
                                  ? 'Lanjutkan Draf Konversi Stok'
                                  : 'Buat Konversi Stok'),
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
                    if (isRevisingRejected) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Revisi Dokumen Ditolak (Wajib Online)',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: SolluColors.danger,
                              ),
                            ),
                            if ((widget.existing!.header.rejectionReason ??
                                    widget.existing!.header.notes ??
                                    '')
                                .trim()
                                .isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Alasan sebelumnya: ${(widget.existing!.header.rejectionReason != null && widget.existing!.header.rejectionReason!.trim().isNotEmpty) ? widget.existing!.header.rejectionReason! : widget.existing!.header.notes!}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: SolluColors.textDark,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    // 1. Info Alur Aktif Banner
                    _buildActiveFlowBanner(
                      activeFlowLabel: activeFlowLabel,
                      isReceiptMode: isReceiptMode,
                      isForcedReceipt: isForcedReceipt,
                    ),
                    const SizedBox(height: 12),

                    // 2. Pilihan Arah Outlet (jika Lintas Outlet aktif)
                    if (canCrossOutlet) ...[
                      _buildLocationSelector(),
                      const SizedBox(height: 12),
                    ],

                    // 2b. Tipe Konversi (1-ke-1 / Banyak-ke-1 / 1-ke-Banyak)
                    _buildConversionTypeSelector(),
                    const SizedBox(height: 12),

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
                          if (!_canAddRow)
                            _buildDashedEmptyBox(
                              message:
                                  'Pilih outlet tujuan terlebih dahulu untuk mulai memilih barang.',
                            )
                          else if (_conversionType ==
                              StockConversionType.oneToOne) ...[
                            _buildItemsHeader(),
                            const SizedBox(height: 10),
                            if (_rows.isEmpty)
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
                            if (policy.canViewHpp && _rows.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              _buildHppSummaryBanner(),
                            ],
                          ] else ...[
                            _buildMultiTypeSection(policy),
                            if (policy.canViewHpp) ...[
                              const SizedBox(height: 10),
                              _buildHppSummaryBanner(),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Uniform Footer (Batal kiri, Simpan Draf + Primary kanan)
              PosDraftFormFooter(
                onCancel: _handleCancel,
                onSaveDraft: widget.existing != null
                    ? () => _submit(isDraft: true)
                    : () => _saveToDraftCenter(closeOnSuccess: true),
                onPrimary: () => _submit(isDraft: false),
                showSaveDraft: !isRevisingRejected,
                primaryLabel: primaryActionLabel,
                isSavingDraft: _isSavingDraft,
                isSubmittingPrimary: _isSubmitting,
                primaryEnabled: canSave,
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
    bool isForcedReceipt = false,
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
                  ? (isForcedReceipt
                        ? 'Opsi 2: Konfirmasi Terima (Otomatis Lintas Outlet)'
                        : 'Opsi 2: Konfirmasi Terima')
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
          if (ref
                  .watch(inventoryConversionPolicyProvider)
                  .conversionSettings
                  .allowStockRequest ||
              _isPull) ...[
            InitiationTypeSelector(
              value: _initiationType,
              enabled: widget.existing == null && !_isSubmitting,
              pushLabel: 'Kirim Konversi',
              pullLabel: 'Minta Konversi (Request)',
              pushDescription:
                  'Potong stok sumber di outlet ini, hasil masuk ke outlet tujuan.',
              pullDescription:
                  'Minta Gudang memecah/menggabung stok sumber dan mengirim hasilnya ke outlet ini. Stok belum dipotong sampai divalidasi Gudang.',
              onChanged: _setInitiationType,
            ),
            const SizedBox(height: 10),
          ],
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: DropdownButtonFormField<String>(
              initialValue: _toOutletId,
              isDense: true,
              hint: Text(
                _isPull
                    ? 'Pilih Outlet / Gudang Penyedia...'
                    : 'Pilih Outlet Tujuan...',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: SolluColors.textMuted,
                ),
              ),
              decoration: InputDecoration(
                labelText: _isPull
                    ? 'Dari Outlet / Gudang Penyedia *'
                    : 'Outlet Tujuan *',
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

  Widget _buildConversionTypeSelector() {
    final options = [
      (
        StockConversionType.oneToOne,
        '1-ke-1 (Reguler)',
        'Banyak baris konversi 1:1 dalam satu dokumen',
        Icons.compare_arrows_rounded,
      ),
      (
        StockConversionType.manyToOne,
        'Banyak-ke-1 (Assembly)',
        'Gabung / rakit beberapa SKU bahan menjadi 1 SKU jadi',
        Icons.merge_type_rounded,
      ),
      (
        StockConversionType.oneToMany,
        '1-ke-Banyak (Split / Pecah)',
        'Pecah 1 SKU induk menjadi beberapa SKU turunan (PSAK 14)',
        Icons.call_split_rounded,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tipe Konversi Stok',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: SolluColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, constraints) {
            final horizontal = constraints.maxWidth >= 640;
            final children = [
              for (int i = 0; i < options.length; i++) ...[
                if (i > 0)
                  SizedBox(
                    width: horizontal ? 8 : 0,
                    height: horizontal ? 0 : 8,
                  ),
                Builder(
                  builder: (_) {
                    final (type, title, subtitle, icon) = options[i];
                    final selected = _conversionType == type;
                    return InkWell(
                      onTap: () => _setConversionType(type),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: selected
                              ? SolluColors.primaryTint
                              : SolluColors.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: selected
                                ? SolluColors.primary
                                : SolluColors.border,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              icon,
                              size: 16,
                              color: selected
                                  ? SolluColors.primary
                                  : SolluColors.textMuted,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: selected
                                          ? SolluColors.primary
                                          : SolluColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    subtitle,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      color: SolluColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ];
            if (horizontal) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final child in children)
                    child is SizedBox ? child : Expanded(child: child),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            );
          },
        ),
      ],
    );
  }

  Widget _buildMultiTypeSection(InventoryConversionAccessPolicy policy) {
    final isManyToOne = _conversionType == StockConversionType.manyToOne;
    final canViewHpp = policy.canViewHpp;
    final totalSourceCost = _grandTotalCost;
    final targetModels = _multiTargets.map((t) => t.model).toList();

    final allocations = !isManyToOne
        ? OneToManyAllocationCalculator.computeAllocations(
            method: _allocationMethod,
            totalSourceCost: totalSourceCost,
            targets: targetModels,
          )
        : const <OneToManyLineAllocation>[];

    final sourceQty = _multiSources.isNotEmpty
        ? _multiSources.first.model.qty
        : 0.0;
    final yieldEval = !isManyToOne
        ? OneToManyAllocationCalculator.evaluateYield(
            method: _allocationMethod,
            sourceQty: sourceQty,
            targets: targetModels,
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Template Picker & Batch Multiplier Bar
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: SolluColors.surfaceMuted,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: SolluColors.border),
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickMultiTemplate,
                    icon: const Icon(Icons.bookmarks_outlined, size: 15),
                    label: Text(
                      _multiTemplateLabel.isNotEmpty
                          ? 'Preset: $_multiTemplateLabel'
                          : 'Muat Template ${_conversionType.label}',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SolluColors.primary,
                      side: const BorderSide(color: SolluColors.primary),
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(7),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (_multiTemplateId != null)
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _multiTemplateId = null;
                          _multiTemplateLabel = '';
                        });
                      },
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: SolluColors.textMuted,
                      ),
                      child: const Text(
                        'Lepas Preset',
                        style: TextStyle(fontSize: 11.5),
                      ),
                    ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    value: _applyBatchMultiplier,
                    onChanged: (v) {
                      setState(() => _applyBatchMultiplier = v ?? false);
                      if (_applyBatchMultiplier) {
                        _onBatchMultiplierChanged();
                      }
                    },
                    activeColor: SolluColors.primary,
                    visualDensity: VisualDensity.compact,
                  ),
                  const Text(
                    'Pengali Batch',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: SolluColors.textDark,
                    ),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 64,
                    child: _buildQtyInput(
                      controller: _batchMultiplierCtrl,
                      hint: '1',
                      onChanged: (_) => _onBatchMultiplierChanged(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 1-to-Many Allocation Method Selector
        if (!isManyToOne) ...[
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: SolluColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: SolluColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Metode Pembobotan & Alokasi HPP (PSAK 14)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: SolluColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final method in StockConversionAllocationMethod.values)
                      ChoiceChip(
                        label: Text(
                          method ==
                                  StockConversionAllocationMethod
                                      .conversionFactor
                              ? 'Faktor Rasio (1 : X) • Rekomendasi'
                              : 'Rasio Nilai Jual (PSAK 14)',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: _allocationMethod == method
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: _allocationMethod == method
                                ? SolluColors.primary
                                : SolluColors.textMuted,
                          ),
                        ),
                        selected: _allocationMethod == method,
                        onSelected: (_) {
                          setState(() => _allocationMethod = method);
                          if (method ==
                              StockConversionAllocationMethod
                                  .conversionFactor) {
                            _resolveAutoConversionFactors();
                          }
                        },
                        selectedColor: SolluColors.primaryTint,
                        backgroundColor: SolluColors.surfaceMuted,
                        side: BorderSide(
                          color: _allocationMethod == method
                              ? SolluColors.primary
                              : SolluColors.border,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
                if (yieldEval != null) ...[
                  const SizedBox(height: 8),
                  _buildSmartYieldBadge(yieldEval),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        // SOURCES PANEL
        _buildMultiLinesCard(
          title: isManyToOne
              ? 'Daftar Bahan Sumber (Minimal 2 SKU)'
              : 'Barang Induk Sumber (1 SKU)',
          subtitle: isManyToOne
              ? 'Stok dari semua bahan ini akan dipotong otomatis.'
              : 'Stok barang induk ini akan dipotong untuk dipecah.',
          lines: _multiSources,
          isSource: true,
          canAddOrRemove: isManyToOne,
          minRows: isManyToOne ? 2 : 1,
          canViewHpp: canViewHpp,
          showFactor: false,
          allocations: const [],
          manyToOneTotalSourceCost: totalSourceCost,
        ),
        const SizedBox(height: 12),

        // TARGETS PANEL
        _buildMultiLinesCard(
          title: isManyToOne
              ? 'Barang Hasil Bundling / Assembly (1 SKU)'
              : 'Daftar Pecahan Hasil (Minimal 2 SKU)',
          subtitle: isManyToOne
              ? 'Seluruh akumulasi HPP bahan sumber mengalir ke barang jadi ini.'
              : (_allocationMethod ==
                        StockConversionAllocationMethod.conversionFactor
                    ? 'Masukkan Qty hasil dan Faktor Rasio (contoh: 1 Kg = 1000 Gr → Faktor 1000).'
                    : 'Porsi HPP dialokasikan proporsional terhadap Nilai Jual (Qty × Harga Jual).'),
          lines: _multiTargets,
          isSource: false,
          canAddOrRemove: !isManyToOne,
          minRows: isManyToOne ? 1 : 2,
          canViewHpp: canViewHpp,
          showFactor:
              !isManyToOne &&
              _allocationMethod ==
                  StockConversionAllocationMethod.conversionFactor,
          allocations: allocations,
          manyToOneTotalSourceCost: totalSourceCost,
        ),

        const SizedBox(height: 10),
        // Save as multi-type preset toggle
        if (_multiTemplateId == null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: SolluColors.surfaceMuted,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: SolluColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Switch.adaptive(
                      value: _saveMultiAsTemplate,
                      activeTrackColor: SolluColors.primary,
                      onChanged: (v) =>
                          setState(() => _saveMultiAsTemplate = v),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Simpan komposisi ini sebagai Preset Template baru',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: SolluColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_saveMultiAsTemplate) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _multiTemplateNameCtrl,
                    style: const TextStyle(fontSize: 12.5),
                    decoration: InputDecoration(
                      labelText: 'Nama Preset Template',
                      labelStyle: const TextStyle(fontSize: 12),
                      hintText: isManyToOne
                          ? 'Contoh: Paket Hampers Lebaran'
                          : 'Contoh: Pecah Beras 25Kg',
                      filled: true,
                      fillColor: SolluColors.surface,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 9,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: const BorderSide(color: SolluColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: const BorderSide(color: SolluColors.border),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSmartYieldBadge(SmartYieldEvaluation eval) {
    final (Color bg, Color border, Color fg, IconData icon, String desc) =
        switch (eval.level) {
          SmartYieldLevel.exact => (
            const Color(0xFFECFDF5),
            const Color(0xFFA7F3D0),
            const Color(0xFF047857),
            Icons.check_circle_outline,
            'Yield: ${eval.yieldPercentage.toStringAsFixed(1)}% — Pas sesuai rasio konversi',
          ),
          SmartYieldLevel.under => (
            const Color(0xFFEFF6FF),
            const Color(0xFFBFDBFE),
            const Color(0xFF1D4ED8),
            Icons.info_outline,
            'Yield: ${eval.yieldPercentage.toStringAsFixed(1)}% — Susut / selisih ${(100 - eval.yieldPercentage).toStringAsFixed(1)}% (HPP tetap terserap 100% ke hasil)',
          ),
          SmartYieldLevel.over => (
            const Color(0xFFFFFBEB),
            const Color(0xFFFDE68A),
            const Color(0xFFB45309),
            Icons.warning_amber_rounded,
            'Yield: ${eval.yieldPercentage.toStringAsFixed(1)}% — Surplus +${(eval.yieldPercentage - 100).toStringAsFixed(1)}% (Soft warning, tetap bisa disimpan)',
          ),
        };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              desc,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMultiLinesCard({
    required String title,
    required String subtitle,
    required List<_MultiLineControllers> lines,
    required bool isSource,
    required bool canAddOrRemove,
    required int minRows,
    required bool canViewHpp,
    required bool showFactor,
    required List<OneToManyLineAllocation> allocations,
    required double manyToOneTotalSourceCost,
  }) {
    final isOneToManyTarget =
        !isSource && _conversionType == StockConversionType.oneToMany;
    final isManyToOneTarget =
        !isSource && _conversionType == StockConversionType.manyToOne;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SolluColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SolluColors.border),
      ),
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
                      title,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: SolluColors.textDark,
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
              if (canAddOrRemove)
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      lines.add(
                        _MultiLineControllers(
                          ConversionFormMultiLine(
                            conversionFactor: showFactor ? 1.0 : null,
                          ),
                        ),
                      );
                    });
                  },
                  icon: const Icon(Icons.add, size: 14),
                  label: Text(isSource ? 'Tambah Bahan' : 'Tambah Pecahan'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SolluColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(0, 30),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(7),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < lines.length; i++) ...[
            if (i > 0) const Divider(height: 16, color: SolluColors.border),
            Builder(
              builder: (_) {
                final row = lines[i];
                final m = row.model;
                final alloc = isOneToManyTarget && i < allocations.length
                    ? allocations[i]
                    : null;
                final manyToOneUnitCost = isManyToOneTarget && m.qty > 0
                    ? manyToOneTotalSourceCost / m.qty
                    : 0.0;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          flex: 5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${isSource ? 'Bahan Sumber' : 'Barang Hasil'} ${lines.length > 1 ? '#${i + 1}' : ''}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: SolluColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 4),
                              _CompactSelectorBox(
                                text: m.hasItem ? '${m.name} (${m.uom})' : '',
                                placeholder: 'Pilih barang dari gudang...',
                                onTap: () => _pickMultiItem(
                                  isSource: isSource,
                                  index: i,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.hasItem ? 'Qty (${m.uom}) *' : 'Qty *',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: SolluColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 4),
                              _buildQtyInput(
                                controller: row.qtyCtrl,
                                hint: '1',
                                onChanged: (v) {
                                  final parsed =
                                      double.tryParse(v.replaceAll(',', '.')) ??
                                      0.0;
                                  setState(() {
                                    m.qty = parsed;
                                    m.baseQty = parsed;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                        if (showFactor) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'Faktor (1 : X)',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: SolluColors.textDark,
                                        ),
                                      ),
                                    ),
                                    if (m.autoFactor)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 1,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFECFDF5),
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: const Text(
                                          'Auto',
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF047857),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                _buildQtyInput(
                                  controller: row.factorCtrl,
                                  hint: '1',
                                  onChanged: (v) {
                                    final parsed = double.tryParse(
                                      v.replaceAll(',', '.'),
                                    );
                                    setState(() {
                                      m.conversionFactor = parsed;
                                      m.autoFactor = false;
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (canAddOrRemove && lines.length > minRows) ...[
                          const SizedBox(width: 4),
                          IconButton(
                            tooltip: 'Hapus baris',
                            onPressed: () {
                              setState(() {
                                final removed = lines.removeAt(i);
                                removed.dispose();
                              });
                            },
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 17,
                              color: SolluColors.danger,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (m.hasItem) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        children: [
                          Text(
                            'Stok saat ini: ${StockConversionPdfService.formatQty(m.currentStock)} ${m.uom}',
                            style: TextStyle(
                              fontSize: 11,
                              color: isSource && m.qty > m.currentStock
                                  ? SolluColors.danger
                                  : SolluColors.textMuted,
                              fontWeight: isSource && m.qty > m.currentStock
                                  ? FontWeight.w700
                                  : FontWeight.normal,
                            ),
                          ),
                          if (isSource && canViewHpp)
                            Text(
                              'HPP/unit: ${StockConversionPdfService.formatRupiah(m.averageCost ?? 0)} • Subtotal: ${StockConversionPdfService.formatRupiah(m.estimatedTotalCost ?? 0)}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: SolluColors.textDark,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          if (isManyToOneTarget && canViewHpp)
                            Text(
                              'Est. HPP/unit: ${StockConversionPdfService.formatRupiah(manyToOneUnitCost)} • Total Masuk: ${StockConversionPdfService.formatRupiah(manyToOneTotalSourceCost)}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: SolluColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          if (isOneToManyTarget && alloc != null) ...[
                            Text(
                              'Porsi Alokasi: ${(alloc.ratio * 100).toStringAsFixed(1)}%',
                              style: const TextStyle(
                                fontSize: 11,
                                color: SolluColors.info,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (_allocationMethod ==
                                    StockConversionAllocationMethod
                                        .salesValue &&
                                m.sellingPrice > 0)
                              Text(
                                'Harga Jual Ref: ${StockConversionPdfService.formatRupiah(m.sellingPrice)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: SolluColors.textMuted,
                                ),
                              ),
                            if (canViewHpp)
                              Text(
                                'Est. HPP/unit: ${StockConversionPdfService.formatRupiah(alloc.unitCost)} • Subtotal: ${StockConversionPdfService.formatRupiah(alloc.totalCost)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: SolluColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ],
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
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
  final String? fromOutletId;
  final String? toOutletId;
  final StockConversionType? templateType;

  const _TemplatePickerModal({
    this.fromOutletId,
    this.toOutletId,
    this.templateType = StockConversionType.oneToOne,
  });

  static Future<_TemplatePickerSelection?> show(
    BuildContext context, {
    String? fromOutletId,
    String? toOutletId,
    StockConversionType? templateType = StockConversionType.oneToOne,
  }) {
    return showDialog<_TemplatePickerSelection>(
      context: context,
      barrierDismissible: true,
      builder: (_) => _TemplatePickerModal(
        fromOutletId: fromOutletId,
        toOutletId: toOutletId,
        templateType: templateType,
      ),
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
            templateType: widget.templateType?.value,
            filterByOutlet: true,
            fromOutletId: widget.fromOutletId,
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
                        final isOneToOne =
                            tpl.templateType == StockConversionType.oneToOne;
                        final arrow = tpl.isBidirectional ? '⇄' : '→';
                        final ratioBadge = isOneToOne
                            ? (tpl.suggestedReversed
                                  ? '${StockConversionPdfService.formatQty(tpl.targetQty)} $arrow ${StockConversionPdfService.formatQty(tpl.sourceQty)}'
                                  : '${StockConversionPdfService.formatQty(tpl.sourceQty)} $arrow ${StockConversionPdfService.formatQty(tpl.targetQty)}')
                            : tpl.templateType.label;
                        final srcCode = tpl.suggestedReversed
                            ? (tpl.targetCode ?? '-')
                            : (tpl.sourceCode ?? '-');
                        final tgtCode = tpl.suggestedReversed
                            ? (tpl.sourceCode ?? '-')
                            : (tpl.targetCode ?? '-');
                        final srcStock = tpl.suggestedReversed
                            ? tpl.targetAtFromStock
                            : tpl.sourceCurrentStock;
                        final subtitleLeft = isOneToOne
                            ? 'Kode: $srcCode → $tgtCode'
                            : '${tpl.sourceLines.length} sumber → ${tpl.targetLines.length} hasil';
                        final subtitleRight = isOneToOne
                            ? 'Stok asal: ${StockConversionPdfService.formatQty(srcStock)}'
                            : (tpl.allocationMethod?.label ?? 'Bundling');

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
                                              subtitleLeft,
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
                                            subtitleRight,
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
