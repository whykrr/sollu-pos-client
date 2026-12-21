import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/enums/stock_initiation_type.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_search.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/inventory_transfer/data/stock_transfer_pdf_service.dart';
import 'package:sollu_pos_client/features/inventory_transfer/domain/stock_transfer_models.dart';
import 'package:sollu_pos_client/features/inventory_transfer/presentation/providers/stock_transfer_providers.dart';

/// Multi-select searchable inventory item picker for Stock Transfer (Online V2 search).
class TransferItemPickerDialog extends ConsumerStatefulWidget {
  final List<String> alreadySelectedIds;
  final String? outletId;
  final StockInitiationType initiationType;

  const TransferItemPickerDialog({
    super.key,
    this.alreadySelectedIds = const [],
    this.outletId,
    this.initiationType = StockInitiationType.push,
  });

  static Future<List<TransferableInventoryItem>?> show(
    BuildContext context, {
    List<String> alreadySelectedIds = const [],
    String? outletId,
    StockInitiationType initiationType = StockInitiationType.push,
  }) {
    return showDialog<List<TransferableInventoryItem>>(
      context: context,
      barrierDismissible: true,
      builder: (_) => TransferItemPickerDialog(
        alreadySelectedIds: alreadySelectedIds,
        outletId: outletId,
        initiationType: initiationType,
      ),
    );
  }

  @override
  ConsumerState<TransferItemPickerDialog> createState() =>
      _TransferItemPickerDialogState();
}

class _TransferItemPickerDialogState
    extends ConsumerState<TransferItemPickerDialog> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  bool _isLoading = true;
  String? _error;
  List<TransferableInventoryItem> _items = const [];
  final Map<String, TransferableInventoryItem> _selectedMap = {};

  bool _isLocked(String itemId) => widget.alreadySelectedIds.contains(itemId);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetch(''));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetch(String query) async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final actorId = ref.read(activeEmployeeProvider)?['id']?.toString();
      final res = await ref
          .read(stockTransferRepositoryProvider)
          .searchTransferableItems(
            actorId: actorId,
            outletId: widget.outletId,
            initiationType: widget.initiationType,
            query: query,
            limit: 60,
          );
      if (!mounted) return;
      setState(() {
        _items = res;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat daftar barang: $e';
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) _fetch(val);
    });
  }

  void _toggle(TransferableInventoryItem item) {
    if (_isLocked(item.inventoryItemId)) return;
    setState(() {
      if (_selectedMap.containsKey(item.inventoryItemId)) {
        _selectedMap.remove(item.inventoryItemId);
      } else {
        _selectedMap[item.inventoryItemId] = item;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final policy = ref.watch(inventoryTransferPolicyProvider);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: SolluColors.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 620),
        child: Padding(
          padding: const EdgeInsets.all(18),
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
                          widget.initiationType.isPull
                              ? 'Pilih Barang dari Gudang'
                              : 'Pilih Barang Mutasi Stok',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: SolluColors.textDark,
                          ),
                        ),
                        if (widget.initiationType.isPull)
                          const Text(
                            'Menampilkan stok tersedia di outlet penyedia',
                            style: TextStyle(
                              fontSize: 11,
                              color: SolluColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SolluFilterSearch(
                controller: _searchController,
                value: _searchController.text,
                placeholder: 'Cari nama barang, SKU, atau barcode...',
                onChanged: _onSearchChanged,
                onClear: () {
                  _searchController.clear();
                  _fetch('');
                },
              ),
              const SizedBox(height: 10),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: SolluColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: SolluColors.border),
                  ),
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: SolluColors.danger,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        )
                      : _items.isEmpty
                      ? const Center(
                          child: Text(
                            'Tidak ada barang yang cocok.',
                            style: TextStyle(
                              color: SolluColors.textMuted,
                              fontSize: 13,
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(8),
                          itemCount: _items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 6),
                          itemBuilder: (_, idx) {
                            final item = _items[idx];
                            final locked = _isLocked(item.inventoryItemId);
                            final selected = _selectedMap.containsKey(
                              item.inventoryItemId,
                            );
                            return InkWell(
                              onTap: locked ? null : () => _toggle(item),
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: locked
                                      ? const Color(0xFFF1F5F9)
                                      : (selected
                                            ? const Color(0xFFEFF6FF)
                                            : SolluColors.surface),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: selected
                                        ? SolluColors.primary
                                        : SolluColors.border,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      locked
                                          ? Icons.lock_outline
                                          : (selected
                                                ? Icons.check_box
                                                : Icons.check_box_outline_blank),
                                      size: 20,
                                      color: locked
                                          ? SolluColors.textMuted
                                          : (selected
                                                ? SolluColors.primary
                                                : SolluColors.textMuted),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.name,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: SolluColors.textDark,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'SKU: ${item.sku ?? '-'} • Satuan: ${item.uom}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: SolluColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '${StockTransferPdfService.formatQty(item.availableStock)} ${item.uom}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: item.availableStock > 0
                                                ? SolluColors.success
                                                : SolluColors.danger,
                                          ),
                                        ),
                                        if (item.reservedStock > 0)
                                          Text(
                                            'Terkunci: ${StockTransferPdfService.formatQty(item.reservedStock)}',
                                            style: const TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFFB45309),
                                            ),
                                          ),
                                        if (policy.canViewHpp &&
                                            item.averageCost != null)
                                          Text(
                                            'HPP: ${StockTransferPdfService.formatRupiah(item.averageCost)}',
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
                            );
                          },
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${_selectedMap.length} item dipilih',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: SolluColors.textMuted,
                    ),
                  ),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Batal'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: _selectedMap.isEmpty
                            ? null
                            : () => Navigator.of(
                                context,
                              ).pop(_selectedMap.values.toList()),
                        icon: const Icon(Icons.add, size: 16),
                        label: Text('Tambahkan (${_selectedMap.length})'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SolluColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
