import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/enums/inventory_item_enums.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_last_time_text.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_status_button.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_action_bar.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_dropdown.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_search.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_segmented.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/inventory_items/domain/inventory_item_models.dart';
import 'package:sollu_pos_client/features/inventory_items/presentation/providers/inventory_item_providers.dart';
import 'package:sollu_pos_client/features/inventory_items/presentation/widgets/inventory_item_detail_dialog.dart';
import 'package:sollu_pos_client/features/inventory_items/presentation/widgets/inventory_items_kpi_strip.dart';
import 'package:sollu_pos_client/features/inventory_items/presentation/widgets/inventory_items_table.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/feature_gating_provider.dart';

/// Total refactor replacing legacy `ProductsScreen`.
/// 1:1 parity with Web `Inventory > Barang` (single-outlet scope for paired POS device),
/// Hybrid Online-First + Drift SQLite Offline Fallback, strict Feature Gating & RBAC.
class InventoryItemsScreen extends ConsumerStatefulWidget {
  const InventoryItemsScreen({super.key});

  @override
  ConsumerState<InventoryItemsScreen> createState() =>
      _InventoryItemsScreenState();
}

class _InventoryItemsScreenState extends ConsumerState<InventoryItemsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  Timer? _searchDebounce;
  int _fetchSeq = 0;
  bool _isLoading = true;
  PaginatedInventoryItemsResult? _result;
  int _currentPage = 1;

  @override
  void initState() {
    super.initState();
    final initialSearch = ref.read(inventoryItemFilterProvider).search;
    if (initialSearch.isNotEmpty) {
      _searchController.text = initialSearch;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fetch(page: 1);
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _scheduleFetch({Duration delay = const Duration(milliseconds: 350)}) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(delay, () {
      if (mounted) _fetch(page: 1);
    });
  }

  Future<void> _fetch({required int page}) async {
    final featureGating = ref.read(featureGatingProvider);
    final activeEmployee = ref.read(activeEmployeeProvider);
    final actorId = activeEmployee?['id']?.toString() ?? '';
    final canView =
        activeEmployee?.hasPermission(InventoryItemPermissions.view) ?? false;

    if (!featureGating.canUseInventoryManagement() || !canView) {
      setState(() => _isLoading = false);
      return;
    }

    final localCanViewCost =
        activeEmployee?.hasPermission(InventoryItemPermissions.viewCost) ??
        false;
    final localCanUpdate =
        activeEmployee?.hasPermission(InventoryItemPermissions.update) ?? false;
    final filter = ref.read(inventoryItemFilterProvider);
    final seq = ++_fetchSeq;

    setState(() => _isLoading = true);

    final res = await ref
        .read(inventoryItemRepositoryProvider)
        .fetchItems(
          filter: filter,
          actorId: actorId,
          localCanViewCost: localCanViewCost,
          localCanUpdate: localCanUpdate,
          page: page,
          perPage: 20,
        );

    if (!mounted || seq != _fetchSeq) return;
    setState(() {
      _result = res;
      _currentPage = res.currentPage;
      _isLoading = false;
    });
  }

  Future<void> _reactivateTracking(InventoryStockRow item) async {
    final activeEmployee = ref.read(activeEmployeeProvider);
    final actorId = activeEmployee?['id']?.toString() ?? '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Aktifkan Pelacakan Stok?'),
        content: Text(
          'Apakah Anda yakin ingin mengaktifkan kembali pelacakan stok untuk "${item.itemName}"? Stok item ini akan dipantau secara otomatis di kasir dan inventori.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: SolluColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Aktifkan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final res = await ref
        .read(inventoryItemRepositoryProvider)
        .toggleTracking(
          id: item.inventoryItemId,
          actorId: actorId,
          isActive: true,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? SolluColors.success : SolluColors.danger,
      ),
    );
    if (res.success) {
      await _fetch(page: _currentPage);
    }
  }

  void _openDetail(InventoryStockRow item) {
    final activeEmployee = ref.read(activeEmployeeProvider);
    final actorId = activeEmployee?['id']?.toString() ?? '';
    final localCanViewCost =
        activeEmployee?.hasPermission(InventoryItemPermissions.viewCost) ??
        false;
    final localCanUpdate =
        activeEmployee?.hasPermission(InventoryItemPermissions.update) ?? false;

    InventoryItemDetailDialog.show(
      context,
      item: item,
      actorId: actorId,
      localCanViewCost: localCanViewCost,
      localCanUpdate: localCanUpdate,
      onMutated: () => _fetch(page: _currentPage),
    );
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final isCtrlOrMeta =
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed;

    if (isCtrlOrMeta && event.logicalKey == LogicalKeyboardKey.keyF) {
      _searchFocusNode.requestFocus();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.f5) {
      _fetch(page: _currentPage);
      ref.read(syncEngineProvider).syncNow(trigger: SyncTrigger.manual);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape &&
        _searchFocusNode.hasFocus) {
      if (_searchController.text.isNotEmpty) {
        _searchController.clear();
        ref.read(inventoryItemFilterProvider.notifier).setSearch('');
        _fetch(page: 1);
      } else {
        _searchFocusNode.unfocus();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final featureGating = ref.watch(featureGatingProvider);
    final activeEmployee = ref.watch(activeEmployeeProvider);
    final filter = ref.watch(inventoryItemFilterProvider);

    ref.listen<int>(inventoryItemsRefreshTickProvider, (prev, next) {
      if (prev != next && mounted) {
        _fetch(page: _currentPage);
      }
    });

    final hasFeature = featureGating.canUseInventoryManagement();
    final hasViewPerm =
        activeEmployee?.hasPermission(InventoryItemPermissions.view) ?? false;
    final localCanViewCost =
        activeEmployee?.hasPermission(InventoryItemPermissions.viewCost) ??
        false;
    final localCanUpdate =
        activeEmployee?.hasPermission(InventoryItemPermissions.update) ?? false;

    return Focus(
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        backgroundColor: SolluColors.background,
        appBar: AppBar(
          backgroundColor: SolluColors.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, thickness: 1, color: SolluColors.border),
          ),
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Barang Inventori',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: SolluColors.textDark,
                ),
              ),
              Text(
                'Pantau daftar barang, posisi stok, dan batas minimum stok outlet',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.normal,
                  color: SolluColors.textMuted,
                ),
              ),
            ],
          ),
          actions: [
            if (MediaQuery.of(context).size.width >= 700)
              Center(
                child: Padding(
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
              ),
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(child: SyncStatusButton(compact: true)),
            ),
          ],
        ),
        body: !hasFeature
            ? _buildAccessDenied(
                icon: Icons.lock_outline_rounded,
                title: 'Fitur Inventori Tidak Tersedia',
                message:
                    'Modul Barang Inventori membutuhkan fitur Manajemen Inventori pada paket langganan bisnis Anda.',
              )
            : (!hasViewPerm
                  ? _buildAccessDenied(
                      icon: Icons.block_rounded,
                      title: 'Akses Ditolak',
                      message:
                          'Akun Anda tidak memiliki izin (inventory.view) untuk melihat daftar barang inventori.',
                    )
                  : _buildContent(
                      filter: filter,
                      localCanViewCost: localCanViewCost,
                      localCanUpdate: localCanUpdate,
                    )),
      ),
    );
  }

  Widget _buildContent({
    required InventoryItemFilterState filter,
    required bool localCanViewCost,
    required bool localCanUpdate,
  }) {
    final result = _result;
    if (result != null && result.isFeatureLocked) {
      return _buildAccessDenied(
        icon: Icons.lock_outline_rounded,
        title: 'Fitur Inventori Terkunci',
        message: result.errorMessage ?? 'Fitur tidak tersedia pada paket Anda.',
      );
    }
    if (result != null && result.isUnauthorized) {
      return _buildAccessDenied(
        icon: Icons.block_rounded,
        title: 'Akses Ditolak',
        message: result.errorMessage ?? 'Izin inventory.view diperlukan.',
      );
    }

    final effectiveCanViewCost =
        (result?.canViewCost ?? localCanViewCost) && localCanViewCost;
    final effectiveCanUpdate =
        (result?.canUpdate ?? localCanUpdate) && localCanUpdate;
    final isOfflineFallback = result?.isOfflineFallback ?? false;
    final categories = result?.categories ?? const <InventoryCategoryOption>[];
    final items = result?.items ?? const <InventoryStockRow>[];

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isOfflineFallback)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: SolluColors.warning.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: SolluColors.warning.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.wifi_off_rounded,
                    size: 16,
                    color: SolluColors.warning,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      result?.errorMessage ??
                          'Mode Offline — menampilkan snapshot stok lokal perangkat (read-only).',
                      style: const TextStyle(
                        fontSize: 12,
                        color: SolluColors.warning,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _fetch(page: 1),
                    child: const Text('Coba Online'),
                  ),
                ],
              ),
            ),
          InventoryItemsKpiStrip(
            summary: result?.summary ?? const InventoryStockSummary(),
            canViewCost: effectiveCanViewCost,
            activeStockStatus: filter.stockStatus,
            onStatusTap: (status) {
              ref
                  .read(inventoryItemFilterProvider.notifier)
                  .setStockStatus(status);
              _fetch(page: 1);
            },
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: SolluColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SolluColors.border),
            ),
            child: SolluActionBar(
              filters: [
                SolluFilterDropdown<String>(
                  value: filter.itemType,
                  label: 'Tipe Item',
                  allOptionLabel: 'Semua Tipe',
                  icon: Icons.layers_outlined,
                  searchable: false,
                  options: const [
                    SolluFilterOption(value: 'variant_sku', label: 'Produk'),
                    SolluFilterOption(
                      value: 'raw_material',
                      label: 'Bahan Baku',
                    ),
                  ],
                  onChanged: (val) {
                    ref
                        .read(inventoryItemFilterProvider.notifier)
                        .setItemType(val);
                    _fetch(page: 1);
                  },
                ),
                if (categories.isNotEmpty)
                  SolluFilterDropdown<String>(
                    value: filter.categoryId,
                    label: 'Kategori',
                    allOptionLabel: 'Semua Kategori',
                    icon: Icons.category_outlined,
                    options: categories
                        .map(
                          (c) => SolluFilterOption(value: c.id, label: c.name),
                        )
                        .toList(),
                    onChanged: (val) {
                      ref
                          .read(inventoryItemFilterProvider.notifier)
                          .setCategoryId(val);
                      _fetch(page: 1);
                    },
                  ),
                SolluFilterDropdown<String>(
                  value: filter.stockStatus,
                  label: 'Status Stok',
                  allOptionLabel: 'Semua Status',
                  icon: Icons.inventory_outlined,
                  searchable: false,
                  options: const [
                    SolluFilterOption(value: 'aman', label: 'Aman'),
                    SolluFilterOption(value: 'menipis', label: 'Menipis'),
                    SolluFilterOption(value: 'habis', label: 'Habis'),
                  ],
                  onChanged: (val) {
                    ref
                        .read(inventoryItemFilterProvider.notifier)
                        .setStockStatus(val);
                    _fetch(page: 1);
                  },
                ),
                SolluFilterSegmented<InventoryTrackingStatus>(
                  value: filter.trackingStatus,
                  options: const [
                    SolluSegmentedOption(
                      value: InventoryTrackingStatus.active,
                      label: 'Aktif',
                    ),
                    SolluSegmentedOption(
                      value: InventoryTrackingStatus.untracked,
                      label: 'Tidak Dilacak',
                    ),
                  ],
                  onChanged: (val) {
                    ref
                        .read(inventoryItemFilterProvider.notifier)
                        .setTrackingStatus(val);
                    _fetch(page: 1);
                  },
                ),
              ],
              search: SolluFilterSearch(
                controller: _searchController,
                focusNode: _searchFocusNode,
                value: filter.search,
                placeholder: 'Cari nama, SKU, atau barcode...',
                width: 230,
                onChanged: (val) {
                  ref
                      .read(inventoryItemFilterProvider.notifier)
                      .setSearch(val);
                  _scheduleFetch();
                },
              ),
              tools: [
                if (filter.hasActiveFilters)
                  TextButton.icon(
                    onPressed: () {
                      _searchController.clear();
                      ref.read(inventoryItemFilterProvider.notifier).reset();
                      _fetch(page: 1);
                    },
                    icon: const Icon(
                      Icons.filter_alt_off_rounded,
                      size: 14,
                      color: SolluColors.danger,
                    ),
                    label: const Text(
                      'Reset',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: SolluColors.danger,
                      ),
                    ),
                  ),
                IconButton(
                  tooltip: 'Muat ulang',
                  onPressed: _isLoading ? null : () => _fetch(page: _currentPage),
                  icon: const Icon(Icons.refresh_rounded, size: 19),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: SolluColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: SolluColors.border),
              ),
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : (items.isEmpty
                        ? _buildEmptyState(filter.hasActiveFilters)
                        : InventoryItemsTable(
                            items: items,
                            canViewCost: effectiveCanViewCost,
                            canUpdate: effectiveCanUpdate,
                            isOfflineFallback: isOfflineFallback,
                            sortField: filter.sortField,
                            sortAscending: filter.sortAscending,
                            onSort: (field) {
                              ref
                                  .read(inventoryItemFilterProvider.notifier)
                                  .toggleSort(field);
                              _fetch(page: 1);
                            },
                            onRowTap: _openDetail,
                            onReactivateTracking: _reactivateTracking,
                          )),
            ),
          ),
          const SizedBox(height: 8),
          _buildPaginationFooter(result),
        ],
      ),
    );
  }

  Widget _buildPaginationFooter(PaginatedInventoryItemsResult? result) {
    final total = result?.total ?? 0;
    final from = result?.from ?? 0;
    final to = result?.to ?? 0;
    final page = result?.currentPage ?? 1;
    final lastPage = result?.lastPage ?? 1;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            total == 0
                ? 'Menampilkan 0 barang'
                : 'Menampilkan $from–$to dari $total barang',
            style: const TextStyle(fontSize: 12, color: SolluColors.textMuted),
          ),
        ),
        if (lastPage > 1)
          Row(
            children: [
              TextButton(
                onPressed: page > 1 && !_isLoading
                    ? () => _fetch(page: page - 1)
                    : null,
                child: const Text('Sebelumnya'),
              ),
              Text(
                'Hal $page / $lastPage',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: SolluColors.textDark,
                ),
              ),
              TextButton(
                onPressed: page < lastPage && !_isLoading
                    ? () => _fetch(page: page + 1)
                    : null,
                child: const Text('Berikutnya'),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildEmptyState(bool hasFilters) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.inventory_2_outlined,
              size: 46,
              color: SolluColors.textMuted,
            ),
            const SizedBox(height: 10),
            Text(
              hasFilters
                  ? 'Tidak ada barang yang cocok dengan filter.'
                  : 'Belum ada data barang inventori di outlet ini.',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: SolluColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccessDenied({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: SolluColors.warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, size: 30, color: SolluColors.warning),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: SolluColors.textDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: SolluColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
