import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/enums/document_draft_enums.dart';
import 'package:sollu_pos_client/core/enums/stock_initiation_type.dart';
import 'package:sollu_pos_client/core/enums/stock_transfer_enums.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_last_time_text.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_status_button.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/widgets/inventory/initiation_type_selector.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_action_bar.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_dropdown.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_refresh_button.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_search.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/document_draft/domain/document_draft_models.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/widgets/module_drafts_button.dart';
import 'package:sollu_pos_client/features/inventory_transfer/domain/stock_transfer_models.dart';
import 'package:sollu_pos_client/features/inventory_transfer/presentation/providers/stock_transfer_providers.dart';
import 'package:sollu_pos_client/features/inventory_transfer/presentation/widgets/transfer_detail_dialog.dart';
import 'package:sollu_pos_client/features/inventory_transfer/presentation/widgets/transfer_form_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

class StockTransfersScreen extends ConsumerStatefulWidget {
  final DocumentDraftItem? initialDraft;

  const StockTransfersScreen({super.key, this.initialDraft});

  @override
  ConsumerState<StockTransfersScreen> createState() =>
      _StockTransfersScreenState();
}

class _StockTransfersScreenState extends ConsumerState<StockTransfersScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  Timer? _remoteDebounce;
  int _remoteFetchSeq = 0;
  bool _isLoadingRemote = false;
  bool _hasMoreRemote = false;
  int _remotePage = 1;
  int? _remoteIncomingRequestsCount;
  bool _isRemoteOfflineFallback = false;

  static const _thStyle = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.bold,
    color: SolluColors.textMuted,
  );

  @override
  void initState() {
    super.initState();
    final initialSearch = ref.read(stockTransferFilterProvider).search;
    if (initialSearch.isNotEmpty) {
      _searchController.text = initialSearch;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _fetchRemote(page: 1);
      final draft = widget.initialDraft;
      if (draft != null) {
        _openCreateForm(initialDraft: draft);
      }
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
    final filter = ref.read(stockTransferFilterProvider);
    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString();
    final seq = ++_remoteFetchSeq;

    if (mounted) {
      setState(() => _isLoadingRemote = true);
    }

    final result = await ref
        .read(stockTransferRepositoryProvider)
        .fetchRemoteTransfers(filter: filter, actorId: actorId, page: page);

    if (!mounted || seq != _remoteFetchSeq) return;

    ref.invalidate(outletProfileProvider);
    ref.invalidate(outletSettingsProvider);

    setState(() {
      _isLoadingRemote = false;
      if (result.success) {
        _remotePage = result.currentPage;
        _hasMoreRemote = result.hasMore;
        if (result.incomingRequestsCount != null) {
          _remoteIncomingRequestsCount = result.incomingRequestsCount;
        }
        _isRemoteOfflineFallback = false;
      } else {
        _isRemoteOfflineFallback = true;
      }
    });
  }

  Future<void> _openCreateForm({DocumentDraftItem? initialDraft}) async {
    final saved = await TransferFormDialog.show(
      context,
      initialDraft: initialDraft,
    );
    if (saved == true && mounted) {
      _fetchRemote(page: 1);
    }
  }

  Future<void> _openDetail(StockTransferRow row) async {
    final changed = await TransferDetailDialog.show(
      context,
      transferId: row.id,
    );
    if (changed == true && mounted) {
      _fetchRemote(page: 1);
    }
  }

  void _resetAllFilters() {
    _searchController.clear();
    ref.read(stockTransferFilterProvider.notifier).reset();
    _fetchRemote(page: 1);
  }

  List<StockTransferRow> _filterAndSort(
    List<StockTransferRow> all,
    StockTransferFilterState filter,
    String? currentOutletId,
  ) {
    final range = filter.resolveDateRange();
    final q = filter.search.trim().toLowerCase();

    final filtered = all.where((row) {
      if (filter.status != null &&
          filter.status!.isNotEmpty &&
          row.status != filter.status) {
        return false;
      }
      if (filter.transferMode != null &&
          filter.transferMode!.isNotEmpty &&
          row.transferMode != filter.transferMode) {
        return false;
      }
      if (currentOutletId != null && currentOutletId.isNotEmpty) {
        switch (filter.transferType) {
          case StockTransferDirectionFilter.incomingRequests:
            if (row.fromOutletId != currentOutletId ||
                !StockInitiationType.fromValue(row.initiationType).isPull ||
                row.status != StockTransferStatus.requested.value) {
              return false;
            }
            break;
          case StockTransferDirectionFilter.outgoing:
            if (row.fromOutletId != currentOutletId) return false;
            break;
          case StockTransferDirectionFilter.incoming:
            if (row.toOutletId != currentOutletId) return false;
            break;
          case StockTransferDirectionFilter.all:
            if (row.fromOutletId != currentOutletId &&
                row.toOutletId != currentOutletId) {
              return false;
            }
            break;
        }
      }
      if (range.from != null && row.createdAt.isBefore(range.from!)) {
        return false;
      }
      if (range.to != null && row.createdAt.isAfter(range.to!)) {
        return false;
      }
      if (q.isNotEmpty) {
        final match =
            row.transferNumber.toLowerCase().contains(q) ||
            (row.notes?.toLowerCase().contains(q) ?? false) ||
            (row.requesterName?.toLowerCase().contains(q) ?? false) ||
            (row.fromOutletName?.toLowerCase().contains(q) ?? false) ||
            (row.toOutletName?.toLowerCase().contains(q) ?? false);
        if (!match) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      int cmp;
      switch (filter.sortField) {
        case StockTransferSortField.transferNumber:
          cmp = a.transferNumber.toLowerCase().compareTo(
            b.transferNumber.toLowerCase(),
          );
          break;
        case StockTransferSortField.status:
          cmp = a.status.compareTo(b.status);
          break;
        case StockTransferSortField.transferMode:
          cmp = a.transferMode.compareTo(b.transferMode);
          break;
        case StockTransferSortField.createdAt:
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
      _fetchRemote(page: 1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<Set<String>>>(reverbEntityNudgeStreamProvider, (
      _,
      next,
    ) {
      final entities = next.value;
      if (entities != null && entities.contains('stock_transfer')) {
        _scheduleRemoteFetch(delay: const Duration(milliseconds: 500));
      }
    });

    final filter = ref.watch(stockTransferFilterProvider);
    final policy = ref.watch(inventoryTransferPolicyProvider);
    final currentOutletId = ref.watch(currentOutletIdProvider);
    final transfersAsync = ref.watch(localStockTransfersProvider);

    final allRows = transfersAsync.value ?? const <StockTransferRow>[];
    final localIncomingRequests = allRows
        .where(
          (r) =>
              r.fromOutletId == currentOutletId &&
              StockInitiationType.fromValue(r.initiationType).isPull &&
              r.status == StockTransferStatus.requested.value,
        )
        .length;
    final incomingRequestsCount =
        _remoteIncomingRequestsCount ?? localIncomingRequests;
    final filtered = _filterAndSort(allRows, filter, currentOutletId);

    return Focus(
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        backgroundColor: SolluColors.background,
        appBar: AppBar(
          backgroundColor: SolluColors.surface,
          foregroundColor: SolluColors.textDark,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleSpacing: 8,
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Mutasi Stok',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: SolluColors.textDark,
                ),
              ),
              Text(
                'Kelola perpindahan stok antar cabang & outlet',
                style: TextStyle(fontSize: 11.5, color: SolluColors.textMuted),
              ),
            ],
          ),
          actions: [
            if (_isRemoteOfflineFallback)
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Center(
                  child: Chip(
                    label: Text(
                      'Mode Offline (Riwayat Lokal)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    backgroundColor: Color(0xFFFEF3C7),
                    side: BorderSide(color: Color(0xFFFDE68A)),
                  ),
                ),
              ),
            if (MediaQuery.of(context).size.width >= 700)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Center(
                  child: SyncLastTimeText(
                    prefix: 'Sinkron: ',
                    builder: (context, lastSync, label) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: SolluColors.background,
                          borderRadius: BorderRadius.circular(999),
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
                  child: const Row(
                    children: [
                      Icon(
                        Icons.lock_outline,
                        color: SolluColors.warning,
                        size: 18,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Stok outlet sedang dibekukan. Pembuatan, persetujuan, penerimaan, dan pembatalan mutasi stok dikunci sementara.',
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
                const SizedBox(height: 10),
              ],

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
                    SolluFilterDropdown<StockTransferDatePreset>(
                      label: 'Periode',
                      value: filter.preset,
                      allOptionLabel: 'Bulan Ini',
                      icon: Icons.calendar_today_outlined,
                      options: StockTransferDatePreset.values
                          .where((p) => p != StockTransferDatePreset.custom)
                          .map(
                            (p) => SolluFilterOption(value: p, label: p.label),
                          )
                          .toList(),
                      onChanged: (val) {
                        ref
                            .read(stockTransferFilterProvider.notifier)
                            .setPreset(
                              val ?? StockTransferDatePreset.thisMonth,
                            );
                        _fetchRemote(page: 1);
                      },
                    ),
                    SolluFilterDropdown<String?>(
                      label: 'Status',
                      value: filter.status,
                      allOptionLabel: 'Semua Status',
                      options: StockTransferStatus.values
                          .where(
                            (s) =>
                                s != StockTransferStatus.approved &&
                                s != StockTransferStatus.draft,
                          )
                          .map(
                            (s) => SolluFilterOption<String?>(
                              value: s.value,
                              label: s.label,
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        ref
                            .read(stockTransferFilterProvider.notifier)
                            .setStatus(val);
                        _fetchRemote(page: 1);
                      },
                    ),
                    SolluFilterDropdown<String?>(
                      label: 'Metode',
                      value: filter.transferMode,
                      allOptionLabel: 'Semua Metode',
                      options: StockTransferMode.values
                          .map(
                            (m) => SolluFilterOption<String?>(
                              value: m.value,
                              label: m.shortLabel,
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        ref
                            .read(stockTransferFilterProvider.notifier)
                            .setTransferMode(val);
                        _fetchRemote(page: 1);
                      },
                    ),
                  ],
                  search: SolluFilterSearch(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    value: filter.search,
                    placeholder: 'Cari no. transfer atau outlet...',
                    onChanged: (v) {
                      ref
                          .read(stockTransferFilterProvider.notifier)
                          .setSearch(v);
                      _scheduleRemoteFetch();
                    },
                    onClear: () {
                      _searchController.clear();
                      ref
                          .read(stockTransferFilterProvider.notifier)
                          .setSearch('');
                      _fetchRemote(page: 1);
                    },
                  ),
                  tools: [
                    if (policy.canCreate)
                      ModuleDraftsButton(
                        documentType: PosDraftDocumentType.stockTransfer,
                        onResumeDraft: (draft) =>
                            _openCreateForm(initialDraft: draft),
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
                  refreshAction: SolluFilterRefreshButton(
                    isLoading: _isLoadingRemote,
                    onPressed: () => _fetchRemote(page: 1),
                  ),
                  primaryAction: policy.canCreate
                      ? ElevatedButton.icon(
                          onPressed: policy.isStockFrozen
                              ? null
                              : _openCreateForm,
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Mutasi Baru'),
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

              _buildDirectionTabs(
                filter.transferType,
                policy: policy,
                incomingRequestsCount: incomingRequestsCount,
              ),
              const SizedBox(height: 8),

              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: SolluColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: SolluColors.border),
                  ),
                  child: transfersAsync.when(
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
                              currentOutletId,
                            );
                          }
                          return _buildMobileCardList(
                            filtered,
                            policy,
                            currentOutletId,
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 8),

              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Menampilkan ${filtered.length} dari ${allRows.length} dokumen mutasi stok',
                      style: const TextStyle(
                        fontSize: 12,
                        color: SolluColors.textMuted,
                      ),
                    ),
                  ),
                  if (_hasMoreRemote)
                    OutlinedButton(
                      onPressed: _isLoadingRemote
                          ? null
                          : () => _fetchRemote(page: _remotePage + 1),
                      child: Text(
                        _isLoadingRemote ? 'Memuat...' : 'Muat Lebih Banyak',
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

  Widget _buildDirectionTabs(
    StockTransferDirectionFilter active, {
    required InventoryTransferAccessPolicy policy,
    required int incomingRequestsCount,
  }) {
    final showIncomingReqTab =
        policy.transferSettings.allowStockRequest ||
        incomingRequestsCount > 0 ||
        active == StockTransferDirectionFilter.incomingRequests;
    final visibleTabs = StockTransferDirectionFilter.values.where((dir) {
      if (dir == StockTransferDirectionFilter.incomingRequests) {
        return showIncomingReqTab;
      }
      return true;
    }).toList();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: visibleTabs.map((dir) {
          final isSelected = dir == active;
          final showBadge =
              dir == StockTransferDirectionFilter.incomingRequests &&
              incomingRequestsCount > 0;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(dir.label),
                  if (showBadge) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: SolluColors.danger,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$incomingRequestsCount',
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
              selected: isSelected,
              onSelected: (_) {
                ref
                    .read(stockTransferFilterProvider.notifier)
                    .setTransferType(dir);
                _fetchRemote(page: 1);
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDesktopTable(
    List<StockTransferRow> rows,
    StockTransferFilterState filter,
    InventoryTransferAccessPolicy policy,
    String? currentOutletId,
  ) {
    final dateFmt = DateFormat('dd MMM yyyy HH:mm', 'id_ID');
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: const BoxDecoration(
            color: Color(0xFFF8FAFC),
            borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
            border: Border(bottom: BorderSide(color: SolluColors.border)),
          ),
          child: const Row(
            children: [
              Expanded(flex: 2, child: Text('No. Transfer', style: _thStyle)),
              Expanded(flex: 2, child: Text('Tanggal', style: _thStyle)),
              Expanded(flex: 2, child: Text('Arah', style: _thStyle)),
              Expanded(flex: 3, child: Text('Rute Outlet', style: _thStyle)),
              Expanded(flex: 1, child: Text('Item', style: _thStyle)),
              Expanded(flex: 2, child: Text('Metode', style: _thStyle)),
              Expanded(flex: 2, child: Text('Status', style: _thStyle)),
              SizedBox(width: 90, child: Text('Aksi', style: _thStyle)),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            itemCount: rows.length,
            separatorBuilder: (_, _) =>
                const Divider(height: 1, color: SolluColors.border),
            itemBuilder: (_, idx) {
              final row = rows[idx];
              final status = StockTransferStatus.fromValue(row.status);
              final mode = StockTransferMode.fromValue(row.transferMode);
              final isPull = StockInitiationType.fromValue(
                row.initiationType,
              ).isPull;
              final isIncoming = row.toOutletId == currentOutletId;
              return InkWell(
                onTap: () => _openDetail(row),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              row.transferNumber,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: SolluColors.textDark,
                              ),
                            ),
                            if (isPull) ...[
                              const SizedBox(height: 2),
                              const StockRequestBadge(),
                            ],
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          dateFmt.format(row.createdAt.toLocal()),
                          style: const TextStyle(
                            fontSize: 12,
                            color: SolluColors.textMuted,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _pill(
                            isIncoming ? 'Masuk' : 'Keluar',
                            isIncoming
                                ? SolluColors.success
                                : SolluColors.warning,
                            isIncoming
                                ? const Color(0xFFECFDF5)
                                : const Color(0xFFFEF3C7),
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          '${row.fromOutletName ?? '-'} ➔ ${row.toOutletName ?? '-'}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Text(
                          '${row.itemsCount}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          mode.shortLabel,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _pill(
                            status.label,
                            status.textColor,
                            status.backgroundColor,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 90,
                        child: Row(
                          children: [
                            if (status == StockTransferStatus.requested &&
                                policy.canShowReviewActionsFor(
                                  row,
                                  currentOutletId,
                                ))
                              TextButton(
                                onPressed: () => _openDetail(row),
                                child: const Text('Proses'),
                              )
                            else if (status == StockTransferStatus.inTransit &&
                                policy.canShowReceiveActionsFor(
                                  row,
                                  currentOutletId,
                                ))
                              TextButton(
                                onPressed: () => _openDetail(row),
                                child: const Text('Terima'),
                              ),
                          ],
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

  Widget _buildMobileCardList(
    List<StockTransferRow> rows,
    InventoryTransferAccessPolicy policy,
    String? currentOutletId,
  ) {
    final dateFmt = DateFormat('dd MMM yyyy HH:mm', 'id_ID');
    return ListView.separated(
      padding: const EdgeInsets.all(10),
      itemCount: rows.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, idx) {
        final row = rows[idx];
        final status = StockTransferStatus.fromValue(row.status);
        final isPull = StockInitiationType.fromValue(row.initiationType).isPull;
        return InkWell(
          onTap: () => _openDetail(row),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: SolluColors.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: SolluColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            row.transferNumber,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                            ),
                          ),
                          if (isPull) const StockRequestBadge(),
                        ],
                      ),
                    ),
                    _pill(
                      status.label,
                      status.textColor,
                      status.backgroundColor,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${row.fromOutletName ?? '-'} ➔ ${row.toOutletName ?? '-'}',
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 2),
                Text(
                  '${dateFmt.format(row.createdAt.toLocal())} • ${row.itemsCount} item',
                  style: const TextStyle(
                    fontSize: 11,
                    color: SolluColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _pill(String text, Color fg, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }

  Widget _buildEmptyState(
    bool hasFilter,
    InventoryTransferAccessPolicy policy,
  ) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.local_shipping_outlined,
            size: 46,
            color: SolluColors.textMuted,
          ),
          const SizedBox(height: 10),
          Text(
            hasFilter
                ? 'Tidak ada mutasi stok yang cocok dengan filter.'
                : 'Belum ada riwayat mutasi stok.',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: SolluColors.textDark,
            ),
          ),
          const SizedBox(height: 10),
          if (hasFilter)
            OutlinedButton(
              onPressed: _resetAllFilters,
              child: const Text('Reset Filter'),
            )
          else if (policy.canCreate && !policy.isStockFrozen)
            ElevatedButton.icon(
              onPressed: _openCreateForm,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Mutasi Baru'),
              style: ElevatedButton.styleFrom(
                backgroundColor: SolluColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
            ),
        ],
      ),
    );
  }
}
