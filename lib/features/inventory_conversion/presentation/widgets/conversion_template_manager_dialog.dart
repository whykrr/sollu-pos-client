import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

class _ConversionTemplateManagerDialogState
    extends ConsumerState<ConversionTemplateManagerDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _srcQtyCtrl = TextEditingController(text: '1');
  final TextEditingController _tgtQtyCtrl = TextEditingController(text: '1');
  final ScrollController _tableHScrollCtrl = ScrollController();

  Timer? _debounce;
  String _search = '';
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;
  List<ConversionTemplateModel> _templates = const [];

  // Inline Create/Edit form state
  ConversionTemplateModel? _editingTemplate;
  String _sourceId = '';
  String _sourceName = '';
  String _sourceUom = 'Pcs';
  String _targetId = '';
  String _targetName = '';
  String _targetUom = 'Pcs';
  bool _isBidirectional = false;
  bool _isActive = true;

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
    _srcQtyCtrl.dispose();
    _tgtQtyCtrl.dispose();
    _tableHScrollCtrl.dispose();
    super.dispose();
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
    });
  }

  void _startEdit(ConversionTemplateModel tpl) {
    setState(() {
      _editingTemplate = tpl;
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
    });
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
    final srcQty = double.tryParse(_srcQtyCtrl.text.replaceAll(',', '.')) ?? 0;
    final tgtQty = double.tryParse(_tgtQtyCtrl.text.replaceAll(',', '.')) ?? 0;

    if (_sourceId.isEmpty || _targetId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Pilih barang sumber dan barang tujuan terlebih dahulu ya.',
          ),
          backgroundColor: SolluColors.danger,
        ),
      );
      return;
    }
    if (_sourceId == _targetId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Barang sumber dan barang tujuan harus berbeda.'),
          backgroundColor: SolluColors.danger,
        ),
      );
      return;
    }
    if (srcQty <= 0 || tgtQty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kuantitas sumber dan hasil harus lebih dari 0.'),
          backgroundColor: SolluColors.danger,
        ),
      );
      return;
    }

    final actorId = ref.read(inventoryConversionPolicyProvider).activeEmployeeId;
    if (actorId == null || actorId.isEmpty) return;

    setState(() => _isSaving = true);
    final repo = ref.read(stockConversionRepositoryProvider);
    final res = _editingTemplate != null
        ? await repo.updateTemplate(
            templateId: _editingTemplate!.id,
            actorId: actorId,
            name: _editingTemplate!.name,
            sourceInventoryItemId: _sourceId,
            targetInventoryItemId: _targetId,
            sourceQty: srcQty,
            targetQty: tgtQty,
            isBidirectional: _isBidirectional,
            isActive: _isActive,
          )
        : await repo.createTemplate(
            actorId: actorId,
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

                  // Search Bar
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 340),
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
          ),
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
                      Expanded(
                        flex: 26,
                        child: Text('Barang Sumber', style: thStyle),
                      ),
                      SizedBox(
                        width: 110,
                        child: Text(
                          'Rasio',
                          textAlign: TextAlign.center,
                          style: thStyle,
                        ),
                      ),
                      Expanded(
                        flex: 26,
                        child: Text('Barang Tujuan', style: thStyle),
                      ),
                      SizedBox(
                        width: 90,
                        child: Text(
                          'Status',
                          textAlign: TextAlign.center,
                          style: thStyle,
                        ),
                      ),
                      SizedBox(
                        width: 86,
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

  Widget _buildDesktopRow(
    ConversionTemplateModel tpl,
    InventoryConversionAccessPolicy policy,
  ) {
    final arrow = tpl.isBidirectional ? '⇄' : '→';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 26,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tpl.sourceName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: SolluColors.textDark,
                  ),
                ),
                Text(
                  'Kode: ${tpl.sourceCode ?? '-'} • ${tpl.sourceUom}',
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
              '${StockConversionPdfService.formatQty(tpl.sourceQty)} $arrow ${StockConversionPdfService.formatQty(tpl.targetQty)}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: SolluColors.textDark,
              ),
            ),
          ),
          Expanded(
            flex: 26,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tpl.targetName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: SolluColors.textDark,
                  ),
                ),
                Text(
                  'Kode: ${tpl.targetCode ?? '-'} • ${tpl.targetUom}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: SolluColors.neutralMuted,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 90,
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
            width: 86,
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
                      Text(
                        tpl.displayTitle,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: SolluColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${StockConversionPdfService.formatQty(tpl.sourceQty)} ${tpl.sourceUom} ${tpl.isBidirectional ? '⇄' : '→'} ${StockConversionPdfService.formatQty(tpl.targetQty)} ${tpl.targetUom}',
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
