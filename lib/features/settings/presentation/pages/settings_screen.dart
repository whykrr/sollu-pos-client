import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sollu_pos_client/core/config/app_config.dart';
import 'package:sollu_pos_client/core/update/app_update_provider.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/services/secure_storage_service.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/employee_provider.dart';
import 'package:sollu_pos_client/features/auth/presentation/widgets/change_pin_dialog.dart';
import 'package:sollu_pos_client/features/auth/presentation/widgets/employee_login_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/sync_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/printer_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/widgets/device_unpair_dialog.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/services/window_service.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/hold_cart_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_mode_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _isSyncing = false;
  final FocusNode _focusNode = FocusNode();
  int _spacePressCount = 0;
  DateTime? _lastSpacePressTime;
  bool _showHiddenDeviceInfo = false;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _onSpacePressed() {
    final now = DateTime.now();
    if (_lastSpacePressTime == null ||
        now.difference(_lastSpacePressTime!) > const Duration(seconds: 3)) {
      _spacePressCount = 1;
    } else {
      _spacePressCount++;
    }
    _lastSpacePressTime = now;

    if (_spacePressCount >= 5) {
      setState(() {
        _showHiddenDeviceInfo = !_showHiddenDeviceInfo;
        _spacePressCount = 0;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  _showHiddenDeviceInfo
                      ? Icons.visibility
                      : Icons.visibility_off,
                  color: Colors.white,
                ),
                const SizedBox(width: 12),
                Text(
                  _showHiddenDeviceInfo
                      ? 'Mode Pengembang: Info Perangkat & Token ditampilkan!'
                      : 'Info Perangkat & Token disembunyikan.',
                ),
              ],
            ),
            backgroundColor: _showHiddenDeviceInfo
                ? SolluColors.success
                : SolluColors.info,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDevMode = kDebugMode || AppConfig.appEnv == 'development';
    final bool showDeviceInfo = isDevMode || _showHiddenDeviceInfo;
    final activeEmployee = ref.watch(activeEmployeeProvider);
    final bool hasDevicePermission = activeEmployee != null &&
        activeEmployee.hasPermission('setting.device');

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.space) {
          _onSpacePressed();
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        backgroundColor: SolluColors.background,
        appBar: AppBar(
          title: const Text(
            'Pengaturan Aplikasi',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          backgroundColor: SolluColors.surface,
          elevation: 0,
        ),
        body: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                const Text(
                  'Pengaturan Umum & Perangkat',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: SolluColors.textDark,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.sync, color: Colors.green),
                  ),
                  title: const Text(
                    'Sinkronisasi Data',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Builder(
                    builder: (context) {
                      final lastSync = ref.watch(lastSyncProvider);
                      return Text(
                        'Terakhir: ${LastSyncNotifier.formatRelative(lastSync)}',
                        style: TextStyle(
                          color: lastSync != null
                              ? SolluColors.success
                              : SolluColors.textMuted,
                          fontWeight: lastSync != null
                              ? FontWeight.w500
                              : FontWeight.normal,
                        ),
                      );
                    },
                  ),
                  trailing: _isSyncing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right),
                  onTap: _isSyncing ? null : _syncData,
                ),
                const Divider(height: 24),
                Builder(
                  builder: (context) {
                    final printerConfig = ref.watch(selectedPrinterProvider);
                    return ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: SolluColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.print,
                          color: SolluColors.primary,
                        ),
                      ),
                      title: const Text(
                        'Pengaturan Printer',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        printerConfig != null
                            ? '${printerConfig.name} (${printerConfig.paperSize.label.split(' ').first})'
                            : 'Kelola koneksi printer Bluetooth & Thermal',
                        style: TextStyle(
                          color: printerConfig != null
                              ? SolluColors.primary
                              : null,
                          fontWeight: printerConfig != null
                              ? FontWeight.w500
                              : null,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/settings/printer'),
                    );
                  },
                ),
                const Divider(height: 24),
                Builder(
                  builder: (context) {
                    final activeEmployee = ref.watch(activeEmployeeProvider);
                    return ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.password, color: Colors.orange),
                      ),
                      title: const Text(
                        'Ubah PIN',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        activeEmployee != null
                            ? 'PIN Pengguna: ${activeEmployee['name']} (${activeEmployee['role']})'
                            : 'Masuk untuk mengubah PIN akun Anda',
                        style: TextStyle(
                          color: activeEmployee != null
                              ? SolluColors.primary
                              : null,
                          fontWeight: activeEmployee != null
                              ? FontWeight.w500
                              : null,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        if (activeEmployee == null) {
                          EmployeeLoginDialog.show(context);
                        } else {
                          ChangePinDialog.show(context);
                        }
                      },
                    );
                  },
                ),
                const Divider(height: 24),
                // 1. Tampilan & Mode Operasi POS (Fast Retail vs Visual Touch)
                Consumer(
                  builder: (context, ref, child) {
                    final currentPosMode = ref.watch(posModeProvider);
                    final isFast = currentPosMode == PosMode.fastRetail;

                    return ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (isFast ? SolluColors.primary : Colors.teal)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          isFast ? Icons.flash_on : Icons.touch_app,
                          color: isFast ? SolluColors.primary : Colors.teal,
                        ),
                      ),
                      title: const Text(
                        'Mode Operasi Kasir POS',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        isFast
                            ? 'Fast Retail: Tabel lebar dominan, barcode auto-fokus, & keyboard shortcuts (Minimarket/Retail)'
                            : 'Visual Touch: Grid kartu produk & kategori sidebar (F&B / Kafe)',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: SegmentedButton<PosMode>(
                        segments: const [
                          ButtonSegment<PosMode>(
                            value: PosMode.fastRetail,
                            label: Text('Fast Retail', style: TextStyle(fontSize: 12)),
                            icon: Icon(Icons.flash_on, size: 16),
                          ),
                          ButtonSegment<PosMode>(
                            value: PosMode.visualTouch,
                            label: Text('Visual Touch', style: TextStyle(fontSize: 12)),
                            icon: Icon(Icons.touch_app, size: 16),
                          ),
                        ],
                        selected: {currentPosMode},
                        onSelectionChanged: (newSelection) {
                          ref.read(posModeProvider.notifier).setMode(newSelection.first);
                        },
                      ),
                    );
                  },
                ),
                const Divider(height: 24),
                // 2. Pengelompokan Katalog Produk (Produk vs Varian)
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.purple.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.dashboard_customize,
                      color: Colors.purple,
                    ),
                  ),
                  title: const Text(
                    'Tampilan Katalog Produk POS',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'Pilih cara mengelompokkan produk di katalog kasir',
                  ),
                  trailing: DropdownButton<String>(
                    value: ref.watch(posDisplayModeProvider),
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(
                        value: 'product',
                        child: Text('Berbasis Produk'),
                      ),
                      DropdownMenuItem(
                        value: 'variant',
                        child: Text('Berbasis Varian'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        ref.read(posDisplayModeProvider.notifier).setMode(val);
                      }
                    },
                  ),
                ),
                if (!kIsWeb && Platform.isWindows) ...[
                  const Divider(height: 24),
                  Consumer(
                    builder: (context, ref, child) {
                      final isKiosk = ref.watch(fullscreenKioskProvider);
                      return ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: SolluColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.fullscreen,
                            color: SolluColors.primary,
                          ),
                        ),
                        title: const Text(
                          'Mode Layar Penuh Kiosk (Windows)',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text(
                          'Kunci aplikasi kasir dalam layar penuh tanpa jendela OS (Shortcut: F11)',
                        ),
                        trailing: Switch.adaptive(
                          value: isKiosk,
                          activeTrackColor: SolluColors.primary,
                          activeThumbColor: Colors.white,
                          onChanged: (val) async {
                            await ref
                                .read(fullscreenKioskProvider.notifier)
                                .toggleKiosk(val);
                            await WindowService.setKioskMode(val);
                          },
                        ),
                      );
                    },
                  ),
                ],
                if (showDeviceInfo) ...[
                  const Divider(height: 24),
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.info_outline, color: Colors.blue),
                    ),
                    title: const Text(
                      'Info Perangkat & Token',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: const Text(
                      'Lihat token Sanctum, Device UUID, & Hardware Signature',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showDeviceInfoDialog(context),
                  ),
                ],
                const Divider(height: 24),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.blueGrey.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.verified, color: Colors.blueGrey),
                  ),
                  title: const Text(
                    'Versi Aplikasi',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${AppConfig.appName} • ${AppConfig.fullVersionString} (${AppConfig.appEnv})',
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: SolluColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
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
                ),
                if (Platform.isWindows) const _WindowsUpdateStatusTile(),
                if (hasDevicePermission) ...[
                  const Divider(height: 24),
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: SolluColors.danger.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.link_off_rounded,
                        color: SolluColors.danger,
                      ),
                    ),
                    title: const Text(
                      'Putuskan Sambungan Perangkat',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: SolluColors.danger,
                      ),
                    ),
                    subtitle: const Text(
                      'Putus otorisasi API outlet dan reset data kasir lokal di perangkat ini',
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: SolluColors.danger,
                    ),
                    onTap: () => DeviceUnpairDialog.show(context),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

  Future<void> _syncData() async {
    setState(() {
      _isSyncing = true;
    });

    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'Menyinkronkan transaksi dan pembaruan data...',
        ),
        duration: Duration(seconds: 1),
      ),
    );

    try {
      final syncCoordinator = ref.read(
        syncCoordinatorServiceProvider,
      );
      final result = await syncCoordinator.synchronizeAll();

      ref.invalidate(employeeListProvider);
      ref.invalidate(posItemsProvider);
      ref.invalidate(posCategoriesProvider);
      ref.invalidate(
        currentShiftTransactionsProvider,
      );
      ref.invalidate(allTransactionsProvider);
      ref.invalidate(heldTransactionsStreamProvider);
      ref.invalidate(outletSettingsProvider);
      ref.invalidate(outletProfileProvider);

      ref.read(lastSyncProvider.notifier).updateTimestamp();

      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              result.userFriendlyMessage,
            ),
            backgroundColor: result.hasFailures
                ? SolluColors.warning
                : Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Tidak dapat terhubung ke server. Data transaksi tetap aman di perangkat kasir.',
            ),
            backgroundColor: SolluColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSyncing = false;
        });
      }
    }
  }

  void _showDeviceInfoDialog(BuildContext context) async {
    final storage = SecureStorageService();
    final token = await storage.getToken();
    final uuid = await storage.getDeviceUuid();
    final signature = await storage.getHardwareSignature();

    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'Detail Perangkat & Token',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInfoItem(
                'Bearer Token (Sanctum)',
                token ?? 'Belum ada token',
              ),
              const SizedBox(height: 12),
              _buildInfoItem('Device UUID', uuid ?? 'Belum tergenerasi'),
              const SizedBox(height: 12),
              _buildInfoItem(
                'Hardware Signature (SHA-256)',
                signature ?? 'Belum tergenerasi',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(8),
          ),
          child: SelectableText(
            value,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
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

    String subtitle;
    switch (updateState.status) {
      case AppUpdateStatus.idle:
        subtitle = 'Pembaruan otomatis aktif melalui Cloudflare R2';
        break;
      case AppUpdateStatus.checking:
        subtitle = 'Memeriksa pembaruan terbaru...';
        break;
      case AppUpdateStatus.upToDate:
        subtitle = 'Aplikasi sudah menggunakan versi terbaru';
        break;
      case AppUpdateStatus.downloading:
        final percent = (updateState.progress * 100).toStringAsFixed(0);
        subtitle =
            'Mengunduh ${updateState.manifest?.tag ?? "pembaruan"} ($percent%)...';
        break;
      case AppUpdateStatus.readyToInstall:
        subtitle =
            'Versi ${updateState.manifest?.tag ?? ""} siap dipasang';
        break;
      case AppUpdateStatus.error:
        subtitle = updateState.errorMessage ?? 'Gagal memeriksa pembaruan';
        break;
    }

    return Column(
      children: [
        const Divider(height: 24),
        ListTile(
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: SolluColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.system_update_alt_rounded,
              color: SolluColors.primary,
            ),
          ),
          title: const Text(
            'Pembaruan Aplikasi (Windows)',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(subtitle),
              if (updateState.status == AppUpdateStatus.downloading) ...[
                const SizedBox(height: 6),
                LinearProgressIndicator(value: updateState.progress),
              ],
            ],
          ),
          trailing: _buildTrailingAction(updateState, notifier),
        ),
      ],
    );
  }

  Widget _buildTrailingAction(
    AppUpdateState state,
    AppUpdateNotifier notifier,
  ) {
    if (state.status == AppUpdateStatus.checking ||
        state.status == AppUpdateStatus.downloading) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }

    if (state.status == AppUpdateStatus.readyToInstall) {
      return ElevatedButton(
        onPressed: notifier.restartAndInstall,
        child: const Text('Restart & Update'),
      );
    }

    return OutlinedButton(
      onPressed: () => notifier.checkForUpdates(silentOnError: false),
      child: const Text('Cek Pembaruan'),
    );
  }
}
