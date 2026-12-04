import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';

/// Dialog konfirmasi pembatalan/pengosongan keranjang di Kasir Cepat (Fast Retail)
/// Mendukung operasional keyboard 100%:
/// - Esc: Batal / tutup dialog tanpa mengosongkan keranjang
/// - Enter: Konfirmasi batalkan transaksi & kosongkan keranjang
/// - Arrow Left / Right atau Tab: Navigasi tombol
class FastRetailCancelCartDialog extends StatefulWidget {
  const FastRetailCancelCartDialog({super.key});

  static Future<bool?> show(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const FastRetailCancelCartDialog(),
    );
  }

  @override
  State<FastRetailCancelCartDialog> createState() =>
      _FastRetailCancelCartDialogState();
}

class _FastRetailCancelCartDialogState
    extends State<FastRetailCancelCartDialog> {
  // 0: Batal (Esc), 1: Ya, Batalkan (Enter)
  // Default fokus pada Ya, Batalkan (Enter) agar kasir cepat cukup tekan Enter untuk konfirmasi
  int _focusedButtonIndex = 1;

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;

        final key = event.logicalKey;

        // Esc: Batal
        if (key == LogicalKeyboardKey.escape) {
          Navigator.of(context).pop(false);
          return KeyEventResult.handled;
        }

        // Arrow Left / Right / Tab: Navigasi tombol
        if (key == LogicalKeyboardKey.arrowLeft ||
            key == LogicalKeyboardKey.arrowRight ||
            key == LogicalKeyboardKey.tab) {
          setState(() {
            _focusedButtonIndex = (_focusedButtonIndex == 0) ? 1 : 0;
          });
          return KeyEventResult.handled;
        }

        // Enter / NumpadEnter: Eksekusi tombol yang sedang terpilih
        if (key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter) {
          if (_focusedButtonIndex == 1) {
            Navigator.of(context).pop(true);
          } else {
            Navigator.of(context).pop(false);
          }
          return KeyEventResult.handled;
        }

        return KeyEventResult.ignored;
      },
      child: AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: SolluColors.neutral, width: 1.5),
        ),
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 24),
        actionsPadding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2), // Red 100
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.delete_sweep_outlined,
                color: SolluColors.danger,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Batalkan Transaksi?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: SolluColors.textDark,
                ),
              ),
            ),
          ],
        ),
        content: const Text(
          'Apakah Anda yakin ingin membatalkan transaksi dan mengosongkan seluruh item dalam keranjang belanja?',
          style: TextStyle(
            fontSize: 13.5,
            color: SolluColors.textDark,
            height: 1.4,
          ),
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    backgroundColor: _focusedButtonIndex == 0
                        ? SolluColors.background
                        : Colors.white,
                    side: BorderSide(
                      color: _focusedButtonIndex == 0
                          ? SolluColors.primary
                          : SolluColors.neutral,
                      width: _focusedButtonIndex == 0 ? 2.0 : 1.0,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(
                    'Batal (Esc)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _focusedButtonIndex == 0
                          ? SolluColors.primary
                          : SolluColors.textMuted,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    backgroundColor: SolluColors.danger,
                    foregroundColor: Colors.white,
                    elevation: _focusedButtonIndex == 1 ? 2 : 0,
                    side: _focusedButtonIndex == 1
                        ? const BorderSide(color: Colors.black45, width: 2.0)
                        : BorderSide.none,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text(
                    'Ya, Batalkan (Enter)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
