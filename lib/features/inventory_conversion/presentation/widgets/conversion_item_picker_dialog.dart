import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/enums/stock_initiation_type.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_search.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/inventory_conversion/data/stock_conversion_pdf_service.dart';
import 'package:sollu_pos_client/features/inventory_conversion/domain/stock_conversion_models.dart';
import 'package:sollu_pos_client/features/inventory_conversion/presentation/providers/stock_conversion_providers.dart';

/// Fast single-select searchable inventory item picker ("Barang Sumber" / "Barang Tujuan")
/// showing compact Kode, Barcode, and available Stok badges.
/// Uses local SQLite for current outlet (works offline) and remote API search for cross-outlet targets.
class ConversionItemPickerDialog extends ConsumerStatefulWidget {
  final String title;
  final String role; // 'source' | 'target'
  final String? targetOutletId;
  final StockInitiationType initiationType;
  final String? excludeItemId;
  final String? selectedItemId;

  const ConversionItemPickerDialog({
    super.key,
    required this.title,
    required this.role,
    this.targetOutletId,
    this.initiationType = StockInitiationType.push,
    this.excludeItemId,
    this.selectedItemId,
  });

  static Future<ConvertibleInventoryItem?> show(
    BuildContext context, {
    required String title,
    String role = 'source',
    String? targetOutletId,
    StockInitiationType initiationType = StockInitiationType.push,
    String? excludeItemId,
    String? selectedItemId,
  }) {
    return showDialog<ConvertibleInventoryItem>(
      context: context,
      barrierDismissible: true,
      builder: (_) => ConversionItemPickerDialog(
        title: title,
        role: role,
        targetOutletId: targetOutletId,
        initiationType: initiationType,
        excludeItemId: excludeItemId,
        selectedItemId: selectedItemId,
      ),
    );
  }

  @override
  ConsumerState<ConversionItemPickerDialog> createState() =>
      _ConversionItemPickerDialogState();
}

class _ConversionItemPickerDialogState
    extends ConsumerState<ConversionItemPickerDialog> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  String _query = '';
  bool _isLoadingRemote = false;
  String? _remoteError;
  List<ConvertibleInventoryItem> _remoteItems = const [];

  bool get _isRemoteTargetOutlet {
    final currentId = ref.read(stockConversionRepositoryProvider).currentOutletId;
    return widget.targetOutletId != null &&
        widget.targetOutletId!.isNotEmpty &&
        widget.targetOutletId != currentId;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isRemoteTargetOutlet) {
        _fetchRemote('');
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchRemote(String q) async {
    if (!mounted) return;
    setState(() {
      _isLoadingRemote = true;
      _remoteError = null;
    });
    try {
      final actorId = ref.read(activeEmployeeProvider)?['id']?.toString();
      final items = await ref
          .read(stockConversionRepositoryProvider)
          .searchRemoteItems(
            actorId: actorId,
            outletId: widget.targetOutletId,
            role: widget.role,
            initiationType: widget.initiationType,
            query: q,
            excludeId: widget.excludeItemId,
            limit: 30,
          );
      if (mounted) {
        setState(() {
          _remoteItems = items;
          _isLoadingRemote = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingRemote = false;
          _remoteError = 'Gagal memuat katalog outlet tujuan. Pastikan koneksi aktif.';
        });
      }
    }
  }

  void _onSearchChanged(String value) {
    setState(() => _query = value);
    if (_isRemoteTargetOutlet) {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 280), () {
        _fetchRemote(value);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRemote = _isRemoteTargetOutlet;
    final localAsync = ref.watch(convertibleLocalItemsProvider);

    final List<ConvertibleInventoryItem> sourceList;
    if (isRemote) {
      sourceList = _remoteItems;
    } else {
      final allLocal = localAsync.value ?? const <ConvertibleInventoryItem>[];
      final q = _query.trim().toLowerCase();
      sourceList = allLocal.where((item) {
        if (widget.excludeItemId != null &&
            item.inventoryItemId == widget.excludeItemId) {
          return false;
        }
        if (q.isEmpty) return true;
        return item.name.toLowerCase().contains(q) ||
            (item.code?.toLowerCase().contains(q) ?? false) ||
            (item.barcode?.toLowerCase().contains(q) ?? false);
      }).toList();
    }

    return Dialog(
      backgroundColor: SolluColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 620),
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
                          widget.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: SolluColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Cari berdasarkan nama barang, kode, atau barcode',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: SolluColors.textMuted,
                          ),
                        ),
                      ],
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

            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: SolluFilterSearch(
                controller: _searchController,
                value: _query,
                placeholder: 'Ketik nama, kode, atau barcode barang...',
                onChanged: _onSearchChanged,
                onClear: () {
                  _searchController.clear();
                  _onSearchChanged('');
                },
              ),
            ),

            // Body list
            Expanded(
              child: _buildListBody(
                isRemote: isRemote,
                localAsync: localAsync,
                items: sourceList,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListBody({
    required bool isRemote,
    required AsyncValue<List<ConvertibleInventoryItem>> localAsync,
    required List<ConvertibleInventoryItem> items,
  }) {
    if (isRemote && _isLoadingRemote) {
      return const Center(child: CircularProgressIndicator());
    }
    if (isRemote && _remoteError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 36, color: SolluColors.warning),
              const SizedBox(height: 10),
              Text(
                _remoteError!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: SolluColors.textMuted,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _fetchRemote(_query),
                icon: const Icon(Icons.refresh, size: 15),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }
    if (!isRemote && localAsync.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (items.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Tidak ada barang yang cocok dengan pencarian.',
            style: TextStyle(fontSize: 13, color: SolluColors.textMuted),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 6),
      itemBuilder: (context, idx) {
        final item = items[idx];
        final isSelected = widget.selectedItemId == item.inventoryItemId;

        return InkWell(
          onTap: () => Navigator.of(context).pop(item),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? SolluColors.primaryTint : SolluColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? SolluColors.primary : SolluColors.border,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: SolluColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Wrap(
                        spacing: 8,
                        runSpacing: 2,
                        children: [
                          if (item.code != null && item.code!.isNotEmpty)
                            Text(
                              'Kode: ${item.code}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: SolluColors.textMuted,
                              ),
                            ),
                          if (item.barcode != null && item.barcode!.isNotEmpty)
                            Text(
                              'Barcode: ${item.barcode}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: SolluColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: item.availableStock > 0
                        ? const Color(0xFFECFDF5)
                        : const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: item.availableStock > 0
                          ? const Color(0xFFA7F3D0)
                          : const Color(0xFFFECACA),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Tersedia: ${StockConversionPdfService.formatQty(item.availableStock)} ${item.uom}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: item.availableStock > 0
                              ? SolluColors.success
                              : SolluColors.danger,
                        ),
                      ),
                      if (item.reservedStock > 0)
                        Text(
                          'Terkunci: ${StockConversionPdfService.formatQty(item.reservedStock)}',
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFB45309),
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
    );
  }
}
