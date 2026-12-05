import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/features/pos/data/pos_repository.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/product_display_helpers.dart';

/// Read-only ERP Product Detail Modal showing master specs, local stock
/// reservations, variants list, modifier groups, and kasir toggle action.
class ProductDetailDialog extends ConsumerStatefulWidget {
  final PosItem item;
  final Future<void> Function(PosItem item, bool newValue) onToggleStatus;

  const ProductDetailDialog({
    super.key,
    required this.item,
    required this.onToggleStatus,
  });

  static Future<void> show(
    BuildContext context, {
    required PosItem item,
    required Future<void> Function(PosItem item, bool newValue) onToggleStatus,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => ProductDetailDialog(
        item: item,
        onToggleStatus: onToggleStatus,
      ),
    );
  }

  @override
  ConsumerState<ProductDetailDialog> createState() =>
      _ProductDetailDialogState();
}

class _ProductDetailDialogState extends ConsumerState<ProductDetailDialog> {
  late bool _isActive;
  late Future<PosProductDetail?> _detailFuture;

  @override
  void initState() {
    super.initState();
    _isActive = widget.item.isActive;
    _detailFuture = ref.read(posRepositoryProvider).getProductDetail(widget.item);
  }

  void _copyValue(String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label disalin: $value'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final sku = resolveProductSku(item);
    final barcode = resolveProductBarcode(item);

    return Dialog(
      backgroundColor: SolluColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: SolluColors.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 720),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: SolluColors.border)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: item.isService
                          ? const Color(0xFFE0F2FE)
                          : SolluColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: SolluColors.border),
                    ),
                    child: Icon(
                      item.isService
                          ? Icons.room_service_outlined
                          : Icons.inventory_2_outlined,
                      color: item.isService
                          ? SolluColors.info
                          : SolluColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                item.name,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: SolluColors.textDark,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _Badge(
                              label: resolveProductTypeLabel(item.productType),
                              fg: resolveProductTypeColor(item.productType),
                              bg: resolveProductTypeBg(item.productType),
                            ),
                            const SizedBox(width: 6),
                            _Badge(
                              label: _isActive ? 'Aktif' : 'Nonaktif',
                              fg: _isActive
                                  ? SolluColors.success
                                  : SolluColors.danger,
                              bg: (_isActive
                                      ? SolluColors.success
                                      : SolluColors.danger)
                                  .withValues(alpha: 0.12),
                            ),
                          ],
                        ),
                        if (item.variantCombination != null &&
                            item.variantCombination!.trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Varian: ${item.variantCombination}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: SolluColors.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: SolluColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),

            // Body
            Flexible(
              child: FutureBuilder<PosProductDetail?>(
                future: _detailFuture,
                builder: (context, snapshot) {
                  final detail = snapshot.data;
                  final categoryLabel = detail?.categoryName ?? '-';
                  final reservedDelta = detail?.reservedDelta ?? 0.0;

                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Master Info Grid
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: SolluColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: SolluColors.border),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _InfoCell(
                                      label: 'Kategori',
                                      value: categoryLabel,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _InfoCell(
                                      label: 'Harga Jual',
                                      value: CurrencyFormatter.format(
                                        item.price.toInt(),
                                      ),
                                      valueColor: SolluColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _InfoCell(
                                      label: 'Stok Efektif Lokal',
                                      value: formatProductStockLabel(item),
                                      subtitle: reservedDelta != 0
                                          ? 'Termasuk reservasi lokal: ${formatProductStockValue(reservedDelta)}'
                                          : null,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              const Divider(height: 1, color: SolluColors.border),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: _CopyableInfoCell(
                                      label: 'SKU',
                                      value: sku.isNotEmpty ? sku : '-',
                                      canCopy: sku.isNotEmpty,
                                      onCopy: () => _copyValue('SKU', sku),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _CopyableInfoCell(
                                      label: 'Barcode',
                                      value: barcode.isNotEmpty ? barcode : '-',
                                      canCopy: barcode.isNotEmpty,
                                      onCopy: () =>
                                          _copyValue('Barcode', barcode),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _InfoCell(
                                      label: 'Pelacakan Stok',
                                      value: item.trackInventory
                                          ? 'Dilacak (${item.unit})'
                                          : 'Non-Stok (∞)',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Variants table if available
                        if (detail != null && detail.variants.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          Text(
                            'Daftar Varian / Item (${detail.variants.length})',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: SolluColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: SolluColors.border),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: const BoxDecoration(
                                    color: SolluColors.background,
                                    borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(9),
                                    ),
                                  ),
                                  child: const Row(
                                    children: [
                                      Expanded(
                                        flex: 3,
                                        child: Text(
                                          'Nama / Kombinasi',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: SolluColors.neutralDarker,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          'SKU',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: SolluColors.neutralDarker,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Align(
                                          alignment: Alignment.centerRight,
                                          child: Text(
                                            'Harga',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: SolluColors.neutralDarker,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Align(
                                          alignment: Alignment.centerRight,
                                          child: Text(
                                            'Stok',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: SolluColors.neutralDarker,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                for (int i = 0; i < detail.variants.length; i++)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      border: i == 0
                                          ? const Border(
                                              top: BorderSide(
                                                color: SolluColors.border,
                                              ),
                                            )
                                          : const Border(
                                              top: BorderSide(
                                                color: SolluColors.border,
                                              ),
                                            ),
                                      color: detail.variants[i].id == item.id
                                          ? SolluColors.primaryTint
                                          : SolluColors.surface,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          flex: 3,
                                          child: Text(
                                            detail.variants[i].variantCombination ??
                                                detail.variants[i].name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight:
                                                  detail.variants[i].id ==
                                                      item.id
                                                  ? FontWeight.w600
                                                  : FontWeight.w500,
                                              color: detail.variants[i].isActive
                                                  ? SolluColors.textDark
                                                  : SolluColors.textMuted,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            detail.variants[i].sku ?? '-',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontFamily: 'monospace',
                                              color: SolluColors.textMuted,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Align(
                                            alignment: Alignment.centerRight,
                                            child: Text(
                                              CurrencyFormatter.format(
                                                detail.variants[i].price.toInt(),
                                              ),
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: SolluColors.textDark,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Align(
                                            alignment: Alignment.centerRight,
                                            child: Text(
                                              detail.variants[i].trackInventory
                                                  ? '${formatProductStockValue(detail.variants[i].stock)} ${detail.variants[i].unit}'
                                                  : '∞',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: SolluColors.textMuted,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],

                        // Modifiers if available
                        if (detail != null &&
                            detail.modifierGroups.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          Text(
                            'Grup Modifier / Add-on (${detail.modifierGroups.length})',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: SolluColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final mg in detail.modifierGroups)
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: SolluColors.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: SolluColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    mg.name,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: SolluColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: mg.options.map((opt) {
                                      final priceText = opt.price > 0
                                          ? ' (+${CurrencyFormatter.format(opt.price.toInt())})'
                                          : '';
                                      return Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: SolluColors.background,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                          border: Border.all(
                                            color: SolluColors.border,
                                          ),
                                        ),
                                        child: Text(
                                          '${opt.name}$priceText',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: SolluColors.neutralDarker,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: const BoxDecoration(
                color: SolluColors.surfaceMuted,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(15),
                ),
                border: Border(top: BorderSide(color: SolluColors.border)),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Pengubahan harga & master data dilakukan melalui Cloud App Sollu.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: SolluColors.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Tampil di Kasir',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: SolluColors.textDark,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Switch.adaptive(
                        value: _isActive,
                        activeTrackColor: SolluColors.success,
                        onChanged: (val) async {
                          setState(() => _isActive = val);
                          await widget.onToggleStatus(item, val);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SolluColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Tutup'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color fg;
  final Color bg;

  const _Badge({required this.label, required this.fg, required this.bg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

class _InfoCell extends StatelessWidget {
  final String label;
  final String value;
  final String? subtitle;
  final Color? valueColor;

  const _InfoCell({
    required this.label,
    required this.value,
    this.subtitle,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: SolluColors.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.bold,
            color: valueColor ?? SolluColors.textDark,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: const TextStyle(fontSize: 10.5, color: SolluColors.info),
          ),
        ],
      ],
    );
  }
}

class _CopyableInfoCell extends StatelessWidget {
  final String label;
  final String value;
  final bool canCopy;
  final VoidCallback onCopy;

  const _CopyableInfoCell({
    required this.label,
    required this.value,
    required this.canCopy,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: SolluColors.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 3),
        Row(
          children: [
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w600,
                  color: SolluColors.textDark,
                ),
              ),
            ),
            if (canCopy) ...[
              const SizedBox(width: 4),
              InkWell(
                onTap: onCopy,
                borderRadius: BorderRadius.circular(4),
                child: const Padding(
                  padding: EdgeInsets.all(2),
                  child: Icon(
                    Icons.copy_rounded,
                    size: 13,
                    color: SolluColors.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
