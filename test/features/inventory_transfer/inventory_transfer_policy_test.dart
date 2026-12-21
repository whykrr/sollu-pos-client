import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/enums/stock_initiation_type.dart';
import 'package:sollu_pos_client/core/enums/stock_transfer_enums.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/features/inventory_transfer/domain/stock_transfer_models.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Stock Transfer Settings Sync, Access Policy, Dual-Gate HPP & Drift v21', () {
    late SharedPreferences prefs;
    late OutletSettingsService settingsService;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      settingsService = OutletSettingsService(prefs);
    });

    test(
      'OutletSettingsService syncs inventory_transfer and stock_transfer SoD rules from Cloud payload',
      () async {
        await settingsService.syncSettingsPayload(
          data: {
            'outlet': {
              'id': 'outlet-1',
              'name': 'Cabang Pusat',
              'is_stock_frozen': false,
            },
            'settings': {
              'active_features': [
                'pos',
                'double_authorization',
                'inventory_management',
                'stock_transfers',
              ],
              'enable_supervisor_pin': true,
              'inventory_transfer': {
                'transfer_mode': 'two_step',
                'show_hpp': false,
              },
              'inventory_sod': {
                'enabled': true,
                'allow_owner_bypass': true,
                'rules': {
                  'stock_transfer_approval': true,
                  'stock_transfer_receive': true,
                },
              },
            },
          },
        );

        final tf = settingsService.getInventoryTransferSettings();
        expect(tf['transfer_mode'], 'two_step');
        expect(tf['show_hpp'], isFalse);

        final sod = settingsService.getInventorySodSettings();
        expect(sod['enabled'], isTrue);
        expect(sod['allow_owner_bypass'], isTrue);
        expect((sod['rules'] as Map)['stock_transfer_approval'], isTrue);
        expect((sod['rules'] as Map)['stock_transfer_receive'], isTrue);
      },
    );

    test(
      'Dual-Gate HPP enforces showHpp AND (is_root_user OR inventory.view_cost)',
      () {
        final staffWithCost = {
          'id': 'u-mgr',
          'name': 'Manager',
          'is_root_user': false,
          'permissions': [
            InventoryTransferPermissions.view,
            InventoryTransferPermissions.viewCost,
          ],
        };
        final staffWithoutCost = {
          'id': 'u-staff',
          'name': 'Staff Gudang',
          'is_root_user': false,
          'permissions': [InventoryTransferPermissions.view],
        };
        final rootUser = {
          'id': 'u-root',
          'name': 'Owner Root',
          'is_root_user': true,
          'permissions': <String>[],
        };

        // Gate 1 ON + Gate 2 ON -> visible
        expect(
          InventoryTransferAccessPolicy(
            activeEmployee: staffWithCost,
            sodSettings: const InventorySodSettings(),
            transferSettings: const InventoryTransferSettings(showHpp: true),
            enableSupervisorPin: false,
            isStockFrozen: false,
          ).canViewHpp,
          isTrue,
        );

        // Gate 1 ON + Gate 2 OFF -> hidden
        expect(
          InventoryTransferAccessPolicy(
            activeEmployee: staffWithoutCost,
            sodSettings: const InventorySodSettings(),
            transferSettings: const InventoryTransferSettings(showHpp: true),
            enableSupervisorPin: false,
            isStockFrozen: false,
          ).canViewHpp,
          isFalse,
        );

        // Gate 1 OFF + Gate 2 ON -> hidden even for permitted user & root
        expect(
          InventoryTransferAccessPolicy(
            activeEmployee: staffWithCost,
            sodSettings: const InventorySodSettings(),
            transferSettings: const InventoryTransferSettings(showHpp: false),
            enableSupervisorPin: false,
            isStockFrozen: false,
          ).canViewHpp,
          isFalse,
        );
        expect(
          InventoryTransferAccessPolicy(
            activeEmployee: rootUser,
            sodSettings: const InventorySodSettings(),
            transferSettings: const InventoryTransferSettings(showHpp: false),
            enableSupervisorPin: false,
            isStockFrozen: false,
          ).canViewHpp,
          isFalse,
        );

        // Gate 1 ON + Root -> visible
        expect(
          InventoryTransferAccessPolicy(
            activeEmployee: rootUser,
            sodSettings: const InventorySodSettings(),
            transferSettings: const InventoryTransferSettings(showHpp: true),
            enableSupervisorPin: false,
            isStockFrozen: false,
          ).canViewHpp,
          isTrue,
        );
      },
    );

    test(
      'Effective mode uses global config and falls back to two_step when actor lacks destination access',
      () {
        final regularUser = {
          'id': 'u-1',
          'name': 'Staff',
          'is_root_user': false,
          'permissions': [
            InventoryTransferPermissions.view,
            InventoryTransferPermissions.create,
          ],
        };
        final rootUser = {
          'id': 'u-root',
          'name': 'Root',
          'is_root_user': true,
          'permissions': <String>['*'],
        };

        const directSettings = InventoryTransferSettings(
          transferMode: 'direct',
          showHpp: true,
        );
        const accessibleOutlet = TransferDestinationOutlet(
          id: 'out-2',
          name: 'Cabang B',
          hasAccess: true,
        );
        const inaccessibleOutlet = TransferDestinationOutlet(
          id: 'out-3',
          name: 'Cabang C',
          hasAccess: false,
        );

        final regularPolicy = InventoryTransferAccessPolicy(
          activeEmployee: regularUser,
          sodSettings: const InventorySodSettings(),
          transferSettings: directSettings,
          enableSupervisorPin: false,
          isStockFrozen: false,
        );
        expect(
          regularPolicy.effectiveModeForDestination(accessibleOutlet),
          StockTransferMode.direct,
        );
        expect(
          regularPolicy.requiresForcedTwoStepForDestination(accessibleOutlet),
          isFalse,
        );
        expect(
          regularPolicy.effectiveModeForDestination(inaccessibleOutlet),
          StockTransferMode.twoStep,
        );
        expect(
          regularPolicy.requiresForcedTwoStepForDestination(inaccessibleOutlet),
          isTrue,
        );

        // Root user is exempt from forced 2-step fallback
        final rootPolicy = InventoryTransferAccessPolicy(
          activeEmployee: rootUser,
          sodSettings: const InventorySodSettings(),
          transferSettings: directSettings,
          enableSupervisorPin: false,
          isStockFrozen: false,
        );
        expect(
          rootPolicy.effectiveModeForDestination(inaccessibleOutlet),
          StockTransferMode.direct,
        );
        expect(
          rootPolicy.requiresForcedTwoStepForDestination(inaccessibleOutlet),
          isFalse,
        );
      },
    );

    test(
      'SoD blocks self-approval and self-receive (shippedBy or requestedBy) and requires Supervisor PIN',
      () {
        final actorWithPerms = {
          'id': 'u-spv',
          'name': 'Supervisor',
          'is_root_user': false,
          'is_owner': false,
          'permissions': [
            InventoryTransferPermissions.view,
            InventoryTransferPermissions.create,
            InventoryTransferPermissions.update,
            InventoryTransferPermissions.delete,
            InventoryTransferPermissions.validate,
            InventoryTransferPermissions.receive,
          ],
        };

        final policy = InventoryTransferAccessPolicy(
          activeEmployee: actorWithPerms,
          sodSettings: const InventorySodSettings(
            enabled: true,
            allowOwnerBypass: true,
            stockTransferApprovalRule: true,
            stockTransferReceiveRule: true,
          ),
          transferSettings: const InventoryTransferSettings(
            transferMode: 'two_step',
            showHpp: true,
          ),
          enableSupervisorPin: true,
          isStockFrozen: false,
        );

        final ownPending = StockTransferRow(
          id: 'tf-1',
          transferNumber: 'TRF-20261208-001',
          fromOutletId: 'out-1',
          toOutletId: 'out-2',
          transferMode: 'two_step',
          initiationType: 'push',
          status: StockTransferStatus.pending.value,
          requiresApproval: true,
          requestedBy: 'u-spv',
          itemsCount: 1,
          canViewHpp: true,
          createdAt: DateTime.now(),
        );

        expect(policy.isBlockedBySelfApprovalSod(ownPending), isTrue);
        expect(policy.needsSupervisorPinForApprove(ownPending), isTrue);

        // Receive SoD blocks both shipper and requester
        final shippedBySameUser = StockTransferRow(
          id: 'tf-2',
          transferNumber: 'TRF-20261208-002',
          fromOutletId: 'out-1',
          toOutletId: 'out-2',
          transferMode: 'two_step',
          initiationType: 'push',
          status: StockTransferStatus.inTransit.value,
          requiresApproval: true,
          requestedBy: 'u-other',
          shippedBy: 'u-spv',
          itemsCount: 1,
          canViewHpp: true,
          createdAt: DateTime.now(),
        );
        expect(policy.isBlockedBySelfReceiveSod(shippedBySameUser), isTrue);
        expect(policy.needsSupervisorPinForReceive(shippedBySameUser), isTrue);

        final requestedBySameUser = StockTransferRow(
          id: 'tf-3',
          transferNumber: 'TRF-20261208-003',
          fromOutletId: 'out-1',
          toOutletId: 'out-2',
          transferMode: 'two_step',
          initiationType: 'push',
          status: StockTransferStatus.inTransit.value,
          requiresApproval: true,
          requestedBy: 'u-spv',
          shippedBy: 'u-other',
          itemsCount: 1,
          canViewHpp: true,
          createdAt: DateTime.now(),
        );
        expect(policy.isBlockedBySelfReceiveSod(requestedBySameUser), isTrue);
        expect(policy.needsSupervisorPinForReceive(requestedBySameUser), isTrue);

        // Completed void requires destination access or supervisor PIN
        final completedTransfer = StockTransferRow(
          id: 'tf-4',
          transferNumber: 'TRF-20261208-004',
          fromOutletId: 'out-1',
          toOutletId: 'out-2',
          transferMode: 'direct',
          initiationType: 'push',
          status: StockTransferStatus.completed.value,
          requiresApproval: false,
          itemsCount: 1,
          canViewHpp: true,
          createdAt: DateTime.now(),
        );
        expect(
          policy.needsSupervisorPinForVoid(
            completedTransfer,
            actorOutletIds: const ['out-1'],
          ),
          isTrue,
        );
        expect(
          policy.needsSupervisorPinForVoid(
            completedTransfer,
            actorOutletIds: const ['out-1', 'out-2'],
          ),
          isFalse,
        );
      },
    );

    test(
      'Drift v21 creates stock_transfers & stock_transfer_items with cascade delete',
      () async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        await db.customStatement('PRAGMA foreign_keys = ON');

        await db.into(db.stockTransfers).insert(
              StockTransfersCompanion.insert(
                id: 'tf-drift-1',
                transferNumber: 'TRF-LOCAL-001',
                fromOutletId: 'out-1',
                toOutletId: 'out-2',
                createdAt: DateTime.now(),
              ),
            );
        await db.into(db.stockTransferItems).insert(
              StockTransferItemsCompanion.insert(
                id: 'tfi-drift-1',
                stockTransferId: 'tf-drift-1',
                inventoryItemId: 'inv-1',
                name: 'Susu Segar 1L',
                qty: 5.0,
              ),
            );

        expect((await db.select(db.stockTransfers).get()).length, 1);
        expect((await db.select(db.stockTransferItems).get()).length, 1);

        await (db.delete(db.stockTransfers)
              ..where((t) => t.id.equals('tf-drift-1')))
            .go();

        expect((await db.select(db.stockTransfers).get()), isEmpty);
        expect((await db.select(db.stockTransferItems).get()), isEmpty);
      },
    );

    test(
      'Pull stock request policy enforces strict lock, pull-aware SoD, non-SoD update validation, and Drift v26 columns',
      () async {
        final storeStaff = {
          'id': 'u-store',
          'name': 'Staff Toko',
          'is_root_user': false,
          'permissions': [
            InventoryTransferPermissions.view,
            InventoryTransferPermissions.create,
            InventoryTransferPermissions.update,
            InventoryTransferPermissions.receive,
          ],
        };
        final policySodOn = InventoryTransferAccessPolicy(
          activeEmployee: storeStaff,
          sodSettings: const InventorySodSettings(
            enabled: true,
            allowOwnerBypass: false,
            stockTransferApprovalRule: true,
            stockTransferReceiveRule: true,
          ),
          transferSettings: const InventoryTransferSettings(
            transferMode: 'two_step',
            allowStockRequest: true,
            allowPartialFulfillment: true,
            showHpp: true,
          ),
          enableSupervisorPin: true,
          isStockFrozen: false,
        );

        final requestedPull = StockTransferRow(
          id: 'tf-pull-1',
          transferNumber: 'TRF-REQ-001',
          fromOutletId: 'out-gudang',
          toOutletId: 'out-toko',
          transferMode: 'two_step',
          initiationType: StockInitiationType.pull.value,
          status: StockTransferStatus.requested.value,
          requiresApproval: true,
          requestedBy: 'u-store',
          itemsCount: 1,
          canViewHpp: true,
          createdAt: DateTime.now(),
        );

        // Strict lock: requested & pending cannot be edited even by owner at initiator outlet
        expect(policySodOn.canEditAtCurrentOutlet(requestedPull, 'out-toko'), isFalse);
        expect(policySodOn.canAdjustFulfillment(requestedPull), isTrue);
        expect(policySodOn.hasValidationPermission, isFalse); // SoD ON requires validate

        final rejectedPull = requestedPull.copyWith(status: StockTransferStatus.rejected.value);
        expect(policySodOn.canEditAtCurrentOutlet(rejectedPull, 'out-toko'), isTrue);
        expect(policySodOn.canEditAtCurrentOutlet(rejectedPull, 'out-gudang'), isFalse);

        // Pull-aware receive SoD: store requester CAN receive; warehouse shipper CANNOT
        final inTransitPull = requestedPull.copyWith(
          status: StockTransferStatus.inTransit.value,
          approvedBy: const Value('u-wh'),
          shippedBy: const Value('u-wh'),
        );
        expect(policySodOn.isBlockedBySelfReceiveSod(inTransitPull), isFalse);

        // Non-SoD: update qualifies as validation permission
        final policySodOff = InventoryTransferAccessPolicy(
          activeEmployee: storeStaff,
          sodSettings: const InventorySodSettings(enabled: false),
          transferSettings: const InventoryTransferSettings(
            allowStockRequest: true,
            allowPartialFulfillment: false,
          ),
          enableSupervisorPin: false,
          isStockFrozen: false,
        );
        expect(policySodOff.hasValidationPermission, isTrue);
        expect(policySodOff.canAdjustFulfillment(requestedPull), isFalse);

        // Drift v26 schema check
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);
        expect(db.schemaVersion, 26);
        final tfCols = await db.customSelect('PRAGMA table_info(stock_transfers)').get();
        expect(tfCols.map((r) => r.read<String>('name')).toSet(), contains('initiation_type'));
        final tfiCols = await db.customSelect('PRAGMA table_info(stock_transfer_items)').get();
        expect(
          tfiCols.map((r) => r.read<String>('name')).toSet(),
          containsAll(['qty_requested', 'fulfillment_note']),
        );
      },
    );
  });
}
