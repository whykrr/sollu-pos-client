import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/features/pos/data/pos_repository.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/product_display_helpers.dart';

/// Sort fields supported by [ProductsDataTable] and `ProductsScreen`.
enum ProductSortField {
  name,
  sku,
  category,
  price,
  stock,
}

/// ERP/SaaS-grade Data Table for `ProductsScreen`, aligned with `Table.vue` in `sollu-app`.
///
/// - Desktop/Tablet (`>= 768px`): Sortable sticky-header table with horizontal scroll safety.
/// - Mobile (`< 768px`): Compact touch-friendly list rows.
class ProductsDataTable extends StatelessWidget {
  final List<PosItem> items;
  final Map<String, String> categoryNameById;
  final ProductSortField sortField;
  final bool sortAscending;
  final ValueChanged<ProductSortField> onSort;
  final ValueChanged<PosItem> onRowTap;
  final void Function(PosItem item, bool newValue) onToggleStatus;

  const ProductsDataTable({
    super.key,
    required this.items,
    required this.categoryNameById,
    required this.sortField,
    required this.sortAscending,
    required this.onSort,
    required this.onRowTap,
    required this.onToggleStatus,
  });

  static Map<String, String> buildCategoryMap(List<ProductCategory> categories) {
    return {for (final c in categories) c.id: c.name};
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return _buildMobileList();
        }
        return _buildDesktopTable(constraints.maxWidth);
      },
    );
  }

  Widget _buildDesktopTable(double availableWidth) {
    const double minTableWidth = 920;
    final tableWidth = availableWidth > minTableWidth
        ? availableWidth
        : minTableWidth;

    return Scrollbar(
      thumbVisibility: availableWidth < minTableWidth,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: tableWidth,
          child: Column(
            children: [
              // Sticky Table Header (Slate 100, Zero Shadow)
              Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: const BoxDecoration(
                  color: SolluColors.background,
                  border: Border(
                    bottom: BorderSide(color: SolluColors.border),
                  ),
                ),
                child: Row(
                  children: [
                    _SortableHeaderCell(
                      label: 'Produk & Varian',
                      flex: 32,
                      field: ProductSortField.name,
                      activeField: sortField,
                      ascending: sortAscending,
                      onSort: onSort,
                    ),
                    _SortableHeaderCell(
                      label: 'SKU / Barcode',
                      flex: 16,
                      field: ProductSortField.sku,
                      activeField: sortField,
                      ascending: sortAscending,
                      onSort: onSort,
                    ),
                    _SortableHeaderCell(
                      label: 'Kategori',
                      flex: 14,
                      field: ProductSortField.category,
                      activeField: sortField,
                      ascending: sortAscending,
                      onSort: onSort,
                    ),
                    const Expanded(
                      flex: 10,
                      child: Text(
                        'Tipe',
                        style: _headerTextStyle,
                      ),
                    ),
                    _SortableHeaderCell(
                      label: 'Harga Jual',
                      flex: 13,
                      field: ProductSortField.price,
                      activeField: sortField,
                      ascending: sortAscending,
                      alignRight: true,
                      onSort: onSort,
                    ),
                    _SortableHeaderCell(
                      label: 'Stok',
                      flex: 13,
                      field: ProductSortField.stock,
                      activeField: sortField,
                      ascending: sortAscending,
                      alignRight: true,
                      onSort: onSort,
                    ),
                    const SizedBox(
                      width: 156,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Text('Status Kasir', style: _headerTextStyle),
                      ),
                    ),
                  ],
                ),
              ),

              // Virtualized Table Rows
              Expanded(
                child: ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(
                    height: 1,
                    thickness: 1,
                    color: SolluColors.border,
                  ),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return _DesktopTableRow(
                      item: item,
                      categoryName:
                          categoryNameById[item.categoryId ?? ''] ?? '-',
                      onTap: () => onRowTap(item),
                      onToggleStatus: (val) => onToggleStatus(item, val),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileList() {
    return ListView.separated(
      padding: const EdgeInsets.all(10),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = items[index];
        final sku = resolveProductSku(item);
        final barcode = resolveProductBarcode(item);
        final categoryName = categoryNameById[item.categoryId ?? ''] ?? '-';
        final codeText = sku.isNotEmpty
            ? sku
            : (barcode.isNotEmpty ? barcode : '-');

        return Material(
          color: SolluColors.surface,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: () => onRowTap(item),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: SolluColors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _ProductIconBox(item: item),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
                                  color: item.isActive
                                      ? SolluColors.textDark
                                      : SolluColors.textMuted,
                                  decoration: item.isActive
                                      ? TextDecoration.none
                                      : TextDecoration.lineThrough,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            _StatusPill(isActive: item.isActive),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$codeText • $categoryName',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: SolluColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              CurrencyFormatter.format(item.price.toInt()),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: item.isActive
                                    ? SolluColors.primary
                                    : SolluColors.textMuted,
                              ),
                            ),
                            _StockPill(item: item),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 44,
                    height: 28,
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: Switch.adaptive(
                        value: item.isActive,
                        activeTrackColor: SolluColors.success,
                        onChanged: (val) => onToggleStatus(item, val),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

const TextStyle _headerTextStyle = TextStyle(
  fontSize: 12,
  fontWeight: FontWeight.w600,
  color: SolluColors.neutralDarker,
);

class _SortableHeaderCell extends StatelessWidget {
  final String label;
  final int flex;
  final ProductSortField field;
  final ProductSortField activeField;
  final bool ascending;
  final bool alignRight;
  final ValueChanged<ProductSortField> onSort;

  const _SortableHeaderCell({
    required this.label,
    required this.flex,
    required this.field,
    required this.activeField,
    required this.ascending,
    required this.onSort,
    this.alignRight = false,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = field == activeField;
    return Expanded(
      flex: flex,
      child: InkWell(
        onTap: () => onSort(field),
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Row(
            mainAxisAlignment:
                alignRight ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _headerTextStyle.copyWith(
                    color: isActive
                        ? SolluColors.primary
                        : SolluColors.neutralDarker,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                isActive
                    ? (ascending
                          ? Icons.arrow_upward_rounded
                          : Icons.arrow_downward_rounded)
                    : Icons.unfold_more_rounded,
                size: 14,
                color: isActive ? SolluColors.primary : SolluColors.neutralMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DesktopTableRow extends StatefulWidget {
  final PosItem item;
  final String categoryName;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggleStatus;

  const _DesktopTableRow({
    required this.item,
    required this.categoryName,
    required this.onTap,
    required this.onToggleStatus,
  });

  @override
  State<_DesktopTableRow> createState() => _DesktopTableRowState();
}

class _DesktopTableRowState extends State<_DesktopTableRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final sku = resolveProductSku(item);
    final barcode = resolveProductBarcode(item);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: _hovered ? SolluColors.surfaceMuted : SolluColors.surface,
          child: Row(
            children: [
              // 1. Produk & Varian
              Expanded(
                flex: 32,
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Row(
                    children: [
                      _ProductIconBox(item: item),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: item.isActive
                                    ? SolluColors.textDark
                                    : SolluColors.textMuted,
                                decoration: item.isActive
                                    ? TextDecoration.none
                                    : TextDecoration.lineThrough,
                              ),
                            ),
                            if (item.variantCombination != null &&
                                item.variantCombination!.trim().isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Varian: ${item.variantCombination}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: SolluColors.textMuted,
                                ),
                              ),
                            ] else if (item.hasVariants && item.isProductMode) ...[
                              const SizedBox(height: 2),
                              const Text(
                                'Memiliki multi varian',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: SolluColors.info,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 2. SKU / Barcode
              Expanded(
                flex: 16,
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        sku.isNotEmpty ? sku : '-',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w600,
                          color: SolluColors.neutralDarker,
                        ),
                      ),
                      if (barcode.isNotEmpty && barcode != sku)
                        Text(
                          barcode,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontFamily: 'monospace',
                            color: SolluColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // 3. Kategori
              Expanded(
                flex: 14,
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    widget.categoryName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: SolluColors.textMuted,
                    ),
                  ),
                ),
              ),

              // 4. Tipe
              Expanded(
                flex: 10,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: resolveProductTypeBg(item.productType),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      resolveProductTypeLabel(item.productType),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: resolveProductTypeColor(item.productType),
                      ),
                    ),
                  ),
                ),
              ),

              // 5. Harga Jual
              Expanded(
                flex: 13,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    CurrencyFormatter.format(item.price.toInt()),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: item.isActive
                          ? SolluColors.textDark
                          : SolluColors.textMuted,
                    ),
                  ),
                ),
              ),

              // 6. Stok
              Expanded(
                flex: 13,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _StockPill(item: item),
                ),
              ),

              // 7. Status Kasir + Switch
              SizedBox(
                width: 156,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Flexible(child: _StatusPill(isActive: item.isActive)),
                    const SizedBox(width: 6),
                    SizedBox(
                      width: 44,
                      height: 26,
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: Switch.adaptive(
                          value: item.isActive,
                          activeTrackColor: SolluColors.success,
                          onChanged: widget.onToggleStatus,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductIconBox extends StatelessWidget {
  final PosItem item;

  const _ProductIconBox({required this.item});

  @override
  Widget build(BuildContext context) {
    final isService = item.isService;
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: item.isActive
            ? (isService ? const Color(0xFFE0F2FE) : SolluColors.background)
            : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SolluColors.border),
      ),
      child: Icon(
        isService ? Icons.room_service_outlined : Icons.inventory_2_outlined,
        size: 17,
        color: item.isActive
            ? (isService ? SolluColors.info : SolluColors.primary)
            : SolluColors.neutralMuted,
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final bool isActive;

  const _StatusPill({required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: isActive
            ? SolluColors.success.withValues(alpha: 0.12)
            : SolluColors.danger.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        isActive ? 'Aktif' : 'Nonaktif',
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: isActive ? SolluColors.success : SolluColors.danger,
        ),
      ),
    );
  }
}

class _StockPill extends StatelessWidget {
  final PosItem item;

  const _StockPill({required this.item});

  @override
  Widget build(BuildContext context) {
    final cond = classifyProductStock(item);
    final Color fg;
    final Color bg;
    switch (cond) {
      case ProductStockCondition.nonTracked:
        fg = SolluColors.info;
        bg = const Color(0xFFE0F2FE);
        break;
      case ProductStockCondition.out:
        fg = SolluColors.danger;
        bg = SolluColors.danger.withValues(alpha: 0.10);
        break;
      case ProductStockCondition.low:
        fg = SolluColors.warning;
        bg = SolluColors.warning.withValues(alpha: 0.12);
        break;
      case ProductStockCondition.available:
        fg = SolluColors.success;
        bg = SolluColors.success.withValues(alpha: 0.10);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        formatProductStockLabel(item),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
