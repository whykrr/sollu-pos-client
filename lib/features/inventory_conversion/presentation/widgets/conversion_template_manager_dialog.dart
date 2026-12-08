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

/// Full CRUD Template Rasio Konversi dialog — 1:1 parity with `ConversionTemplateManagerPopUp.vue`.
class ConversionTemplateManagerDialog extends ConsumerStatefulWidget {
  const ConversionTemplateManagerDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const ConversionTemplateManagerDialog(),
    );
  }

  @override
  ConsumerState<ConversionTemplateManagerDialog> createState() =>
      _ConversionTemplateManagerDialogState();
}

class _TemplateFormLine {
  String inventoryItemId;
  String name;
  String uom;
  final TextEditingController qtyCtrl;
  final TextEditingController factorCtrl;

  _TemplateFormLine({
    this.inventoryItemId = '',
    this.name = '',
    this.uom = 'Pcs',
    String qty = '1',
    String factor = '1',
  })  : qtyCtrl = TextEditingController(text: qty),
        factorCtrl = TextEditingController(text: factor);

  void dispose() {
    qtyCtrl.dispose();
    factorCtrl.dispose();
  }
}

class _ConversionTemplateManagerDialogState
    extends ConsumerState<ConversionTemplateManagerDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _srcQtyCtrl = TextEditingController(text: '1');
  final TextEditingController _tgtQtyCtrl = TextEditingController(text: '1');
  final ScrollController _tableHScrollCtrl = ScrollController();

  Timer? _debounce;
  String _search = '';
  String? _filterType;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;
  List<ConversionTemplateModel> _templates = const [];

  // Inline Create/Edit form state
  ConversionTemplateModel? _editingTemplate;
  StockConversionType _formType = StockConversionType.oneToOne;
  StockConversionAllocationMethod _allocationMethod =
      StockConversionAllocationMethod.conversionFactor;
  String _sourceId = '';
  String _sourceName = '';
  String _sourceUom = 'Pcs';
  String _targetId = '';
  String _targetName = '';
  String _targetUom = 'Pcs';
  bool _isBidirectional = false;
  bool _isActive = true;
  final List<_TemplateFormLine> _multiSources = [];
  final List<_TemplateFormLine> _multiTargets = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadTemplates();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _nameCtrl.dispose();
    _srcQtyCtrl.dispose();
    _tgtQtyCtrl.dispose();
    _tableHScrollCtrl.dispose();
    _disposeMultiLines();
    super.dispose();
  }

  void _disposeMultiLines() {
    for (final line in _multiSources) {
      line.dispose();
    }
    for (final line in _multiTargets) {
      line.dispose();
    }
    _multiSources.clear();
    _multiTargets.clear();
  }

  void _seedDefaultMultiLines(StockConversionType type) {
    _disposeMultiLines();
    if (type == StockConversionType.manyToOne) {
      _multiSources.addAll([
        _TemplateFormLine(
          inventoryItemId: _sourceId,
          name: _sourceName,
          uom: _sourceUom,
          qty: _srcQtyCtrl.text,
        ),
        _TemplateFormLine(),
      ]);
      _multiTargets.add(
        _TemplateFormLine(
          inventoryItemId: _targetId,
          name: _targetName,
          uom: _targetUom,
          qty: _tgtQtyCtrl.text,
        ),
      );
    } else if (type == StockConversionType.oneToMany) {
      _multiSources.add(
        _TemplateFormLine(
          inventoryItemId: _sourceId,
          name: _sourceName,
          uom: _sourceUom,
          qty: _srcQtyCtrl.text,
        ),
      );
      _multiTargets.addAll([
        _TemplateFormLine(
          inventoryItemId: _targetId,
          name: _targetName,
          uom: _targetUom,
          qty: _tgtQtyCtrl.text,
          factor: '1',
        ),
        _TemplateFormLine(factor: '1'),
      ]);
    }
  }

  Future<void> _loadTemplates() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final actorId = ref.read(inventoryConversionPolicyProvider).activeEmployeeId;
      final list = await ref
          .read(stockConversionRepositoryProvider)
          .fetchTemplates(
            actorId: actorId,
            search: _search,
            templateType: _filterType,
            filterByOutlet: false,
            limit: 50,
          );
      if (mounted) {
        setState(() {
          _templates = list;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage =
              'Gagal memuat template. Mengelola template membutuhkan koneksi internet aktif ke server.';
        });
      }
    }
  }

  void _onSearchChanged(String val) {
    setState(() => _search = val);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _loadTemplates);
  }

  void _resetForm() {
    setState(() {
      _editingTemplate = null;
      _formType = StockConversionType.oneToOne;
      _allocationMethod = StockConversionAllocationMethod.conversionFactor;
      _nameCtrl.clear();
      _sourceId = '';
      _sourceName = '';
      _sourceUom = 'Pcs';
      _targetId = '';
      _targetName = '';
      _targetUom = 'Pcs';
      _srcQtyCtrl.text = '1';
      _tgtQtyCtrl.text = '1';
      _isBidirectional = false;
      _isActive = true;
      _disposeMultiLines();
    });
  }

  void _startEdit(ConversionTemplateModel tpl) {
    setState(() {
      _editingTemplate = tpl;
      _formType = tpl.templateType;
      _allocationMethod =
          tpl.allocationMethod ??
          StockConversionAllocationMethod.conversionFactor;
      _nameCtrl.text = tpl.name ?? '';
      _sourceId = tpl.sourceInventoryItemId;
      _sourceName = tpl.sourceName;
      _sourceUom = tpl.sourceUom;
      _targetId = tpl.targetInventoryItemId;
      _targetName = tpl.targetName;
      _targetUom = tpl.targetUom;
      _srcQtyCtrl.text = StockConversionPdfService.formatQty(tpl.sourceQty);
      _tgtQtyCtrl.text = StockConversionPdfService.formatQty(tpl.targetQty);
      _isBidirectional = tpl.isBidirectional;
      _isActive = tpl.isActive;

      _disposeMultiLines();
      if (tpl.templateType != StockConversionType.oneToOne) {
        for (final line in tpl.sourceLines) {
          _multiSources.add(
            _TemplateFormLine(
              inventoryItemId: line.inventoryItemId,
              name: line.name,
              uom: line.uom,
              qty: StockConversionPdfService.formatQty(line.qty),
            ),
          );
        }
        for (final line in tpl.targetLines) {
          _multiTargets.add(
            _TemplateFormLine(
              inventoryItemId: line.inventoryItemId,
              name: line.name,
              uom: line.uom,
              qty: StockConversionPdfService.formatQty(line.qty),
              factor: StockConversionPdfService.formatQty(
                line.conversionFactor ?? 1.0,
              ),
            ),
          );
        }
        if (tpl.templateType == StockConversionType.manyToOne) {
          while (_multiSources.length < 2) {
            _multiSources.add(_TemplateFormLine());
          }
          if (_multiTargets.isEmpty) {
            _multiTargets.add(_TemplateFormLine());
          }
        } else {
          if (_multiSources.isEmpty) {
            _multiSources.add(_TemplateFormLine());
          }
          while (_multiTargets.length < 2) {
            _multiTargets.add(_TemplateFormLine(factor: '1'));
          }
        }
      }
    });
  }

  void _onFormTypeChanged(StockConversionType nextType) {
    if (_formType == nextType) return;
    setState(() {
      _formType = nextType;
      if (nextType == StockConversionType.oneToOne) {
        _disposeMultiLines();
      } else {
        _seedDefaultMultiLines(nextType);
      }
    });
  }

  Future<void> _pickMultiLineItem({
    required bool isSource,
    required int index,
  }) async {
    final targetList = isSource ? _multiSources : _multiTargets;
    if (index < 0 || index >= targetList.length) return;
    final current = targetList[index];
    final picked = await ConversionItemPickerDialog.show(
      context,
      title: isSource ? 'Pilih Barang Sumber' : 'Pilih Barang Hasil',
      role: 'all',
      selectedItemId: current.inventoryItemId,
    );
    if (picked == null || !mounted) return;

    final oppositeList = isSource ? _multiTargets : _multiSources;
    if (oppositeList.any((l) => l.inventoryItemId == picked.inventoryItemId)) {
      _showError('Barang yang sama tidak bisa menjadi sumber dan hasil sekaligus.');
      return;
    }
    if (targetList.asMap().entries.any(
      (e) => e.key != index && e.value.inventoryItemId == picked.inventoryItemId,
    )) {
      _showError('Barang ini sudah ada di daftar ${isSource ? 'sumber' : 'hasil'}.');
      return;
    }

    setState(() {
      current.inventoryItemId = picked.inventoryItemId;
      current.name = picked.name;
      current.uom = picked.uom;
    });
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: SolluColors.danger,
      ),
    );
  }

  Future<void> _pickItem({required bool isSource}) async {
    final picked = await ConversionItemPickerDialog.show(
      context,
      title: isSource ? 'Pilih Barang Sumber' : 'Pilih Barang Tujuan',
      role: 'all',
      excludeItemId: isSource ? null : _sourceId,
      selectedItemId: isSource ? _sourceId : _targetId,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isSource) {
        _sourceId = picked.inventoryItemId;
        _sourceName = picked.name;
        _sourceUom = picked.uom;
        if (_targetId == picked.inventoryItemId) {
          _targetId = '';
          _targetName = '';
          _targetUom = 'Pcs';
        }
      } else {
        _targetId = picked.inventoryItemId;
        _targetName = picked.name;
        _targetUom = picked.uom;
      }
    });
  }

  Future<void> _saveTemplate() async {
    final actorId = ref.read(inventoryConversionPolicyProvider).activeEmployeeId;
    if (actorId == null || actorId.isEmpty) return;

    final repo = ref.read(stockConversionRepositoryProvider);
    final tplName = _nameCtrl.text.trim();

    if (_formType == StockConversionType.oneToOne) {
      final srcQty = double.tryParse(_srcQtyCtrl.text.replaceAll(',', '.')) ?? 0;
      final tgtQty = double.tryParse(_tgtQtyCtrl.text.replaceAll(',', '.')) ?? 0;

      if (_sourceId.isEmpty || _targetId.isEmpty) {
        _showError('Pilih barang sumber dan barang tujuan terlebih dahulu ya.');
        return;
      }
      if (_sourceId == _targetId) {
        _showError('Barang sumber dan barang tujuan harus berbeda.');
        return;
      }
      if (srcQty <= 0 || tgtQty <= 0) {
        _showError('Kuantitas sumber dan hasil harus lebih dari 0.');
        return;
      }

      setState(() => _isSaving = true);
      final res = _editingTemplate != null
          ? await repo.updateTemplate(
              templateId: _editingTemplate!.id,
              actorId: actorId,
              name: tplName.isEmpty ? _editingTemplate!.name : tplName,
              templateType: StockConversionType.oneToOne,
              sourceInventoryItemId: _sourceId,
              targetInventoryItemId: _targetId,
              sourceQty: srcQty,
              targetQty: tgtQty,
              isBidirectional: _isBidirectional,
              isActive: _isActive,
            )
          : await repo.createTemplate(
              actorId: actorId,
              name: tplName.isEmpty ? null : tplName,
              templateType: StockConversionType.oneToOne,
              sourceInventoryItemId: _sourceId,
              targetInventoryItemId: _targetId,
              sourceQty: srcQty,
              targetQty: tgtQty,
              isBidirectional: _isBidirectional,
              isActive: _isActive,
            );

      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.message),
          backgroundColor: res.success ? SolluColors.success : SolluColors.danger,
        ),
      );
      if (res.success) {
        _resetForm();
        _loadTemplates();
      }
      return;
    }

    // Multi-type validation (many_to_one or one_to_many)
    final minSources = _formType == StockConversionType.manyToOne ? 2 : 1;
    final minTargets = _formType == StockConversionType.oneToMany ? 2 : 1;

    final sourcesPayload = <Map<String, dynamic>>[];
    final sourceIds = <String>{};
    for (final line in _multiSources) {
      if (line.inventoryItemId.isEmpty) continue;
      final qty = double.tryParse(line.qtyCtrl.text.replaceAll(',', '.')) ?? 0;
      if (qty <= 0) {
        _showError('Semua kuantitas barang sumber harus lebih dari 0.');
        return;
      }
      if (!sourceIds.add(line.inventoryItemId)) {
        _showError('Barang sumber tidak boleh duplikat.');
        return;
      }
      sourcesPayload.add({
        'inventory_item_id': line.inventoryItemId,
        'qty': qty,
      });
    }

    final targetsPayload = <Map<String, dynamic>>[];
    final targetIds = <String>{};
    for (final line in _multiTargets) {
      if (line.inventoryItemId.isEmpty) continue;
      final qty = double.tryParse(line.qtyCtrl.text.replaceAll(',', '.')) ?? 0;
      if (qty <= 0) {
        _showError('Semua kuantitas barang hasil harus lebih dari 0.');
        return;
      }
      if (!targetIds.add(line.inventoryItemId)) {
        _showError('Barang hasil tidak boleh duplikat.');
        return;
      }
      if (sourceIds.contains(line.inventoryItemId)) {
        _showError('Barang sumber dan hasil harus berbeda.');
        return;
      }
      final factor =
          double.tryParse(line.factorCtrl.text.replaceAll(',', '.')) ?? 0;
      if (_formType == StockConversionType.oneToMany &&
          _allocationMethod == StockConversionAllocationMethod.conversionFactor &&
          factor <= 0) {
        _showError(
          'Faktor rasio semua barang hasil harus lebih dari 0.',
        );
        return;
      }
      targetsPayload.add({
        'inventory_item_id': line.inventoryItemId,
        'qty': qty,
        if (_formType == StockConversionType.oneToMany &&
            _allocationMethod ==
                StockConversionAllocationMethod.conversionFactor)
          'conversion_factor': factor,
      });
    }

    if (sourcesPayload.length < minSources) {
      _showError(
        _formType == StockConversionType.manyToOne
            ? 'Template Banyak-ke-1 membutuhkan minimal 2 barang sumber.'
            : 'Pilih barang sumber terlebih dahulu.',
      );
      return;
    }
    if (targetsPayload.length < minTargets) {
      _showError(
        _formType == StockConversionType.oneToMany
            ? 'Template 1-ke-Banyak membutuhkan minimal 2 barang hasil.'
            : 'Pilih barang hasil terlebih dahulu.',
      );
      return;
    }

    setState(() => _isSaving = true);
    final res = _editingTemplate != null
        ? await repo.updateTemplate(
            templateId: _editingTemplate!.id,
            actorId: actorId,
            name: tplName.isEmpty ? null : tplName,
            templateType: _formType,
            allocationMethod: _formType == StockConversionType.oneToMany
                ? _allocationMethod
                : null,
            sources: sourcesPayload,
            targets: targetsPayload,
            isActive: _isActive,
          )
        : await repo.createTemplate(
            actorId: actorId,
            name: tplName.isEmpty ? null : tplName,
            templateType: _formType,
            allocationMethod: _formType == StockConversionType.oneToMany
                ? _allocationMethod
                : null,
            sources: sourcesPayload,
            targets: targetsPayload,
            isActive: _isActive,
          );

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? SolluColors.success : SolluColors.danger,
      ),
    );
    if (res.success) {
      _resetForm();
      _loadTemplates();
    }
  }

  Future<void> _deleteTemplate(ConversionTemplateModel tpl) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Template Rasio Ini?'),
        content: const Text(
          'Dokumen konversi yang sudah dibuat sebelumnya tidak akan terpengaruh.',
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
              elevation: 0,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final actorId = ref.read(inventoryConversionPolicyProvider).activeEmployeeId;
    if (actorId == null || actorId.isEmpty) return;

    final res = await ref
        .read(stockConversionRepositoryProvider)
        .deleteTemplate(templateId: tpl.id, actorId: actorId);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? SolluColors.success : SolluColors.danger,
      ),
    );
    if (res.success) {
      if (_editingTemplate?.id == tpl.id) {
        _resetForm();
      }
      _loadTemplates();
    }
  }

  @override
  Widget build(BuildContext context) {
    final policy = ref.watch(inventoryConversionPolicyProvider);
    final canManage = policy.canCreate || policy.canUpdate;

    return Dialog(
      backgroundColor: SolluColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880, maxHeight: 720),
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Template Rasio Konversi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: SolluColors.textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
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
                  // Inline Form Tambah / Edit Template
                  if (canManage) ...[
                    _buildInlineForm(),
                    const SizedBox(height: 12),
                  ],

                  // Filter Tipe + Search Bar
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: SolluFilterSearch(
                          controller: _searchCtrl,
                          value: _search,
                          placeholder:
                              'Cari template, nama barang, kode, atau barcode...',
                          onChanged: _onSearchChanged,
                          onClear: () {
                            _searchCtrl.clear();
                            _onSearchChanged('');
                          },
                        ),
                      ),
                      _buildTypeFilterBar(),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Table / List
                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_errorMessage != null)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: SolluColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: SolluColors.border),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.cloud_off,
                            size: 32,
                            color: SolluColors.warning,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              color: SolluColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: _loadTemplates,
                            icon: const Icon(Icons.refresh, size: 15),
                            label: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    )
                  else if (_templates.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: SolluColors.surfaceMuted.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: SolluColors.borderHover),
                      ),
                      child: Text(
                        _search.trim().isNotEmpty
                            ? 'Template rasio yang kamu cari tidak ditemukan.'
                            : 'Belum ada template rasio konversi. Tambahkan preset di atas agar staf gudang tidak perlu menghitung rasio manual.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: SolluColors.textMuted,
                        ),
                      ),
                    )
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        if (constraints.maxWidth >= 600) {
                          return _buildDesktopTable(
                            constraints.maxWidth,
                            policy,
                          );
                        }
                        return _buildMobileCards(policy);
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeFilterBar() {
    final options = <(String?, String)>[
      (null, 'Semua'),
      ('one_to_one', '1 : 1'),
      ('many_to_one', 'Banyak → 1'),
      ('one_to_many', '1 → Banyak'),
    ];
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (val, label) in options)
          ChoiceChip(
            label: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: _filterType == val
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: _filterType == val
                    ? SolluColors.primary
                    : SolluColors.textMuted,
              ),
            ),
            selected: _filterType == val,
            onSelected: (_) {
              if (_filterType == val) return;
              setState(() => _filterType = val);
              _loadTemplates();
            },
            selectedColor: SolluColors.primary.withValues(alpha: 0.12),
            backgroundColor: SolluColors.surface,
            side: BorderSide(
              color: _filterType == val
                  ? SolluColors.primary
                  : SolluColors.border,
            ),
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
      ],
    );
  }

  Widget _buildInlineForm() {
    final isEditing = _editingTemplate != null;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SolluColors.surfaceMuted.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SolluColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isEditing
                      ? 'Edit Template Rasio'
                      : 'Tambah Template Rasio Baru',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: SolluColors.textDark,
                  ),
                ),
              ),
              if (isEditing)
                TextButton(
                  onPressed: _resetForm,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: SolluColors.textMuted,
                  ),
                  child: const Text(
                    'Batal Edit',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final type in StockConversionType.values)
                ChoiceChip(
                  label: Text(
                    type.label,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: _formType == type
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: _formType == type
                          ? Colors.white
                          : SolluColors.textDark,
                    ),
                  ),
                  selected: _formType == type,
                  onSelected: (_) => _onFormTypeChanged(type),
                  selectedColor: SolluColors.primary,
                  backgroundColor: SolluColors.surface,
                  side: BorderSide(
                    color: _formType == type
                        ? SolluColors.primary
                        : SolluColors.border,
                  ),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _nameCtrl,
            style: const TextStyle(fontSize: 12.5),
            decoration: InputDecoration(
              labelText: 'Nama Preset Template (Opsional)',
              labelStyle: const TextStyle(fontSize: 12),
              hintText: _formType == StockConversionType.manyToOne
                  ? 'Contoh: Bundling Paket Hampers Lebaran'
                  : _formType == StockConversionType.oneToMany
                      ? 'Contoh: Pecah Beras 25Kg ke Kemasan Kecil'
                      : 'Contoh: 1 Dus Aqua = 24 Pcs',
              hintStyle: const TextStyle(
                fontSize: 12,
                color: SolluColors.neutralMuted,
              ),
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
          const SizedBox(height: 8),
          if (_formType == StockConversionType.oneToOne)
            LayoutBuilder(
              builder: (context, constraints) {
                final twoCols = constraints.maxWidth >= 540;
                final srcPicker = _ItemSelectorField(
                  label: 'Barang Sumber *',
                  valueText: _sourceName.isEmpty
                      ? 'Pilih barang sumber (mis. Aqua Dus)...'
                      : '$_sourceName ($_sourceUom)',
                  hasValue: _sourceName.isNotEmpty,
                  onTap: () => _pickItem(isSource: true),
                );
                final tgtPicker = _ItemSelectorField(
                  label: 'Barang Tujuan *',
                  valueText: _targetName.isEmpty
                      ? 'Pilih barang tujuan (mis. Aqua 600ml Pcs)...'
                      : '$_targetName ($_targetUom)',
                  hasValue: _targetName.isNotEmpty,
                  onTap: () => _pickItem(isSource: false),
                );
                final srcQtyField = _QtyInputField(
                  label: 'Qty Sumber *',
                  controller: _srcQtyCtrl,
                );
                final tgtQtyField = _QtyInputField(
                  label: 'Qty Hasil *',
                  controller: _tgtQtyCtrl,
                );

                if (twoCols) {
                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: srcPicker),
                          const SizedBox(width: 8),
                          Expanded(child: tgtPicker),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(child: srcQtyField),
                          const SizedBox(width: 8),
                          Expanded(child: tgtQtyField),
                        ],
                      ),
                    ],
                  );
                }

                return Column(
                  children: [
                    srcPicker,
                    const SizedBox(height: 8),
                    tgtPicker,
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: srcQtyField),
                        const SizedBox(width: 8),
                        Expanded(child: tgtQtyField),
                      ],
                    ),
                  ],
                );
              },
            )
          else
            _buildMultiTypeTemplateFields(),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Wrap(
                spacing: 16,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (_formType == StockConversionType.oneToOne)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 44,
                          height: 26,
                          child: FittedBox(
                            fit: BoxFit.contain,
                            child: Switch.adaptive(
                              value: _isBidirectional,
                              activeTrackColor: SolluColors.primary,
                              onChanged: (v) =>
                                  setState(() => _isBidirectional = v),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'Bisa Dibalik (Bidirectional)',
                          style: TextStyle(
                            fontSize: 12,
                            color: SolluColors.textDark,
                          ),
                        ),
                      ],
                    ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 44,
                        height: 26,
                        child: FittedBox(
                          fit: BoxFit.contain,
                          child: Switch.adaptive(
                            value: _isActive,
                            activeTrackColor: SolluColors.primary,
                            onChanged: (v) => setState(() => _isActive = v),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Aktif',
                        style: TextStyle(
                          fontSize: 12,
                          color: SolluColors.textDark,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveTemplate,
                icon: _isSaving
                    ? const SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined, size: 15),
                label: Text(isEditing ? 'Simpan Perubahan' : 'Simpan Template'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SolluColors.primary,
                  foregroundColor: Colors.white,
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
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMultiTypeTemplateFields() {
    final isManyToOne = _formType == StockConversionType.manyToOne;
    final showFactor =
        !isManyToOne &&
        _allocationMethod == StockConversionAllocationMethod.conversionFactor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!isManyToOne) ...[
          const Text(
            'Metode Alokasi HPP Default',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: SolluColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final method in StockConversionAllocationMethod.values)
                ChoiceChip(
                  label: Text(
                    method.label,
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
                  onSelected: (_) =>
                      setState(() => _allocationMethod = method),
                  selectedColor: SolluColors.primary.withValues(alpha: 0.12),
                  backgroundColor: SolluColors.surface,
                  side: BorderSide(
                    color: _allocationMethod == method
                        ? SolluColors.primary
                        : SolluColors.border,
                  ),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
            ],
          ),
          const SizedBox(height: 10),
        ],
        _buildMultiLineSection(
          title: isManyToOne
              ? 'Daftar Bahan Sumber (Minimal 2) *'
              : 'Barang Induk Sumber *',
          lines: _multiSources,
          isSource: true,
          canAddOrRemove: isManyToOne,
          minRows: isManyToOne ? 2 : 1,
          showFactor: false,
        ),
        const SizedBox(height: 10),
        _buildMultiLineSection(
          title: isManyToOne
              ? 'Barang Hasil Bundling / Assembly *'
              : 'Daftar Pecahan Hasil (Minimal 2) *',
          lines: _multiTargets,
          isSource: false,
          canAddOrRemove: !isManyToOne,
          minRows: isManyToOne ? 1 : 2,
          showFactor: showFactor,
        ),
      ],
    );
  }

  Widget _buildMultiLineSection({
    required String title,
    required List<_TemplateFormLine> lines,
    required bool isSource,
    required bool canAddOrRemove,
    required int minRows,
    required bool showFactor,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: SolluColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SolluColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: SolluColors.textDark,
                  ),
                ),
              ),
              if (canAddOrRemove)
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      lines.add(_TemplateFormLine(factor: '1'));
                    });
                  },
                  icon: const Icon(Icons.add, size: 14),
                  label: Text(
                    isSource ? 'Tambah Bahan' : 'Tambah Pecahan',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: SolluColors.primary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          for (int i = 0; i < lines.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  flex: 5,
                  child: _ItemSelectorField(
                    label: 'Barang ${i + 1}',
                    valueText: lines[i].name.isEmpty
                        ? 'Pilih barang...'
                        : '${lines[i].name} (${lines[i].uom})',
                    hasValue: lines[i].name.isNotEmpty,
                    onTap: () => _pickMultiLineItem(
                      isSource: isSource,
                      index: i,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: _QtyInputField(
                    label: 'Qty',
                    controller: lines[i].qtyCtrl,
                  ),
                ),
                if (showFactor) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: _QtyInputField(
                      label: 'Faktor Rasio',
                      controller: lines[i].factorCtrl,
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
                      Icons.close,
                      size: 16,
                      color: SolluColors.danger,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDesktopTable(
    double maxWidth,
    InventoryConversionAccessPolicy policy,
  ) {
    final tableWidth = math.max(maxWidth, 680.0);
    const thStyle = TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
      color: SolluColors.textMuted,
    );

    return Container(
      decoration: BoxDecoration(
        color: SolluColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SolluColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Scrollbar(
        controller: _tableHScrollCtrl,
        thumbVisibility: tableWidth > maxWidth,
        child: SingleChildScrollView(
          controller: _tableHScrollCtrl,
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: tableWidth,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: const BoxDecoration(
                    color: SolluColors.surfaceMuted,
                    border: Border(
                      bottom: BorderSide(color: SolluColors.border),
                    ),
                  ),
                  child: const Row(
                    children: [
                      SizedBox(
                        width: 96,
                        child: Text('Tipe', style: thStyle),
                      ),
                      Expanded(
                        flex: 24,
                        child: Text('Barang Sumber', style: thStyle),
                      ),
                      SizedBox(
                        width: 110,
                        child: Text(
                          'Rasio / Alokasi',
                          textAlign: TextAlign.center,
                          style: thStyle,
                        ),
                      ),
                      Expanded(
                        flex: 24,
                        child: Text('Barang Tujuan', style: thStyle),
                      ),
                      SizedBox(
                        width: 82,
                        child: Text(
                          'Status',
                          textAlign: TextAlign.center,
                          style: thStyle,
                        ),
                      ),
                      SizedBox(
                        width: 82,
                        child: Text(
                          'Aksi',
                          textAlign: TextAlign.center,
                          style: thStyle,
                        ),
                      ),
                    ],
                  ),
                ),
                for (int i = 0; i < _templates.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  _buildDesktopRow(_templates[i], policy),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTypePill(StockConversionType type) {
    final (Color bg, Color fg, Color border, String label) = switch (type) {
      StockConversionType.oneToOne => (
        const Color(0xFFF1F5F9),
        SolluColors.textMuted,
        SolluColors.border,
        '1 : 1',
      ),
      StockConversionType.manyToOne => (
        const Color(0xFFEEF2FF),
        const Color(0xFF4338CA),
        const Color(0xFFC7D2FE),
        'Banyak → 1',
      ),
      StockConversionType.oneToMany => (
        const Color(0xFFECFDF5),
        const Color(0xFF047857),
        const Color(0xFFA7F3D0),
        '1 → Banyak',
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  String _summarizeLines(List<ConversionTemplateLineModel> lines) {
    if (lines.isEmpty) return '-';
    return lines
        .map(
          (l) =>
              '${StockConversionPdfService.formatQty(l.qty)} ${l.uom} ${l.name}',
        )
        .join(', ');
  }

  Widget _buildDesktopRow(
    ConversionTemplateModel tpl,
    InventoryConversionAccessPolicy policy,
  ) {
    final arrow = tpl.isBidirectional ? '⇄' : '→';
    final isOneToOne = tpl.templateType == StockConversionType.oneToOne;
    final srcTitle = isOneToOne
        ? tpl.sourceName
        : _summarizeLines(tpl.sourceLines);
    final srcSub = isOneToOne
        ? 'Kode: ${tpl.sourceCode ?? '-'} • ${tpl.sourceUom}'
        : (tpl.name != null && tpl.name!.trim().isNotEmpty
            ? 'Preset: ${tpl.name}'
            : '${tpl.sourceLines.length} item sumber');
    final tgtTitle = isOneToOne
        ? tpl.targetName
        : _summarizeLines(tpl.targetLines);
    final tgtSub = isOneToOne
        ? 'Kode: ${tpl.targetCode ?? '-'} • ${tpl.targetUom}'
        : '${tpl.targetLines.length} item hasil';
    final centerRatio = isOneToOne
        ? '${StockConversionPdfService.formatQty(tpl.sourceQty)} $arrow ${StockConversionPdfService.formatQty(tpl.targetQty)}'
        : (tpl.templateType == StockConversionType.oneToMany
            ? (tpl.allocationMethod?.label ?? 'Faktor Rasio')
            : '${tpl.sourceLines.length} → ${tpl.targetLines.length}');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 96,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _buildTypePill(tpl.templateType),
            ),
          ),
          Expanded(
            flex: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  srcTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: SolluColors.textDark,
                  ),
                ),
                Text(
                  srcSub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: SolluColors.neutralMuted,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 110,
            child: Text(
              centerRatio,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: SolluColors.textDark,
              ),
            ),
          ),
          Expanded(
            flex: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tgtTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: SolluColors.textDark,
                  ),
                ),
                Text(
                  tgtSub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: SolluColors.neutralMuted,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 82,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: tpl.isActive
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: tpl.isActive
                        ? const Color(0xFFA7F3D0)
                        : SolluColors.border,
                  ),
                ),
                child: Text(
                  tpl.isActive ? 'Aktif' : 'Nonaktif',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: tpl.isActive
                        ? SolluColors.success
                        : SolluColors.textMuted,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 82,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (policy.canUpdate)
                  IconButton(
                    tooltip: 'Edit Template',
                    onPressed: () => _startEdit(tpl),
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 16,
                      color: SolluColors.info,
                    ),
                  ),
                if (policy.canDeleteDirectly)
                  IconButton(
                    tooltip: 'Hapus Template',
                    onPressed: () => _deleteTemplate(tpl),
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 16,
                      color: SolluColors.danger,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileCards(InventoryConversionAccessPolicy policy) {
    return Column(
      children: [
        for (final tpl in _templates)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: SolluColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: SolluColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _buildTypePill(tpl.templateType),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              tpl.displayTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: SolluColors.textDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tpl.templateType == StockConversionType.oneToOne
                            ? '${StockConversionPdfService.formatQty(tpl.sourceQty)} ${tpl.sourceUom} ${tpl.isBidirectional ? '⇄' : '→'} ${StockConversionPdfService.formatQty(tpl.targetQty)} ${tpl.targetUom}'
                            : '${_summarizeLines(tpl.sourceLines)} → ${_summarizeLines(tpl.targetLines)}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: SolluColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (policy.canUpdate)
                  IconButton(
                    tooltip: 'Edit Template',
                    onPressed: () => _startEdit(tpl),
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 17,
                      color: SolluColors.info,
                    ),
                  ),
                if (policy.canDeleteDirectly)
                  IconButton(
                    tooltip: 'Hapus Template',
                    onPressed: () => _deleteTemplate(tpl),
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 17,
                      color: SolluColors.danger,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ItemSelectorField extends StatelessWidget {
  final String label;
  final String valueText;
  final bool hasValue;
  final VoidCallback onTap;

  const _ItemSelectorField({
    required this.label,
    required this.valueText,
    required this.hasValue,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: SolluColors.textDark,
          ),
        ),
        const SizedBox(height: 4),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: SolluColors.border),
              color: SolluColors.surface,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    valueText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: hasValue
                          ? SolluColors.textDark
                          : SolluColors.textMuted,
                    ),
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down,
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

class _QtyInputField extends StatelessWidget {
  final String label;
  final TextEditingController controller;

  const _QtyInputField({required this.label, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: SolluColors.textDark,
          ),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          style: const TextStyle(fontSize: 12.5),
          decoration: InputDecoration(
            filled: true,
            fillColor: SolluColors.surface,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 8,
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
    );
  }
}
