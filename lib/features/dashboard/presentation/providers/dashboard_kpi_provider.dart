import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/product_display_helpers.dart';

class DashboardKpiSummary {
  final double todaySales;
  final int todayTransactions;
  final int lowOrOutStockCount;
  final int pendingSyncCount;
  final int failedSyncCount;

  const DashboardKpiSummary({
    this.todaySales = 0.0,
    this.todayTransactions = 0,
    this.lowOrOutStockCount = 0,
    this.pendingSyncCount = 0,
    this.failedSyncCount = 0,
  });
}

/// Lightweight reactive KPI provider for the Dashboard operational strip,
/// computed strictly from local SQLite streams (zero network overhead).
final dashboardKpiProvider = Provider<DashboardKpiSummary>((ref) {
  final txAsync = ref.watch(allTransactionsProvider);
  final itemsAsync = ref.watch(productsManagementItemsProvider);
  final syncStatus = ref.watch(syncStatusProvider);

  final now = DateTime.now();
  final todayStart = DateTime(now.year, now.month, now.day);

  double todaySales = 0.0;
  int todayCount = 0;
  for (final tx in txAsync.value ?? const []) {
    if (tx.status == 'void') continue;
    if (!tx.createdAt.isBefore(todayStart)) {
      todaySales += tx.total;
      todayCount++;
    }
  }

  int lowOrOutCount = 0;
  for (final item in itemsAsync.value ?? const []) {
    final cond = classifyProductStock(item);
    if (cond == ProductStockCondition.low ||
        cond == ProductStockCondition.out) {
      lowOrOutCount++;
    }
  }

  return DashboardKpiSummary(
    todaySales: todaySales,
    todayTransactions: todayCount,
    lowOrOutStockCount: lowOrOutCount,
    pendingSyncCount: syncStatus.pendingCount,
    failedSyncCount: syncStatus.failedCount,
  );
});
