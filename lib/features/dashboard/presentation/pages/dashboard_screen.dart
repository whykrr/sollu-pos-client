import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_last_time_text.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/auth/presentation/widgets/employee_login_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/feature_gating_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/widgets/shift_dialogs.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final FocusNode _focusNode = FocusNode();
  int _focusedIndex = 0;

  @override
  void initState() {
    super.initState();
    ref.read(syncEngineProvider);
    ref.read(syncReverbTriggerProvider);
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _handleMenuClick(String route) {
    final activeEmployee = ref.read(activeEmployeeProvider);
    if (activeEmployee == null) {
      EmployeeLoginDialog.show(context);
    } else {
      context.push(route);
    }
  }

  void _handleQuickSync() {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Menjalankan sinkronisasi cepat (F5)...'),
        duration: Duration(seconds: 1),
      ),
    );

    ref.read(syncEngineProvider).syncNow(trigger: SyncTrigger.manual).then((result) {
      if (mounted) {
        final msg = result.success
            ? 'Sinkronisasi berhasil (${result.pushedCount} dikirim${result.pullSummary.isNotEmpty ? ' • ${result.pullSummary}' : ''})'
            : (result.errorMessage ?? 'Sinkronisasi gagal');
        messenger.showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: result.success ? Colors.green : SolluColors.warning,
          ),
        );
      }
    }).catchError((e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Sinkronisasi gagal: $e'),
            backgroundColor: SolluColors.danger,
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeEmployee = ref.watch(activeEmployeeProvider);
    ref.watch(syncStatusProvider);

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final key = event.logicalKey;

        // F1: Kasir
        if (key == LogicalKeyboardKey.f1) {
          _handleMenuClick('/pos');
          return KeyEventResult.handled;
        }

        // F2: Produk
        if (key == LogicalKeyboardKey.f2) {
          _handleMenuClick('/products');
          return KeyEventResult.handled;
        }

        // F3: Riwayat Transaksi
        if (key == LogicalKeyboardKey.f3) {
          _handleMenuClick('/history');
          return KeyEventResult.handled;
        }

        // F4: Pengaturan
        if (key == LogicalKeyboardKey.f4) {
          _handleMenuClick('/settings');
          return KeyEventResult.handled;
        }

        // F5: Sinkronisasi Cepat
        if (key == LogicalKeyboardKey.f5) {
          _handleQuickSync();
          return KeyEventResult.handled;
        }

        // Arrow navigation
        if (key == LogicalKeyboardKey.arrowRight || key == LogicalKeyboardKey.arrowDown) {
          setState(() {
            _focusedIndex = (_focusedIndex + 1).clamp(0, 3);
          });
          return KeyEventResult.handled;
        }

        if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.arrowUp) {
          setState(() {
            _focusedIndex = (_focusedIndex - 1).clamp(0, 3);
          });
          return KeyEventResult.handled;
        }

        // Enter on focused card
        if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
          switch (_focusedIndex) {
            case 0:
              _handleMenuClick('/pos');
              break;
            case 1:
              _handleMenuClick('/products');
              break;
            case 2:
              _handleMenuClick('/history');
              break;
            case 3:
              _handleMenuClick('/settings');
              break;
          }
          return KeyEventResult.handled;
        }

        return KeyEventResult.ignored;
      },
      child: Scaffold(
        backgroundColor: SolluColors.background,
        body: Stack(
          children: [
            Positioned(
              bottom: 80,
              left: 60,
              child: Opacity(
                opacity: 0.15,
                child: Image.asset('img/icon-colored.png', width: 140),
              ),
            ),
            Positioned(
              bottom: 16,
              left: 16,
              child: GestureDetector(
                onLongPress: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Sistem Pelaporan Masalah (Fitur akan datang)'),
                    ),
                  );
                },
                child: const Text(
                  'v1.0.0+1',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  // App Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32.0,
                      vertical: 20.0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Image.asset('img/logo-colored.png', width: 170),
                        activeEmployee == null
                            ? ElevatedButton.icon(
                                onPressed: () => EmployeeLoginDialog.show(context),
                                icon: const Icon(Icons.login),
                                label: const Text('Masuk Karyawan'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: SolluColors.primary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              )
                            : Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(30),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.05),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 18,
                                      backgroundColor: SolluColors.primary,
                                      child: Text(
                                        activeEmployee['name'][0],
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          activeEmployee['name'],
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: SolluColors.textDark,
                                            fontSize: 14,
                                          ),
                                        ),
                                        Text(
                                          activeEmployee['role'],
                                          style: const TextStyle(
                                            color: Colors.grey,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 12),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.logout,
                                        color: SolluColors.danger,
                                        size: 20,
                                      ),
                                      tooltip: 'Keluar',
                                      onPressed: () {
                                        showDialog(
                                          context: context,
                                          builder: (context) => AlertDialog(
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            title: const Row(
                                              children: [
                                                Icon(Icons.logout, color: SolluColors.danger),
                                                SizedBox(width: 8),
                                                Text('Keluar Sesi Kasir', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                                              ],
                                            ),
                                            content: const Text(
                                              'Apakah Anda yakin ingin keluar dari sesi ini? Anda perlu memasukkan PIN kembali untuk masuk.',
                                              style: TextStyle(color: SolluColors.textMuted, fontSize: 14),
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.of(context).pop(),
                                                style: TextButton.styleFrom(
                                                  foregroundColor: SolluColors.textMuted,
                                                  minimumSize: const Size(80, 48),
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                                ),
                                                child: const Text('Batal'),
                                              ),
                                              ElevatedButton(
                                                onPressed: () {
                                                  Navigator.of(context).pop();
                                                  ref.read(activeEmployeeProvider.notifier).logout();
                                                },
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: SolluColors.danger,
                                                  foregroundColor: Colors.white,
                                                  elevation: 0,
                                                  minimumSize: const Size(80, 48),
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                                ),
                                                child: const Text('Keluar', style: TextStyle(fontWeight: FontWeight.bold)),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                      ],
                    ),
                  ),

                  // Hero Banner Status Shift
                  _buildShiftHeroBanner(context),

                  // Main Content Cards
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 24,
                            runSpacing: 24,
                            children: [
                              _DashboardCard(
                                title: 'Kasir',
                                shortcutLabel: 'F1',
                                subtitle: 'Buka menu POS & transaksi kasir',
                                icon: Icons.point_of_sale,
                                color: SolluColors.primary,
                                isFocused: _focusedIndex == 0,
                                onTap: () {
                                  setState(() => _focusedIndex = 0);
                                  _handleMenuClick('/pos');
                                },
                              ),
                              _DashboardCard(
                                title: 'Data Produk',
                                shortcutLabel: 'F2',
                                subtitle: 'Katalog & stok semua produk',
                                icon: Icons.inventory_2,
                                color: SolluColors.success,
                                isFocused: _focusedIndex == 1,
                                onTap: () {
                                  setState(() => _focusedIndex = 1);
                                  _handleMenuClick('/products');
                                },
                              ),
                              _DashboardCard(
                                title: 'Transaksi',
                                shortcutLabel: 'F3',
                                subtitle: 'Lihat daftar & riwayat pesanan',
                                icon: Icons.receipt_long,
                                color: SolluColors.secondary,
                                isFocused: _focusedIndex == 2,
                                onTap: () {
                                  setState(() => _focusedIndex = 2);
                                  _handleMenuClick('/history');
                                },
                              ),
                              _DashboardCard(
                                title: 'Pengaturan',
                                shortcutLabel: 'F4',
                                subtitle: 'Konfigurasi printer & struk',
                                icon: Icons.settings,
                                color: Colors.orange,
                                isFocused: _focusedIndex == 3,
                                onTap: () {
                                  setState(() => _focusedIndex = 3);
                                  _handleMenuClick('/settings');
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Info Sinkronisasi Terakhir
                  Padding(
                    padding: const EdgeInsets.only(bottom: 24.0),
                    child: SyncLastTimeText(
                      prefix: 'Sinkronisasi terakhir: ',
                      suffix: ' (Tekan F5)',
                      builder: (context, lastSync, label) {
                        return InkWell(
                          onTap: _handleQuickSync,
                          borderRadius: BorderRadius.circular(20),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  lastSync != null
                                      ? Icons.cloud_done_outlined
                                      : Icons.cloud_off_outlined,
                                  size: 16,
                                  color: lastSync != null
                                      ? SolluColors.success
                                      : SolluColors.textMuted,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: lastSync != null
                                        ? SolluColors.textDark
                                        : SolluColors.textMuted,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            // SyncEngine V2 status managed via SyncStatusButton & Sync Center
          ],
        ),
      ),
    );
  }

  Widget _buildShiftHeroBanner(BuildContext context) {
    final canUseShift = ref.watch(featureGatingProvider).canUseShiftCashier();
    if (!canUseShift) return const SizedBox.shrink();

    final activeShiftAsync = ref.watch(activeShiftProvider);
    final syncState = ref.watch(syncStatusProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 8.0),
      child: activeShiftAsync.when(
        data: (shift) {
          final isOpen = shift != null;
          if (!isOpen && (syncState.isInitialSyncing || syncState.isSyncing)) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: SolluColors.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: SolluColors.primary.withValues(alpha: 0.25),
                  width: 1.2,
                ),
              ),
              child: const Row(
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Memeriksa Shift Kasir...',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: SolluColors.primary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Sedang menyinkronkan dan memulihkan shift aktif perangkat dari server.',
                          style: TextStyle(fontSize: 12, color: SolluColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          final startTime = isOpen ? DateFormat('HH:mm').format(shift.openedAt) : '';

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: isOpen
                  ? SolluColors.primary.withValues(alpha: 0.06)
                  : SolluColors.warning.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isOpen
                    ? SolluColors.primary.withValues(alpha: 0.25)
                    : SolluColors.warning.withValues(alpha: 0.4),
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isOpen ? SolluColors.primary : SolluColors.warning,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isOpen ? Icons.storefront : Icons.warning_amber_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isOpen
                            ? 'Shift Kasir Aktif (Shift #${shift.shiftNumber})'
                            : 'Shift Kasir Belum Dibuka',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: isOpen ? SolluColors.primary : SolluColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isOpen
                            ? 'Shift dibuka pukul $startTime WIB. Siap melayani transaksi penjualan kasir.'
                            : 'Buka shift kasir terlebih dahulu untuk mencatat modal awal dan mengaktifkan transaksi.',
                        style: const TextStyle(fontSize: 12, color: SolluColors.textMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                ElevatedButton.icon(
                  onPressed: () {
                    final activeEmployee = ref.read(activeEmployeeProvider);
                    if (activeEmployee == null) {
                      EmployeeLoginDialog.show(context);
                      return;
                    }
                    if (isOpen) {
                      CloseShiftDialog.show(context);
                    } else {
                      OpenShiftDialog.show(context);
                    }
                  },
                  icon: Icon(isOpen ? Icons.lock_clock : Icons.login, size: 16),
                  label: Text(isOpen ? 'Tutup Shift' : 'Buka Shift Sekarang'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isOpen ? SolluColors.background : SolluColors.warning,
                    foregroundColor: isOpen ? SolluColors.textDark : Colors.white,
                    elevation: 0,
                    side: isOpen ? const BorderSide(color: SolluColors.neutral) : BorderSide.none,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                ),
              ],
            ),
          );
        },
        loading: () => const SizedBox.shrink(),
        error: (_, _) => const SizedBox.shrink(),
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  final String title;
  final String? shortcutLabel;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool isFocused;
  final VoidCallback onTap;

  const _DashboardCard({
    required this.title,
    this.shortcutLabel,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.isFocused = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isFocused ? SolluColors.primary : Colors.transparent,
          width: 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: isFocused
                ? SolluColors.primary.withValues(alpha: 0.2)
                : Colors.black.withValues(alpha: 0.03),
            blurRadius: isFocused ? 18 : 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: 280,
            height: 280,
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (shortcutLabel != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: isFocused ? SolluColors.primary : SolluColors.background,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: isFocused ? SolluColors.primary : SolluColors.neutral,
                      ),
                    ),
                    child: Text(
                      shortcutLabel!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isFocused ? Colors.white : SolluColors.textMuted,
                      ),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 58, color: color),
                ),
                const SizedBox(height: 20),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: SolluColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: SolluColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
