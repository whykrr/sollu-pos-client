import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/enums/inventory_item_enums.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/features/inventory_items/domain/inventory_item_models.dart';

/// Single-outlet Data Table with 1:1 column parity to Web `Inventory/Stock/Index.vue`.
class InventoryItemsTable extends StatelessWidget {
  final List<InventoryStockRow> items;
  final bool canViewCost;
  final bool canUpdate;
  final bool isOfflineFallback;
  final InventoryItemSortField sortField;
  final bool sortAscending;
  final ValueChanged<InventoryItemSortField> onSort;
  final ValueChanged<InventoryStockRow> onRowTap;
  final ValueChanged<InventoryStockRow> onReactivateTracking;

  const InventoryItemsTable({
    super.key,
    required this.items,
    required this.canViewCost,
    required this.canUpdate,
    required this.isOfflineFallback,
    required this.sortField,
    required this.sortAscending,
    required this.onSort,
    required this.onRowTap,
    required this.onReactivateTracking,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double minWidth = canViewCost ? 940 : 720;
        final double tableWidth =
            constraints.maxWidth > minWidth ? constraints.maxWidth : minWidth;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: tableWidth,
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(
                      height: 1,
                      thickness: 1,
                      color: SolluColors.border,
                    ),
                    itemBuilder: (context, idx) => _buildRow(items[idx]),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        color: SolluColors.surfaceMuted,
        border: Border(bottom: BorderSide(color: SolluColors.border)),
      ),
      child: Row(
        children: [
          _headerCell('SKU', width: 120, field: InventoryItemSortField.sku),
          _headerCell(
            'Nama Barang',
            flex: 3,
            field: InventoryItemSortField.itemName,
          ),
          _headerCell('Kategori', flex: 2),
          _headerCell('Min. Stok', width: 100, align: TextAlign.right),
          _headerCell(
            'Stok',
            width: 110,
            field: InventoryItemSortField.currentStock,
            align: TextAlign.right,
          ),
          if (canViewCost) ...[
            _headerCell(
              'Harga Beli Terakhir',
              width: 140,
              field: InventoryItemSortField.lastPurchaseCost,
              align: TextAlign.right,
            ),
            _headerCell(
              'HPP',
              width: 120,
              field: InventoryItemSortField.averageCost,
              align: TextAlign.right,
            ),
          ],
          _headerCell('Status', width: 145, align: TextAlign.center),
        ],
      ),
    );
  }

  Widget _headerCell(
    String label, {
    double? width,
    int? flex,
    InventoryItemSortField? field,
    TextAlign align = TextAlign.left,
  }) {
    final isSorted = field != null && sortField == field;
    final content = Row(
      mainAxisAlignment: align == TextAlign.right
          ? MainAxisAlignment.end
          : (align == TextAlign.center
                ? MainAxisAlignment.center
                : MainAxisAlignment.start),
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: isSorted ? SolluColors.primary : SolluColors.textMuted,
            ),
          ),
        ),
        if (field != null) ...[
          const SizedBox(width: 3),
          Icon(
            isSorted
                ? (sortAscending
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded)
                : Icons.unfold_more_rounded,
            size: 13,
            color: isSorted ? SolluColors.primary : SolluColors.textMuted,
          ),
        ],
      ],
    );

    final widget = field != null
        ? InkWell(
            onTap: () => onSort(field),
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: content,
            ),
          )
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: content,
          );

    if (width != null) return SizedBox(width: width, child: widget);
    return Expanded(flex: flex ?? 1, child: widget);
  }

  Widget _buildRow(InventoryStockRow item) {
    final stockColor = item.isOutOfStock
        ? SolluColors.danger
        : (item.isLowStock ? SolluColors.warning : SolluColors.textDark);

    return InkWell(
      onTap: () => onRowTap(item),
      child: Container(
        constraints: const BoxConstraints(minHeight: 50),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          children: [
            SizedBox(
              width: 120,
              child: item.sku != null && item.sku!.isNotEmpty
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: SolluColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          item.sku!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                            color: SolluColors.textDark,
                          ),
                        ),
                      ),
                    )
                  : const Text(
                      '-',
                      style: TextStyle(
                        fontSize: 12,
                        color: SolluColors.textMuted,
                      ),
                    ),
            ),
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 3,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      item.itemName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: SolluColors.textDark,
                      ),
                    ),
                    if (item.isRawMaterial)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: SolluColors.warning.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: SolluColors.warning.withValues(alpha: 0.35),
                          ),
                        ),
                        child: const Text(
                          'Bahan Baku',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: SolluColors.warning,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  item.categoryName?.isNotEmpty == true
                      ? item.categoryName!
                      : '-',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: SolluColors.textMuted,
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 100,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  '${item.minimumStockFormatted} ${item.uom}',
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: SolluColors.textMuted,
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 110,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  '${item.currentStockFormatted} ${item.uom}',
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: stockColor,
                  ),
                ),
              ),
            ),
            if (canViewCost) ...[
              SizedBox(
                width: 140,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    item.lastPurchaseCost != null
                        ? '${CurrencyFormatter.format(item.lastPurchaseCost!.round())}/${item.uom}'
                        : '-',
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: SolluColors.textDark,
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 120,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    (item.averageCost ?? 0) > 0
                        ? '${CurrencyFormatter.format(item.averageCost!.round())}/${item.uom}'
                        : '-',
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: SolluColors.textDark,
                    ),
                  ),
                ),
              ),
            ],
            SizedBox(
              width: 145,
              child: Center(child: _buildStatusCell(item)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCell(InventoryStockRow item) {
    if (item.isTrackingInactive) {
      if (canUpdate && !isOfflineFallback) {
        return OutlinedButton(
          onPressed: () => onReactivateTracking(item),
          style: OutlinedButton.styleFrom(
            foregroundColor: SolluColors.primary,
            side: const BorderSide(color: SolluColors.primary),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            minimumSize: const Size(0, 28),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          child: const Text(
            'Aktifkan Lacak Stok',
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
          ),
        );
      }
      return _badge('Tidak Dilacak', SolluColors.textMuted);
    }

    if (item.isOutOfStock) return _badge('Habis', SolluColors.danger);
    if (item.isLowStock) return _badge('Menipis', SolluColors.warning);
    return _badge('Aman', SolluColors.success);
  }

  Widget _badge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
