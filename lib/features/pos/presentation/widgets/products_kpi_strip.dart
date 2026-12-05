import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';

/// Filter action triggered when clicking a KPI card.
enum ProductsKpiFilterKey {
  all,
  active,
  inactive,
  lowOrOutStock,
}

/// Interactive 4-card KPI strip aligned with `MainPage #widgets` in `sollu-app`.
class ProductsKpiStrip extends StatelessWidget {
  final int totalCount;
  final int activeCount;
  final int inactiveCount;
  final int lowOrOutCount;
  final ProductsKpiFilterKey? activeKpiKey;
  final ValueChanged<ProductsKpiFilterKey> onKpiTap;

  const ProductsKpiStrip({
    super.key,
    required this.totalCount,
    required this.activeCount,
    required this.inactiveCount,
    required this.lowOrOutCount,
    required this.activeKpiKey,
    required this.onKpiTap,
  });

  @override
  Widget build(BuildContext context) {
    final cards = [
      _KpiCardData(
        kpiKey: ProductsKpiFilterKey.all,
        label: 'Total Item',
        value: '$totalCount',
        icon: Icons.inventory_2_outlined,
        accentColor: SolluColors.primary,
      ),
      _KpiCardData(
        kpiKey: ProductsKpiFilterKey.active,
        label: 'Aktif di Kasir',
        value: '$activeCount',
        icon: Icons.check_circle_outline_rounded,
        accentColor: SolluColors.success,
      ),
      _KpiCardData(
        kpiKey: ProductsKpiFilterKey.inactive,
        label: 'Nonaktif',
        value: '$inactiveCount',
        icon: Icons.pause_circle_outline_rounded,
        accentColor: SolluColors.textMuted,
      ),
      _KpiCardData(
        kpiKey: ProductsKpiFilterKey.lowOrOutStock,
        label: 'Stok Menipis / Habis',
        value: '$lowOrOutCount',
        icon: Icons.warning_amber_rounded,
        accentColor: lowOrOutCount > 0 ? SolluColors.warning : SolluColors.info,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 860;
        if (isWide) {
          return Row(
            children: [
              for (int i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: _KpiMetricCard(
                    data: cards[i],
                    isSelected: activeKpiKey == cards[i].kpiKey,
                    onTap: () => onKpiTap(cards[i].kpiKey),
                  ),
                ),
              ],
            ],
          );
        }

        // 2x2 Grid on smaller tablets / mobile
        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _KpiMetricCard(
                    data: cards[0],
                    isSelected: activeKpiKey == cards[0].kpiKey,
                    onTap: () => onKpiTap(cards[0].kpiKey),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _KpiMetricCard(
                    data: cards[1],
                    isSelected: activeKpiKey == cards[1].kpiKey,
                    onTap: () => onKpiTap(cards[1].kpiKey),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _KpiMetricCard(
                    data: cards[2],
                    isSelected: activeKpiKey == cards[2].kpiKey,
                    onTap: () => onKpiTap(cards[2].kpiKey),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _KpiMetricCard(
                    data: cards[3],
                    isSelected: activeKpiKey == cards[3].kpiKey,
                    onTap: () => onKpiTap(cards[3].kpiKey),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _KpiCardData {
  final ProductsKpiFilterKey kpiKey;
  final String label;
  final String value;
  final IconData icon;
  final Color accentColor;

  const _KpiCardData({
    required this.kpiKey,
    required this.label,
    required this.value,
    required this.icon,
    required this.accentColor,
  });
}

class _KpiMetricCard extends StatefulWidget {
  final _KpiCardData data;
  final bool isSelected;
  final VoidCallback onTap;

  const _KpiMetricCard({
    required this.data,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_KpiMetricCard> createState() => _KpiMetricCardState();
}

class _KpiMetricCardState extends State<_KpiMetricCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isSelected = widget.isSelected;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? SolluColors.primaryTint : SolluColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected
                  ? SolluColors.primaryBorder
                  : (_hovered ? SolluColors.borderHover : SolluColors.border),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: widget.data.accentColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  widget.data.icon,
                  size: 18,
                  color: widget.data.accentColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.data.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: SolluColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.data.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: isSelected
                            ? SolluColors.primary
                            : SolluColors.textDark,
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
