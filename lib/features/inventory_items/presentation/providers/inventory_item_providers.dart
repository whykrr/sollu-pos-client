import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/database/database_provider.dart';
import 'package:sollu_pos_client/core/enums/inventory_item_enums.dart';
import 'package:sollu_pos_client/features/auth/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/inventory_items/data/inventory_item_repository.dart';
import 'package:sollu_pos_client/features/inventory_items/domain/inventory_item_models.dart';

final inventoryItemRepositoryProvider = Provider<InventoryItemRepository>((
  ref,
) {
  return InventoryItemRepository(
    db: ref.watch(databaseProvider),
    dioClient: ref.watch(dioClientProvider),
  );
});

class InventoryItemFilterNotifier extends Notifier<InventoryItemFilterState> {
  @override
  InventoryItemFilterState build() => const InventoryItemFilterState();

  void setSearch(String search) => state = state.copyWith(search: search);

  void setItemType(String? itemType) => state = itemType == null ||
          itemType.isEmpty
      ? state.copyWith(clearItemType: true)
      : state.copyWith(itemType: itemType);

  void setCategoryId(String? categoryId) => state = categoryId == null ||
          categoryId.isEmpty
      ? state.copyWith(clearCategoryId: true)
      : state.copyWith(categoryId: categoryId);

  void setStockStatus(String? stockStatus) => state = stockStatus == null ||
          stockStatus.isEmpty
      ? state.copyWith(clearStockStatus: true)
      : state.copyWith(stockStatus: stockStatus);

  void setTrackingStatus(InventoryTrackingStatus status) =>
      state = state.copyWith(trackingStatus: status);

  void toggleSort(InventoryItemSortField field) {
    if (state.sortField == field) {
      state = state.copyWith(sortAscending: !state.sortAscending);
    } else {
      state = state.copyWith(sortField: field, sortAscending: true);
    }
  }

  void reset() => state = const InventoryItemFilterState();
}

final inventoryItemFilterProvider =
    NotifierProvider<InventoryItemFilterNotifier, InventoryItemFilterState>(
      InventoryItemFilterNotifier.new,
    );

/// Monotonic tick invalidated by SyncEngine / logout to trigger live refresh on InventoryItemsScreen.
class InventoryItemsRefreshTickNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state = state + 1;
}

final inventoryItemsRefreshTickProvider =
    NotifierProvider<InventoryItemsRefreshTickNotifier, int>(
      InventoryItemsRefreshTickNotifier.new,
    );
