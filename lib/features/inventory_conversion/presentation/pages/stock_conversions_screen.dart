import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/enums/document_draft_enums.dart';
import 'package:sollu_pos_client/core/enums/stock_conversion_enums.dart';
import 'package:sollu_pos_client/core/enums/stock_initiation_type.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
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
import 'package:sollu_pos_client/features/inventory_conversion/domain/stock_conversion_models.dart';
import 'package:sollu_pos_client/features/inventory_conversion/presentation/providers/stock_conversion_providers.dart';
import 'package:sollu_pos_client/features/inventory_conversion/presentation/widgets/conversion_detail_dialog.dart';
import 'package:sollu_pos_client/features/inventory_conversion/presentation/widgets/conversion_form_dialog.dart';
import 'package:sollu_pos_client/features/inventory_conversion/presentation/widgets/conversion_template_manager_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

class StockConversionsScreen extends ConsumerStatefulWidget {
  final DocumentDraftItem? initialDraft;

  const StockConversionsScreen({super.key, this.initialDraft});

  @override
  ConsumerState<StockConversionsScreen> createState() =>
      _StockConversionsScreenState();
}

class _StockConversionsScreenState
    extends ConsumerState<StockConversionsScreen> {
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
    final initialSearch = ref.read(stockConversionFilterProvider).search;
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
    final filter = ref.read(stockConversionFilterProvider);
    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString();
    final seq = ++_remoteFetchSeq;

    if (mounted) {
      setState(() => _isLoadingRemote = true);
    }

    final result = await ref
        .read(stockConversionRepositoryProvider)
        .fetchRemoteConversions(filter: filter, actorId: actorId, page: page);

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
    final saved = await ConversionFormDialog.show(
      context,
      initialDraft: initialDraft,
    );
    if (saved == true && mounted) {
      _fetchRemote(page: 1);
    }
  }

  Future<void> _openDetail(StockConversionRow row) async {
    final changed = await ConversionDetailDialog.show(
      context,
      conversionId: row.id,
    );
    if (changed == true && mounted) {
      _fetchRemote(page: 1);
    }
  }

  Future<void> _openTemplateManager() async {
    await ConversionTemplateManagerDialog.show(context);
  }

  void _resetAllFilters() {
    _searchController.clear();
    ref.read(stockConversionFilterProvider.notifier).reset();
    _fetchRemote(page: 1);
  }

  List<StockConversionRow> _filterAndSort(
    List<StockConversionRow> all,
    StockConversionFilterState filter,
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
      if (filter.conversionKind != null &&
          filter.conversionKind!.isNotEmpty &&
          row.conversionType != filter.conversionKind) {
        return false;
      }
      if (currentOutletId != null && currentOutletId.isNotEmpty) {
        switch (filter.conversionType) {
          case StockConversionDirectionFilter.incomingRequests:
            if (row.fromOutletId != currentOutletId ||
                !StockInitiationType.fromValue(row.initiationType).isPull ||
                row.status != StockConversionStatus.requested.value) {
              return false;
            }
            break;
          case StockConversionDirectionFilter.intra:
            if (row.fromOutletId != currentOutletId ||
                row.toOutletId != currentOutletId) {
              return false;
            }
            break;
          case StockConversionDirectionFilter.outgoing:
            if (row.fromOutletId != currentOutletId ||
                row.toOutletId == currentOutletId) {
              return false;
            }
            break;
          case StockConversionDirectionFilter.incoming:
            if (row.toOutletId != currentOutletId ||
                row.fromOutletId == currentOutletId) {
              return false;
            }
            break;
          case StockConversionDirectionFilter.all:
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
            row.conversionNumber.toLowerCase().contains(q) ||
            (row.notes?.toLowerCase().contains(q) ?? false) ||
            (row.creatorName?.toLowerCase().contains(q) ?? false) ||
            (row.fromOutletName?.toLowerCase().contains(q) ?? false) ||
            (row.toOutletName?.toLowerCase().contains(q) ?? false);
        if (!match) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      int cmp;
      switch (filter.sortField) {
        case StockConversionSortField.conversionNumber:
          cmp = a.conversionNumber.toLowerCase().compareTo(
            b.conversionNumber.toLowerCase(),
          );
          break;
        case StockConversionSortField.status:
          cmp = a.status.compareTo(b.status);
          break;
        case StockConversionSortField.conversionMode:
          cmp = a.conversionMode.compareTo(b.conversionMode);
          break;
        case StockConversionSortField.createdAt:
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
    ref.listen<AsyncValue<Set<String>>>(reverbEntityNudgeStreamProvider, (
      _,
      next,
    ) {
      final entities = next.value;
      if (entities != null && entities.contains('stock_conversion')) {
        _scheduleRemoteFetch(delay: const Duration(milliseconds: 500));
      }
    });

    final conversionsAsync = ref.watch(localStockConversionsProvider);
    final filter = ref.watch(stockConversionFilterProvider);
    final policy = ref.watch(inventoryConversionPolicyProvider);
    final currentOutletId =
        ref.read(stockConversionRepositoryProvider).currentOutletId;

    final allRows = conversionsAsync.value ?? const <StockConversionRow>[];
    final localIncomingRequests = allRows
        .where(
          (r) =>
              r.fromOutletId == currentOutletId &&
              StockInitiationType.fromValue(r.initiationType).isPull &&
              r.status == StockConversionStatus.requested.value,
        )
        .length;
    final incomingRequestsCount =
        _remoteIncomingRequestsCount ?? localIncomingRequests;
    final totalCount = allRows.length;
    final pendingOrWaitingCount = allRows
        .where(
          (r) =>
              r.status == StockConversionStatus.requested.value ||
              r.status == StockConversionStatus.pendingApproval.value ||
              r.status == StockConversionStatus.waitingReceipt.value,
        )
        .length;
    final completedCount = allRows
        .where((r) => r.status == StockConversionStatus.completed.value)
        .length;

    final filtered = _filterAndSort(allRows, filter, currentOutletId);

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
                'Konversi Stok',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: SolluColors.textDark,
                ),
              ),
              Text(
                'Pecah atau gabung stok antar kemasan dan barang dengan perhitungan HPP otomatis di tokomu',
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
                          'Stok outlet sedang dibekukan. Penerapan, persetujuan, penerimaan, dan pembatalan konversi stok dikunci sementara.',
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

              _buildKpiStrip(
                totalCount: totalCount,
                inProgressCount: pendingOrWaitingCount,
                completedCount: completedCount,
                activeStatus: filter.status,
              ),
              const SizedBox(height: 10),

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
                    SolluFilterDropdown<StockConversionDatePreset>(
                      label: 'Periode',
                      value: filter.preset,
                      allOptionLabel: 'Bulan Ini',
                      icon: Icons.calendar_today_outlined,
                      options: StockConversionDatePreset.values
                          .where((p) => p != StockConversionDatePreset.custom)
                          .map(
                            (p) => SolluFilterOption(value: p, label: p.label),
                          )
                          .toList(),
                      onChanged: (val) {
                        ref
                            .read(stockConversionFilterProvider.notifier)
                            .setPreset(
                              val ?? StockConversionDatePreset.thisMonth,
                            );
                        _fetchRemote(page: 1);
                      },
                    ),
                    SolluFilterDropdown<String?>(
                      label: 'Status',
                      value: filter.status,
                      allOptionLabel: 'Semua Status',
                      options: StockConversionStatus.values
                          .where((s) => s != StockConversionStatus.draft)
                          .map(
                            (s) => SolluFilterOption<String?>(
                              value: s.value,
                              label: s.label,
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        ref
                            .read(stockConversionFilterProvider.notifier)
                            .setStatus(val);
                        _fetchRemote(page: 1);
                      },
                    ),
                    SolluFilterDropdown<String?>(
                      label: 'Tipe SKU',
                      value: filter.conversionKind,
                      allOptionLabel: 'Semua Tipe',
                      options: StockConversionType.values
                          .map(
                            (t) => SolluFilterOption<String?>(
                              value: t.value,
                              label: t.shortLabel,
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        ref
                            .read(stockConversionFilterProvider.notifier)
                            .setConversionKind(val);
                        _fetchRemote(page: 1);
                      },
                    ),
                  ],
                  search: SolluFilterSearch(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    value: filter.search,
                    placeholder: 'Cari no. konversi...',
                    onChanged: (v) {
                      ref
                          .read(stockConversionFilterProvider.notifier)
                          .setSearch(v);
                      _scheduleRemoteFetch();
                    },
                    onClear: () {
                      _searchController.clear();
                      ref
                          .read(stockConversionFilterProvider.notifier)
                          .setSearch('');
                      _fetchRemote(page: 1);
                    },
                  ),
                  tools: [
                    if (policy.canCreate)
                      ModuleDraftsButton(
                        documentType: PosDraftDocumentType.stockConversion,
                        onResumeDraft: (draft) =>
                            _openCreateForm(initialDraft: draft),
                      ),
                    OutlinedButton.icon(
                      onPressed: _openTemplateManager,
                      icon: const Icon(
                        Icons.auto_awesome_outlined,
                        size: 14,
                        color: SolluColors.textDark,
                      ),
                      label: const Text('Kelola Template'),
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
                          label: const Text('Konversi Baru'),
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

              if (policy.conversionSettings.allowCrossOutlet) ...[
                _buildDirectionTabs(
                filter.conversionType,
                policy: policy,
                incomingRequestsCount: incomingRequestsCount,
              ),
                const SizedBox(height: 8),
              ],

              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: SolluColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: SolluColors.border),
                  ),
                  child: conversionsAsync.when(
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
                      'Menampilkan ${filtered.length} dari $totalCount dokumen konversi stok',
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
    required int inProgressCount,
    required int completedCount,
    required String? activeStatus,
  }) {
    final cards = [
      (
        key: null,
        label: 'Semua Dokumen',
        value: '$totalCount',
        icon: Icons.compare_arrows_rounded,
        color: SolluColors.primary,
      ),
      (
        key: StockConversionStatus.waitingReceipt.value,
        label: 'Diproses / Menunggu',
        value: '$inProgressCount',
        icon: Icons.hourglass_top_outlined,
        color: SolluColors.warning,
      ),
      (
        key: StockConversionStatus.completed.value,
        label: 'Selesai',
        value: '$completedCount',
        icon: Icons.check_circle_outline,
        color: SolluColors.success,
      ),
    ];

    void onTapStatus(String? target) {
      final notifier = ref.read(stockConversionFilterProvider.notifier);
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
            buildCard(cards[2]),
          ],
        );
      },
    );
  }

  Widget _buildDesktopTable(
    List<StockConversionRow> rows,
    StockConversionFilterState filter,
    InventoryConversionAccessPolicy policy,
    String? currentOutletId,
  ) {
    final dateFmt = DateFormat('dd MMM yyyy HH:mm');

    Widget sortHeader(String label, StockConversionSortField field) {
      final active = filter.sortField == field;
      return InkWell(
        onTap: () {
          ref.read(stockConversionFilterProvider.notifier).toggleSort(field);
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
                flex: 18,
                child: sortHeader(
                  'No. Konversi',
                  StockConversionSortField.conversionNumber,
                ),
              ),
              Expanded(
                flex: 14,
                child: sortHeader('Tanggal', StockConversionSortField.createdAt),
              ),
              const Expanded(
                flex: 20,
                child: Text('Outlet / Rute', style: _thStyle),
              ),
              const Expanded(flex: 12, child: Text('Tipe', style: _thStyle)),
              const Expanded(
                flex: 11,
                child: Text('Jumlah Baris', style: _thStyle),
              ),
              Expanded(
                flex: 14,
                child: sortHeader('Status', StockConversionSortField.status),
              ),
              const Expanded(
                flex: 11,
                child: Text('Pembuat', style: _thStyle),
              ),
              const SizedBox(
                width: 96,
                child: Text(
                  'Aksi',
                  textAlign: TextAlign.right,
                  style: _thStyle,
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: ListView.separated(
            itemCount: rows.length,
            separatorBuilder: (_, _) =>
                const Divider(height: 1, color: SolluColors.border),
            itemBuilder: (context, index) {
              final row = rows[index];
              final status = StockConversionStatus.fromValue(row.status);
              final isPull = StockInitiationType.fromValue(
                row.initiationType,
              ).isPull;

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
                        flex: 18,
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                row.conversionNumber,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: SolluColors.textDark,
                                ),
                              ),
                            ),
                            if (isPull) ...[
                              const SizedBox(width: 6),
                              const StockRequestBadge(),
                            ],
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
                        flex: 14,
                        child: Text(
                          dateFmt.format(row.createdAt),
                          style: const TextStyle(
                            fontSize: 12,
                            color: SolluColors.textMuted,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 20,
                        child: Text(
                          row.isCrossOutlet
                              ? '${row.fromOutletName ?? '-'} → ${row.toOutletName ?? '-'}'
                              : (row.fromOutletName ?? '-'),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: row.isCrossOutlet
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: row.isCrossOutlet
                                ? SolluColors.info
                                : SolluColors.textDark,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 12,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              _typeBadge(
                                StockConversionType.fromValue(row.conversionType),
                              ),
                              if (policy.conversionSettings.allowCrossOutlet)
                                _scopeBadge(row.isCrossOutlet),
                              if (row.yieldPercentage != null &&
                                  row.yieldPercentage! > 100.5)
                                _overYieldBadge(row.yieldPercentage!),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 11,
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
                        flex: 14,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _statusBadge(status),
                        ),
                      ),
                      Expanded(
                        flex: 11,
                        child: Text(
                          row.creatorName ?? '-',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: SolluColors.textMuted,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 96,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (status == StockConversionStatus.requested &&
                                policy.canShowReviewActionsFor(
                                  row,
                                  currentOutletId,
                                ))
                              TextButton(
                                onPressed: () => _openDetail(row),
                                child: const Text('Proses'),
                              )
                            else
                              IconButton(
                                tooltip: 'Lihat Rincian',
                                onPressed: () => _openDetail(row),
                                icon: const Icon(
                                  Icons.visibility_outlined,
                                  size: 17,
                                  color: SolluColors.textMuted,
                                ),
                                visualDensity: VisualDensity.compact,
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
    List<StockConversionRow> rows,
    InventoryConversionAccessPolicy policy,
    String? currentOutletId,
  ) {
    final dateFmt = DateFormat('dd MMM yyyy HH:mm');
    return ListView.separated(
      padding: const EdgeInsets.all(10),
      itemCount: rows.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final row = rows[index];
        final status = StockConversionStatus.fromValue(row.status);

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
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              row.conversionNumber,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: SolluColors.textDark,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          _typeBadge(
                            StockConversionType.fromValue(row.conversionType),
                          ),
                          if (StockInitiationType.fromValue(
                            row.initiationType,
                          ).isPull) ...[
                            const SizedBox(width: 4),
                            const StockRequestBadge(),
                          ],
                        ],
                      ),
                    ),
                    _statusBadge(status),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  row.isCrossOutlet
                      ? '${row.fromOutletName ?? '-'} → ${row.toOutletName ?? '-'}'
                      : (row.fromOutletName ?? '-'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: SolluColors.info,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      dateFmt.format(row.createdAt),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: SolluColors.textMuted,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${row.itemsCount} Barang',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: SolluColors.textDark,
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
    bool hasActiveFilters,
    InventoryConversionAccessPolicy policy,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.compare_arrows_rounded,
              size: 44,
              color: SolluColors.neutralMuted,
            ),
            const SizedBox(height: 12),
            Text(
              hasActiveFilters
                  ? 'Tidak ada dokumen konversi yang sesuai filter.'
                  : 'Belum ada riwayat konversi stok.',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: SolluColors.textDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              hasActiveFilters
                  ? 'Coba ubah kata kunci atau reset filter.'
                  : 'Mulai konversi stok (mis. pecah Dus ke Pcs) untuk menjaga akurasi stok barang.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                color: SolluColors.textMuted,
              ),
            ),
            const SizedBox(height: 14),
            if (hasActiveFilters)
              OutlinedButton.icon(
                onPressed: _resetAllFilters,
                icon: const Icon(Icons.refresh, size: 15),
                label: const Text('Reset Filter'),
              )
            else if (policy.canCreate && !policy.isStockFrozen)
              ElevatedButton.icon(
                onPressed: _openCreateForm,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Buat Konversi Stok'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SolluColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDirectionTabs(
    StockConversionDirectionFilter active, {
    required InventoryConversionAccessPolicy policy,
    required int incomingRequestsCount,
  }) {
    final showIncomingReqTab =
        policy.conversionSettings.allowStockRequest ||
        incomingRequestsCount > 0 ||
        active == StockConversionDirectionFilter.incomingRequests;

    final tabs = [
      (
        type: StockConversionDirectionFilter.all,
        label: 'Semua',
        activeColor: SolluColors.primary,
        dotColor: null,
        badgeCount: 0,
      ),
      if (showIncomingReqTab)
        (
          type: StockConversionDirectionFilter.incomingRequests,
          label: 'Permintaan Masuk',
          activeColor: const Color(0xFF0369A1),
          dotColor: const Color(0xFF0369A1),
          badgeCount: incomingRequestsCount,
        ),
      (
        type: StockConversionDirectionFilter.intra,
        label: 'Dalam Outlet',
        activeColor: SolluColors.info,
        dotColor: null,
        badgeCount: 0,
      ),
      (
        type: StockConversionDirectionFilter.incoming,
        label: 'Konversi Masuk',
        activeColor: SolluColors.success,
        dotColor: SolluColors.success,
        badgeCount: 0,
      ),
      (
        type: StockConversionDirectionFilter.outgoing,
        label: 'Konversi Keluar',
        activeColor: SolluColors.warning,
        dotColor: SolluColors.warning,
        badgeCount: 0,
      ),
    ];

    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: SolluColors.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final t in tabs)
              InkWell(
                onTap: () {
                  ref
                      .read(stockConversionFilterProvider.notifier)
                      .setConversionType(t.type);
                  _fetchRemote(page: 1);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        width: 2,
                        color: active == t.type
                            ? t.activeColor
                            : Colors.transparent,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (t.dotColor != null) ...[
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: t.dotColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        t.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: active == t.type
                              ? FontWeight.bold
                              : FontWeight.w500,
                          color: active == t.type
                              ? t.activeColor
                              : SolluColors.textMuted,
                        ),
                      ),
                      if (t.badgeCount > 0) ...[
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
                            '${t.badgeCount}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _typeBadge(StockConversionType convType) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: convType.backgroundColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: convType.borderColor),
      ),
      child: Text(
        convType.badgeLabel,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: convType.textColor,
        ),
      ),
    );
  }

  Widget _overYieldBadge(double yieldPct) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Text(
        '+${(yieldPct - 100).toStringAsFixed(1)}%',
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: SolluColors.warning,
        ),
      ),
    );
  }

  Widget _scopeBadge(bool isCrossOutlet) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: isCrossOutlet
            ? const Color(0xFFF5F3FF)
            : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isCrossOutlet ? const Color(0xFFDDD6FE) : SolluColors.border,
        ),
      ),
      child: Text(
        isCrossOutlet ? 'Lintas Outlet' : 'Dalam Outlet',
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: isCrossOutlet
              ? const Color(0xFF7C3AED)
              : SolluColors.textMuted,
        ),
      ),
    );
  }

  Widget _statusBadge(StockConversionStatus status) {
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
}
