import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/database/database_provider.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';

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

/// Counts active tracked inventory items whose effective local stock is <= 0 or <= minimum_stock
/// (matching Web `StockQueryService::getSummary`).
final dashboardLowOrOutStockCountProvider = StreamProvider<int>((ref) {
  final db = ref.watch(databaseProvider);
  return db
      .customSelect(
        '''
        SELECT COUNT(*) AS cnt
        FROM inventories i
        LEFT JOIN product_items pi ON pi.id = i.product_item_id
        WHERE i.is_active = 1
          AND COALESCE(pi.track_inventory, i.track_inventory) = 1
          AND (
            COALESCE(i.stock, 0.0) + COALESCE(
              (SELECT SUM(delta_qty) FROM local_stock_reservations WHERE inventory_item_id = i.id),
              0.0
            )
          ) <= COALESCE(i.minimum_stock, 0.0)
        ''',
        readsFrom: {db.inventories, db.productItems, db.localStockReservations},
      )
      .watchSingle()
      .map((row) => row.read<int>('cnt'));
});

/// Lightweight reactive KPI provider for the Dashboard operational strip,
/// computed strictly from local SQLite streams (zero network overhead).
final dashboardKpiProvider = Provider<DashboardKpiSummary>((ref) {
  final txAsync = ref.watch(allTransactionsProvider);
  final lowOrOutAsync = ref.watch(dashboardLowOrOutStockCountProvider);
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

  return DashboardKpiSummary(
    todaySales: todaySales,
    todayTransactions: todayCount,
    lowOrOutStockCount: lowOrOutAsync.value ?? 0,
    pendingSyncCount: syncStatus.pendingCount,
    failedSyncCount: syncStatus.failedCount,
  );
});
