import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sollu_pos_client/core/config/app_config.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/services/storage_paths_service.dart';
import 'package:sollu_pos_client/core/services/window_service.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_center_dialog.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_last_time_text.dart';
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
import 'package:sollu_pos_client/features/settings/presentation/widgets/developer_outbox_inspector_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/widgets/force_clear_local_data_dialog.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _showCashierAdvanced = false;
  bool _showSystemAdvanced = false;
  int _versionTapCount = 0;
  DateTime? _lastVersionTapAt;

  void _handleVersionTap(bool isDeveloperMode) {
    if (isDeveloperMode) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('Mode Developer sudah aktif.'),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      return;
    }

    final now = DateTime.now();
    if (_lastVersionTapAt == null ||
        now.difference(_lastVersionTapAt!) > const Duration(seconds: 2)) {
      _versionTapCount = 0;
    }
    _lastVersionTapAt = now;
    _versionTapCount += 1;

    if (_versionTapCount >= 7) {
      _versionTapCount = 0;
      ref.read(developerModeProvider.notifier).setEnabled(true);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('Mode Developer diaktifkan.'),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      return;
    }

    if (_versionTapCount >= 4) {
      final remaining = 7 - _versionTapCount;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Ketuk $remaining kali lagi untuk mengaktifkan Mode Developer.',
            ),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeEmployee = ref.watch(activeEmployeeProvider);
    final bool isWindows = !kIsWeb && Platform.isWindows;
    final bool isDeveloperMode = ref.watch(developerModeProvider);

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
                  isDeveloperMode: isDeveloperMode,
                ),
                if (isDeveloperMode) ...[
                  const SizedBox(height: 20),
                  _buildDeveloperModeCard(context, isWindows: isWindows),
                ],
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
            SyncLastTimeText(
              prefix: 'Terakhir: ',
              builder: (context, lastSync, label) {
                return _buildActionTile(
                  icon: Icons.sync_rounded,
                  iconColor: SolluColors.success,
                  title: 'Sinkronisasi Data',
                  subtitle: label,
                  subtitleColor: lastSync != null
                      ? SolluColors.success
                      : SolluColors.textMuted,
                  onTap: () => SyncCenterDialog.show(context),
                );
              },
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
    required bool isDeveloperMode,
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
            InkWell(
              key: const Key('settings_app_version_tile'),
              onTap: () => _handleVersionTap(isDeveloperMode),
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 4,
                    horizontal: 4,
                  ),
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
                              '${AppConfig.appName} • ${AppConfig.appPublisher}',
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

  Widget _buildDeveloperModeCard(
    BuildContext context, {
    required bool isWindows,
  }) {
    final storagePathsAsync = ref.watch(storagePathsProvider);
    final syncStatus = ref.watch(syncStatusProvider);
    final quarantinedCount =
        ref.watch(quarantinedOutboxCountProvider).value ?? 0;

    return _buildCardContainer(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _buildLeadingIcon(
                  icon: Icons.developer_mode_rounded,
                  color: SolluColors.warning,
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mode Developer',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: SolluColors.textDark,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Informasi konfigurasi dan lokasi penyimpanan aplikasi',
                        style: TextStyle(
                          fontSize: 12,
                          color: SolluColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  key: const Key('developer_mode_switch'),
                  value: true,
                  activeTrackColor: SolluColors.primary,
                  onChanged: (val) {
                    ref.read(developerModeProvider.notifier).setEnabled(val);
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _buildDevMetaChip('Penerbit', AppConfig.appPublisher),
                _buildDevMetaChip('Lingkungan', AppConfig.appEnv),
                _buildDevMetaChip('Versi Build', AppConfig.fullVersionString),
                _buildDevMetaChip('Alamat Server', AppConfig.apiBaseUrl),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    isWindows
                        ? 'Path Penyimpanan Windows'
                        : 'Path Penyimpanan Perangkat (${Platform.operatingSystem})',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: SolluColors.textDark,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Muat ulang daftar path',
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                  icon: const Icon(
                    Icons.refresh_rounded,
                    size: 18,
                    color: SolluColors.textMuted,
                  ),
                  onPressed: () => ref.invalidate(storagePathsProvider),
                ),
              ],
            ),
            if (!isWindows)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'Perangkat ini tidak berjalan di Windows. Jalur di bawah menampilkan lokasi aktif pada sistem saat ini.',
                  style: TextStyle(fontSize: 11, color: SolluColors.textMuted),
                ),
              ),
            const SizedBox(height: 6),
            storagePathsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              ),
              error: (error, _) => Text(
                'Gagal memuat path penyimpanan: $error',
                style: const TextStyle(
                  fontSize: 12,
                  color: SolluColors.danger,
                ),
              ),
              data: (items) => Column(
                children: items
                    .map((item) => _buildStoragePathRow(context, item))
                    .toList(),
              ),
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 14),
            const Text(
              'Diagnostik & Pemulihan Sinkronisasi',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: SolluColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              key: const Key('developer_outbox_inspector_tile'),
              onTap: () => DeveloperOutboxInspectorDialog.show(context),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: (syncStatus.hasFailed || quarantinedCount > 0
                          ? SolluColors.warning
                          : SolluColors.primary)
                      .withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (syncStatus.hasFailed || quarantinedCount > 0
                            ? SolluColors.warning
                            : SolluColors.primary)
                        .withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    _buildLeadingIcon(
                      icon: Icons.bug_report_outlined,
                      color: syncStatus.hasFailed || quarantinedCount > 0
                          ? SolluColors.warning
                          : SolluColors.primary,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Inspeksi & Pemulihan Antrean Sinkronisasi',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: SolluColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Gagal: ${syncStatus.failedCount} • Menunggu: ${syncStatus.pendingCount} • Karantina: $quarantinedCount',
                            style: TextStyle(
                              fontSize: 12,
                              color: syncStatus.hasFailed
                                  ? SolluColors.danger
                                  : SolluColors.textMuted,
                              fontWeight: syncStatus.hasFailed
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: SolluColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 14),
            const Text(
              'Pemeliharaan Data Lokal',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: SolluColors.danger,
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              key: const Key('developer_unpair_device_tile'),
              onTap: () => DeviceUnpairDialog.show(context),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: SolluColors.danger.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: SolluColors.danger.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    _buildLeadingIcon(
                      icon: Icons.link_off_rounded,
                      color: SolluColors.danger,
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Putuskan Perangkat dari Outlet',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: SolluColors.danger,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Putuskan sambungan outlet tanpa PIN (peringatan keras jika ada data offline tertunda)',
                            style: TextStyle(
                              fontSize: 12,
                              color: SolluColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: SolluColors.danger,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            InkWell(
              key: const Key('developer_force_clear_data_tile'),
              onTap: () => ForceClearLocalDataDialog.show(context),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: SolluColors.danger.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: SolluColors.danger.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    _buildLeadingIcon(
                      icon: Icons.delete_forever_rounded,
                      color: SolluColors.danger,
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hapus Data Lokal (Force Reset)',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: SolluColors.danger,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Hapus paksa seluruh database lokal, antrean sinkronisasi, pengaturan, dan sesi pairing tanpa menghubungi server',
                            style: TextStyle(
                              fontSize: 12,
                              color: SolluColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: SolluColors.danger,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDevMetaChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: SolluColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SolluColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: SolluColors.textMuted,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: SolluColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoragePathRow(BuildContext context, StoragePathItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: SolluColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SolluColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.label,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: SolluColors.textDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (item.exists
                                    ? SolluColors.success
                                    : SolluColors.textMuted)
                                .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        item.exists ? 'Tersedia' : 'Belum ada',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: item.exists
                              ? SolluColors.success
                              : SolluColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  item.description,
                  style: const TextStyle(
                    fontSize: 11,
                    color: SolluColors.textMuted,
                  ),
                ),
                const SizedBox(height: 6),
                SelectableText(
                  item.path,
                  style: const TextStyle(
                    fontSize: 11,
                    fontFamily: 'monospace',
                    color: SolluColors.textDark,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Salin ${item.label}',
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            icon: const Icon(
              Icons.copy_rounded,
              size: 18,
              color: SolluColors.textMuted,
            ),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: item.path));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${item.label} disalin ke papan klip.'),
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Buka folder ${item.label}',
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            icon: const Icon(
              Icons.folder_open_rounded,
              size: 18,
              color: SolluColors.primary,
            ),
            onPressed: () async {
              final opened = await ref
                  .read(storagePathsServiceProvider)
                  .openInFileExplorer(item.path, isFile: item.isFile);
              if (!opened && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text(
                      'Lokasi penyimpanan belum tersedia di perangkat ini.',
                    ),
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              }
            },
          ),
        ],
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
      case AppUpdateStatus.installing:
        subtitle = 'Mempersiapkan pembaruan dan memuat ulang aplikasi...';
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
        state.status == AppUpdateStatus.downloading ||
        state.status == AppUpdateStatus.installing) {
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
