import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/sync/engine/sync_engine.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_refresh_button.dart';
import 'package:sollu_pos_client/features/inventory_transfer/data/stock_transfer_repository.dart';
import 'package:sollu_pos_client/features/inventory_transfer/domain/stock_transfer_models.dart';
import 'package:sollu_pos_client/features/inventory_transfer/presentation/pages/stock_transfers_screen.dart';
import 'package:sollu_pos_client/features/inventory_transfer/presentation/providers/stock_transfer_providers.dart';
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

class _FakeStockTransferRepository extends Fake
    implements StockTransferRepository {
  int fetchRemoteCalls = 0;
  Completer<void>? pendingFetch;

  @override
  Future<RemoteTransferFetchResult> fetchRemoteTransfers({
    required StockTransferFilterState filter,
    String? actorId,
    int page = 1,
    int perPage = 25,
  }) async {
    fetchRemoteCalls++;
    if (pendingFetch != null && !pendingFetch!.isCompleted) {
      await pendingFetch!.future;
    }
    return const RemoteTransferFetchResult(success: true);
  }

  @override
  Stream<List<StockTransferRow>> watchLocalTransfers() {
    return Stream.value(const []);
  }
}

void main() {
  testWidgets(
    'StockTransfersScreen toolbar reload button re-fetches remote transfers on desktop and mobile without triggering SyncEngine',
    (tester) async {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final policy = InventoryTransferAccessPolicy(
        activeEmployee: {
          'id': 'emp-1',
          'name': 'Kasir Budi',
          'is_root_user': true,
          'permissions': ['*'],
        },
        sodSettings: const InventorySodSettings(),
        transferSettings: const InventoryTransferSettings(),
        enableSupervisorPin: false,
        isStockFrozen: false,
      );

      for (final size in const [Size(1280, 900), Size(390, 844)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        final fakeRepo = _FakeStockTransferRepository();
        final fakeSync = _FakeSyncEngine();

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              currentOutletIdProvider.overrideWith((ref) => 'outlet-a'),
              stockTransferRepositoryProvider.overrideWithValue(fakeRepo),
              inventoryTransferPolicyProvider.overrideWithValue(policy),
              syncEngineProvider.overrideWithValue(fakeSync),
              syncStatusProvider.overrideWith(_FixedSyncStatusNotifier.new),
            ],
            child: const MaterialApp(home: StockTransfersScreen()),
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
