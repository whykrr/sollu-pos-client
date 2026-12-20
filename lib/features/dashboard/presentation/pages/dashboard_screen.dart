import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:sollu_pos_client/core/enums/inventory_item_enums.dart';
import 'package:sollu_pos_client/core/enums/stock_adjustment_enums.dart';
import 'package:sollu_pos_client/core/enums/stock_conversion_enums.dart';
import 'package:sollu_pos_client/core/enums/stock_transfer_enums.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_center_dialog.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_last_time_text.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_status_button.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/auth/presentation/widgets/employee_login_dialog.dart';
import 'package:sollu_pos_client/features/dashboard/presentation/providers/dashboard_kpi_provider.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/providers/document_draft_providers.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/feature_gating_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/widgets/shift_dialogs.dart';

class _DashboardModuleItem {
  final String title;
  final String subtitle;
  final String route;
  final IconData icon;
  final Color accentColor;
  final bool isPrimary;
  final int badgeCount;

  const _DashboardModuleItem({
    required this.title,
    required this.subtitle,
    required this.route,
    required this.icon,
    required this.accentColor,
    this.isPrimary = false,
    this.badgeCount = 0,
  });
}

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

  List<_DashboardModuleItem> _buildVisibleModules({
    required bool canShowInventoryItems,
    required bool canShowStockAdjustments,
    required bool canShowStockConversions,
    required bool canShowStockTransfers,
    required int myDraftCount,
  }) {
    return [
      const _DashboardModuleItem(
        title: 'Kasir',
        subtitle: 'Buka layar POS & layani transaksi penjualan',
        route: '/pos',
        icon: Icons.point_of_sale_rounded,
        accentColor: SolluColors.primary,
        isPrimary: true,
      ),
      const _DashboardModuleItem(
        title: 'Riwayat Transaksi',
        subtitle: 'Daftar pesanan, cetak ulang struk, dan pembatalan',
        route: '/history',
        icon: Icons.receipt_long_outlined,
        accentColor: SolluColors.secondary,
      ),
      if (canShowInventoryItems)
        const _DashboardModuleItem(
          title: 'Barang Inventori',
          subtitle: 'Pantau daftar barang, posisi stok, dan batas minimum stok outlet',
          route: '/inventory-items',
          icon: Icons.inventory_2_outlined,
          accentColor: SolluColors.success,
        ),
      if (canShowStockAdjustments)
        const _DashboardModuleItem(
          title: 'Penyesuaian Stok',
          subtitle: 'Koreksi selisih fisik, rusak, kedaluwarsa, atau hilang',
          route: '/stock-adjustments',
          icon: Icons.tune_rounded,
          accentColor: SolluColors.info,
        ),
      if (canShowStockConversions)
        const _DashboardModuleItem(
          title: 'Konversi Stok',
          subtitle: 'Pecah atau ubah satuan antar barang secara akurat',
          route: '/stock-conversions',
          icon: Icons.compare_arrows_rounded,
          accentColor: SolluColors.warning,
        ),
      if (canShowStockTransfers)
        const _DashboardModuleItem(
          title: 'Mutasi Stok',
          subtitle: 'Kirim dan terima perpindahan stok antar cabang',
          route: '/stock-transfers',
          icon: Icons.local_shipping_outlined,
          accentColor: SolluColors.primary,
        ),
      if (canShowStockAdjustments ||
          canShowStockConversions ||
          canShowStockTransfers)
        _DashboardModuleItem(
          title: 'Pusat Draf',
          subtitle: 'Lanjutkan atau serahkan draf dokumen inventori Anda',
          route: '/drafts',
          icon: Icons.bookmark_border_rounded,
          accentColor: SolluColors.secondary,
          badgeCount: myDraftCount,
        ),
      const _DashboardModuleItem(
        title: 'Pengaturan',
        subtitle: 'Konfigurasi printer, tampilan kasir, dan perangkat',
        route: '/settings',
        icon: Icons.settings_outlined,
        accentColor: SolluColors.neutralDarker,
      ),
    ];
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.logout, color: SolluColors.danger, size: 20),
            SizedBox(width: 8),
            Text(
              'Keluar Sesi Kasir',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
            ),
          ],
        ),
        content: const Text(
          'Apakah Anda yakin ingin keluar dari sesi ini? Anda perlu memasukkan PIN kembali untuk masuk.',
          style: TextStyle(color: SolluColors.textMuted, fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: TextButton.styleFrom(
              foregroundColor: SolluColors.textMuted,
              minimumSize: const Size(80, 44),
            ),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ref.read(activeEmployeeProvider.notifier).logout();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: SolluColors.danger,
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(80, 44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Keluar',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeEmployee = ref.watch(activeEmployeeProvider);
    final outletProfile = ref.watch(outletProfileProvider);
    final featureGating = ref.watch(featureGatingProvider);
    final kpi = ref.watch(dashboardKpiProvider);
    final myDraftCount = ref.watch(myDraftCountProvider).value ?? 0;
    ref.watch(syncStatusProvider);

    ref.listen<Map<String, dynamic>?>(activeEmployeeProvider, (prev, next) {
      final prevId = prev?['id']?.toString();
      final nextId = next?['id']?.toString();
      if (nextId != null && nextId.isNotEmpty && nextId != prevId) {
        ref
            .read(documentDraftRepositoryProvider)
            .refreshMyDraftsFromServer(actorId: nextId);
      }
    });

    final canShowInventoryItems =
        featureGating.canUseInventoryManagement() &&
        (activeEmployee == null ||
            activeEmployee.hasPermission(InventoryItemPermissions.view));

    final canShowStockAdjustments =
        featureGating.canUseStockAdjustments() &&
        (activeEmployee == null ||
            activeEmployee.hasPermission(InventoryAdjustmentPermissions.view));

    final canShowStockConversions =
        featureGating.canUseStockConversions() &&
        (activeEmployee == null ||
            activeEmployee.hasPermission(InventoryConversionPermissions.view));

    final canShowStockTransfers =
        featureGating.canUseStockTransfers() &&
        (activeEmployee == null ||
            activeEmployee.hasPermission(InventoryTransferPermissions.view));

    final modules = _buildVisibleModules(
      canShowInventoryItems: canShowInventoryItems,
      canShowStockAdjustments: canShowStockAdjustments,
      canShowStockConversions: canShowStockConversions,
      canShowStockTransfers: canShowStockTransfers,
      myDraftCount: myDraftCount,
    );
    final safeFocusedIndex = _focusedIndex.clamp(0, modules.length - 1);

    final outletName = outletProfile?['name']?.toString() ?? 'Sollu POS';
    final todayLabel = DateFormat('EEEE, d MMM yyyy').format(DateTime.now());

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final key = event.logicalKey;

        if (key == LogicalKeyboardKey.arrowRight ||
            key == LogicalKeyboardKey.arrowDown) {
          setState(() {
            _focusedIndex = (safeFocusedIndex + 1).clamp(0, modules.length - 1);
          });
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.arrowLeft ||
            key == LogicalKeyboardKey.arrowUp) {
          setState(() {
            _focusedIndex = (safeFocusedIndex - 1).clamp(0, modules.length - 1);
          });
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter) {
          _handleMenuClick(modules[safeFocusedIndex].route);
          return KeyEventResult.handled;
        }

        return KeyEventResult.ignored;
      },
      child: Scaffold(
        backgroundColor: SolluColors.background,
        body: SafeArea(
          child: Column(
            children: [
              // 1. Unified Minimalist Top Bar (Matches ProductsScreen / HistoryScreen)
              _buildTopBar(
                context,
                outletName: outletName,
                todayLabel: todayLabel,
                activeEmployee: activeEmployee,
              ),

              // 2. Scrollable Operational Workspace Body
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 20,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1080),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Shift Status Bar (Compact SaaS Alert)
                          _buildShiftBar(context),

                          // Operational KPI Summary Strip
                          _buildKpiStrip(context, kpi),
                          const SizedBox(height: 20),

                          // Section Header
                          const Row(
                            children: [
                              Text(
                                'Menu Operasional',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: SolluColors.textDark,
                                ),
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Pilih modul untuk memulai aktivitas outlet',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: SolluColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Responsive Flat-Border SaaS Module Grid
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final width = constraints.maxWidth;
                              final crossAxisCount = width >= 900
                                  ? 3
                                  : (width >= 580 ? 2 : 1);

                              return GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: modules.length,
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: crossAxisCount,
                                      crossAxisSpacing: 14,
                                      mainAxisSpacing: 14,
                                      mainAxisExtent: 124,
                                    ),
                                itemBuilder: (context, index) {
                                  final mod = modules[index];
                                  return _DashboardModuleCard(
                                    item: mod,
                                    isFocused: safeFocusedIndex == index,
                                    onTap: () {
                                      setState(() => _focusedIndex = index);
                                      _handleMenuClick(mod.route);
                                    },
                                  );
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context, {
    required String outletName,
    required String todayLabel,
    required Map<String, dynamic>? activeEmployee,
  }) {
    final isWide = MediaQuery.of(context).size.width >= 760;

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: SolluColors.surface,
        border: Border(bottom: BorderSide(color: SolluColors.border)),
      ),
      child: Row(
        children: [
          Image.asset('img/logo-colored.png', height: 26, fit: BoxFit.contain),
          if (isWide) ...[
            Container(
              height: 22,
              width: 1,
              margin: const EdgeInsets.symmetric(horizontal: 14),
              color: SolluColors.border,
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    outletName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: SolluColors.textDark,
                    ),
                  ),
                  Text(
                    todayLabel,
                    style: const TextStyle(
                      fontSize: 11,
                      color: SolluColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ] else
            const Spacer(),

          if (isWide)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: SyncLastTimeText(
                prefix: 'Sync: ',
                builder: (context, lastSync, label) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: SolluColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: SolluColors.border),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: lastSync != null
                            ? SolluColors.success
                            : SolluColors.textMuted,
                      ),
                    ),
                  );
                },
              ),
            ),

          const SyncStatusButton(compact: true),
          const SizedBox(width: 10),

          if (activeEmployee == null)
            ElevatedButton.icon(
              onPressed: () => EmployeeLoginDialog.show(context),
              icon: const Icon(Icons.login, size: 16),
              label: const Text('Masuk Karyawan'),
              style: ElevatedButton.styleFrom(
                backgroundColor: SolluColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          else
            Container(
              height: 40,
              padding: const EdgeInsets.only(left: 8, right: 4),
              decoration: BoxDecoration(
                color: SolluColors.surfaceMuted,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: SolluColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: SolluColors.primary,
                    child: Text(
                      (activeEmployee['name']?.toString().isNotEmpty == true)
                          ? activeEmployee['name'].toString()[0].toUpperCase()
                          : 'S',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activeEmployee['name']?.toString() ?? 'Karyawan',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: SolluColors.textDark,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        activeEmployee['role']?.toString() ?? 'Kasir',
                        style: const TextStyle(
                          color: SolluColors.textMuted,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(
                      Icons.logout_rounded,
                      color: SolluColors.danger,
                      size: 17,
                    ),
                    tooltip: 'Keluar Sesi',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _confirmLogout(context),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildShiftBar(BuildContext context) {
    final canUseShift = ref.watch(featureGatingProvider).canUseShiftCashier();
    if (!canUseShift) return const SizedBox.shrink();

    final activeShiftAsync = ref.watch(activeShiftProvider);
    final syncState = ref.watch(syncStatusProvider);

    return activeShiftAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (shift) {
        final isOpen = shift != null;

        if (!isOpen && (syncState.isInitialSyncing || syncState.isSyncing)) {
          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: SolluColors.primaryTint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SolluColors.primaryBorder),
            ),
            child: const Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Memeriksa status shift kasir perangkat dari server...',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: SolluColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        final startTime = isOpen
            ? DateFormat('HH:mm').format(shift.openedAt)
            : '';

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isOpen ? SolluColors.surface : const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isOpen ? SolluColors.border : const Color(0xFFFDE68A),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isOpen
                      ? SolluColors.success.withValues(alpha: 0.12)
                      : SolluColors.warning.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  isOpen
                      ? Icons.storefront_outlined
                      : Icons.warning_amber_rounded,
                  color: isOpen ? SolluColors.success : SolluColors.warning,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isOpen
                          ? 'Shift Kasir Aktif (#${shift.shiftNumber})'
                          : 'Shift Kasir Belum Dibuka',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: SolluColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      isOpen
                          ? 'Dibuka pukul $startTime WIB • Siap melayani transaksi kasir.'
                          : 'Buka shift kasir untuk mencatat modal awal dan mengaktifkan transaksi.',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: SolluColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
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
                icon: Icon(
                  isOpen ? Icons.lock_clock_outlined : Icons.play_arrow_rounded,
                  size: 16,
                ),
                label: Text(isOpen ? 'Tutup Shift' : 'Buka Shift'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isOpen
                      ? SolluColors.surfaceMuted
                      : SolluColors.warning,
                  foregroundColor: isOpen ? SolluColors.textDark : Colors.white,
                  elevation: 0,
                  minimumSize: const Size(0, 42),
                  side: isOpen
                      ? const BorderSide(color: SolluColors.border)
                      : BorderSide.none,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  textStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildKpiStrip(BuildContext context, DashboardKpiSummary kpi) {
    final syncLabel = kpi.failedSyncCount > 0
        ? '${kpi.failedSyncCount} Gagal'
        : (kpi.pendingSyncCount > 0
              ? '${kpi.pendingSyncCount} Pending'
              : 'Tersinkron');
    final syncColor = kpi.failedSyncCount > 0
        ? SolluColors.danger
        : (kpi.pendingSyncCount > 0
              ? SolluColors.warning
              : SolluColors.success);

    final cards = [
      (
        label: 'Penjualan Hari Ini',
        value: CurrencyFormatter.format(kpi.todaySales.toInt()),
        icon: Icons.payments_outlined,
        color: SolluColors.primary,
        onTap: () => _handleMenuClick('/history'),
      ),
      (
        label: 'Transaksi Hari Ini',
        value: '${kpi.todayTransactions} Nota',
        icon: Icons.receipt_outlined,
        color: SolluColors.secondary,
        onTap: () => _handleMenuClick('/history'),
      ),
      (
        label: 'Stok Menipis / Habis',
        value: '${kpi.lowOrOutStockCount} Produk',
        icon: Icons.warning_amber_rounded,
        color: kpi.lowOrOutStockCount > 0
            ? SolluColors.warning
            : SolluColors.info,
        onTap: () {
          final canView =
              ref.read(featureGatingProvider).canUseInventoryManagement() &&
              (ref
                      .read(activeEmployeeProvider)
                      ?.hasPermission(InventoryItemPermissions.view) ??
                  false);
          if (canView) {
            _handleMenuClick('/inventory-items');
          }
        },
      ),
      (
        label: 'Status Sinkronisasi',
        value: syncLabel,
        icon: Icons.cloud_done_outlined,
        color: syncColor,
        onTap: () => SyncCenterDialog.show(context),
      ),
    ];

    Widget buildCard(dynamic c) {
      return InkWell(
        onTap: c.onTap as VoidCallback,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: SolluColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: SolluColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: (c.color as Color).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  c.icon as IconData,
                  size: 18,
                  color: c.color as Color,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      c.label as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: SolluColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      c.value as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: SolluColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 820) {
          return Row(
            children: [
              for (int i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: buildCard(cards[i])),
              ],
            ],
          );
        }
        return Column(
          children: [
            Row(
              children: [
                Expanded(child: buildCard(cards[0])),
                const SizedBox(width: 10),
                Expanded(child: buildCard(cards[1])),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: buildCard(cards[2])),
                const SizedBox(width: 10),
                Expanded(child: buildCard(cards[3])),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _DashboardModuleCard extends StatefulWidget {
  final _DashboardModuleItem item;
  final bool isFocused;
  final VoidCallback onTap;

  const _DashboardModuleCard({
    required this.item,
    required this.isFocused,
    required this.onTap,
  });

  @override
  State<_DashboardModuleCard> createState() => _DashboardModuleCardState();
}

class _DashboardModuleCardState extends State<_DashboardModuleCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isFocused = widget.isFocused;
    final item = widget.item;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: Material(
        color: isFocused
            ? SolluColors.primaryTint
            : (_hovered ? SolluColors.surfaceMuted : SolluColors.surface),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isFocused
                    ? SolluColors.primaryBorder
                    : (_hovered ? SolluColors.borderHover : SolluColors.border),
                width: isFocused ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: item.accentColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(item.icon, size: 24, color: item.accentColor),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: SolluColors.textDark,
                              ),
                            ),
                          ),
                          if (item.isPrimary) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: SolluColors.primaryTint,
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(
                                  color: SolluColors.primaryBorder,
                                ),
                              ),
                              child: const Text(
                                'Utama',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: SolluColors.primary,
                                ),
                              ),
                            ),
                          ],
                          if (item.badgeCount > 0) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: SolluColors.secondary,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                '${item.badgeCount}',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: SolluColors.textMuted,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: isFocused
                      ? SolluColors.primary
                      : SolluColors.neutralMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
