import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/features/inventory_items/domain/inventory_item_models.dart';

/// 1:1 parity with `Inventory/Stock/Components/StockWidgets.vue`.
/// Renders 4 KPI cards when [canViewCost] is true, or 3 KPI cards otherwise.
class InventoryItemsKpiStrip extends StatelessWidget {
  final InventoryStockSummary summary;
  final bool canViewCost;
  final String? activeStockStatus;
  final ValueChanged<String?>? onStatusTap;

  const InventoryItemsKpiStrip({
    super.key,
    required this.summary,
    required this.canViewCost,
    this.activeStockStatus,
    this.onStatusTap,
  });

  @override
  Widget build(BuildContext context) {
    final cards = <_KpiCardData>[
      _KpiCardData(
        key: 'total_item',
        title: 'Total Produk',
        value: summary.totalItem.toString(),
        unit: 'Barang',
        icon: Icons.inventory_2_outlined,
        accentColor: SolluColors.primary,
        isActive: activeStockStatus == null,
        onTap: onStatusTap == null ? null : () => onStatusTap!(null),
      ),
      if (canViewCost)
        _KpiCardData(
          key: 'total_nilai_stok',
          title: 'Total Nilai Stok',
          value: CurrencyFormatter.format(summary.totalNilaiStok ?? 0),
          unit: '',
          icon: Icons.payments_outlined,
          accentColor: SolluColors.success,
          isActive: false,
          onTap: null,
        ),
      _KpiCardData(
        key: 'stok_menipis',
        title: 'Stok Menipis',
        value: summary.stokMenipis.toString(),
        unit: 'Item',
        icon: Icons.warning_amber_rounded,
        accentColor: SolluColors.warning,
        valueColor: SolluColors.warning,
        isActive: activeStockStatus == 'menipis',
        onTap: onStatusTap == null
            ? null
            : () => onStatusTap!(
                activeStockStatus == 'menipis' ? null : 'menipis',
              ),
      ),
      _KpiCardData(
        key: 'stok_habis',
        title: 'Stok Habis',
        value: summary.stokHabis.toString(),
        unit: 'Item',
        icon: Icons.cancel_outlined,
        accentColor: SolluColors.danger,
        valueColor: SolluColors.danger,
        isActive: activeStockStatus == 'habis',
        onTap: onStatusTap == null
            ? null
            : () => onStatusTap!(activeStockStatus == 'habis' ? null : 'habis'),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 620) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < cards.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  SizedBox(width: 170, child: _buildCard(cards[i])),
                ],
              ],
            ),
          );
        }

        return Row(
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(child: _buildCard(cards[i])),
            ],
          ],
        );
      },
    );
  }

  Widget _buildCard(_KpiCardData card) {
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: card.isActive
            ? card.accentColor.withValues(alpha: 0.06)
            : SolluColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: card.isActive
              ? card.accentColor.withValues(alpha: 0.6)
              : SolluColors.border,
          width: card.isActive ? 1.4 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: card.accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(card.icon, size: 18, color: card.accentColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  card.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: SolluColors.textMuted,
                  ),
                ),
                const SizedBox(height: 1),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(
                      child: Text(
                        card.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: card.valueColor ?? SolluColors.textDark,
                        ),
                      ),
                    ),
                    if (card.unit.isNotEmpty) ...[
                      const SizedBox(width: 4),
                      Text(
                        card.unit,
                        style: const TextStyle(
                          fontSize: 11,
                          color: SolluColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (card.onTap == null) return child;
    return InkWell(
      onTap: card.onTap,
      borderRadius: BorderRadius.circular(10),
      child: child,
    );
  }
}

class _KpiCardData {
  final String key;
  final String title;
  final String value;
  final String unit;
  final IconData icon;
  final Color accentColor;
  final Color? valueColor;
  final bool isActive;
  final VoidCallback? onTap;

  const _KpiCardData({
    required this.key,
    required this.title,
    required this.value,
    required this.unit,
    required this.icon,
    required this.accentColor,
    this.valueColor,
    this.isActive = false,
    this.onTap,
  });
}
