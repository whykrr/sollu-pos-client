import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/database/database_provider.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/auth/providers/auth_provider.dart'
    show dioClientProvider;
import 'package:sollu_pos_client/features/document_draft/presentation/providers/document_draft_providers.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/data/stock_adjustment_repository.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/domain/stock_adjustment_models.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/supervisor_challenge_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

final stockAdjustmentRepositoryProvider = Provider<StockAdjustmentRepository>((
  ref,
) {
  return StockAdjustmentRepository(
    db: ref.watch(databaseProvider),
    dioClient: ref.watch(dioClientProvider),
    outboxDao: ref.watch(syncOutboxDaoProvider),
    settingsService: ref.watch(outletSettingsServiceProvider),
    syncEngine: ref.watch(syncEngineProvider),
    draftRepository: ref.watch(documentDraftRepositoryProvider),
  );
});

class StockAdjustmentFilterNotifier extends Notifier<StockAdjustmentFilterState> {
  @override
  StockAdjustmentFilterState build() => const StockAdjustmentFilterState();

  void setPreset(StockAdjustmentDatePreset preset) {
    state = state.copyWith(
      preset: preset,
      clearDateFrom: preset != StockAdjustmentDatePreset.custom,
      clearDateTo: preset != StockAdjustmentDatePreset.custom,
    );
  }

  void setCustomDateRange(DateTime? from, DateTime? to) {
    state = state.copyWith(
      preset: StockAdjustmentDatePreset.custom,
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

  void setSearch(String query) {
    state = state.copyWith(search: query);
  }

  void toggleSort(StockAdjustmentSortField field) {
    if (state.sortField == field) {
      state = state.copyWith(sortAscending: !state.sortAscending);
    } else {
      state = state.copyWith(
        sortField: field,
        sortAscending: field == StockAdjustmentSortField.adjustmentNumber,
      );
    }
  }

  void reset() {
    state = const StockAdjustmentFilterState();
  }
}

final stockAdjustmentFilterProvider =
    NotifierProvider<StockAdjustmentFilterNotifier, StockAdjustmentFilterState>(
      StockAdjustmentFilterNotifier.new,
    );

final localStockAdjustmentsProvider = StreamProvider<List<StockAdjustmentRow>>((
  ref,
) {
  return ref.watch(stockAdjustmentRepositoryProvider).watchLocalAdjustments();
});

final stockAdjustmentDetailProvider =
    StreamProvider.family<StockAdjustmentWithItems?, String>((ref, id) {
      return ref
          .watch(stockAdjustmentRepositoryProvider)
          .watchAdjustmentDetail(id);
    });

final adjustableInventoryItemsProvider =
    StreamProvider<List<AdjustableInventoryItem>>((ref) {
      return ref
          .watch(stockAdjustmentRepositoryProvider)
          .watchAdjustableInventoryItems();
    });

final inventoryAdjustmentPolicyProvider =
    Provider<InventoryAdjustmentAccessPolicy>((ref) {
      return InventoryAdjustmentAccessPolicy(
        activeEmployee: ref.watch(activeEmployeeProvider),
        sodSettings: ref.watch(inventorySodSettingsProvider),
        enableSupervisorPin: ref.watch(enableSupervisorPinProvider),
        isStockFrozen: ref.watch(isStockFrozenProvider),
      );
    });

/// Helper to resolve actor + optional Supervisor PIN fallback cleanly across
/// Approve, Reject, Void, and Stock Freeze actions.
Future<({bool authorized, String? supervisorId, String? supervisorPin})>
authorizeInventoryAction(
  BuildContext context, {
  required bool needsSupervisorPin,
  required String actionTitle,
  required String requiredPermission,
  String? excludeEmployeeId,
  bool allowOwnerBypass = true,
}) async {
  if (!needsSupervisorPin) {
    return (authorized: true, supervisorId: null, supervisorPin: null);
  }

  final res = await SupervisorChallengeDialog.authorize(
    context,
    actionTitle: actionTitle,
    requiredPermission: requiredPermission,
    strictPermission: true,
    excludeEmployeeId: excludeEmployeeId,
    allowOwnerBypass: allowOwnerBypass,
  );
  return (
    authorized: res.authorized,
    supervisorId: res.supervisorId,
    supervisorPin: res.pin,
  );
}
