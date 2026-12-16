import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/database/database_provider.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/auth/providers/auth_provider.dart'
    show dioClientProvider;
import 'package:sollu_pos_client/features/document_draft/presentation/providers/document_draft_providers.dart';
import 'package:sollu_pos_client/features/inventory_transfer/data/stock_transfer_repository.dart';
import 'package:sollu_pos_client/features/inventory_transfer/domain/stock_transfer_models.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

final stockTransferRepositoryProvider = Provider<StockTransferRepository>((
  ref,
) {
  return StockTransferRepository(
    db: ref.watch(databaseProvider),
    dioClient: ref.watch(dioClientProvider),
    outboxDao: ref.watch(syncOutboxDaoProvider),
    settingsService: ref.watch(outletSettingsServiceProvider),
    draftRepository: ref.watch(documentDraftRepositoryProvider),
  );
});

class StockTransferFilterNotifier extends Notifier<StockTransferFilterState> {
  @override
  StockTransferFilterState build() => const StockTransferFilterState();

  void setPreset(StockTransferDatePreset preset) {
    state = state.copyWith(
      preset: preset,
      clearDateFrom: preset != StockTransferDatePreset.custom,
      clearDateTo: preset != StockTransferDatePreset.custom,
    );
  }

  void setCustomDateRange(DateTime? from, DateTime? to) {
    state = state.copyWith(
      preset: StockTransferDatePreset.custom,
      dateFrom: from,
      dateTo: to,
    );
  }

  void setStatus(String? status) {
    state = state.copyWith(
      status: status,
      clearStatus: status == null || status.isEmpty,
    );
  }

  void setTransferMode(String? mode) {
    state = state.copyWith(
      transferMode: mode,
      clearTransferMode: mode == null || mode.isEmpty,
    );
  }

  void setTransferType(StockTransferDirectionFilter type) {
    state = state.copyWith(transferType: type);
  }

  void setSearch(String query) {
    state = state.copyWith(search: query);
  }

  void toggleSort(StockTransferSortField field) {
    if (state.sortField == field) {
      state = state.copyWith(sortAscending: !state.sortAscending);
    } else {
      state = state.copyWith(
        sortField: field,
        sortAscending: field == StockTransferSortField.transferNumber,
      );
    }
  }

  void reset() {
    state = const StockTransferFilterState();
  }
}

final stockTransferFilterProvider =
    NotifierProvider<StockTransferFilterNotifier, StockTransferFilterState>(
      StockTransferFilterNotifier.new,
    );

final localStockTransfersProvider = StreamProvider<List<StockTransferRow>>((
  ref,
) {
  return ref.watch(stockTransferRepositoryProvider).watchLocalTransfers();
});

final stockTransferDetailProvider =
    StreamProvider.family<StockTransferWithItems?, String>((ref, id) {
      return ref
          .watch(stockTransferRepositoryProvider)
          .watchTransferDetail(id);
    });

final inventoryTransferPolicyProvider =
    Provider<InventoryTransferAccessPolicy>((ref) {
      return InventoryTransferAccessPolicy(
        activeEmployee: ref.watch(activeEmployeeProvider),
        sodSettings: ref.watch(inventorySodSettingsProvider),
        transferSettings: ref.watch(inventoryTransferSettingsProvider),
        enableSupervisorPin: ref.watch(enableSupervisorPinProvider),
        isStockFrozen: ref.watch(isStockFrozenProvider),
      );
    });
