import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/enums/document_draft_enums.dart';
import 'package:sollu_pos_client/core/enums/stock_transfer_enums.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/document_draft/domain/document_draft_models.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/providers/document_draft_providers.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/widgets/pos_draft_dirty_guard_dialog.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/widgets/pos_draft_form_footer.dart';
import 'package:sollu_pos_client/features/inventory_transfer/data/stock_transfer_pdf_service.dart';
import 'package:sollu_pos_client/features/inventory_transfer/domain/stock_transfer_models.dart';
import 'package:sollu_pos_client/features/inventory_transfer/presentation/providers/stock_transfer_providers.dart';
import 'package:sollu_pos_client/features/inventory_transfer/presentation/widgets/transfer_item_picker_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

class _TransferFormLine {
  final String inventoryItemId;
  final String name;
  final String? sku;
  final String uom;
  final double currentStock;
  final double? averageCost;
  final TextEditingController qtyCtrl;

  _TransferFormLine({
    required this.inventoryItemId,
    required this.name,
    this.sku,
    required this.uom,
    required this.currentStock,
    this.averageCost,
    required double initialQty,
  }) : qtyCtrl = TextEditingController(
         text: StockTransferPdfService.formatQty(initialQty),
       );

  double get qty => double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? 0.0;

  void dispose() => qtyCtrl.dispose();
}

/// Create/Edit Stock Transfer modal — 1:1 with `TransferForm.vue` (strict global config, no mode picker).
class TransferFormDialog extends ConsumerStatefulWidget {
  final StockTransferWithItems? existing;
  final DocumentDraftItem? initialDraft;

  const TransferFormDialog({super.key, this.existing, this.initialDraft});

  static Future<bool?> show(
    BuildContext context, {
    StockTransferWithItems? existing,
    DocumentDraftItem? initialDraft,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => TransferFormDialog(
        existing: existing,
        initialDraft: initialDraft,
      ),
    );
  }

  @override
  ConsumerState<TransferFormDialog> createState() => _TransferFormDialogState();
}

class _TransferFormDialogState extends ConsumerState<TransferFormDialog> {
  final TextEditingController _notesCtrl = TextEditingController();
  final List<_TransferFormLine> _lines = [];
  List<TransferDestinationOutlet> _outlets = const [];
  String? _selectedToOutletId;
  bool _loadingOutlets = true;
  bool _isSubmitting = false;
  bool _isSavingDraft = false;
  bool _isDirty = false;
  String? _activeDraftId;
  String? _draftToOutletName;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final initialDraft = widget.initialDraft;
    if (existing != null) {
      _selectedToOutletId = existing.header.toOutletId;
      _notesCtrl.text = existing.header.notes ?? '';
      for (final item in existing.items) {
        _lines.add(
          _TransferFormLine(
            inventoryItemId: item.inventoryItemId,
            name: item.name,
            sku: item.sku,
            uom: item.uom,
            currentStock: item.currentStock ?? 0.0,
            averageCost: item.currentCost ?? item.unitCost,
            initialQty: item.qty,
          ),
        );
      }
    } else if (initialDraft != null) {
      _activeDraftId = initialDraft.id;
      final p = initialDraft.payload;
      final toId = p['to_outlet_id']?.toString();
      _selectedToOutletId = (toId != null && toId.isNotEmpty) ? toId : null;
      _draftToOutletName = p['to_outlet_name']?.toString();
      _notesCtrl.text = p['notes']?.toString() ?? '';
      final rawItems = p['items'];
      if (rawItems is List) {
        for (final entry in rawItems.whereType<Map>()) {
          final invId = entry['inventory_item_id']?.toString() ?? '';
          if (invId.isEmpty) continue;
          _lines.add(
            _TransferFormLine(
              inventoryItemId: invId,
              name: entry['name']?.toString() ?? 'Barang',
              sku: entry['sku']?.toString(),
              uom: entry['uom']?.toString() ?? 'Pcs',
              currentStock: (entry['system_qty'] as num?)?.toDouble() ?? 0.0,
              averageCost: (entry['average_cost'] as num?)?.toDouble(),
              initialQty: (entry['qty'] as num?)?.toDouble() ?? 1.0,
            ),
          );
        }
      }
    }
    _notesCtrl.addListener(() => _isDirty = true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadOutlets());
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  Future<void> _loadOutlets() async {
    try {
      final actorId = ref.read(activeEmployeeProvider)?['id']?.toString();
      final list = await ref
          .read(stockTransferRepositoryProvider)
          .fetchDestinationOutlets(actorId: actorId);
      if (!mounted) return;
      setState(() {
        _outlets = list;
        _loadingOutlets = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingOutlets = false);
    }
  }

  TransferDestinationOutlet? get _selectedDestination {
    if (_selectedToOutletId == null) return null;
    for (final o in _outlets) {
      if (o.id == _selectedToOutletId) return o;
    }
    return null;
  }

  Future<void> _pickItems() async {
    final selected = await TransferItemPickerDialog.show(
      context,
      alreadySelectedIds: _lines.map((l) => l.inventoryItemId).toList(),
    );
    if (selected == null || selected.isEmpty || !mounted) return;
    setState(() {
      for (final item in selected) {
        if (_lines.any((l) => l.inventoryItemId == item.inventoryItemId)) {
          continue;
        }
        _lines.insert(
          0,
          _TransferFormLine(
            inventoryItemId: item.inventoryItemId,
            name: item.name,
            sku: item.sku,
            uom: item.uom,
            currentStock: item.currentStock,
            averageCost: item.averageCost,
            initialQty: 1.0,
          ),
        );
      }
      _isDirty = true;
    });
  }

  Future<void> _handleCancel() async {
    if (_isSubmitting || _isSavingDraft) return;
    if (!_isDirty || _isEdit) {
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
      _showError('Sesi kasir tidak ditemukan.');
      return;
    }

    final fromOutletId = ref.read(currentOutletIdProvider);
    final destName = _selectedDestination?.name ?? _draftToOutletName;
    final payload = <String, dynamic>{
      'from_outlet_id': fromOutletId,
      'to_outlet_id': _selectedToOutletId,
      'to_outlet_name': destName,
      'notes': _notesCtrl.text.trim(),
      'items': _lines
          .map(
            (l) => {
              'inventory_item_id': l.inventoryItemId,
              'name': l.name,
              'sku': l.sku,
              'uom': l.uom,
              'system_qty': l.currentStock,
              'average_cost': l.averageCost,
              'qty': l.qty,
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
          documentType: PosDraftDocumentType.stockTransfer,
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
      _showError(res.message);
    }
  }

  Future<void> _submit({required bool isDraft}) async {
    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString();
    if (actorId == null || actorId.isEmpty) {
      _showError('Sesi kasir tidak ditemukan.');
      return;
    }
    if (_selectedToOutletId == null || _selectedToOutletId!.isEmpty) {
      _showError('Pilih outlet tujuan terlebih dahulu.');
      return;
    }
    if (_lines.isEmpty) {
      _showError('Tambahkan minimal 1 barang untuk mutasi stok.');
      return;
    }
    for (final line in _lines) {
      if (line.qty <= 0) {
        _showError('Kuantitas transfer untuk ${line.name} harus lebih dari 0.');
        return;
      }
    }

    setState(() => _isSubmitting = true);
    final repo = ref.read(stockTransferRepositoryProvider);
    final payloadItems = _lines
        .map((l) => (inventoryItemId: l.inventoryItemId, qty: l.qty))
        .toList();

    final res = _isEdit
        ? await repo.updateTransfer(
            id: widget.existing!.header.id,
            actorId: actorId,
            toOutletId: _selectedToOutletId!,
            items: payloadItems,
            isDraft: isDraft,
            notes: _notesCtrl.text,
          )
        : await repo.createTransfer(
            actorId: actorId,
            toOutletId: _selectedToOutletId!,
            items: payloadItems,
            isDraft: isDraft,
            notes: _notesCtrl.text,
            draftId: _activeDraftId,
          );

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    ref.invalidate(outletProfileProvider);
    ref.invalidate(outletSettingsProvider);

    if (res.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.message),
          backgroundColor: SolluColors.success,
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      _showError(res.message);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: SolluColors.danger),
    );
  }

  @override
  Widget build(BuildContext context) {
    final policy = ref.watch(inventoryTransferPolicyProvider);
    final currentOutletName =
        ref.watch(outletProfileProvider)?['name']?.toString() ?? 'Outlet Ini';
    final effectiveMode = policy.effectiveModeForDestination(
      _selectedDestination,
    );
    final isForcedTwoStep = policy.requiresForcedTwoStepForDestination(
      _selectedDestination,
    );
    final totalQty = _lines.fold<double>(0.0, (s, l) => s + l.qty);
    final totalHpp = _lines.fold<double>(
      0.0,
      (s, l) => s + ((l.averageCost ?? 0.0) * l.qty),
    );

    final isRevisingRejected =
        _isEdit && widget.existing!.statusEnum == StockTransferStatus.rejected;
    final primaryLabel = isRevisingRejected
        ? (policy.requiresSupervisionOnSubmit
              ? 'Ajukan Ulang'
              : (effectiveMode == StockTransferMode.twoStep
                    ? 'Revisi & Kirim Mutasi'
                    : 'Revisi & Terapkan'))
        : (_isEdit && widget.existing!.statusEnum == StockTransferStatus.pending
              ? 'Simpan Perubahan'
              : (policy.requiresSupervisionOnSubmit
                    ? 'Ajukan Mutasi'
                    : (effectiveMode == StockTransferMode.twoStep
                          ? 'Kirim Mutasi'
                          : 'Simpan & Terapkan')));

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleCancel();
      },
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: SolluColors.surface,
        child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780, maxHeight: 680),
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
                          isRevisingRejected
                              ? 'Revisi Mutasi (${widget.existing!.header.transferNumber})'
                              : (_isEdit
                                    ? 'Edit Mutasi (${widget.existing!.header.transferNumber})'
                                    : 'Buat Mutasi Stok Baru'),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: SolluColors.textDark,
                          ),
                        ),
                        Text(
                          'Outlet Asal: $currentOutletName',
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
              const SizedBox(height: 12),

              if (isRevisingRejected) ...[
                Container(
                  padding: const EdgeInsets.all(10),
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
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: SolluColors.danger,
                        ),
                      ),
                      if ((widget.existing!.header.rejectionReason ??
                              widget.existing!.header.notes ??
                              '')
                          .isNotEmpty)
                        Text(
                          'Alasan sebelumnya: ${widget.existing!.header.rejectionReason ?? widget.existing!.header.notes}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: SolluColors.textDark,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],

              // Read-Only Active Global Transfer Method Banner
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: effectiveMode == StockTransferMode.twoStep
                      ? const Color(0xFFF5F3FF)
                      : const Color(0xFFF0F9FF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: effectiveMode == StockTransferMode.twoStep
                        ? const Color(0xFFDDD6FE)
                        : const Color(0xFFBAE6FD),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        effectiveMode.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: effectiveMode == StockTransferMode.twoStep
                              ? const Color(0xFF7C3AED)
                              : SolluColors.info,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isForcedTwoStep
                            ? 'Otomatis 2-Langkah karena Anda tidak memiliki akses ke outlet tujuan.'
                            : (policy.requiresSupervisionOnSubmit
                                  ? 'Memerlukan persetujuan supervisor sebelum stok berpindah.'
                                  : 'Mengikuti pengaturan mutasi stok bisnis aktif.'),
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: SolluColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedToOutletId,
                      decoration: InputDecoration(
                        labelText: 'Ke Outlet (Tujuan) *',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      hint: Text(
                        _loadingOutlets
                            ? 'Memuat outlet...'
                            : 'Pilih outlet tujuan',
                      ),
                      items: _outlets
                          .map(
                            (o) => DropdownMenuItem<String>(
                              value: o.id,
                              child: Text(
                                '${o.name}${o.isStockFrozen ? ' (Dibekukan)' : ''}${!o.hasAccess ? ' (2-Langkah)' : ''}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: _isSubmitting
                          ? null
                          : (val) => setState(() => _selectedToOutletId = val),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _notesCtrl,
                      decoration: InputDecoration(
                        labelText: 'Catatan (Opsional)',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Daftar Barang Mutasi (${_lines.length})',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: SolluColors.textDark,
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _isSubmitting ? null : _pickItems,
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Tambah Item'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SolluColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size(0, 34),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: SolluColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: SolluColors.border),
                  ),
                  child: _lines.isEmpty
                      ? const Center(
                          child: Text(
                            'Belum ada barang ditambahkan.\nKlik "Tambah Item" untuk memilih barang.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: SolluColors.textMuted,
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(10),
                          itemCount: _lines.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, idx) {
                            final line = _lines[idx];
                            final remaining = line.currentStock - line.qty;
                            return Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: SolluColors.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: SolluColors.border),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 4,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          line.name,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          'SKU: ${line.sku ?? '-'} • Stok Asal: ${StockTransferPdfService.formatQty(line.currentStock)} ${line.uom}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: SolluColors.textMuted,
                                          ),
                                        ),
                                        if (policy.canViewHpp &&
                                            line.averageCost != null)
                                          Text(
                                            'Est. HPP: ${StockTransferPdfService.formatRupiah(line.averageCost! * line.qty)}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: SolluColors.info,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  SizedBox(
                                    width: 110,
                                    child: TextField(
                                      controller: line.qtyCtrl,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      onChanged: (_) => setState(() {}),
                                      decoration: InputDecoration(
                                        labelText: 'Qty (${line.uom})',
                                        isDense: true,
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  SizedBox(
                                    width: 85,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        const Text(
                                          'Sisa Asal',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: SolluColors.textMuted,
                                          ),
                                        ),
                                        Text(
                                          StockTransferPdfService.formatQty(
                                            remaining,
                                          ),
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.bold,
                                            color: remaining < 0
                                                ? SolluColors.danger
                                                : SolluColors.success,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: _isSubmitting
                                        ? null
                                        : () => setState(() {
                                            _lines[idx].dispose();
                                            _lines.removeAt(idx);
                                          }),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: SolluColors.danger,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ),
              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Qty: ${StockTransferPdfService.formatQty(totalQty)} Unit',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: SolluColors.textDark,
                        ),
                      ),
                      if (policy.canViewHpp)
                        Text(
                          'Estimasi Total HPP: ${StockTransferPdfService.formatRupiah(totalHpp)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: SolluColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              PosDraftFormFooter(
                onCancel: _handleCancel,
                onSaveDraft: _isEdit
                    ? () => _submit(isDraft: true)
                    : () => _saveToDraftCenter(closeOnSuccess: true),
                onPrimary: () => _submit(isDraft: false),
                primaryLabel: primaryLabel,
                isSavingDraft: _isSavingDraft,
                isSubmittingPrimary: _isSubmitting,
                showSaveDraft: !_isEdit ||
                    widget.existing!.statusEnum == StockTransferStatus.draft,
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}
