import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_search.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/data/stock_adjustment_pdf_service.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/domain/stock_adjustment_models.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/presentation/providers/stock_adjustment_providers.dart';

/// Multi-select inventory item picker — 1:1 parity with `ItemPickerModal.vue`.
class AdjustmentItemPickerDialog extends ConsumerStatefulWidget {
  final Set<String> alreadySelectedIds;

  const AdjustmentItemPickerDialog({
    super.key,
    required this.alreadySelectedIds,
  });

  static Future<List<AdjustableInventoryItem>?> show(
    BuildContext context, {
    required Set<String> alreadySelectedIds,
  }) {
    return showDialog<List<AdjustableInventoryItem>>(
      context: context,
      barrierDismissible: true,
      builder: (_) =>
          AdjustmentItemPickerDialog(alreadySelectedIds: alreadySelectedIds),
    );
  }

  @override
  ConsumerState<AdjustmentItemPickerDialog> createState() =>
      _AdjustmentItemPickerDialogState();
}

class _AdjustmentItemPickerDialogState
    extends ConsumerState<AdjustmentItemPickerDialog> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  final Map<String, AdjustableInventoryItem> _selectedMap = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _isLocked(String id) => widget.alreadySelectedIds.contains(id);

  bool _isSelected(String id) =>
      _selectedMap.containsKey(id) && !_isLocked(id);

  void _toggleItem(AdjustableInventoryItem item) {
    if (_isLocked(item.inventoryItemId)) return;
    setState(() {
      if (_selectedMap.containsKey(item.inventoryItemId)) {
        _selectedMap.remove(item.inventoryItemId);
      } else {
        _selectedMap[item.inventoryItemId] = item;
      }
    });
  }

  void _selectAllVisible(List<AdjustableInventoryItem> visible) {
    setState(() {
      for (final item in visible) {
        if (!_isLocked(item.inventoryItemId)) {
          _selectedMap[item.inventoryItemId] = item;
        }
      }
    });
  }

  void _clearSelections() {
    setState(() => _selectedMap.clear());
  }

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(adjustableInventoryItemsProvider);
    final allItems = itemsAsync.value ?? const <AdjustableInventoryItem>[];
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? allItems
        : allItems.where((item) {
            return item.name.toLowerCase().contains(q) ||
                (item.sku?.toLowerCase().contains(q) ?? false) ||
                (item.barcode?.toLowerCase().contains(q) ?? false);
          }).toList();

    final selectableVisible = filtered
        .where((i) => !_isLocked(i.inventoryItemId))
        .toList();
    final newlySelectedList = _selectedMap.values
        .where((i) => !_isLocked(i.inventoryItemId))
        .toList();

    return Dialog(
      backgroundColor: SolluColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 640),
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Pilih Barang Penyesuaian Stok',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: SolluColors.textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: 20),
                    color: SolluColors.textMuted,
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: SolluColors.border),

            // Search & Quick Actions
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                children: [
                  SolluFilterSearch(
                    controller: _searchController,
                    value: _query,
                    placeholder: 'Cari nama barang, SKU, atau barcode...',
                    width: double.infinity,
                    onChanged: (val) => setState(() => _query = val),
                    onClear: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            style: const TextStyle(
                              fontSize: 12,
                              color: SolluColors.textMuted,
                            ),
                            children: [
                              const TextSpan(text: 'Menampilkan '),
                              TextSpan(
                                text: '${filtered.length}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: SolluColors.textDark,
                                ),
                              ),
                              const TextSpan(text: ' barang'),
                              if (newlySelectedList.isNotEmpty)
                                TextSpan(
                                  text:
                                      '  •  ${newlySelectedList.length} baru dipilih',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: SolluColors.success,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: selectableVisible.isEmpty
                            ? null
                            : () => _selectAllVisible(selectableVisible),
                        icon: const Icon(Icons.done_all, size: 14),
                        label: const Text('Pilih Semua'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: SolluColors.textDark,
                          side: const BorderSide(color: SolluColors.border),
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          textStyle: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (newlySelectedList.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        TextButton(
                          onPressed: _clearSelections,
                          style: TextButton.styleFrom(
                            foregroundColor: SolluColors.danger,
                            visualDensity: VisualDensity.compact,
                            textStyle: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: const Text('Reset'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // Scrollable Item List
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: SolluColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: SolluColors.border),
                ),
                child: itemsAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(
                    child: Text(
                      'Gagal memuat barang: $e',
                      style: const TextStyle(
                        color: SolluColors.danger,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  data: (_) {
                    if (filtered.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.inventory_2_outlined,
                                size: 36,
                                color: SolluColors.neutralMuted,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                q.isNotEmpty
                                    ? 'Barang tidak ditemukan'
                                    : 'Belum ada barang produk aktif di outlet ini',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: SolluColors.textDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.all(8),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        final locked = _isLocked(item.inventoryItemId);
                        final selected = _isSelected(item.inventoryItemId);
                        return InkWell(
                          onTap: locked ? null : () => _toggleItem(item),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: locked
                                  ? SolluColors.background
                                  : (selected
                                        ? SolluColors.primaryTint
                                        : SolluColors.surface),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: selected
                                    ? SolluColors.primaryBorder
                                    : SolluColors.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                Checkbox(
                                  value: locked || selected,
                                  onChanged: locked
                                      ? null
                                      : (_) => _toggleItem(item),
                                  activeColor: SolluColors.primary,
                                  visualDensity: VisualDensity.compact,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            item.name,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: SolluColors.textDark,
                                            ),
                                          ),
                                          if (locked)
                                            _statusChip(
                                              'Sudah di Form',
                                              SolluColors.textMuted,
                                              SolluColors.border,
                                            )
                                          else if (selected)
                                            _statusChip(
                                              'Dipilih',
                                              SolluColors.success,
                                              const Color(0xFFECFDF5),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'SKU: ${item.sku ?? '-'} • Satuan: ${item.uom}${item.barcode != null && item.barcode!.isNotEmpty ? ' • Barcode: ${item.barcode}' : ''}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: SolluColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Text(
                                      'Stok Saat Ini',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: SolluColors.textMuted,
                                      ),
                                    ),
                                    Text(
                                      '${StockAdjustmentPdfService.formatQty(item.effectiveStock)} ${item.uom}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
                                        color: SolluColors.textDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),

            // Selection Tray
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: SolluColors.surfaceMuted,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: SolluColors.border),
              ),
              child: newlySelectedList.isEmpty
                  ? const Text(
                      'Centang barang pada daftar di atas untuk menambahkan ke formulir.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: SolluColors.textMuted,
                      ),
                    )
                  : Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: newlySelectedList
                          .map(
                            (s) => Chip(
                              label: Text(
                                s.name,
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              deleteIcon: const Icon(Icons.close, size: 14),
                              onDeleted: () => _toggleItem(s),
                              backgroundColor: SolluColors.surface,
                              side: const BorderSide(color: SolluColors.border),
                              visualDensity: VisualDensity.compact,
                            ),
                          )
                          .toList(),
                    ),
            ),

            const Divider(height: 1, color: SolluColors.border),
            // Footer
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SolluColors.textDark,
                      side: const BorderSide(color: SolluColors.border),
                      minimumSize: const Size(84, 42),
                    ),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: newlySelectedList.isEmpty
                        ? null
                        : () => Navigator.of(context).pop(newlySelectedList),
                    icon: const Icon(Icons.add, size: 16),
                    label: Text(
                      newlySelectedList.isEmpty
                          ? 'Tambahkan Item'
                          : 'Tambahkan ${newlySelectedList.length} Item',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SolluColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size(140, 42),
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

  Widget _statusChip(String label, Color fg, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}
