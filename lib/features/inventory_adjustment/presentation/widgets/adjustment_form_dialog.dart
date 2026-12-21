import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/enums/document_draft_enums.dart';
import 'package:sollu_pos_client/core/enums/stock_adjustment_enums.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/document_draft/domain/document_draft_models.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/providers/document_draft_providers.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/widgets/pos_draft_dirty_guard_dialog.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/widgets/pos_draft_form_footer.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/data/stock_adjustment_pdf_service.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/domain/stock_adjustment_models.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/presentation/providers/stock_adjustment_providers.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/presentation/widgets/adjustment_item_picker_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

/// Create / Edit Draft Stock Adjustment dialog — 1:1 parity with `AdjustmentFormPopUp.vue`.
class AdjustmentFormDialog extends ConsumerStatefulWidget {
  final StockAdjustmentWithItems? existing;
  final DocumentDraftItem? initialDraft;

  const AdjustmentFormDialog({super.key, this.existing, this.initialDraft});

  static Future<bool?> show(
    BuildContext context, {
    StockAdjustmentWithItems? existing,
    DocumentDraftItem? initialDraft,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AdjustmentFormDialog(
        existing: existing,
        initialDraft: initialDraft,
      ),
    );
  }

  @override
  ConsumerState<AdjustmentFormDialog> createState() =>
      _AdjustmentFormDialogState();
}

class _AdjustmentFormDialogState extends ConsumerState<AdjustmentFormDialog> {
  final TextEditingController _notesController = TextEditingController();
  final List<AdjustmentFormLineItem> _items = [];
  final Map<String, TextEditingController> _qtyControllers = {};
  final Map<String, TextEditingController> _costControllers = {};
  final Map<String, TextEditingController> _descControllers = {};

  bool _notesExpanded = false;
  bool _isDirty = false;
  bool _isSubmitting = false;
  bool _isSavingDraft = false;
  String? _activeDraftId;
  String? _formError;

  bool get _isEditMode => widget.existing != null;
  bool get _isRevisingRejected =>
      widget.existing?.statusEnum == AdjustmentStatus.rejected;
  bool get _isFromDraft => _activeDraftId != null && _activeDraftId!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final initialDraft = widget.initialDraft;
    if (existing != null) {
      _notesController.text = existing.header.notes ?? '';
      _notesExpanded = _notesController.text.isNotEmpty;
      for (final row in existing.items) {
        final line = AdjustmentFormLineItem(
          inventoryItemId: row.inventoryItemId,
          name: row.itemName,
          sku: row.sku,
          uom: row.uom,
          currentStock: row.currentStockSnapshot ?? row.stockBefore ?? 0.0,
          reason: row.reason,
          qtyChange: row.qtyChange,
          unitCost: row.unitCost,
          description: row.description ?? '',
        );
        _items.add(line);
        _initControllersFor(line);
      }
    } else if (initialDraft != null) {
      _activeDraftId = initialDraft.id;
      final p = initialDraft.payload;
      _notesController.text = p['notes']?.toString() ?? '';
      _notesExpanded = _notesController.text.isNotEmpty;
      final rawItems = p['items'];
      if (rawItems is List) {
        for (final entry in rawItems.whereType<Map>()) {
          final invId = entry['inventory_item_id']?.toString() ?? '';
          if (invId.isEmpty) continue;
          final rawDelta = entry['qty_delta'] ?? entry['qty_change'];
          final line = AdjustmentFormLineItem(
            inventoryItemId: invId,
            name: entry['name']?.toString() ?? 'Barang',
            sku: entry['sku']?.toString(),
            uom: entry['uom']?.toString() ?? 'Pcs',
            currentStock: (entry['current_stock'] as num?)?.toDouble() ?? 0.0,
            reason: entry['reason']?.toString(),
            qtyChange: rawDelta is num
                ? rawDelta.toDouble()
                : double.tryParse(rawDelta?.toString() ?? ''),
            unitCost: (entry['unit_cost'] as num?)?.toDouble(),
            description: entry['description']?.toString() ?? '',
          );
          _items.add(line);
          _initControllersFor(line);
        }
      }
    }
  }

  void _initControllersFor(AdjustmentFormLineItem line) {
    _qtyControllers[line.inventoryItemId] = TextEditingController(
      text: line.qtyChange != null
          ? StockAdjustmentPdfService.formatQty(line.qtyChange)
          : '',
    );
    _costControllers[line.inventoryItemId] = TextEditingController(
      text: line.unitCost != null
          ? StockAdjustmentPdfService.formatQty(line.unitCost)
          : '',
    );
    _descControllers[line.inventoryItemId] = TextEditingController(
      text: line.description,
    );
  }

  @override
  void dispose() {
    _notesController.dispose();
    for (final c in _qtyControllers.values) {
      c.dispose();
    }
    for (final c in _costControllers.values) {
      c.dispose();
    }
    for (final c in _descControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  double get _netQtyChange =>
      _items.fold(0.0, (sum, item) => sum + (item.qtyChange ?? 0.0));

  Future<void> _openItemPicker() async {
    final picked = await AdjustmentItemPickerDialog.show(
      context,
      alreadySelectedIds: _items.map((e) => e.inventoryItemId).toSet(),
    );
    if (picked == null || picked.isEmpty || !mounted) return;

    setState(() {
      for (final p in picked) {
        if (_items.any((i) => i.inventoryItemId == p.inventoryItemId)) continue;
        final line = AdjustmentFormLineItem(
          inventoryItemId: p.inventoryItemId,
          name: p.name,
          sku: p.sku,
          uom: p.uom,
          currentStock: p.effectiveStock,
        );
        _items.add(line);
        _initControllersFor(line);
      }
      _isDirty = true;
      _formError = null;
    });
  }

  void _removeItem(int index) {
    final removed = _items[index];
    setState(() {
      _items.removeAt(index);
      _qtyControllers.remove(removed.inventoryItemId)?.dispose();
      _costControllers.remove(removed.inventoryItemId)?.dispose();
      _descControllers.remove(removed.inventoryItemId)?.dispose();
      _isDirty = true;
    });
  }

  Future<void> _handleCancel() async {
    if (!_isDirty || _isSubmitting) {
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
    final emp = ref.read(activeEmployeeProvider);
    final actorId = emp?['id']?.toString();
    final actorName = emp?['name']?.toString() ?? 'Staf';
    if (actorId == null || actorId.isEmpty) {
      setState(() => _formError = 'Sesi karyawan tidak ditemukan.');
      return;
    }

    final outletId = ref.read(currentOutletIdProvider);
    final payload = <String, dynamic>{
      'outlet_id': outletId,
      'notes': _notesController.text.trim(),
      'items': _items
          .map(
            (item) => {
              'inventory_item_id': item.inventoryItemId,
              'name': item.name,
              'sku': item.sku,
              'uom': item.uom,
              'current_stock': item.currentStock,
              'reason': item.reason,
              'qty_delta': item.qtyChange,
              'qty_change': item.qtyChange,
              'unit_cost': item.unitCost,
              'description': item.description,
            },
          )
          .toList(),
    };

    setState(() {
      _isSavingDraft = true;
      _formError = null;
    });
    final res = await ref
        .read(documentDraftRepositoryProvider)
        .saveDraft(
          existingDraftId: _activeDraftId,
          actorId: actorId,
          actorName: actorName,
          documentType: PosDraftDocumentType.stockAdjustment,
          payload: payload,
        );
    if (!mounted) return;
    setState(() => _isSavingDraft = false);
    if (res.success) {
      _activeDraftId = res.draft?.id ?? _activeDraftId;
      _isDirty = false;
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
      setState(() => _formError = res.message);
    }
  }

  String? _validateForm() {
    if (_items.isEmpty) {
      return 'Minimal 1 barang harus ditambahkan.';
    }
    for (int i = 0; i < _items.length; i++) {
      final item = _items[i];
      if (item.reason == null || item.reason!.isEmpty) {
        return 'Alasan penyesuaian wajib dipilih pada baris #${i + 1} (${item.name}).';
      }
      if (item.qtyChange == null || item.qtyChange == 0) {
        return 'Perubahan Qty tidak boleh nol atau kosong pada baris #${i + 1} (${item.name}).';
      }
      if ((item.qtyChange ?? 0) > 0 &&
          item.unitCost != null &&
          item.unitCost! < 0) {
        return 'HPP / Biaya Satuan tidak boleh negatif pada baris #${i + 1}.';
      }
    }
    final allowNegative = ref.read(allowNegativeStockProvider);
    if (!allowNegative) {
      final demanded = <String, ({double qty, double avail, String name, String uom})>{};
      for (final item in _items) {
        final delta = item.qtyChange ?? 0.0;
        if (delta >= 0) continue;
        final prev = demanded[item.inventoryItemId];
        demanded[item.inventoryItemId] = (
          qty: (prev?.qty ?? 0.0) + delta.abs(),
          avail: prev?.avail ?? item.currentStock,
          name: item.name,
          uom: item.uom,
        );
      }
      for (final entry in demanded.values) {
        if (entry.qty > entry.avail + 0.0001) {
          return 'Stok tidak cukup untuk ${entry.name}! Tersedia ${StockAdjustmentPdfService.formatQty(entry.avail)} ${entry.uom}, dikurangi ${StockAdjustmentPdfService.formatQty(entry.qty)} ${entry.uom}.';
        }
      }
    }
    return null;
  }

  Future<void> _submit({required bool asDraft}) async {
    final err = _validateForm();
    if (err != null) {
      setState(() => _formError = err);
      return;
    }

    final emp = ref.read(activeEmployeeProvider);
    final actorId = emp?['id']?.toString();
    final actorName = emp?['name']?.toString() ?? 'Staf';
    if (actorId == null || actorId.isEmpty) {
      setState(() => _formError = 'Sesi karyawan tidak ditemukan.');
      return;
    }

    final policy = ref.read(inventoryAdjustmentPolicyProvider);
    setState(() {
      _isSubmitting = true;
      _formError = null;
    });

    final repo = ref.read(stockAdjustmentRepositoryProvider);
    final AdjustmentActionResult result = _isEditMode
        ? await repo.updateDraftAdjustment(
            adjustmentId: widget.existing!.header.id,
            actorId: actorId,
            actorName: actorName,
            isDraft: asDraft,
            requiresSupervision: policy.requiresSupervisionOnSubmit,
            items: _items,
            notes: _notesController.text,
          )
        : await repo.createAdjustment(
            actorId: actorId,
            actorName: actorName,
            isDraft: asDraft,
            requiresSupervision: policy.requiresSupervisionOnSubmit,
            items: _items,
            notes: _notesController.text,
            draftId: _activeDraftId,
          );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: result.queuedOffline
              ? SolluColors.info
              : SolluColors.success,
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      setState(() => _formError = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final policy = ref.watch(inventoryAdjustmentPolicyProvider);
    final requiresSupervision = policy.requiresSupervisionOnSubmit;
    final manualReasons = AdjustmentReason.manualReasons;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleCancel();
      },
      child: Dialog(
        backgroundColor: SolluColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1060, maxHeight: 720),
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
                          _isRevisingRejected
                              ? 'Revisi Penyesuaian Stok'
                              : (_isEditMode
                                    ? 'Edit Draf Penyesuaian Stok'
                                    : (_isFromDraft
                                          ? 'Lanjutkan Draf Penyesuaian Stok'
                                          : 'Buat Penyesuaian Stok')),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: SolluColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          requiresSupervision
                              ? 'Mode Wajib Persetujuan Supervisor aktif — dokumen akan berstatus Pengajuan.'
                              : 'Mode Langsung Selesai aktif — dokumen langsung memperbarui saldo stok.',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: SolluColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _handleCancel,
                    icon: const Icon(Icons.close, size: 20),
                    color: SolluColors.textMuted,
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: SolluColors.border),

            // Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_isRevisingRejected) ...[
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
                            if ((widget.existing?.header.rejectionReason ??
                                    widget.existing?.header.notes ??
                                    '')
                                .isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Alasan sebelumnya: ${widget.existing!.header.rejectionReason ?? widget.existing!.header.notes}',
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
                    // Collapsible Notes Section (DisclosureSection parity)
                    Container(
                      decoration: BoxDecoration(
                        color: SolluColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: SolluColors.border),
                      ),
                      child: Theme(
                        data: Theme.of(
                          context,
                        ).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          initiallyExpanded: _notesExpanded,
                          onExpansionChanged: (v) =>
                              setState(() => _notesExpanded = v),
                          tilePadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 2,
                          ),
                          childrenPadding: const EdgeInsets.fromLTRB(
                            14,
                            0,
                            14,
                            14,
                          ),
                          title: Row(
                            children: [
                              const Text(
                                'Catatan & Info Tambahan',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: SolluColors.textDark,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _notesController.text.isNotEmpty
                                    ? 'Ada catatan'
                                    : 'Opsional',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: SolluColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          children: [
                            TextField(
                              controller: _notesController,
                              maxLines: 2,
                              onChanged: (_) => setState(() => _isDirty = true),
                              decoration: InputDecoration(
                                hintText:
                                    'Tambahkan catatan umum mengenai dokumen penyesuaian ini...',
                                filled: true,
                                fillColor: SolluColors.surface,
                                contentPadding: const EdgeInsets.all(10),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(
                                    color: SolluColors.border,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(
                                    color: SolluColors.border,
                                  ),
                                ),
                              ),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Section header + "+ Item" button
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Daftar Barang Penyesuaian',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: SolluColors.textDark,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Pilih barang, alasan, kuantitas perubahan, dan catatan untuk masing-masing item.',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: SolluColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: _isSubmitting ? null : _openItemPicker,
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Item'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: SolluColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            minimumSize: const Size(90, 40),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (_formError != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Text(
                          _formError!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: SolluColors.danger,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 12),

                    // Empty State or Item Table
                    if (_items.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 32,
                          horizontal: 16,
                        ),
                        decoration: BoxDecoration(
                          color: SolluColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: SolluColors.border),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'Belum ada barang ditambahkan untuk disesuaikan.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: SolluColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: _openItemPicker,
                              icon: const Icon(Icons.add, size: 16),
                              label: const Text('Tambah Barang'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: SolluColors.textDark,
                                side: const BorderSide(
                                  color: SolluColors.border,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: SolluColors.border),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minWidth: 960),
                            child: Column(
                              children: [
                                // Table Header
                                Container(
                                  height: 38,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  decoration: const BoxDecoration(
                                    color: SolluColors.background,
                                    borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(9),
                                    ),
                                    border: Border(
                                      bottom: BorderSide(
                                        color: SolluColors.border,
                                      ),
                                    ),
                                  ),
                                  child: const Row(
                                    children: [
                                      SizedBox(
                                        width: 30,
                                        child: Text(
                                          '#',
                                          textAlign: TextAlign.center,
                                          style: _thStyle,
                                        ),
                                      ),
                                      SizedBox(
                                        width: 200,
                                        child: Text('Barang', style: _thStyle),
                                      ),
                                      SizedBox(
                                        width: 90,
                                        child: Text(
                                          'Stok Saat Ini',
                                          textAlign: TextAlign.right,
                                          style: _thStyle,
                                        ),
                                      ),
                                      SizedBox(width: 10),
                                      SizedBox(
                                        width: 155,
                                        child: Text(
                                          'Alasan *',
                                          style: _thStyle,
                                        ),
                                      ),
                                      SizedBox(width: 8),
                                      SizedBox(
                                        width: 110,
                                        child: Text(
                                          'Perubahan Qty *',
                                          style: _thStyle,
                                        ),
                                      ),
                                      SizedBox(width: 8),
                                      SizedBox(
                                        width: 125,
                                        child: Text(
                                          'HPP / Biaya Satuan',
                                          style: _thStyle,
                                        ),
                                      ),
                                      SizedBox(width: 8),
                                      SizedBox(
                                        width: 90,
                                        child: Text(
                                          'Proyeksi Stok',
                                          textAlign: TextAlign.right,
                                          style: _thStyle,
                                        ),
                                      ),
                                      SizedBox(width: 8),
                                      SizedBox(
                                        width: 140,
                                        child: Text('Catatan', style: _thStyle),
                                      ),
                                      SizedBox(
                                        width: 38,
                                        child: Text(
                                          'Aksi',
                                          textAlign: TextAlign.center,
                                          style: _thStyle,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // Rows
                                for (int i = 0; i < _items.length; i++)
                                  _buildLineRow(i, _items[i], manualReasons),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Summary Box
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: SolluColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: SolluColors.border),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Total Barang:',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: SolluColors.textMuted,
                                  ),
                                ),
                                Text(
                                  '${_items.length} Item',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: SolluColors.textDark,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text(
                                  'Total Perubahan Stok:',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: SolluColors.textMuted,
                                  ),
                                ),
                                Text(
                                  '${_netQtyChange >= 0 ? '+' : ''}${StockAdjustmentPdfService.formatQty(_netQtyChange)} Unit',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: _netQtyChange >= 0
                                        ? SolluColors.success
                                        : SolluColors.danger,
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
            ),

            // Uniform Footer Actions (Batal | Simpan Draf | Ajukan Persetujuan / Terapkan)
            PosDraftFormFooter(
              onCancel: _handleCancel,
              onSaveDraft: _isEditMode
                  ? () => _submit(asDraft: true)
                  : () => _saveToDraftCenter(closeOnSuccess: true),
              onPrimary: () => _submit(asDraft: false),
              showSaveDraft: !_isRevisingRejected,
              primaryLabel: _isRevisingRejected
                  ? (requiresSupervision ? 'Ajukan Ulang' : 'Revisi & Terapkan')
                  : (requiresSupervision ? 'Ajukan Persetujuan' : 'Terapkan'),
              isSavingDraft: _isSavingDraft,
              isSubmittingPrimary: _isSubmitting,
              primaryEnabled: _items.isNotEmpty,
            ),
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildLineRow(
    int index,
    AdjustmentFormLineItem item,
    List<AdjustmentReason> manualReasons,
  ) {
    final qtyCtrl = _qtyControllers[item.inventoryItemId]!;
    final costCtrl = _costControllers[item.inventoryItemId]!;
    final descCtrl = _descControllers[item.inventoryItemId]!;
    final isPositive = (item.qtyChange ?? 0) > 0;
    final projected = item.projectedStock;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: SolluColors.surface,
        border: index > 0
            ? const Border(top: BorderSide(color: SolluColors.border))
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 30,
            child: Text(
              '${index + 1}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: SolluColors.textMuted,
              ),
            ),
          ),
          SizedBox(
            width: 200,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: SolluColors.textDark,
                  ),
                ),
                Text(
                  'SKU: ${item.sku ?? '-'} • ${item.uom}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: SolluColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 90,
            child: Text(
              '${StockAdjustmentPdfService.formatQty(item.currentStock)} ${item.uom}',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: SolluColors.textDark,
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 155,
            child: DropdownButtonFormField<String>(
              initialValue: manualReasons.any((r) => r.value == item.reason)
                  ? item.reason
                  : null,
              isExpanded: true,
              decoration: _compactInputDecoration('Pilih alasan...'),
              style: const TextStyle(fontSize: 12, color: SolluColors.textDark),
              items: manualReasons
                  .map(
                    (r) => DropdownMenuItem<String>(
                      value: r.value,
                      child: Text(r.label, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                setState(() {
                  item.reason = val;
                  _isDirty = true;
                });
              },
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 110,
            child: TextField(
              controller: qtyCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              style: const TextStyle(fontSize: 12),
              decoration: _compactInputDecoration('-2 atau 5'),
              onChanged: (v) {
                final parsed = double.tryParse(v.replaceAll(',', '.').trim());
                setState(() {
                  item.qtyChange = parsed;
                  _isDirty = true;
                });
              },
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 125,
            child: isPositive
                ? TextField(
                    controller: costCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: const TextStyle(fontSize: 12),
                    decoration: _compactInputDecoration('Auto (Moving Avg)'),
                    onChanged: (v) {
                      final parsed = double.tryParse(
                        v.replaceAll(',', '.').trim(),
                      );
                      setState(() {
                        item.unitCost = parsed;
                        _isDirty = true;
                      });
                    },
                  )
                : Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    alignment: Alignment.centerLeft,
                    decoration: BoxDecoration(
                      color: SolluColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: SolluColors.border),
                    ),
                    child: const Text(
                      'Auto (Moving Avg)',
                      style: TextStyle(
                        fontSize: 11,
                        color: SolluColors.textMuted,
                      ),
                    ),
                  ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 90,
            child: Text(
              '${StockAdjustmentPdfService.formatQty(projected)} ${item.uom}',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: projected < 0 ? SolluColors.danger : SolluColors.success,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 140,
            child: TextField(
              controller: descCtrl,
              style: const TextStyle(fontSize: 12),
              decoration: _compactInputDecoration('Catatan (opsional)'),
              onChanged: (v) {
                item.description = v;
                _isDirty = true;
              },
            ),
          ),
          SizedBox(
            width: 38,
            child: IconButton(
              onPressed: () => _removeItem(index),
              icon: const Icon(Icons.delete_outline, size: 18),
              color: SolluColors.danger,
              tooltip: 'Hapus item',
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _compactInputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 11, color: SolluColors.neutralMuted),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      filled: true,
      fillColor: SolluColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: SolluColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: SolluColors.border),
      ),
    );
  }

  static const TextStyle _thStyle = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.bold,
    color: SolluColors.textMuted,
  );
}
