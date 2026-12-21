import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_last_time_text.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_status_button.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_action_bar.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_dropdown.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_refresh_button.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_search.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_segmented.dart';
import 'package:sollu_pos_client/features/history/presentation/widgets/history_data_table.dart';
import 'package:sollu_pos_client/features/history/presentation/widgets/history_kpi_strip.dart';
import 'package:sollu_pos_client/features/history/presentation/widgets/transaction_detail_dialog.dart';
import 'package:sollu_pos_client/features/history/presentation/widgets/void_transaction_dialog.dart';
import 'package:sollu_pos_client/features/pos/data/transaction_repository.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/printer_provider.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  static const Set<String> _validChannels = {'pos', 'direct', 'invoice'};
  static const Set<String> _validSyncStatuses = {'synced', 'pending', 'failed'};

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  Timer? _remoteDebounce;
  int _remoteFetchSeq = 0;
  bool _isLoadingRemote = false;
  bool _hasMoreRemote = false;
  int _remotePage = 1;
  bool _isRemoteOfflineFallback = false;

  HistoryKpiFilterKey _lastAllKpiKey = HistoryKpiFilterKey.totalCount;
  HistorySortField _sortField = HistorySortField.createdAt;
  bool _sortAscending = false;

  @override
  void initState() {
    super.initState();
    final initialQuery = ref.read(transactionFilterProvider).query;
    if (initialQuery.isNotEmpty) {
      _searchController.text = initialQuery;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _fetchRemoteHistory(page: 1);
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

  bool _hasActiveFilters(TransactionFilterState filter) {
    return filter.query.trim().isNotEmpty ||
        filter.date != null ||
        filter.channel != null ||
        filter.syncStatus != null ||
        filter.paymentMethodId != null ||
        filter.status != 'all';
  }

  void _scheduleRemoteFetch({Duration delay = const Duration(milliseconds: 350)}) {
    _remoteDebounce?.cancel();
    _remoteDebounce = Timer(delay, () {
      if (mounted) {
        _fetchRemoteHistory(page: 1);
      }
    });
  }

  Future<void> _fetchRemoteHistory({required int page}) async {
    final filter = ref.read(transactionFilterProvider);
    final seq = ++_remoteFetchSeq;

    if (mounted) {
      setState(() {
        _isLoadingRemote = true;
      });
    }

    final result = await ref
        .read(transactionRepositoryProvider)
        .fetchRemoteDeviceTransactions(
          searchQuery: filter.query.trim().isEmpty ? null : filter.query.trim(),
          date: filter.date,
          channel: filter.channel,
          paymentMethodId: filter.paymentMethodId,
          statusFilter: filter.status,
          page: page,
          perPage: 30,
        );

    if (!mounted || seq != _remoteFetchSeq) return;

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

  void _resetAllFilters() {
    _searchController.clear();
    ref.read(transactionFilterProvider.notifier).reset();
    _fetchRemoteHistory(page: 1);
  }

  void _handleKpiTap(HistoryKpiFilterKey key, TransactionFilterState filter) {
    final notifier = ref.read(transactionFilterProvider.notifier);
    switch (key) {
      case HistoryKpiFilterKey.totalSales:
      case HistoryKpiFilterKey.totalCount:
        notifier.setSyncStatus(null);
        notifier.setStatus('all');
        setState(() {
          _lastAllKpiKey = key;
        });
        _fetchRemoteHistory(page: 1);
        break;
      case HistoryKpiFilterKey.voided:
        notifier.setSyncStatus(null);
        notifier.setStatus(filter.status == 'void' ? 'all' : 'void');
        _fetchRemoteHistory(page: 1);
        break;
      case HistoryKpiFilterKey.unsynced:
        final nextSync =
            filter.syncStatus == 'unsynced' ? null : 'unsynced';
        notifier.setSyncStatus(nextSync);
        notifier.setStatus('all');
        break;
    }
  }

  HistoryKpiFilterKey? _resolveActiveKpiKey(TransactionFilterState filter) {
    if (filter.syncStatus == 'unsynced' ||
        filter.syncStatus == 'pending' ||
        filter.syncStatus == 'failed') {
      return HistoryKpiFilterKey.unsynced;
    }
    if (filter.status == 'void' && filter.syncStatus == null) {
      return HistoryKpiFilterKey.voided;
    }
    if (filter.status == 'all' && filter.syncStatus == null) {
      return _lastAllKpiKey;
    }
    return null;
  }

  Future<void> _pickDate(TransactionFilterState filter) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: filter.date ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null && mounted) {
      ref.read(transactionFilterProvider.notifier).setDate(picked);
      _fetchRemoteHistory(page: 1);
    }
  }

  List<Transaction> _filterAndSort(
    List<Transaction> txList,
    String selectedStatus,
    Map<String, List<TransactionPaymentMethodInfo>> paymentMethodsByTxId,
  ) {
    final filtered = txList.where((tx) {
      if (selectedStatus == 'paid') {
        return tx.status != 'void' && tx.paymentStatus == 'paid';
      }
      if (selectedStatus == 'void') {
        return tx.status == 'void';
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      int cmp;
      switch (_sortField) {
        case HistorySortField.transactionNumber:
          cmp = a.transactionNumber.toLowerCase().compareTo(
            b.transactionNumber.toLowerCase(),
          );
          break;
        case HistorySortField.createdAt:
          cmp = a.createdAt.compareTo(b.createdAt);
          break;
        case HistorySortField.channel:
          cmp = resolveHistoryChannelLabel(a.channel)
              .toLowerCase()
              .compareTo(resolveHistoryChannelLabel(b.channel).toLowerCase());
          break;
        case HistorySortField.notes:
          final noteA = '${a.promoName ?? ''} ${a.notes ?? ''}'.trim();
          final noteB = '${b.promoName ?? ''} ${b.notes ?? ''}'.trim();
          cmp = noteA.toLowerCase().compareTo(noteB.toLowerCase());
          break;
        case HistorySortField.paymentMethod:
          final pmA = resolveTransactionPaymentLabel(
            a,
            paymentMethodsByTxId[a.id],
          ).toLowerCase();
          final pmB = resolveTransactionPaymentLabel(
            b,
            paymentMethodsByTxId[b.id],
          ).toLowerCase();
          cmp = pmA.compareTo(pmB);
          break;
        case HistorySortField.paymentStatus:
          cmp = resolveHistoryPaymentStatusLabel(a)
              .toLowerCase()
              .compareTo(resolveHistoryPaymentStatusLabel(b).toLowerCase());
          break;
        case HistorySortField.total:
          cmp = a.total.compareTo(b.total);
          break;
      }
      if (cmp == 0) {
        cmp = a.createdAt.compareTo(b.createdAt);
      }
      return _sortAscending ? cmp : -cmp;
    });

    return filtered;
  }

  void _onTableSort(HistorySortField field) {
    setState(() {
      if (_sortField == field) {
        _sortAscending = !_sortAscending;
      } else {
        _sortField = field;
        _sortAscending = field != HistorySortField.createdAt;
      }
    });
  }

  Future<void> _retrySyncTransaction(String transactionId) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Menyinkronkan transaksi ke server...'),
        duration: Duration(seconds: 1),
        backgroundColor: SolluColors.primary,
      ),
    );

    final result = await ref
        .read(syncEngineProvider)
        .retryItem(transactionId);
    ref.invalidate(transactionDetailProvider(transactionId));
    if (!mounted) return;

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          result.success
              ? 'Transaksi berhasil disinkronkan ke server!'
              : 'Gagal sinkronisasi. Periksa koneksi atau detail error.',
        ),
        backgroundColor:
            result.success ? SolluColors.success : SolluColors.danger,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _reprintTransaction(String transactionId) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Mencetak ulang struk...'),
        duration: Duration(seconds: 1),
        backgroundColor: SolluColors.secondary,
      ),
    );

    final result = await printTransactionReceiptAction(
      ref: ref,
      transactionId: transactionId,
    );
    if (!mounted) return;

    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              result.success ? Icons.check_circle : Icons.error_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(result.message)),
          ],
        ),
        backgroundColor:
            result.success ? SolluColors.success : SolluColors.danger,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _voidTransaction(Transaction tx) async {
    final voided = await VoidTransactionDialog.show(context, transaction: tx);
    if (voided == true && mounted) {
      ref.invalidate(transactionDetailProvider(tx.id));
    }
  }

  void _openTransactionDetails(Transaction tx) {
    TransactionDetailDialog.show(
      context,
      transactionId: tx.id,
      onRetrySync: _retrySyncTransaction,
      onReprint: _reprintTransaction,
      onVoidTransaction: _voidTransaction,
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
      ref.read(syncEngineProvider).syncNow(trigger: SyncTrigger.manual);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape &&
        (_searchFocusNode.hasFocus || _searchController.text.isNotEmpty)) {
      if (_searchController.text.isNotEmpty) {
        _searchController.clear();
        ref.read(transactionFilterProvider.notifier).setQuery('');
        _scheduleRemoteFetch();
      }
      if (_searchFocusNode.hasFocus) {
        _searchFocusNode.unfocus();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SyncStatusState>(syncStatusProvider, (prev, next) {
      if ((prev?.isSyncing ?? false) &&
          !next.isSyncing &&
          next.phase != SyncPhase.error &&
          mounted) {
        _fetchRemoteHistory(page: 1);
      }
    });

    final transactionsAsync = ref.watch(historyTransactionsProvider);
    final baseTransactionsAsync = ref.watch(historyBaseTransactionsProvider);
    final summaryAsync = ref.watch(paymentMethodSummaryProvider);
    final paymentMethodsMap =
        ref.watch(transactionPaymentMethodsProvider).asData?.value ??
        const <String, List<TransactionPaymentMethodInfo>>{};
    final activePaymentMethods =
        ref.watch(activePaymentMethodsProvider).asData?.value ??
        const <PaymentMethod>[];
    final filter = ref.watch(transactionFilterProvider);

    if (_searchController.text != filter.query && !_searchFocusNode.hasFocus) {
      _searchController.text = filter.query;
    }

    final currentList = transactionsAsync.value ?? const <Transaction>[];
    final kpiBaseList =
        baseTransactionsAsync.value ?? transactionsAsync.value ?? const <Transaction>[];

    // KPI metrics (from base stream so syncStatus filter doesn't collapse metrics)
    final double totalSales = kpiBaseList
        .where((tx) => tx.status != 'void')
        .fold(0.0, (sum, tx) => sum + tx.total);
    final int totalCount = kpiBaseList.length;
    final int voidCount = kpiBaseList.where((tx) => tx.status == 'void').length;
    final int unsyncedCount = kpiBaseList.where((tx) => tx.isOffline).length;
    final int failedCount = kpiBaseList
        .where((tx) => tx.isOffline && tx.syncStatus == 'failed')
        .length;

    // Segmented counts respecting query/date/channel/syncStatus
    final int segAllCount = currentList.length;
    final int segPaidCount = currentList
        .where((tx) => tx.status != 'void' && tx.paymentStatus == 'paid')
        .length;
    final int segVoidCount = currentList
        .where((tx) => tx.status == 'void')
        .length;

    final filteredTransactions = _filterAndSort(
      currentList,
      filter.status,
      paymentMethodsMap,
    );
    final double filteredNetTotal = filteredTransactions
        .where((tx) => tx.status != 'void')
        .fold(0.0, (sum, tx) => sum + tx.total);

    final validChannel = _validChannels.contains(filter.channel)
        ? filter.channel
        : null;
    final validSyncStatus = _validSyncStatuses.contains(filter.syncStatus)
        ? filter.syncStatus
        : null;
    final validPaymentMethodId = activePaymentMethods.any(
      (m) => m.id == filter.paymentMethodId,
    )
        ? filter.paymentMethodId
        : null;
    final hasActiveFilters = _hasActiveFilters(filter);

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
                'Riwayat Transaksi Penjualan',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: SolluColors.textDark,
                ),
              ),
              Text(
                'Akses riwayat transaksi perangkat ini secara offline & cloud',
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
              // 2. KPI Summary Strip (#widgets)
              HistoryKpiStrip(
                totalSales: totalSales,
                totalCount: totalCount,
                voidCount: voidCount,
                unsyncedCount: unsyncedCount,
                failedCount: failedCount,
                activeKpiKey: _resolveActiveKpiKey(filter),
                onKpiTap: (key) => _handleKpiTap(key, filter),
              ),

              // Payment Method Summary Strip (always accurate when filters active)
              summaryAsync.when(
                data: (summaries) {
                  if (summaries.isEmpty) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: SizedBox(
                      height: 34,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: summaries.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final s = summaries[index];
                          final resolvedPmId =
                              s.paymentMethodId ??
                              activePaymentMethods
                                  .where(
                                    (m) =>
                                        m.name.toLowerCase() ==
                                        s.methodName.toLowerCase(),
                                  )
                                  .map((m) => m.id)
                                  .firstOrNull;
                          final isSelected =
                              resolvedPmId != null &&
                              filter.paymentMethodId == resolvedPmId;
                          return InkWell(
                            onTap: resolvedPmId == null
                                ? null
                                : () {
                                    final nextId = isSelected
                                        ? null
                                        : resolvedPmId;
                                    ref
                                        .read(
                                          transactionFilterProvider.notifier,
                                        )
                                        .setPaymentMethodId(nextId);
                                    _fetchRemoteHistory(page: 1);
                                  },
                            borderRadius: BorderRadius.circular(8),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 120),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? SolluColors.primaryTint
                                    : SolluColors.surface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isSelected
                                      ? SolluColors.primaryBorder
                                      : SolluColors.border,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    s.methodName,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? SolluColors.primary
                                          : SolluColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    CurrencyFormatter.format(
                                      s.totalAmount.toInt(),
                                    ),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: isSelected
                                          ? SolluColors.primary
                                          : SolluColors.textDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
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
                    _DateFilterPill(
                      selectedDate: filter.date,
                      onTap: () => _pickDate(filter),
                      onClear: () {
                        ref
                            .read(transactionFilterProvider.notifier)
                            .clearDate();
                        _fetchRemoteHistory(page: 1);
                      },
                    ),
                    SolluFilterDropdown<String?>(
                      value: validChannel,
                      label: 'Channel',
                      allOptionLabel: 'Semua Channel',
                      icon: Icons.storefront_outlined,
                      searchable: false,
                      options: const [
                        SolluFilterOption(
                          value: 'pos',
                          label: 'POS Kasir',
                          icon: Icons.point_of_sale_outlined,
                        ),
                        SolluFilterOption(
                          value: 'direct',
                          label: 'Penjualan Langsung',
                          icon: Icons.shopping_bag_outlined,
                        ),
                        SolluFilterOption(
                          value: 'invoice',
                          label: 'Invoice / PO',
                          icon: Icons.description_outlined,
                        ),
                      ],
                      onChanged: (val) {
                        ref
                            .read(transactionFilterProvider.notifier)
                            .setChannel(val);
                        _fetchRemoteHistory(page: 1);
                      },
                    ),
                    SolluFilterDropdown<String?>(
                      value: validSyncStatus,
                      label: 'Status Kirim',
                      allOptionLabel: 'Semua',
                      icon: Icons.cloud_queue_rounded,
                      searchable: false,
                      options: const [
                        SolluFilterOption(
                          value: 'synced',
                          label: 'Tersimpan Cloud',
                          icon: Icons.cloud_done_outlined,
                        ),
                        SolluFilterOption(
                          value: 'pending',
                          label: 'Offline (Lokal)',
                          icon: Icons.cloud_off_rounded,
                        ),
                        SolluFilterOption(
                          value: 'failed',
                          label: 'Perlu Cek',
                          icon: Icons.error_outline_rounded,
                        ),
                      ],
                      onChanged: (val) => ref
                          .read(transactionFilterProvider.notifier)
                          .setSyncStatus(val),
                    ),
                    if (activePaymentMethods.isNotEmpty)
                      SolluFilterDropdown<String?>(
                        value: validPaymentMethodId,
                        label: 'Metode Bayar',
                        allOptionLabel: 'Semua Metode',
                        icon: Icons.payments_outlined,
                        searchable: false,
                        options: [
                          for (final pm in activePaymentMethods)
                            SolluFilterOption<String?>(
                              value: pm.id,
                              label: pm.name,
                              icon: Icons.account_balance_wallet_outlined,
                            ),
                        ],
                        onChanged: (val) {
                          ref
                              .read(transactionFilterProvider.notifier)
                              .setPaymentMethodId(val);
                          _fetchRemoteHistory(page: 1);
                        },
                      ),
                    SolluFilterSegmented<String>(
                      value: filter.status,
                      options: [
                        SolluSegmentedOption(
                          value: 'all',
                          label: 'Semua',
                          count: segAllCount,
                        ),
                        SolluSegmentedOption(
                          value: 'paid',
                          label: 'Lunas',
                          count: segPaidCount,
                        ),
                        SolluSegmentedOption(
                          value: 'void',
                          label: 'Void',
                          count: segVoidCount,
                        ),
                      ],
                      onChanged: (val) {
                        ref
                            .read(transactionFilterProvider.notifier)
                            .setStatus(val);
                        _fetchRemoteHistory(page: 1);
                      },
                    ),
                  ],
                  search: SolluFilterSearch(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    value: filter.query,
                    placeholder: 'Cari no. transaksi...',
                    width: 160,
                    onChanged: (val) {
                      ref
                          .read(transactionFilterProvider.notifier)
                          .setQuery(val);
                      _scheduleRemoteFetch();
                    },
                  ),
                  tools: [
                    if (hasActiveFilters)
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
                  ],
                  refreshAction: SolluFilterRefreshButton(
                    isLoading: _isLoadingRemote,
                    onPressed: () => _fetchRemoteHistory(page: 1),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // 4. Main Content (Zero Shadow Data Table Container)
              Expanded(
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: SolluColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: SolluColors.border),
                  ),
                  child: Column(
                    children: [
                      if (_isLoadingRemote)
                        const LinearProgressIndicator(
                          minHeight: 2,
                          color: SolluColors.primary,
                          backgroundColor: SolluColors.primaryTint,
                        ),
                      Expanded(
                        child: transactionsAsync.when(
                          loading: () => const Center(
                            child: CircularProgressIndicator(),
                          ),
                          error: (err, _) => Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'Gagal memuat transaksi: $err',
                                style: const TextStyle(
                                  color: SolluColors.danger,
                                ),
                              ),
                            ),
                          ),
                          data: (txList) {
                            if (filteredTransactions.isEmpty) {
                              return _buildEmptyState(
                                isDbEmpty:
                                    txList.isEmpty && !hasActiveFilters,
                                hasActiveFilters: hasActiveFilters,
                              );
                            }
                            return HistoryDataTable(
                              transactions: filteredTransactions,
                              paymentMethodsByTxId: paymentMethodsMap,
                              sortField: _sortField,
                              sortAscending: _sortAscending,
                              onSort: _onTableSort,
                              onRowTap: _openTransactionDetails,
                            );
                          },
                        ),
                      ),
                      if (_hasMoreRemote)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: const BoxDecoration(
                            color: SolluColors.surfaceMuted,
                            border: Border(
                              top: BorderSide(color: SolluColors.border),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _isLoadingRemote
                                    ? null
                                    : () => _fetchRemoteHistory(
                                        page: _remotePage + 1,
                                      ),
                                icon: const Icon(
                                  Icons.cloud_download_outlined,
                                  size: 15,
                                ),
                                label: const Text(
                                  'Muat Riwayat Lainnya dari Cloud',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: SolluColors.primary,
                                  side: const BorderSide(
                                    color: SolluColors.primaryBorder,
                                  ),
                                  minimumSize: const Size(0, 32),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Offline Warning Banner (Zero Shadow)
              if (unsyncedCount > 0)
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: SolluColors.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: SolluColors.warning.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.cloud_off_rounded,
                        color: SolluColors.warning,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Terdapat $unsyncedCount transaksi yang belum terkirim ke server (tersimpan offline di perangkat).',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: SolluColors.textDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),

              // 5. Footer Summary Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      _isRemoteOfflineFallback
                          ? 'Menampilkan ${filteredTransactions.length} transaksi (data perangkat)'
                          : 'Menampilkan ${filteredTransactions.length} transaksi',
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
                      'Total Terfilter: ${CurrencyFormatter.format(filteredNetTotal.toInt())}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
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

  Widget _buildEmptyState({
    required bool isDbEmpty,
    required bool hasActiveFilters,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isDbEmpty
                  ? Icons.receipt_long_outlined
                  : Icons.search_off_rounded,
              size: 48,
              color: SolluColors.neutralMuted,
            ),
            const SizedBox(height: 12),
            Text(
              isDbEmpty
                  ? 'Belum ada riwayat transaksi'
                  : 'Tidak ada transaksi yang cocok',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: SolluColors.textDark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isDbEmpty
                  ? 'Transaksi yang diselesaikan di perangkat ini atau ditarik dari cloud akan tampil di sini.'
                  : 'Coba ubah kata kunci pencarian atau reset filter yang aktif.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: SolluColors.textMuted,
                fontSize: 12.5,
              ),
            ),
            if (hasActiveFilters) ...[
              const SizedBox(height: 16),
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
          ],
        ),
      ),
    );
  }
}

class _DateFilterPill extends StatefulWidget {
  final DateTime? selectedDate;
  final VoidCallback onTap;
  final VoidCallback onClear;

  const _DateFilterPill({
    required this.selectedDate,
    required this.onTap,
    required this.onClear,
  });

  @override
  State<_DateFilterPill> createState() => _DateFilterPillState();
}

class _DateFilterPillState extends State<_DateFilterPill> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isActive = widget.selectedDate != null;
    final label = isActive
        ? DateFormat('dd MMM yyyy').format(widget.selectedDate!)
        : 'Semua Tanggal';

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: 34,
          padding: EdgeInsets.only(left: 10, right: isActive ? 6 : 10),
          decoration: BoxDecoration(
            color: isActive ? SolluColors.primaryTint : SolluColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isActive
                  ? SolluColors.primaryBorder
                  : (_isHovered ? SolluColors.borderHover : SolluColors.border),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.calendar_today_rounded,
                size: 14,
                color: isActive ? SolluColors.primary : SolluColors.neutralMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.2,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                  color: isActive
                      ? SolluColors.primary
                      : SolluColors.neutralDarker,
                ),
              ),
              if (isActive) ...[
                const SizedBox(width: 4),
                Tooltip(
                  message: 'Hapus filter tanggal',
                  child: InkWell(
                    onTap: widget.onClear,
                    borderRadius: BorderRadius.circular(6),
                    child: const Padding(
                      padding: EdgeInsets.all(2),
                      child: Icon(
                        Icons.close_rounded,
                        size: 14,
                        color: SolluColors.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
