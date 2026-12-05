import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/update/app_update_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/cart_provider.dart';

/// Banner non-intrusif yang muncul saat pembaruan Windows sudah selesai diunduh
/// dan siap dipasang, dengan proteksi agar transaksi keranjang aktif tidak terputus.
class UpdateBannerOverlay extends ConsumerStatefulWidget {
  final Widget child;

  const UpdateBannerOverlay({super.key, required this.child});

  @override
  ConsumerState<UpdateBannerOverlay> createState() =>
      _UpdateBannerOverlayState();
}

class _UpdateBannerOverlayState extends ConsumerState<UpdateBannerOverlay> {
  bool _confirmingWithActiveCart = false;

  @override
  Widget build(BuildContext context) {
    final updateState = ref.watch(appUpdateProvider);
    final isInstalling = updateState.status == AppUpdateStatus.installing;
    final showBanner =
        (updateState.status == AppUpdateStatus.readyToInstall ||
            isInstalling) &&
        !updateState.bannerDismissed;

    if (!showBanner) {
      return widget.child;
    }

    final versionLabel = updateState.manifest?.tag ?? 'baru';
    final cartItems = ref.watch(cartProvider);

    return Column(
      children: [
        Material(
          color: SolluColors.primary,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.system_update_alt_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isInstalling
                          ? 'Menyiapkan pembaruan Sollu POS $versionLabel...'
                          : _confirmingWithActiveCart
                          ? 'Keranjang masih berisi ${cartItems.length} item. Tetap restart sekarang?'
                          : 'Pembaruan Sollu POS $versionLabel siap dipasang.',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  if (isInstalling) ...[
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                  ] else if (_confirmingWithActiveCart) ...[
                    TextButton(
                      onPressed: () {
                        setState(() => _confirmingWithActiveCart = false);
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white70,
                      ),
                      child: const Text('Batal'),
                    ),
                    const SizedBox(width: 6),
                    ElevatedButton(
                      onPressed: () {
                        ref.read(appUpdateProvider.notifier).restartAndInstall();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: SolluColors.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                      ),
                      child: const Text('Ya, Restart Sekarang'),
                    ),
                  ] else ...[
                    TextButton(
                      onPressed: () {
                        ref.read(appUpdateProvider.notifier).dismissBanner();
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white70,
                      ),
                      child: const Text('Nanti'),
                    ),
                    const SizedBox(width: 6),
                    ElevatedButton(
                      onPressed: () {
                        if (cartItems.isNotEmpty) {
                          setState(() => _confirmingWithActiveCart = true);
                          return;
                        }
                        ref.read(appUpdateProvider.notifier).restartAndInstall();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: SolluColors.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                      ),
                      child: const Text('Restart & Update'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        Expanded(child: widget.child),
      ],
    );
  }
}
