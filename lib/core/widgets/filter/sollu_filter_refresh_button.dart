import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';

/// Compact framed reload button for [SolluActionBar.tools] on hybrid screens.
class SolluFilterRefreshButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback? onPressed;
  final String tooltip;

  const SolluFilterRefreshButton({
    super.key,
    required this.isLoading,
    required this.onPressed,
    this.tooltip = 'Muat ulang',
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: !isLoading && onPressed != null,
        label: tooltip,
        child: OutlinedButton(
          onPressed: isLoading ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: SolluColors.textDark,
            backgroundColor: SolluColors.surface,
            side: const BorderSide(color: SolluColors.border),
            fixedSize: const Size(34, 34),
            minimumSize: const Size(34, 34),
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.padded,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: isLoading
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: SolluColors.primary,
                  ),
                )
              : const Icon(
                  Icons.refresh_rounded,
                  size: 17,
                  color: SolluColors.textDark,
                ),
        ),
      ),
    );
  }
}
