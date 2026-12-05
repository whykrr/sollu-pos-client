import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sollu_pos_client/core/config/app_config.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/services/window_service.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_center_dialog.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/update/app_update_provider.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/auth/presentation/widgets/change_pin_dialog.dart';
import 'package:sollu_pos_client/features/auth/presentation/widgets/employee_login_dialog.dart';
import 'package:sollu_pos_client/features/auth/providers/auth_provider.dart'
    show secureStorageProvider;
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_mode_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/printer_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/widgets/device_unpair_dialog.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _showCashierAdvanced = false;
  bool _showSystemAdvanced = false;

  @override
  Widget build(BuildContext context) {
    final activeEmployee = ref.watch(activeEmployeeProvider);
    final bool hasDevicePermission =
        activeEmployee != null &&
        activeEmployee.hasPermission('setting.device');
    final bool isWindows = !kIsWeb && Platform.isWindows;

    return Scaffold(
      backgroundColor: SolluColors.background,
      appBar: AppBar(
        title: const Text(
          'Pengaturan',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: SolluColors.textDark,
          ),
        ),
        backgroundColor: SolluColors.surface,
        elevation: 0,
        iconTheme: const IconThemeData(color: SolluColors.textDark),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildOperationsCard(activeEmployee),
                const SizedBox(height: 20),
                _buildCashierDisplayCard(isWindows: isWindows),
                const SizedBox(height: 20),
                _buildSystemCard(
                  isWindows: isWindows,
                  hasDevicePermission: hasDevicePermission,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCardContainer({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: SolluColors.surface,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }

  Widget _buildOperationsCard(Map<String, dynamic>? activeEmployee) {
    final lastSync = ref.watch(lastSyncProvider);
    final printerConfig = ref.watch(selectedPrinterProvider);

    return _buildCardContainer(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Operasional Utama',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: SolluColors.textDark,
              ),
            ),
            const SizedBox(height: 12),
            _buildActionTile(
              icon: Icons.sync_rounded,
              iconColor: SolluColors.success,
              title: 'Sinkronisasi Data',
              subtitle: 'Terakhir: ${LastSyncNotifier.formatRelative(lastSync)}',
              subtitleColor: lastSync != null
                  ? SolluColors.success
                  : SolluColors.textMuted,
              onTap: () => SyncCenterDialog.show(context),
            ),
            const Divider(height: 16),
            _buildActionTile(
              icon: Icons.print_rounded,
              iconColor: SolluColors.primary,
              title: 'Pengaturan Printer',
              subtitle: printerConfig != null
                  ? '${printerConfig.name} • ${printerConfig.paperSize.paperWidth} mm'
                  : 'Atur printer struk & dapur',
              subtitleColor: printerConfig != null
                  ? SolluColors.primary
                  : SolluColors.textMuted,
              onTap: () => context.push('/settings/printer'),
            ),
            const Divider(height: 16),
            _buildActionTile(
              icon: Icons.password_rounded,
              iconColor: SolluColors.warning,
              title: 'Ubah PIN',
              subtitle: activeEmployee != null
                  ? 'Akun aktif: ${activeEmployee['name']} (${activeEmployee['role']})'
                  : 'Masuk untuk mengubah PIN akun Anda',
              subtitleColor: activeEmployee != null
                  ? SolluColors.primary
                  : SolluColors.textMuted,
              onTap: () {
                if (activeEmployee == null) {
                  EmployeeLoginDialog.show(context);
                } else {
                  ChangePinDialog.show(context);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCashierDisplayCard({required bool isWindows}) {
    final currentPosMode = ref.watch(posModeProvider);
    final catalogMode = ref.watch(posDisplayModeProvider);
    final isKiosk = ref.watch(fullscreenKioskProvider);

    return _buildCardContainer(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tampilan Kasir',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: SolluColors.textDark,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Pilih tata letak layar kasir yang paling nyaman digunakan.',
              style: TextStyle(fontSize: 12, color: SolluColors.textMuted),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _buildOptionCard(
                    title: PosMode.fastRetail.label,
                    subtitle:
                        'Fokus tabel keranjang, pemindai barcode, dan papan ketik',
                    isSelected: currentPosMode == PosMode.fastRetail,
                    onTap: () => ref
                        .read(posModeProvider.notifier)
                        .setMode(PosMode.fastRetail),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildOptionCard(
                    title: PosMode.visualTouch.label,
                    subtitle:
                        'Tampilan kartu produk dan kategori untuk layar sentuh',
                    isSelected: currentPosMode == PosMode.visualTouch,
                    onTap: () => ref
                        .read(posModeProvider.notifier)
                        .setMode(PosMode.visualTouch),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 8),
            _buildAdvancedToggle(
              isExpanded: _showCashierAdvanced,
              onTap: () =>
                  setState(() => _showCashierAdvanced = !_showCashierAdvanced),
            ),
            if (_showCashierAdvanced) ...[
              const SizedBox(height: 12),
              const Text(
                'Tampilan Katalog Produk',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: SolluColors.textDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                currentPosMode == PosMode.fastRetail
                    ? 'Pengaturan ini hanya berlaku saat menggunakan mode Layar Sentuh.'
                    : 'Pilih cara menampilkan daftar produk di layar kasir.',
                style: const TextStyle(
                  fontSize: 12,
                  color: SolluColors.textMuted,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildOptionCard(
                      title: 'Per Produk',
                      subtitle: 'Gabungkan varian dalam satu kartu produk',
                      isSelected: catalogMode == 'product',
                      onTap: () => ref
                          .read(posDisplayModeProvider.notifier)
                          .setMode('product'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildOptionCard(
                      title: 'Per Varian',
                      subtitle:
                          'Tampilkan setiap varian sebagai pilihan terpisah',
                      isSelected: catalogMode == 'variant',
                      onTap: () => ref
                          .read(posDisplayModeProvider.notifier)
                          .setMode('variant'),
                    ),
                  ),
                ],
              ),
              if (isWindows) ...[
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 4),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Layar Penuh Otomatis',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: SolluColors.textDark,
                    ),
                  ),
                  subtitle: const Text(
                    'Tampilkan kasir memenuhi layar tanpa bingkai jendela (Tekan F11)',
                    style: TextStyle(
                      fontSize: 12,
                      color: SolluColors.textMuted,
                    ),
                  ),
                  value: isKiosk,
                  activeTrackColor: SolluColors.primary,
                  onChanged: (val) async {
                    await ref
                        .read(fullscreenKioskProvider.notifier)
                        .toggleKiosk(val);
                    await WindowService.setKioskMode(val);
                  },
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSystemCard({
    required bool isWindows,
    required bool hasDevicePermission,
  }) {
    return _buildCardContainer(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sistem & Perangkat',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: SolluColors.textDark,
              ),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Row(
                children: [
                  _buildLeadingIcon(
                    icon: Icons.verified_rounded,
                    color: SolluColors.neutralDark,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Versi Aplikasi',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: SolluColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppConfig.appName,
                          style: const TextStyle(
                            fontSize: 12,
                            color: SolluColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: SolluColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'v${AppConfig.appVersion}',
                      style: const TextStyle(
                        color: SolluColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 8),
            _buildAdvancedToggle(
              isExpanded: _showSystemAdvanced,
              onTap: () =>
                  setState(() => _showSystemAdvanced = !_showSystemAdvanced),
            ),
            if (_showSystemAdvanced) ...[
              if (isWindows) ...[
                const SizedBox(height: 8),
                const _WindowsUpdateStatusTile(),
              ],
              const Divider(height: 20),
              _buildActionTile(
                icon: Icons.info_outline_rounded,
                iconColor: SolluColors.info,
                title: 'Informasi Perangkat',
                subtitle: 'Lihat identitas dan kode akses perangkat ini',
                onTap: () => _showDeviceInfoDialog(context),
              ),
              if (hasDevicePermission) ...[
                const Divider(height: 16),
                _buildActionTile(
                  icon: Icons.link_off_rounded,
                  iconColor: SolluColors.danger,
                  titleColor: SolluColors.danger,
                  chevronColor: SolluColors.danger,
                  title: 'Putuskan Perangkat dari Outlet',
                  subtitle:
                      'Hapus koneksi outlet dan bersihkan data kasir di perangkat ini',
                  onTap: () => DeviceUnpairDialog.show(context),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLeadingIcon({
    required IconData icon,
    required Color color,
  }) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? titleColor,
    Color? subtitleColor,
    Color? chevronColor,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Row(
            children: [
              _buildLeadingIcon(icon: icon, color: iconColor),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: titleColor ?? SolluColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: subtitleColor ?? SolluColors.textMuted,
                        fontWeight: subtitleColor != null
                            ? FontWeight.w500
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: chevronColor ?? SolluColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAdvancedToggle({
    required bool isExpanded,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              const Icon(
                Icons.tune_rounded,
                size: 18,
                color: SolluColors.textMuted,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Pengaturan Lanjutan',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: SolluColors.textDark,
                  ),
                ),
              ),
              Icon(
                isExpanded
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                color: SolluColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionCard({
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? SolluColors.primary.withValues(alpha: 0.06)
              : SolluColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? SolluColors.primary : SolluColors.neutral,
            width: isSelected ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: isSelected
                          ? SolluColors.primary
                          : SolluColors.textDark,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  isSelected
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  size: 18,
                  color: isSelected
                      ? SolluColors.primary
                      : SolluColors.textMuted,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11,
                color: SolluColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDeviceInfoDialog(BuildContext context) async {
    final storage = ref.read(secureStorageProvider);
    final token = await storage.getToken();
    final uuid = await storage.getDeviceUuid();
    final signature = await storage.getHardwareSignature();

    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _buildLeadingIcon(
                      icon: Icons.info_outline_rounded,
                      color: SolluColors.info,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Informasi Perangkat',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: SolluColors.textDark,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: SolluColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 16),
                _buildDeviceInfoItem(
                  dialogContext,
                  title: 'Identitas Perangkat',
                  value: uuid ?? 'Belum tersedia',
                ),
                const SizedBox(height: 12),
                _buildDeviceInfoItem(
                  dialogContext,
                  title: 'Kode Pengenal Perangkat',
                  value: signature ?? 'Belum tersedia',
                ),
                const SizedBox(height: 12),
                _buildDeviceInfoItem(
                  dialogContext,
                  title: 'Kode Akses Outlet',
                  value: token ?? 'Belum tersedia',
                ),
                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SolluColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(104, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Tutup'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeviceInfoItem(
    BuildContext context, {
    required String title,
    required String value,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 12,
            color: SolluColors.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
          decoration: BoxDecoration(
            color: SolluColors.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: SolluColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: SelectableText(
                  value,
                  style: const TextStyle(
                    fontSize: 12,
                    color: SolluColors.textDark,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Salin $title',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(
                  Icons.copy_rounded,
                  size: 18,
                  color: SolluColors.textMuted,
                ),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: value));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$title disalin ke papan klip.'),
                      behavior: SnackBarBehavior.floating,
                      duration: const Duration(seconds: 2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WindowsUpdateStatusTile extends ConsumerWidget {
  const _WindowsUpdateStatusTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final updateState = ref.watch(appUpdateProvider);
    final notifier = ref.read(appUpdateProvider.notifier);

    final String subtitle;
    switch (updateState.status) {
      case AppUpdateStatus.idle:
        subtitle = 'Pembaruan otomatis aktif';
      case AppUpdateStatus.checking:
        subtitle = 'Memeriksa pembaruan terbaru...';
      case AppUpdateStatus.upToDate:
        subtitle = 'Aplikasi sudah menggunakan versi terbaru';
      case AppUpdateStatus.downloading:
        final percent = (updateState.progress * 100).toStringAsFixed(0);
        subtitle = 'Mengunduh pembaruan ($percent%)...';
      case AppUpdateStatus.readyToInstall:
        subtitle =
            'Versi ${updateState.manifest?.tag ?? "terbaru"} siap dipasang';
      case AppUpdateStatus.error:
        subtitle =
            updateState.errorMessage ?? 'Gagal memeriksa pembaruan. Coba lagi.';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: SolluColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.system_update_alt_rounded,
              color: SolluColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pembaruan Aplikasi',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: SolluColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: SolluColors.textMuted,
                  ),
                ),
                if (updateState.status == AppUpdateStatus.downloading) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(value: updateState.progress),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          _buildTrailingAction(updateState, notifier),
        ],
      ),
    );
  }

  Widget _buildTrailingAction(
    AppUpdateState state,
    AppUpdateNotifier notifier,
  ) {
    if (state.status == AppUpdateStatus.checking ||
        state.status == AppUpdateStatus.downloading) {
      return const SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (state.status == AppUpdateStatus.readyToInstall) {
      return ElevatedButton(
        onPressed: notifier.restartAndInstall,
        style: ElevatedButton.styleFrom(
          backgroundColor: SolluColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: const Text('Muat Ulang & Perbarui'),
      );
    }

    return OutlinedButton(
      onPressed: () => notifier.checkForUpdates(silentOnError: false),
      style: OutlinedButton.styleFrom(
        foregroundColor: SolluColors.primary,
        side: const BorderSide(color: SolluColors.primary),
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: const Text('Periksa Pembaruan'),
    );
  }
}
