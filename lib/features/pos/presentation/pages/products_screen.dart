import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_status_button.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_action_bar.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_dropdown.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_search.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_segmented.dart';
import 'package:sollu_pos_client/features/pos/data/pos_repository.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/product_detail_dialog.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/product_display_helpers.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/products_data_table.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/products_kpi_strip.dart';

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  String _searchQuery = '';
  String? _selectedCategoryId;
  String _selectedType = 'all'; // all, basic, service, bundle
  String _selectedStatus = 'all'; // all, active, inactive
  String _selectedStock = 'all'; // all, available, low, out, low_or_out, non_stock
  ProductSortField _sortField = ProductSortField.name;
  bool _sortAscending = true;
  bool _isSyncing = false;

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  bool get _hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _selectedCategoryId != null ||
      _selectedType != 'all' ||
      _selectedStatus != 'all' ||
      _selectedStock != 'all';

  void _resetAllFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedCategoryId = null;
      _selectedType = 'all';
      _selectedStatus = 'all';
      _selectedStock = 'all';
    });
  }

  Future<void> _syncData() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);

    try {
      final result = await ref
          .read(syncEngineProvider)
          .syncNow(trigger: SyncTrigger.manual);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                result.success ? Icons.check_circle : Icons.error_outline,
                color: Colors.white,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  result.success
                      ? 'Sinkronisasi data produk berhasil! ${result.pullSummary}'
                      : (result.errorMessage ?? 'Sinkronisasi gagal'),
                ),
              ),
            ],
          ),
          backgroundColor:
              result.success ? SolluColors.success : SolluColors.danger,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal sinkronisasi data: $e'),
          backgroundColor: SolluColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  Future<void> _handleToggleStatus(PosItem item, bool value) async {
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(posRepositoryProvider).toggleInventoryActiveStatus(
          item.id,
          value,
          item.isProductMode,
        );

    if (!mounted) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          value
              ? '${item.name} diaktifkan di kasir'
              : '${item.name} dinonaktifkan dari kasir',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _handleKpiTap(ProductsKpiFilterKey key) {
    setState(() {
      switch (key) {
        case ProductsKpiFilterKey.all:
          _selectedStatus = 'all';
          _selectedStock = 'all';
          break;
        case ProductsKpiFilterKey.active:
          _selectedStatus = _selectedStatus == 'active' ? 'all' : 'active';
          _selectedStock = 'all';
          break;
        case ProductsKpiFilterKey.inactive:
          _selectedStatus = _selectedStatus == 'inactive' ? 'all' : 'inactive';
          _selectedStock = 'all';
          break;
        case ProductsKpiFilterKey.lowOrOutStock:
          _selectedStock =
              _selectedStock == 'low_or_out' ? 'all' : 'low_or_out';
          _selectedStatus = 'all';
          break;
      }
    });
  }

  ProductsKpiFilterKey? get _activeKpiKey {
    if (_selectedStatus == 'active' && _selectedStock == 'all') {
      return ProductsKpiFilterKey.active;
    }
    if (_selectedStatus == 'inactive' && _selectedStock == 'all') {
      return ProductsKpiFilterKey.inactive;
    }
    if (_selectedStock == 'low_or_out' && _selectedStatus == 'all') {
      return ProductsKpiFilterKey.lowOrOutStock;
    }
    if (_selectedStatus == 'all' && _selectedStock == 'all') {
      return ProductsKpiFilterKey.all;
    }
    return null;
  }

  Set<String> _collectCategoryTreeIds(
    String rootId,
    List<ProductCategory> categories,
  ) {
    final ids = <String>{rootId};
    void visit(String parentId) {
      for (final c in categories) {
        if (c.parentId == parentId && ids.add(c.id)) {
          visit(c.id);
        }
      }
    }

    visit(rootId);
    return ids;
  }

  List<SolluFilterOption<String?>> _buildCategoryOptions(
    List<ProductCategory> categories,
    List<PosItem> allItems,
  ) {
    final Map<String, int> directCounts = {};
    for (final item in allItems) {
      final catId = item.categoryId;
      if (catId != null) {
        directCounts[catId] = (directCounts[catId] ?? 0) + 1;
      }
    }

    int countTree(String catId) {
      final treeIds = _collectCategoryTreeIds(catId, categories);
      var sum = 0;
      for (final id in treeIds) {
        sum += directCounts[id] ?? 0;
      }
      return sum;
    }

    final options = <SolluFilterOption<String?>>[];
    final visited = <String>{};

    void appendBranch(ProductCategory cat, {required bool isChild}) {
      if (!visited.add(cat.id)) return;
      options.add(
        SolluFilterOption<String?>(
          value: cat.id,
          label: cat.name,
          isChild: isChild,
          count: countTree(cat.id),
        ),
      );
      final children = categories.where((c) => c.parentId == cat.id).toList();
      for (final child in children) {
        appendBranch(child, isChild: true);
      }
    }

    final roots = categories
        .where(
          (c) =>
              c.parentId == null ||
              !categories.any((p) => p.id == c.parentId),
        )
        .toList();
    for (final root in roots) {
      appendBranch(root, isChild: false);
    }
    for (final orphan in categories) {
      appendBranch(orphan, isChild: false);
    }

    return options;
  }

  bool _matchesStockFilter(PosItem item, String stockFilter) {
    if (stockFilter == 'all') return true;
    final cond = classifyProductStock(item);
    switch (stockFilter) {
      case 'available':
        return cond == ProductStockCondition.available;
      case 'low':
        return cond == ProductStockCondition.low;
      case 'out':
        return cond == ProductStockCondition.out;
      case 'low_or_out':
        return cond == ProductStockCondition.low ||
            cond == ProductStockCondition.out;
      case 'non_stock':
        return cond == ProductStockCondition.nonTracked;
      default:
        return true;
    }
  }

  bool _matchesBaseFilters(
    PosItem item, {
    required String? validCategoryId,
    required Set<String> targetCategoryIds,
  }) {
    if (validCategoryId != null &&
        (item.categoryId == null ||
            !targetCategoryIds.contains(item.categoryId))) {
      return false;
    }

    if (_selectedType != 'all' && item.productType != _selectedType) {
      return false;
    }

    if (!_matchesStockFilter(item, _selectedStock)) {
      return false;
    }

    final query = _searchQuery.trim().toLowerCase();
    if (query.isNotEmpty) {
      final matches = item.name.toLowerCase().contains(query) ||
          (item.sku?.toLowerCase().contains(query) ?? false) ||
          (item.barcode?.toLowerCase().contains(query) ?? false) ||
          (item.variantCombination?.toLowerCase().contains(query) ?? false) ||
          (item.product?.name.toLowerCase().contains(query) ?? false) ||
          (item.product?.sku?.toLowerCase().contains(query) ?? false) ||
          (item.product?.barcode?.toLowerCase().contains(query) ?? false) ||
          (item.inventory?.sku?.toLowerCase().contains(query) ?? false) ||
          (item.inventory?.barcode?.toLowerCase().contains(query) ?? false);
      if (!matches) return false;
    }

    return true;
  }

  List<PosItem> _filterAndSort(
    List<PosItem> items,
    List<ProductCategory> categories, {
    required String? validCategoryId,
  }) {
    final targetCategoryIds = validCategoryId != null
        ? _collectCategoryTreeIds(validCategoryId, categories)
        : <String>{};
    final categoryNames = ProductsDataTable.buildCategoryMap(categories);

    final filtered = items.where((item) {
      if (!_matchesBaseFilters(
        item,
        validCategoryId: validCategoryId,
        targetCategoryIds: targetCategoryIds,
      )) {
        return false;
      }
      if (_selectedStatus == 'active' && !item.isActive) return false;
      if (_selectedStatus == 'inactive' && item.isActive) return false;
      return true;
    }).toList();

    filtered.sort((a, b) {
      int cmp;
      switch (_sortField) {
        case ProductSortField.name:
          cmp = a.name.toLowerCase().compareTo(b.name.toLowerCase());
          break;
        case ProductSortField.sku:
          cmp = resolveProductSku(a)
              .toLowerCase()
              .compareTo(resolveProductSku(b).toLowerCase());
          break;
        case ProductSortField.category:
          final catA = categoryNames[a.categoryId ?? ''] ?? '';
          final catB = categoryNames[b.categoryId ?? ''] ?? '';
          cmp = catA.toLowerCase().compareTo(catB.toLowerCase());
          break;
        case ProductSortField.price:
          cmp = a.price.compareTo(b.price);
          break;
        case ProductSortField.stock:
          final sA = a.trackInventory && !a.isService
              ? a.stock
              : double.infinity;
          final sB = b.trackInventory && !b.isService
              ? b.stock
              : double.infinity;
          cmp = sA.compareTo(sB);
          break;
      }
      if (cmp == 0) {
        cmp = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      }
      return _sortAscending ? cmp : -cmp;
    });

    return filtered;
  }

  void _onTableSort(ProductSortField field) {
    setState(() {
      if (_sortField == field) {
        _sortAscending = !_sortAscending;
      } else {
        _sortField = field;
        _sortAscending = true;
      }
    });
  }

  void _openProductDetail(PosItem item) {
    ProductDetailDialog.show(
      context,
      item: item,
      onToggleStatus: _handleToggleStatus,
    );
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final isCtrlOrMeta = HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed;

    if (isCtrlOrMeta && event.logicalKey == LogicalKeyboardKey.keyF) {
      _searchFocusNode.requestFocus();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.f5) {
      _syncData();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape &&
        _searchFocusNode.hasFocus) {
      if (_searchQuery.isNotEmpty) {
        _searchController.clear();
        setState(() => _searchQuery = '');
      } else {
        _searchFocusNode.unfocus();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(productsManagementItemsProvider);
    final categoriesAsync = ref.watch(posCategoriesProvider);
    final viewMode = ref.watch(productsViewModeProvider);
    final groupingMode = ref.watch(productsGroupingModeProvider);
    final lastSync = ref.watch(lastSyncProvider);

    final categories = categoriesAsync.value ?? const <ProductCategory>[];
    final validCategoryId =
        _selectedCategoryId != null &&
            categories.any((c) => c.id == _selectedCategoryId)
        ? _selectedCategoryId
        : null;

    final allItems = itemsAsync.value ?? const <PosItem>[];
    final targetCategoryIds = validCategoryId != null
        ? _collectCategoryTreeIds(validCategoryId, categories)
        : <String>{};

    // Counts for KPI strip across all items in current grouping mode
    final totalCount = allItems.length;
    final activeCount = allItems.where((i) => i.isActive).length;
    final inactiveCount = totalCount - activeCount;
    final lowOrOutCount = allItems.where((i) {
      final cond = classifyProductStock(i);
      return cond == ProductStockCondition.low ||
          cond == ProductStockCondition.out;
    }).length;

    // Counts for Status segmented bar respecting non-status filters
    final baseMatched = allItems
        .where(
          (item) => _matchesBaseFilters(
            item,
            validCategoryId: validCategoryId,
            targetCategoryIds: targetCategoryIds,
          ),
        )
        .toList();
    final segAllCount = baseMatched.length;
    final segActiveCount = baseMatched.where((i) => i.isActive).length;
    final segInactiveCount = segAllCount - segActiveCount;

    final filteredItems = _filterAndSort(
      allItems,
      categories,
      validCategoryId: validCategoryId,
    );
    final categoryMap = ProductsDataTable.buildCategoryMap(categories);
    final categoryOptions = _buildCategoryOptions(categories, allItems);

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
                'Data Semua Produk',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: SolluColors.textDark,
                ),
              ),
              Text(
                'Pantau katalog, stok lokal, dan visibilitas kasir',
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
                  child: Container(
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
                      'Sync: ${LastSyncNotifier.formatRelative(lastSync)}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: lastSync != null
                            ? SolluColors.success
                            : SolluColors.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            const Center(child: SyncStatusButton(compact: true)),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: ElevatedButton.icon(
                  onPressed: _isSyncing ? null : _syncData,
                  icon: _isSyncing
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.sync_rounded, size: 16),
                  label: Text(
                    _isSyncing ? 'Menyinkronkan...' : 'Sinkronisasi',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SolluColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 2. KPI Summary Strip (#widgets)
              ProductsKpiStrip(
                totalCount: totalCount,
                activeCount: activeCount,
                inactiveCount: inactiveCount,
                lowOrOutCount: lowOrOutCount,
                activeKpiKey: _activeKpiKey,
                onKpiTap: _handleKpiTap,
              ),
              const SizedBox(height: 10),

              // 3. Filter Toolbar (#filter — SolluActionBar)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: SolluColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: SolluColors.border),
                ),
                child: SolluActionBar(
                  filters: [
                    if (categoryOptions.isNotEmpty)
                      SolluFilterDropdown<String?>(
                        value: validCategoryId,
                        label: 'Kategori',
                        allOptionLabel: 'Semua Kategori',
                        icon: Icons.category_outlined,
                        options: categoryOptions,
                        onChanged: (val) =>
                            setState(() => _selectedCategoryId = val),
                      ),
                    SolluFilterDropdown<String>(
                      value: _selectedType == 'all' ? null : _selectedType,
                      label: 'Tipe',
                      allOptionLabel: 'Semua Tipe',
                      icon: Icons.layers_outlined,
                      searchable: false,
                      options: const [
                        SolluFilterOption(
                          value: 'basic',
                          label: 'Barang',
                          icon: Icons.inventory_2_outlined,
                        ),
                        SolluFilterOption(
                          value: 'service',
                          label: 'Layanan',
                          icon: Icons.room_service_outlined,
                        ),
                        SolluFilterOption(
                          value: 'bundle',
                          label: 'Bundle',
                          icon: Icons.all_inbox_outlined,
                        ),
                      ],
                      onChanged: (val) =>
                          setState(() => _selectedType = val ?? 'all'),
                    ),
                    SolluFilterDropdown<String>(
                      value: _selectedStock == 'all' ? null : _selectedStock,
                      label: 'Stok',
                      allOptionLabel: 'Semua Stok',
                      icon: Icons.inventory_outlined,
                      searchable: false,
                      options: const [
                        SolluFilterOption(
                          value: 'available',
                          label: 'Tersedia (>5)',
                        ),
                        SolluFilterOption(
                          value: 'low',
                          label: 'Menipis (1–5)',
                        ),
                        SolluFilterOption(
                          value: 'out',
                          label: 'Habis (0)',
                        ),
                        SolluFilterOption(
                          value: 'low_or_out',
                          label: 'Menipis & Habis',
                        ),
                        SolluFilterOption(
                          value: 'non_stock',
                          label: 'Non-Stok (∞)',
                        ),
                      ],
                      onChanged: (val) =>
                          setState(() => _selectedStock = val ?? 'all'),
                    ),
                    SolluFilterSegmented<String>(
                      value: _selectedStatus,
                      options: [
                        SolluSegmentedOption(
                          value: 'all',
                          label: 'Semua',
                          count: segAllCount,
                        ),
                        SolluSegmentedOption(
                          value: 'active',
                          label: 'Aktif',
                          count: segActiveCount,
                        ),
                        SolluSegmentedOption(
                          value: 'inactive',
                          label: 'Nonaktif',
                          count: segInactiveCount,
                        ),
                      ],
                      onChanged: (val) =>
                          setState(() => _selectedStatus = val),
                    ),
                  ],
                  search: SolluFilterSearch(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    value: _searchQuery,
                    placeholder: 'Cari nama, SKU, barcode...',
                    width: 210,
                    onChanged: (val) => setState(() => _searchQuery = val),
                  ),
                  tools: [
                    if (_hasActiveFilters)
                      TextButton.icon(
                        onPressed: _resetAllFilters,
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
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: const Size(0, 34),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    SolluFilterSegmented<String>(
                      value: groupingMode,
                      options: const [
                        SolluSegmentedOption(
                          value: 'variant',
                          label: 'Varian',
                        ),
                        SolluSegmentedOption(
                          value: 'product',
                          label: 'Induk',
                        ),
                      ],
                      onChanged: (mode) => ref
                          .read(productsGroupingModeProvider.notifier)
                          .setMode(mode),
                    ),
                    SolluFilterSegmented<String>(
                      value: viewMode,
                      options: const [
                        SolluSegmentedOption(
                          value: 'table',
                          label: '',
                          icon: Icons.table_rows_outlined,
                          tooltip: 'Tampilan Tabel',
                        ),
                        SolluSegmentedOption(
                          value: 'grid',
                          label: '',
                          icon: Icons.grid_view_rounded,
                          tooltip: 'Tampilan Grid',
                        ),
                      ],
                      onChanged: (mode) => ref
                          .read(productsViewModeProvider.notifier)
                          .setMode(mode),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // 4. Main Content (Zero Shadow Table / Grid Card Container)
              Expanded(
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: SolluColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: SolluColors.border),
                  ),
                  child: itemsAsync.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (error, _) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Gagal memuat data produk: $error',
                          style: const TextStyle(color: SolluColors.danger),
                        ),
                      ),
                    ),
                    data: (items) {
                      if (filteredItems.isEmpty) {
                        return _buildEmptyState(items.isEmpty);
                      }
                      if (viewMode == 'grid') {
                        return _buildGridView(filteredItems, categoryMap);
                      }
                      return ProductsDataTable(
                        items: filteredItems,
                        categoryNameById: categoryMap,
                        sortField: _sortField,
                        sortAscending: _sortAscending,
                        onSort: _onTableSort,
                        onRowTap: _openProductDetail,
                        onToggleStatus: _handleToggleStatus,
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // 5. Footer Summary Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Menampilkan ${filteredItems.length} dari $totalCount item',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: SolluColors.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      groupingMode == 'variant'
                          ? 'Mode Data: Per Varian / SKU'
                          : 'Mode Data: Per Produk Induk',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12,
                        color: SolluColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGridView(
    List<PosItem> products,
    Map<String, String> categoryMap,
  ) {
    return GridView.builder(
      padding: const EdgeInsets.all(14),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 265,
        mainAxisExtent: 242,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final item = products[index];
        final categoryName = categoryMap[item.categoryId ?? ''] ?? '-';
        final sku = resolveProductSku(item);
        return _ProductGridCard(
          item: item,
          sku: sku,
          categoryName: categoryName,
          onTap: () => _openProductDetail(item),
          onToggleStatus: (val) => _handleToggleStatus(item, val),
        );
      },
    );
  }

  Widget _buildEmptyState(bool isDbEmpty) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isDbEmpty
                  ? Icons.cloud_download_outlined
                  : Icons.search_off_rounded,
              size: 48,
              color: SolluColors.neutralMuted,
            ),
            const SizedBox(height: 12),
            Text(
              isDbEmpty
                  ? 'Belum ada data produk tersimpan'
                  : 'Tidak ada produk yang cocok',
              style: const TextStyle(
                color: SolluColors.textDark,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isDbEmpty
                  ? 'Tarik data master produk terbaru dari server untuk mulai memantau katalog.'
                  : 'Coba ubah kata kunci pencarian atau reset filter yang aktif.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: SolluColors.textMuted,
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 16),
            if (isDbEmpty)
              ElevatedButton.icon(
                onPressed: _isSyncing ? null : _syncData,
                icon: _isSyncing
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.sync_rounded, size: 16),
                label: const Text('Sinkronkan Data Sekarang'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SolluColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              )
            else if (_hasActiveFilters)
              OutlinedButton.icon(
                onPressed: _resetAllFilters,
                icon: const Icon(Icons.filter_alt_off_rounded, size: 16),
                label: const Text('Reset Semua Filter'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: SolluColors.primary,
                  side: const BorderSide(color: SolluColors.primaryBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProductGridCard extends StatefulWidget {
  final PosItem item;
  final String sku;
  final String categoryName;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggleStatus;

  const _ProductGridCard({
    required this.item,
    required this.sku,
    required this.categoryName,
    required this.onTap,
    required this.onToggleStatus,
  });

  @override
  State<_ProductGridCard> createState() => _ProductGridCardState();
}

class _ProductGridCardState extends State<_ProductGridCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final stockCond = classifyProductStock(item);
    final Color stockColor;
    switch (stockCond) {
      case ProductStockCondition.nonTracked:
        stockColor = SolluColors.info;
        break;
      case ProductStockCondition.out:
        stockColor = SolluColors.danger;
        break;
      case ProductStockCondition.low:
        stockColor = SolluColors.warning;
        break;
      case ProductStockCondition.available:
        stockColor = SolluColors.success;
        break;
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          decoration: BoxDecoration(
            color: _hovered ? SolluColors.surfaceMuted : SolluColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _hovered ? SolluColors.primaryBorder : SolluColors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cover / Badges Header (aligned with ProductCard.vue)
              Container(
                height: 92,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: item.isActive
                      ? (item.isService
                            ? const Color(0xFFF0F9FF)
                            : SolluColors.background)
                      : const Color(0xFFF1F5F9),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(11),
                  ),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Icon(
                        item.isService
                            ? Icons.room_service_outlined
                            : Icons.inventory_2_outlined,
                        size: 34,
                        color: item.isActive
                            ? (item.isService
                                  ? SolluColors.info
                                  : SolluColors.primary.withValues(alpha: 0.75))
                            : SolluColors.neutralMuted,
                      ),
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: resolveProductTypeBg(item.productType),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          resolveProductTypeLabel(item.productType),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: resolveProductTypeColor(item.productType),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: item.isActive
                              ? SolluColors.success.withValues(alpha: 0.12)
                              : SolluColors.danger.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.isActive ? 'Aktif' : 'Nonaktif',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: item.isActive
                                ? SolluColors.success
                                : SolluColors.danger,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Body
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.sku.isNotEmpty
                            ? '#${widget.sku} • ${widget.categoryName}'
                            : widget.categoryName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: SolluColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: item.isActive
                              ? SolluColors.textDark
                              : SolluColors.textMuted,
                          decoration: item.isActive
                              ? TextDecoration.none
                              : TextDecoration.lineThrough,
                        ),
                      ),
                      const Spacer(),
                      const Divider(height: 10, color: SolluColors.border),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  CurrencyFormatter.format(item.price.toInt()),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: item.isActive
                                        ? SolluColors.primary
                                        : SolluColors.textMuted,
                                  ),
                                ),
                                Text(
                                  formatProductStockLabel(item),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: stockColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: 44,
                            height: 26,
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: Switch.adaptive(
                                value: item.isActive,
                                activeTrackColor: SolluColors.success,
                                onChanged: widget.onToggleStatus,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
