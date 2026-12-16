import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/database/database_provider.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/auth/providers/auth_provider.dart'
    show dioClientProvider;
import 'package:sollu_pos_client/features/document_draft/presentation/providers/document_draft_providers.dart';
import 'package:sollu_pos_client/features/inventory_conversion/data/stock_conversion_repository.dart';
import 'package:sollu_pos_client/features/inventory_conversion/domain/stock_conversion_models.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

final stockConversionRepositoryProvider = Provider<StockConversionRepository>((
  ref,
) {
  return StockConversionRepository(
    db: ref.watch(databaseProvider),
    dioClient: ref.watch(dioClientProvider),
    outboxDao: ref.watch(syncOutboxDaoProvider),
    settingsService: ref.watch(outletSettingsServiceProvider),
    syncEngine: ref.watch(syncEngineProvider),
    draftRepository: ref.watch(documentDraftRepositoryProvider),
  );
});

class StockConversionFilterNotifier
    extends Notifier<StockConversionFilterState> {
  @override
  StockConversionFilterState build() => const StockConversionFilterState();

  void setPreset(StockConversionDatePreset preset) {
    state = state.copyWith(
      preset: preset,
      clearDateFrom: preset != StockConversionDatePreset.custom,
      clearDateTo: preset != StockConversionDatePreset.custom,
    );
  }

  void setCustomDateRange(DateTime? from, DateTime? to) {
    state = state.copyWith(
      preset: StockConversionDatePreset.custom,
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

  void setConversionKind(String? kind) {
    state = state.copyWith(
      conversionKind: kind,
      clearConversionKind: kind == null || kind.isEmpty,
    );
  }

  void setConversionType(StockConversionDirectionFilter type) {
    state = state.copyWith(conversionType: type);
  }

  void setSearch(String query) {
    state = state.copyWith(search: query);
  }

  void toggleSort(StockConversionSortField field) {
    if (state.sortField == field) {
      state = state.copyWith(sortAscending: !state.sortAscending);
    } else {
      state = state.copyWith(
        sortField: field,
        sortAscending: field == StockConversionSortField.conversionNumber,
      );
    }
  }

  void reset() {
    state = const StockConversionFilterState();
  }
}

final stockConversionFilterProvider =
    NotifierProvider<StockConversionFilterNotifier, StockConversionFilterState>(
      StockConversionFilterNotifier.new,
    );

final localStockConversionsProvider =
    StreamProvider<List<StockConversionRow>>((ref) {
      return ref
          .watch(stockConversionRepositoryProvider)
          .watchLocalConversions();
    });

final stockConversionDetailProvider =
    StreamProvider.family<StockConversionWithItems?, String>((ref, id) {
      return ref
          .watch(stockConversionRepositoryProvider)
          .watchConversionDetail(id);
    });

final inventoryConversionPolicyProvider =
    Provider<InventoryConversionAccessPolicy>((ref) {
      return InventoryConversionAccessPolicy(
        activeEmployee: ref.watch(activeEmployeeProvider),
        sodSettings: ref.watch(inventorySodSettingsProvider),
        conversionSettings: ref.watch(inventoryConversionSettingsProvider),
        enableSupervisorPin: ref.watch(enableSupervisorPinProvider),
        isStockFrozen: ref.watch(isStockFrozenProvider),
      );
    });

final convertibleLocalItemsProvider =
    StreamProvider<List<ConvertibleInventoryItem>>((ref) {
      final policy = ref.watch(inventoryConversionPolicyProvider);
      return ref
          .watch(stockConversionRepositoryProvider)
          .watchLocalConvertibleItems(includeCost: policy.canViewHpp);
    });
