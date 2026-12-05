import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';

/// Option item for [SolluFilterSegmented].
class SolluSegmentedOption<T> {
  final T value;
  final String label;
  final int? count;
  final IconData? icon;
  final String? tooltip;

  const SolluSegmentedOption({
    required this.value,
    required this.label,
    this.count,
    this.icon,
    this.tooltip,
  });
}

/// Segmented pill filter aligned with `FilterSegmented.vue` in `sollu-app`.
///
/// Slate track (`#E2E8F0` / `#F1F5F9`), solid white active segment, optional
/// count badges, zero heavy shadows.
class SolluFilterSegmented<T> extends StatelessWidget {
  final T value;
  final List<SolluSegmentedOption<T>> options;
  final ValueChanged<T> onChanged;

  const SolluFilterSegmented({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: SolluColors.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SolluColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final option in options)
            _SegmentButton<T>(
              option: option,
              isSelected: value == option.value,
              onTap: () => onChanged(option.value),
            ),
        ],
      ),
    );
  }
}

class _SegmentButton<T> extends StatelessWidget {
  final SolluSegmentedOption<T> option;
  final bool isSelected;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasLabel = option.label.isNotEmpty;
    final button = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        height: 26,
        padding: EdgeInsets.symmetric(horizontal: hasLabel ? 10 : 8),
        decoration: BoxDecoration(
          color: isSelected ? SolluColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: isSelected
              ? Border.all(color: SolluColors.borderHover.withValues(alpha: 0.7))
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (option.icon != null) ...[
              Icon(
                option.icon,
                size: 14,
                color: isSelected
                    ? SolluColors.textDark
                    : SolluColors.textMuted,
              ),
              if (hasLabel) const SizedBox(width: 5),
            ],
            if (hasLabel)
              Text(
                option.label,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.2,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected
                      ? SolluColors.textDark
                      : SolluColors.textMuted,
                ),
              ),
            if (option.count != null) ...[
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: isSelected
                      ? SolluColors.primary
                      : SolluColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${option.count}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : SolluColors.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (option.tooltip != null && option.tooltip!.isNotEmpty) {
      return Tooltip(message: option.tooltip!, child: button);
    }
    return button;
  }
}
