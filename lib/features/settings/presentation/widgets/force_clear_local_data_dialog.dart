import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/auth/providers/auth_provider.dart';

/// Dialog konfirmasi peringatan keras (Developer Mode) untuk menghapus paksa
/// seluruh data lokal tanpa memeriksa shift terbuka atau menghubungi server.
class ForceClearLocalDataDialog extends ConsumerStatefulWidget {
  const ForceClearLocalDataDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const ForceClearLocalDataDialog(),
    );
  }

  @override
  ConsumerState<ForceClearLocalDataDialog> createState() =>
      _ForceClearLocalDataDialogState();
}

class _ForceClearLocalDataDialogState
    extends ConsumerState<ForceClearLocalDataDialog> {
  bool _confirmed = false;
  bool _isProcessing = false;
  String? _errorMessage;

  Future<void> _executeForceClear() async {
    if (!_confirmed || _isProcessing) return;
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      await ref.read(authNotifierProvider.notifier).forceResetAllLocalData();
      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      final router = GoRouter.maybeOf(context);
      Navigator.of(context).pop();
      router?.go('/login');
      messenger?.showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Seluruh data lokal berhasil dihapus paksa.',
                ),
              ),
            ],
          ),
          backgroundColor: SolluColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: SolluColors.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          decoration: BoxDecoration(
            color: SolluColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: SolluColors.danger.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: SolluColors.danger.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.delete_forever_rounded,
                        color: SolluColors.danger,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hapus Data Lokal (Force Reset)',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: SolluColors.textDark,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Khusus Mode Developer',
                            style: TextStyle(
                              fontSize: 12,
                              color: SolluColors.danger,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: SolluColors.danger.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: SolluColors.danger.withValues(alpha: 0.25),
                    ),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 18,
                            color: SolluColors.danger,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Peringatan: Tindakan Tidak Dapat Dibatalkan',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: SolluColors.danger,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Proses ini akan menghapus paksa tanpa menghubungi server:\n'
                        '• Seluruh database lokal (transaksi offline, shift aktif, mutasi kas, antrean sinkronisasi, katalog, karyawan)\n'
                        '• Token akses outlet & identitas pairing perangkat\n'
                        '• Seluruh preferensi aplikasi, konfigurasi printer, dan logo lokal\n\n'
                        'Perangkat akan langsung diarahkan ke layar pairing awal.',
                        style: TextStyle(
                          fontSize: 12,
                          color: SolluColors.textDark,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: _isProcessing
                      ? null
                      : () => setState(() => _confirmed = !_confirmed),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: SolluColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: SolluColors.border),
                    ),
                    child: Row(
                      children: [
                        Checkbox(
                          key: const Key('force_clear_confirm_checkbox'),
                          value: _confirmed,
                          activeColor: SolluColors.danger,
                          onChanged: _isProcessing
                              ? null
                              : (val) =>
                                  setState(() => _confirmed = val ?? false),
                        ),
                        const Expanded(
                          child: Text(
                            'Saya memahami seluruh data lokal termasuk transaksi belum tersinkron akan dihapus permanen.',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: SolluColors.textDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: SolluColors.danger,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    TextButton(
                      onPressed: _isProcessing
                          ? null
                          : () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        foregroundColor: SolluColors.textMuted,
                        minimumSize: const Size(84, 48),
                      ),
                      child: const Text('Batal'),
                    ),
                    ElevatedButton.icon(
                      key: const Key('force_clear_confirm_button'),
                      onPressed:
                          (_confirmed && !_isProcessing) ? _executeForceClear : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SolluColors.danger,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            SolluColors.danger.withValues(alpha: 0.35),
                        disabledForegroundColor: Colors.white70,
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: _isProcessing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.delete_forever_rounded, size: 18),
                      label: Text(
                        _isProcessing
                            ? 'Menghapus...'
                            : 'Hapus Paksa Data Lokal',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
