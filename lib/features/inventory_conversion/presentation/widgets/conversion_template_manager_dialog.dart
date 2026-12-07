import 'dart:async';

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
  Timer? _debounce;
  String _search = '';
  bool _isLoading = true;
  String? _errorMessage;
  List<ConversionTemplateModel> _templates = const [];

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

  Future<void> _openEditor({ConversionTemplateModel? existing}) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _TemplateEditorModal(existing: existing),
    );
    if (saved == true && mounted) {
      _loadTemplates();
    }
  }

  Future<void> _deleteTemplate(ConversionTemplateModel tpl) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Template Rasio'),
        content: Text(
          'Hapus template "${tpl.displayTitle}"? Tindakan ini tidak dapat dibatalkan.',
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
            child: const Text('Ya, Hapus'),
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
      _loadTemplates();
    }
  }

  @override
  Widget build(BuildContext context) {
    final policy = ref.watch(inventoryConversionPolicyProvider);

    return Dialog(
      backgroundColor: SolluColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760, maxHeight: 650),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kelola Template Rasio Konversi',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: SolluColors.textDark,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Simpan rasio baku (mis. 1 Dus = 24 Pcs) untuk mempercepat input konversi',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: SolluColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (policy.canCreate)
                    ElevatedButton.icon(
                      onPressed: () => _openEditor(),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Tambah Template'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SolluColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size(0, 34),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  const SizedBox(width: 6),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: SolluColors.textMuted),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: SolluColors.border),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: SolluFilterSearch(
                controller: _searchCtrl,
                value: _search,
                placeholder: 'Cari nama template atau nama/kode/barcode barang...',
                onChanged: _onSearchChanged,
                onClear: () {
                  _searchCtrl.clear();
                  _onSearchChanged('');
                },
              ),
            ),

            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.cloud_off,
                              size: 36,
                              color: SolluColors.warning,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _errorMessage!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: SolluColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: _loadTemplates,
                              icon: const Icon(Icons.refresh, size: 15),
                              label: const Text('Coba Lagi'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _templates.isEmpty
                  ? const Center(
                      child: Text(
                        'Belum ada template rasio konversi tersimpan.',
                        style: TextStyle(
                          fontSize: 13,
                          color: SolluColors.textMuted,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      itemCount: _templates.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, idx) {
                        final tpl = _templates[idx];
                        return Container(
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
                                        Flexible(
                                          child: Text(
                                            tpl.displayTitle,
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.bold,
                                              color: SolluColors.textDark,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (tpl.isBidirectional) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFE0F2FE),
                                              borderRadius:
                                                  BorderRadius.circular(5),
                                            ),
                                            child: const Text(
                                              '⇄ Bolak-Balik',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: SolluColors.info,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${StockConversionPdfService.formatQty(tpl.sourceQty)} ${tpl.sourceUom} ${tpl.sourceName} → ${StockConversionPdfService.formatQty(tpl.targetQty)} ${tpl.targetUom} ${tpl.targetName}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: SolluColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (policy.canUpdate)
                                IconButton(
                                  tooltip: 'Ubah Template',
                                  onPressed: () => _openEditor(existing: tpl),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                    color: SolluColors.info,
                                  ),
                                ),
                              if (policy.canDeleteDirectly)
                                IconButton(
                                  tooltip: 'Hapus Template',
                                  onPressed: () => _deleteTemplate(tpl),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                    color: SolluColors.danger,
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

class _TemplateEditorModal extends ConsumerStatefulWidget {
  final ConversionTemplateModel? existing;

  const _TemplateEditorModal({this.existing});

  @override
  ConsumerState<_TemplateEditorModal> createState() =>
      _TemplateEditorModalState();
}

class _TemplateEditorModalState extends ConsumerState<_TemplateEditorModal> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _srcQtyCtrl;
  late final TextEditingController _tgtQtyCtrl;

  String _sourceId = '';
  String _sourceName = '';
  String _sourceUom = 'Pcs';
  String _targetId = '';
  String _targetName = '';
  String _targetUom = 'Pcs';
  bool _isBidirectional = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _srcQtyCtrl = TextEditingController(
      text: e != null ? StockConversionPdfService.formatQty(e.sourceQty) : '1',
    );
    _tgtQtyCtrl = TextEditingController(
      text: e != null ? StockConversionPdfService.formatQty(e.targetQty) : '1',
    );
    if (e != null) {
      _sourceId = e.sourceInventoryItemId;
      _sourceName = e.sourceName;
      _sourceUom = e.sourceUom;
      _targetId = e.targetInventoryItemId;
      _targetName = e.targetName;
      _targetUom = e.targetUom;
      _isBidirectional = e.isBidirectional;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _srcQtyCtrl.dispose();
    _tgtQtyCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickItem({required bool isSource}) async {
    final picked = await ConversionItemPickerDialog.show(
      context,
      title: isSource ? 'Pilih Barang Sumber' : 'Pilih Barang Tujuan',
      role: 'all',
      excludeItemId: isSource ? _targetId : _sourceId,
      selectedItemId: isSource ? _sourceId : _targetId,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isSource) {
        _sourceId = picked.inventoryItemId;
        _sourceName = picked.name;
        _sourceUom = picked.uom;
      } else {
        _targetId = picked.inventoryItemId;
        _targetName = picked.name;
        _targetUom = picked.uom;
      }
    });
  }

  Future<void> _save() async {
    final srcQty = double.tryParse(_srcQtyCtrl.text.replaceAll(',', '.')) ?? 0;
    final tgtQty = double.tryParse(_tgtQtyCtrl.text.replaceAll(',', '.')) ?? 0;
    if (_sourceId.isEmpty || _targetId.isEmpty || _sourceId == _targetId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih Barang Sumber dan Barang Tujuan yang berbeda.'),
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
    final res = widget.existing != null
        ? await repo.updateTemplate(
            templateId: widget.existing!.id,
            actorId: actorId,
            name: _nameCtrl.text,
            sourceInventoryItemId: _sourceId,
            targetInventoryItemId: _targetId,
            sourceQty: srcQty,
            targetQty: tgtQty,
            isBidirectional: _isBidirectional,
          )
        : await repo.createTemplate(
            actorId: actorId,
            name: _nameCtrl.text,
            sourceInventoryItemId: _sourceId,
            targetInventoryItemId: _targetId,
            sourceQty: srcQty,
            targetQty: tgtQty,
            isBidirectional: _isBidirectional,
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
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      title: Text(
        widget.existing != null
            ? 'Ubah Template Rasio'
            : 'Tambah Template Rasio',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: 'Nama Template (Opsional)',
                hintText: 'Mis. Pecah Dus Aqua 600ml',
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _ItemButtonField(
              label: 'Barang Sumber *',
              valueText: _sourceName.isEmpty
                  ? 'Pilih barang sumber...'
                  : '$_sourceName ($_sourceUom)',
              hasValue: _sourceName.isNotEmpty,
              onTap: () => _pickItem(isSource: true),
            ),
            const SizedBox(height: 10),
            _ItemButtonField(
              label: 'Barang Tujuan *',
              valueText: _targetName.isEmpty
                  ? 'Pilih barang tujuan...'
                  : '$_targetName ($_targetUom)',
              hasValue: _targetName.isNotEmpty,
              onTap: () => _pickItem(isSource: false),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _srcQtyCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Qty Sumber ($_sourceUom)',
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    '→',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _tgtQtyCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Qty Hasil ($_targetUom)',
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _isBidirectional,
              onChanged: (v) => setState(() => _isBidirectional = v ?? false),
              title: const Text(
                'Bisa dibalik arahnya (Bidirectional)',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Misalnya bisa digunakan baik Dus → Pcs maupun Pcs → Dus',
                style: TextStyle(fontSize: 11, color: SolluColors.textMuted),
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: SolluColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Simpan Template'),
        ),
      ],
    );
  }
}

class _ItemButtonField extends StatelessWidget {
  final String label;
  final String valueText;
  final bool hasValue;
  final VoidCallback onTap;

  const _ItemButtonField({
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
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: SolluColors.border),
              color: SolluColors.surface,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    valueText,
                    style: TextStyle(
                      fontSize: 13,
                      color: hasValue
                          ? SolluColors.textDark
                          : SolluColors.textMuted,
                    ),
                    overflow: TextOverflow.ellipsis,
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
