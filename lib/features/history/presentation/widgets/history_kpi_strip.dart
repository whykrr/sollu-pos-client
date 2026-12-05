import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';

/// Filter action triggered when clicking a KPI card on `HistoryScreen`.
enum HistoryKpiFilterKey {
  totalSales,
  totalCount,
  voided,
  unsynced,
}

/// Interactive 4-card KPI strip aligned with `MainPage #widgets` in `sollu-app`.
class HistoryKpiStrip extends StatelessWidget {
  final double totalSales;
  final int totalCount;
  final int voidCount;
  final int unsyncedCount;
  final int failedCount;
  final HistoryKpiFilterKey? activeKpiKey;
  final ValueChanged<HistoryKpiFilterKey> onKpiTap;

  const HistoryKpiStrip({
    super.key,
    required this.totalSales,
    required this.totalCount,
    required this.voidCount,
    required this.unsyncedCount,
    required this.failedCount,
    required this.activeKpiKey,
    required this.onKpiTap,
  });

  @override
  Widget build(BuildContext context) {
    final cards = [
      _HistoryKpiCardData(
        kpiKey: HistoryKpiFilterKey.totalSales,
        label: 'Total Penjualan',
        value: CurrencyFormatter.format(totalSales.toInt()),
        icon: Icons.monetization_on_outlined,
        accentColor: SolluColors.primary,
      ),
      _HistoryKpiCardData(
        kpiKey: HistoryKpiFilterKey.totalCount,
        label: 'Jumlah Transaksi',
        value: '$totalCount',
        icon: Icons.receipt_long_outlined,
        accentColor: SolluColors.secondaryDark,
      ),
      _HistoryKpiCardData(
        kpiKey: HistoryKpiFilterKey.voided,
        label: 'Transaksi Void',
        value: '$voidCount',
        icon: Icons.cancel_outlined,
        accentColor: voidCount > 0 ? SolluColors.danger : SolluColors.textMuted,
      ),
      _HistoryKpiCardData(
        kpiKey: HistoryKpiFilterKey.unsynced,
        label: 'Belum Terkirim',
        value: failedCount > 0
            ? '$unsyncedCount ($failedCount perlu cek)'
            : '$unsyncedCount',
        icon: failedCount > 0
            ? Icons.sync_problem_rounded
            : Icons.cloud_upload_outlined,
        accentColor: failedCount > 0
            ? SolluColors.danger
            : (unsyncedCount > 0 ? SolluColors.warning : SolluColors.success),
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
                  child: _HistoryKpiCard(
                    data: cards[i],
                    isSelected: activeKpiKey == cards[i].kpiKey,
                    onTap: () => onKpiTap(cards[i].kpiKey),
                  ),
                ),
              ],
            ],
          );
        }

        // 2x2 grid on smaller tablets / mobile
        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _HistoryKpiCard(
                    data: cards[0],
                    isSelected: activeKpiKey == cards[0].kpiKey,
                    onTap: () => onKpiTap(cards[0].kpiKey),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _HistoryKpiCard(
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
                  child: _HistoryKpiCard(
                    data: cards[2],
                    isSelected: activeKpiKey == cards[2].kpiKey,
                    onTap: () => onKpiTap(cards[2].kpiKey),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _HistoryKpiCard(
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

class _HistoryKpiCardData {
  final HistoryKpiFilterKey kpiKey;
  final String label;
  final String value;
  final IconData icon;
  final Color accentColor;

  const _HistoryKpiCardData({
    required this.kpiKey,
    required this.label,
    required this.value,
    required this.icon,
    required this.accentColor,
  });
}

class _HistoryKpiCard extends StatefulWidget {
  final _HistoryKpiCardData data;
  final bool isSelected;
  final VoidCallback onTap;

  const _HistoryKpiCard({
    required this.data,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_HistoryKpiCard> createState() => _HistoryKpiCardState();
}

class _HistoryKpiCardState extends State<_HistoryKpiCard> {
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
                        fontSize: 16,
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
