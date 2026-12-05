import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/enums/stock_adjustment_enums.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_last_time_text.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_status_button.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_action_bar.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_dropdown.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_search.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/domain/stock_adjustment_models.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/presentation/providers/stock_adjustment_providers.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/presentation/widgets/adjustment_detail_dialog.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/presentation/widgets/adjustment_form_dialog.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/presentation/widgets/stock_freeze_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

class StockAdjustmentsScreen extends ConsumerStatefulWidget {
  const StockAdjustmentsScreen({super.key});

  @override
  ConsumerState<StockAdjustmentsScreen> createState() =>
      _StockAdjustmentsScreenState();
}

class _StockAdjustmentsScreenState
    extends ConsumerState<StockAdjustmentsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  Timer? _remoteDebounce;
  int _remoteFetchSeq = 0;
  bool _isLoadingRemote = false;
  bool _hasMoreRemote = false;
  int _remotePage = 1;
  bool _isRemoteOfflineFallback = false;

  @override
  void initState() {
    super.initState();
    final initialSearch = ref.read(stockAdjustmentFilterProvider).search;
    if (initialSearch.isNotEmpty) {
      _searchController.text = initialSearch;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fetchRemote(page: 1);
    });
  }

  @override
  void dispose() {
    _remoteDebounce?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _scheduleRemoteFetch({
    Duration delay = const Duration(milliseconds: 350),
  }) {
    _remoteDebounce?.cancel();
    _remoteDebounce = Timer(delay, () {
      if (mounted) _fetchRemote(page: 1);
    });
  }

  Future<void> _fetchRemote({required int page}) async {
    final filter = ref.read(stockAdjustmentFilterProvider);
    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString();
    final seq = ++_remoteFetchSeq;

    if (mounted) {
      setState(() => _isLoadingRemote = true);
    }

    final result = await ref
        .read(stockAdjustmentRepositoryProvider)
        .fetchRemoteAdjustments(filter: filter, actorId: actorId, page: page);

    if (!mounted || seq != _remoteFetchSeq) return;

    ref.invalidate(outletProfileProvider);
    ref.invalidate(outletSettingsProvider);

    setState(() {
      _isLoadingRemote = false;
      if (result.success) {
        _remotePage = result.currentPage;
        _hasMoreRemote = result.hasMore;
        _isRemoteOfflineFallback = false;
      } else {
        _isRemoteOfflineFallback = true;
      }
    });
  }

  Future<void> _openCreateForm() async {
    final saved = await AdjustmentFormDialog.show(context);
    if (saved == true && mounted) {
      _fetchRemote(page: 1);
    }
  }

  Future<void> _openEditForm(StockAdjustmentRow row) async {
    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString();
    final repo = ref.read(stockAdjustmentRepositoryProvider);
    final detail =
        await repo.fetchRemoteAdjustmentDetail(row.id, actorId: actorId) ??
        await repo.getLocalAdjustmentDetail(row.id);
    if (!mounted || detail == null) return;

    final saved = await AdjustmentFormDialog.show(context, existing: detail);
    if (saved == true && mounted) {
      _fetchRemote(page: 1);
    }
  }

  Future<void> _openDetail(StockAdjustmentRow row) async {
    final changed = await AdjustmentDetailDialog.show(
      context,
      adjustmentId: row.id,
    );
    if (changed == true && mounted) {
      _fetchRemote(page: 1);
    }
  }

  Future<void> _openFreezeModal() async {
    await StockFreezeDialog.show(context);
  }

  void _resetAllFilters() {
    _searchController.clear();
    ref.read(stockAdjustmentFilterProvider.notifier).reset();
    _fetchRemote(page: 1);
  }

  List<StockAdjustmentRow> _filterAndSort(
    List<StockAdjustmentRow> all,
    StockAdjustmentFilterState filter,
  ) {
    final range = filter.resolveDateRange();
    final q = filter.search.trim().toLowerCase();

    final filtered = all.where((row) {
      if (filter.status != null &&
          filter.status!.isNotEmpty &&
          row.status != filter.status) {
        return false;
      }
      if (range.from != null && row.createdAt.isBefore(range.from!)) {
        return false;
      }
      if (range.to != null && row.createdAt.isAfter(range.to!)) {
        return false;
      }
      if (q.isNotEmpty) {
        final match =
            row.adjustmentNumber.toLowerCase().contains(q) ||
            (row.notes?.toLowerCase().contains(q) ?? false) ||
            (row.creatorName?.toLowerCase().contains(q) ?? false);
        if (!match) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      int cmp;
      switch (filter.sortField) {
        case StockAdjustmentSortField.adjustmentNumber:
          cmp = a.adjustmentNumber.toLowerCase().compareTo(
            b.adjustmentNumber.toLowerCase(),
          );
          break;
        case StockAdjustmentSortField.status:
          cmp = a.status.compareTo(b.status);
          break;
        case StockAdjustmentSortField.createdAt:
          cmp = a.createdAt.compareTo(b.createdAt);
          break;
      }
      return filter.sortAscending ? cmp : -cmp;
    });

    return filtered;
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
      ref.read(syncEngineProvider).syncNow(trigger: SyncTrigger.manual);
      _fetchRemote(page: 1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final adjustmentsAsync = ref.watch(localStockAdjustmentsProvider);
    final filter = ref.watch(stockAdjustmentFilterProvider);
    final policy = ref.watch(inventoryAdjustmentPolicyProvider);

    final allRows = adjustmentsAsync.value ?? const <StockAdjustmentRow>[];
    final totalCount = allRows.length;
    final draftCount = allRows
        .where((r) => r.status == AdjustmentStatus.draft.value)
        .length;
    final pendingCount = allRows
        .where((r) => r.status == AdjustmentStatus.pendingApproval.value)
        .length;
    final approvedCount = allRows
        .where((r) => r.status == AdjustmentStatus.approved.value)
        .length;

    final filtered = _filterAndSort(allRows, filter);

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
                'Penyesuaian Stok',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: SolluColors.textDark,
                ),
              ),
              Text(
                'Kelola koreksi selisih, barang rusak, atau barang hilang untuk menjaga akurasi inventaris tokomu',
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
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Conditional Stock Frozen Banner
              if (policy.isStockFrozen) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.lock_outline,
                        color: SolluColors.warning,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Stok outlet sedang dibekukan. Pembuatan, perubahan, persetujuan, dan pembatalan penyesuaian stok dikunci sementara.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: SolluColors.textDark,
                          ),
                        ),
                      ),
                      if (policy.canShowFreezeAction)
                        TextButton(
                          onPressed: _openFreezeModal,
                          child: const Text(
                            'Kelola',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],

              // Slot 2 — KPI Summary Strip
              _buildKpiStrip(
                totalCount: totalCount,
                draftCount: draftCount,
                pendingCount: pendingCount,
                approvedCount: approvedCount,
                activeStatus: filter.status,
              ),
              const SizedBox(height: 10),

              // Slot 3 — Filter Toolbar (SolluActionBar)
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
                    SolluFilterDropdown<StockAdjustmentDatePreset>(
                      label: 'Periode',
                      value: filter.preset,
                      allOptionLabel: 'Bulan Ini',
                      icon: Icons.calendar_today_outlined,
                      options: StockAdjustmentDatePreset.values
                          .where((p) => p != StockAdjustmentDatePreset.custom)
                          .map(
                            (p) => SolluFilterOption(value: p, label: p.label),
                          )
                          .toList(),
                      onChanged: (val) {
                        ref
                            .read(stockAdjustmentFilterProvider.notifier)
                            .setPreset(
                              val ?? StockAdjustmentDatePreset.thisMonth,
                            );
                        _fetchRemote(page: 1);
                      },
                    ),
                    SolluFilterDropdown<String?>(
                      label: 'Status',
                      value: filter.status,
                      allOptionLabel: 'Semua Status',
                      options: AdjustmentStatus.values
                          .map(
                            (s) => SolluFilterOption<String?>(
                              value: s.value,
                              label: s.label,
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        ref
                            .read(stockAdjustmentFilterProvider.notifier)
                            .setStatus(val);
                        _fetchRemote(page: 1);
                      },
                    ),
                  ],
                  search: SolluFilterSearch(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    value: filter.search,
                    placeholder: 'Cari no. penyesuaian...',
                    onChanged: (v) {
                      ref
                          .read(stockAdjustmentFilterProvider.notifier)
                          .setSearch(v);
                      _scheduleRemoteFetch();
                    },
                    onClear: () {
                      _searchController.clear();
                      ref
                          .read(stockAdjustmentFilterProvider.notifier)
                          .setSearch('');
                      _fetchRemote(page: 1);
                    },
                  ),
                  tools: [
                    if (policy.canShowFreezeAction)
                      OutlinedButton.icon(
                        onPressed: _openFreezeModal,
                        icon: Icon(
                          policy.isStockFrozen
                              ? Icons.lock
                              : Icons.lock_open_outlined,
                          size: 14,
                          color: policy.isStockFrozen
                              ? SolluColors.danger
                              : SolluColors.textMuted,
                        ),
                        label: const Text('Pembekuan Stok'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: SolluColors.textDark,
                          side: const BorderSide(color: SolluColors.border),
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    if (filter.hasActiveFilters)
                      TextButton.icon(
                        onPressed: _resetAllFilters,
                        icon: const Icon(Icons.refresh, size: 14),
                        label: const Text('Reset'),
                        style: TextButton.styleFrom(
                          foregroundColor: SolluColors.textMuted,
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                  primaryAction: policy.canCreate
                      ? ElevatedButton.icon(
                          onPressed: policy.isStockFrozen
                              ? null
                              : _openCreateForm,
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Penyesuaian Baru'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: SolluColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            minimumSize: const Size(0, 34),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 10),

              // Slot 4 — Data Table / Mobile Cards Container
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: SolluColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: SolluColors.border),
                  ),
                  child: adjustmentsAsync.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) =>
                        Center(child: Text('Gagal memuat data: $e')),
                    data: (_) {
                      if (filtered.isEmpty) {
                        return _buildEmptyState(
                          filter.hasActiveFilters,
                          policy,
                        );
                      }
                      return LayoutBuilder(
                        builder: (context, constraints) {
                          if (constraints.maxWidth >= 768) {
                            return _buildDesktopTable(
                              filtered,
                              filter,
                              policy,
                            );
                          }
                          return _buildMobileCardList(filtered, policy);
                        },
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Slot 5 — Footer Summary
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Menampilkan ${filtered.length} dari $totalCount dokumen penyesuaian stok',
                      style: const TextStyle(
                        fontSize: 12,
                        color: SolluColors.textMuted,
                      ),
                    ),
                  ),
                  if (_isLoadingRemote)
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else if (_isRemoteOfflineFallback)
                    const Flexible(
                      child: Text(
                        'Mode Offline (Data Lokal)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: SolluColors.warning,
                        ),
                      ),
                    )
                  else if (_hasMoreRemote)
                    TextButton(
                      onPressed: () => _fetchRemote(page: _remotePage + 1),
                      child: const Text(
                        'Muat Halaman Berikutnya',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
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

  Widget _buildKpiStrip({
    required int totalCount,
    required int draftCount,
    required int pendingCount,
    required int approvedCount,
    required String? activeStatus,
  }) {
    final cards = [
      (
        key: null,
        label: 'Semua Dokumen',
        value: '$totalCount',
        icon: Icons.assignment_outlined,
        color: SolluColors.primary,
      ),
      (
        key: AdjustmentStatus.draft.value,
        label: 'Draf',
        value: '$draftCount',
        icon: Icons.edit_note_outlined,
        color: SolluColors.neutralDark,
      ),
      (
        key: AdjustmentStatus.pendingApproval.value,
        label: 'Menunggu Persetujuan',
        value: '$pendingCount',
        icon: Icons.hourglass_top_outlined,
        color: SolluColors.info,
      ),
      (
        key: AdjustmentStatus.approved.value,
        label: 'Selesai / Diterapkan',
        value: '$approvedCount',
        icon: Icons.check_circle_outline,
        color: SolluColors.success,
      ),
    ];

    void onTapStatus(String? target) {
      final notifier = ref.read(stockAdjustmentFilterProvider.notifier);
      notifier.setStatus(activeStatus == target ? null : target);
      _fetchRemote(page: 1);
    }

    Widget buildCard(dynamic c) {
      final isSelected = activeStatus == c.key;
      return InkWell(
        onTap: () => onTapStatus(c.key as String?),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? SolluColors.primaryTint : SolluColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected
                  ? SolluColors.primaryBorder
                  : SolluColors.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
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
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: isSelected
                            ? SolluColors.primary
                            : SolluColors.textDark,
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
        if (constraints.maxWidth >= 860) {
          return Row(
            children: [
              for (int i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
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

  Widget _buildDesktopTable(
    List<StockAdjustmentRow> rows,
    StockAdjustmentFilterState filter,
    InventoryAdjustmentAccessPolicy policy,
  ) {
    final dateFmt = DateFormat('dd MMM yyyy HH:mm');

    Widget sortHeader(String label, StockAdjustmentSortField field) {
      final active = filter.sortField == field;
      return InkWell(
        onTap: () {
          ref.read(stockAdjustmentFilterProvider.notifier).toggleSort(field);
          _fetchRemote(page: 1);
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: _thStyle),
            const SizedBox(width: 4),
            Icon(
              active
                  ? (filter.sortAscending
                        ? Icons.arrow_upward
                        : Icons.arrow_downward)
                  : Icons.unfold_more,
              size: 13,
              color: active ? SolluColors.primary : SolluColors.neutralMuted,
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Sticky Header
        Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: const BoxDecoration(
            color: SolluColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(11)),
            border: Border(bottom: BorderSide(color: SolluColors.border)),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 24,
                child: sortHeader(
                  'Nomor',
                  StockAdjustmentSortField.adjustmentNumber,
                ),
              ),
              Expanded(
                flex: 18,
                child: sortHeader('Tanggal', StockAdjustmentSortField.createdAt),
              ),
              const Expanded(flex: 15, child: Text('Outlet', style: _thStyle)),
              const Expanded(flex: 10, child: Text('Item', style: _thStyle)),
              Expanded(
                flex: 15,
                child: sortHeader('Status', StockAdjustmentSortField.status),
              ),
              const Expanded(
                flex: 14,
                child: Text('Dibuat Oleh', style: _thStyle),
              ),
              const SizedBox(
                width: 110,
                child: Text(
                  'Aksi',
                  textAlign: TextAlign.right,
                  style: _thStyle,
                ),
              ),
            ],
          ),
        ),

        // Virtualized Body
        Expanded(
          child: ListView.separated(
            itemCount: rows.length,
            separatorBuilder: (_, _) =>
                const Divider(height: 1, color: SolluColors.border),
            itemBuilder: (context, index) {
              final row = rows[index];
              final status = AdjustmentStatus.fromValue(row.status);
              return InkWell(
                onTap: () => _openDetail(row),
                hoverColor: SolluColors.surfaceMuted,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 24,
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                row.adjustmentNumber,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: SolluColors.textDark,
                                ),
                              ),
                            ),
                            if (row.isOffline || row.syncStatus != 'synced')
                              Padding(
                                padding: const EdgeInsets.only(left: 6),
                                child: Tooltip(
                                  message: row.syncStatus == 'failed'
                                      ? (row.lastSyncError ?? 'Gagal sinkron')
                                      : 'Menunggu sinkronisasi',
                                  child: Icon(
                                    row.syncStatus == 'failed'
                                        ? Icons.error_outline
                                        : Icons.cloud_upload_outlined,
                                    size: 14,
                                    color: row.syncStatus == 'failed'
                                        ? SolluColors.danger
                                        : SolluColors.warning,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 18,
                        child: Text(
                          dateFmt.format(row.createdAt),
                          style: const TextStyle(
                            fontSize: 12,
                            color: SolluColors.textMuted,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 15,
                        child: Text(
                          row.outletName ?? '-',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: SolluColors.textDark,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 10,
                        child: Text(
                          '${row.itemsCount} Item',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: SolluColors.textDark,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 15,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _statusBadge(status),
                        ),
                      ),
                      Expanded(
                        flex: 14,
                        child: Text(
                          row.creatorName ?? '-',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: SolluColors.textDark,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 110,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: _buildRowAction(row, status, policy),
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
    );
  }

  Widget _buildRowAction(
    StockAdjustmentRow row,
    AdjustmentStatus status,
    InventoryAdjustmentAccessPolicy policy,
  ) {
    if (status == AdjustmentStatus.draft && policy.canUpdate) {
      return OutlinedButton.icon(
        onPressed: policy.isStockFrozen ? null : () => _openEditForm(row),
        icon: const Icon(Icons.edit_outlined, size: 13),
        label: const Text('Edit'),
        style: OutlinedButton.styleFrom(
          foregroundColor: SolluColors.primary,
          side: const BorderSide(color: SolluColors.primaryBorder),
          backgroundColor: SolluColors.primaryTint,
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
        ),
      );
    }

    if (status == AdjustmentStatus.pendingApproval &&
        policy.canShowReviewActions &&
        !row.isOffline) {
      return OutlinedButton.icon(
        onPressed: () => _openDetail(row),
        icon: const Icon(Icons.check, size: 13),
        label: const Text('Review'),
        style: OutlinedButton.styleFrom(
          foregroundColor: SolluColors.info,
          side: const BorderSide(color: Color(0xFFBAE6FD)),
          backgroundColor: const Color(0xFFE0F2FE),
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildMobileCardList(
    List<StockAdjustmentRow> rows,
    InventoryAdjustmentAccessPolicy policy,
  ) {
    final dateFmt = DateFormat('dd MMM yyyy HH:mm');
    return ListView.separated(
      padding: const EdgeInsets.all(10),
      itemCount: rows.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final row = rows[index];
        final status = AdjustmentStatus.fromValue(row.status);
        return InkWell(
          onTap: () => _openDetail(row),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: SolluColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: SolluColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        row.adjustmentNumber,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: SolluColors.textDark,
                        ),
                      ),
                    ),
                    _statusBadge(status),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(
                      dateFmt.format(row.createdAt),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: SolluColors.textMuted,
                      ),
                    ),
                    Text(
                      '${row.itemsCount} Item',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: SolluColors.textDark,
                      ),
                    ),
                    Text(
                      row.creatorName ?? '-',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: SolluColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(
    bool hasFilters,
    InventoryAdjustmentAccessPolicy policy,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.tune_rounded,
              size: 40,
              color: SolluColors.neutralMuted,
            ),
            const SizedBox(height: 10),
            Text(
              hasFilters
                  ? 'Tidak ada penyesuaian stok yang cocok dengan filter'
                  : 'Belum ada dokumen penyesuaian stok',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: SolluColors.textDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              hasFilters
                  ? 'Coba ubah periode, status, atau kata kunci pencarian.'
                  : 'Buat penyesuaian stok baru untuk mencatat barang rusak, hilang, atau koreksi selisih.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: SolluColors.textMuted,
              ),
            ),
            if (hasFilters) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _resetAllFilters,
                child: const Text('Reset Filter'),
              ),
            ] else if (policy.canCreate && !policy.isStockFrozen) ...[
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _openCreateForm,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Penyesuaian Baru'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SolluColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(AdjustmentStatus status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: status.backgroundColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: status.borderColor),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: status.textColor,
        ),
      ),
    );
  }

  static const TextStyle _thStyle = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.bold,
    color: SolluColors.textMuted,
  );
}
