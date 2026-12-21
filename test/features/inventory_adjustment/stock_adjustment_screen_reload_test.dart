import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/sync/engine/sync_engine.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_refresh_button.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/data/stock_adjustment_repository.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/domain/stock_adjustment_models.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/presentation/pages/stock_adjustments_screen.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/presentation/providers/stock_adjustment_providers.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

class _FakeSyncEngine extends Fake implements SyncEngine {
  int syncNowCalls = 0;

  @override
  Future<SyncRunResult> syncNow({
    SyncTrigger trigger = SyncTrigger.manual,
    bool forcePull = false,
    List<String>? entities,
  }) async {
    syncNowCalls++;
    return const SyncRunResult(success: true);
  }
}

class _FixedSyncStatusNotifier extends SyncStatusNotifier {
  @override
  SyncStatusState build() => const SyncStatusState(
    isOnline: true,
    isReverbConnected: true,
  );
}

class _FakeStockAdjustmentRepository extends Fake
    implements StockAdjustmentRepository {
  int fetchRemoteCalls = 0;
  Completer<void>? pendingFetch;

  @override
  Future<RemoteAdjustmentFetchResult> fetchRemoteAdjustments({
    required StockAdjustmentFilterState filter,
    String? actorId,
    int page = 1,
    int perPage = 25,
  }) async {
    fetchRemoteCalls++;
    if (pendingFetch != null && !pendingFetch!.isCompleted) {
      await pendingFetch!.future;
    }
    return const RemoteAdjustmentFetchResult(success: true);
  }

  @override
  Stream<List<StockAdjustmentRow>> watchLocalAdjustments() {
    return Stream.value(const []);
  }
}

void main() {
  testWidgets(
    'StockAdjustmentsScreen toolbar reload button re-fetches remote adjustments on desktop and mobile without triggering SyncEngine',
    (tester) async {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final policy = InventoryAdjustmentAccessPolicy(
        activeEmployee: {
          'id': 'emp-1',
          'name': 'Kasir Budi',
          'is_root_user': true,
          'permissions': ['*'],
        },
        sodSettings: const InventorySodSettings(),
        enableSupervisorPin: false,
        isStockFrozen: false,
      );

      for (final size in const [Size(1280, 900), Size(390, 844)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        final fakeRepo = _FakeStockAdjustmentRepository();
        final fakeSync = _FakeSyncEngine();

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              stockAdjustmentRepositoryProvider.overrideWithValue(fakeRepo),
              inventoryAdjustmentPolicyProvider.overrideWithValue(policy),
              syncEngineProvider.overrideWithValue(fakeSync),
              syncStatusProvider.overrideWith(_FixedSyncStatusNotifier.new),
            ],
            child: const MaterialApp(home: StockAdjustmentsScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(fakeRepo.fetchRemoteCalls, 1);
        final refreshFinder = find.byType(SolluFilterRefreshButton);
        expect(refreshFinder, findsOneWidget);

        final gate = Completer<void>();
        fakeRepo.pendingFetch = gate;
        await tester.tap(refreshFinder);
        await tester.pump();

        expect(fakeRepo.fetchRemoteCalls, 2);
        expect(fakeSync.syncNowCalls, 0);
        expect(
          find.descendant(
            of: refreshFinder,
            matching: find.byType(CircularProgressIndicator),
          ),
          findsOneWidget,
        );

        gate.complete();
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: refreshFinder,
            matching: find.byIcon(Icons.refresh_rounded),
          ),
          findsOneWidget,
        );
      }
    },
  );
}
