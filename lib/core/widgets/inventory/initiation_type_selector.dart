import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/enums/stock_initiation_type.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';

/// Shared DRY segmented selector for Push vs Pull (Stock Request) mode
/// used by both Stock Transfer and Stock Conversion form dialogs.
class InitiationTypeSelector extends StatelessWidget {
  final StockInitiationType value;
  final ValueChanged<StockInitiationType> onChanged;
  final bool enabled;
  final String pushLabel;
  final String pullLabel;
  final String? pushDescription;
  final String? pullDescription;

  const InitiationTypeSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.pushLabel = 'Kirim Stok',
    this.pullLabel = 'Minta Stok (Request)',
    this.pushDescription,
    this.pullDescription,
  });

  @override
  Widget build(BuildContext context) {
    final hint = value.isPull ? pullDescription : pushDescription;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: SolluColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: _SegmentOption(
                  label: pushLabel,
                  icon: Icons.upload_rounded,
                  selected: value.isPush,
                  enabled: enabled,
                  activeColor: SolluColors.primary,
                  onTap: () => onChanged(StockInitiationType.push),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: _SegmentOption(
                  label: pullLabel,
                  icon: Icons.download_rounded,
                  selected: value.isPull,
                  enabled: enabled,
                  activeColor: const Color(0xFF0369A1),
                  onTap: () => onChanged(StockInitiationType.pull),
                ),
              ),
            ],
          ),
        ),
        if (hint != null && hint.trim().isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            hint,
            style: const TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 11.5,
              color: SolluColors.neutralDarker,
            ),
          ),
        ],
      ],
    );
  }
}

class _SegmentOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final bool enabled;
  final Color activeColor;
  final VoidCallback onTap;

  const _SegmentOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.enabled,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Colors.white : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: enabled ? onTap : null,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: selected
                ? Border.all(color: activeColor.withValues(alpha: 0.35))
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? activeColor
                    : (enabled
                          ? SolluColors.neutralDarker
                          : SolluColors.neutral),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? activeColor
                        : (enabled
                              ? SolluColors.neutralDarker
                              : SolluColors.neutral),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact badge marking Pull (Stock Request) documents in tables, cards, and headers.
class StockRequestBadge extends StatelessWidget {
  final String label;

  const StockRequestBadge({super.key, this.label = 'Request'});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: StockInitiationType.pull.backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: StockInitiationType.pull.borderColor),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: StockInitiationType.pull.textColor,
        ),
      ),
    );
  }
}
