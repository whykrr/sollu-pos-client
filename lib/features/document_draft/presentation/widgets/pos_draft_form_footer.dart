import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';

/// Uniform footer across all POS forms supporting Pusat Draf Dokumen:
/// Left: `[Batal]` | Right: `[Simpan Draf]` `[Tombol Utama]`.
/// `Simpan Draf` is NEVER disabled by empty items/fields — only by busy/saving state.
class PosDraftFormFooter extends StatelessWidget {
  final VoidCallback? onCancel;
  final VoidCallback? onSaveDraft;
  final VoidCallback? onPrimary;
  final String cancelLabel;
  final String saveDraftLabel;
  final String primaryLabel;
  final IconData primaryIcon;
  final Color primaryColor;
  final bool isSavingDraft;
  final bool isSubmittingPrimary;
  final bool primaryEnabled;
  final bool showSaveDraft;
  final Widget? leadingExtra;

  const PosDraftFormFooter({
    super.key,
    required this.onCancel,
    required this.onSaveDraft,
    required this.onPrimary,
    this.cancelLabel = 'Batal',
    this.saveDraftLabel = 'Simpan Draf',
    required this.primaryLabel,
    this.primaryIcon = Icons.check_circle_outline_rounded,
    this.primaryColor = SolluColors.primary,
    this.isSavingDraft = false,
    this.isSubmittingPrimary = false,
    this.primaryEnabled = true,
    this.showSaveDraft = true,
    this.leadingExtra,
  });

  bool get _isBusy => isSavingDraft || isSubmittingPrimary;

  @override
  Widget build(BuildContext context) {
    final cancelButton = TextButton(
      onPressed: _isBusy ? null : onCancel,
      style: TextButton.styleFrom(
        foregroundColor: SolluColors.textMuted,
        minimumSize: const Size(84, 44),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
      child: Text(
        cancelLabel,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      ),
    );

    final saveDraftButton = OutlinedButton.icon(
      onPressed: _isBusy ? null : onSaveDraft,
      icon: isSavingDraft
          ? const SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.bookmark_border_rounded, size: 17),
      label: Text(saveDraftLabel),
      style: OutlinedButton.styleFrom(
        foregroundColor: SolluColors.primary,
        side: const BorderSide(color: SolluColors.primaryBorder),
        backgroundColor: SolluColors.primaryTint.withValues(alpha: 0.45),
        minimumSize: const Size(128, 44),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      ),
    );

    final primaryButton = ElevatedButton.icon(
      onPressed: (_isBusy || !primaryEnabled) ? null : onPrimary,
      icon: isSubmittingPrimary
          ? const SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Icon(primaryIcon, size: 17),
      label: Text(primaryLabel),
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(140, 44),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      ),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: const BoxDecoration(
        color: SolluColors.surfaceMuted,
        border: Border(top: BorderSide(color: SolluColors.border)),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(14)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 460;
          if (isCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leadingExtra != null) ...[
                  leadingExtra!,
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    if (showSaveDraft) Expanded(child: saveDraftButton),
                    if (showSaveDraft) const SizedBox(width: 8),
                    Expanded(child: primaryButton),
                  ],
                ),
                const SizedBox(height: 6),
                Align(alignment: Alignment.centerLeft, child: cancelButton),
              ],
            );
          }

          return Row(
            children: [
              cancelButton,
              if (leadingExtra != null) ...[
                const SizedBox(width: 10),
                Flexible(child: leadingExtra!),
              ],
              const Spacer(),
              if (showSaveDraft) ...[
                saveDraftButton,
                const SizedBox(width: 10),
              ],
              primaryButton,
            ],
          );
        },
      ),
    );
  }
}
