import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';

/// User decision returned by [PosDraftDirtyGuardDialog].
enum PosDraftDirtyAction { continueEditing, discard, saveDraft }

/// Uniform 3-option dirty guard dialog shown when closing a modified POS form:
/// *Simpan ke Draf* | *Buang Perubahan* | *Lanjut Mengisi*.
class PosDraftDirtyGuardDialog extends StatelessWidget {
  final String title;
  final String message;

  const PosDraftDirtyGuardDialog({
    super.key,
    this.title = 'Perubahan Belum Disimpan',
    this.message =
        'Formulir ini memiliki perubahan yang belum disimpan. Simpan ke Pusat Draf agar dapat dilanjutkan nanti?',
  });

  static Future<PosDraftDirtyAction> show(
    BuildContext context, {
    String? title,
    String? message,
  }) async {
    final result = await showDialog<PosDraftDirtyAction>(
      context: context,
      barrierDismissible: true,
      builder: (_) => PosDraftDirtyGuardDialog(
        title: title ?? 'Perubahan Belum Disimpan',
        message:
            message ??
            'Formulir ini memiliki perubahan yang belum disimpan. Simpan ke Pusat Draf agar dapat dilanjutkan nanti?',
      ),
    );
    return result ?? PosDraftDirtyAction.continueEditing;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: SolluColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: SolluColors.border),
      ),
      title: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: SolluColors.warning.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              Icons.bookmark_add_outlined,
              color: SolluColors.warning,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: SolluColors.textDark,
              ),
            ),
          ),
        ],
      ),
      content: Text(
        message,
        style: const TextStyle(
          fontSize: 13.5,
          color: SolluColors.textMuted,
          height: 1.45,
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      actions: [
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,
          children: [
            TextButton(
              onPressed: () =>
                  Navigator.of(context).pop(PosDraftDirtyAction.continueEditing),
              style: TextButton.styleFrom(
                foregroundColor: SolluColors.textMuted,
                minimumSize: const Size(0, 42),
              ),
              child: const Text(
                'Lanjut Mengisi',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            OutlinedButton(
              onPressed: () =>
                  Navigator.of(context).pop(PosDraftDirtyAction.discard),
              style: OutlinedButton.styleFrom(
                foregroundColor: SolluColors.danger,
                side: BorderSide(
                  color: SolluColors.danger.withValues(alpha: 0.45),
                ),
                minimumSize: const Size(0, 42),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              child: const Text(
                'Buang Perubahan',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () =>
                  Navigator.of(context).pop(PosDraftDirtyAction.saveDraft),
              icon: const Icon(Icons.bookmark_rounded, size: 16),
              label: const Text('Simpan ke Draf'),
              style: ElevatedButton.styleFrom(
                backgroundColor: SolluColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(0, 42),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
