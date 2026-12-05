import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/enums/stock_adjustment_enums.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/domain/stock_adjustment_models.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Cloud Verification & Inventory SoD Sync + Access Policy', () {
    late SharedPreferences prefs;
    late OutletSettingsService settingsService;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      settingsService = OutletSettingsService(prefs);
    });

    test(
      'OutletSettingsService syncs inventory_sod, enable_supervisor_pin, and is_stock_frozen from Cloud payload',
      () async {
        await settingsService.syncSettingsPayload(
          data: {
            'outlet': {
              'id': 'outlet-1',
              'name': 'Cabang Pusat',
              'is_stock_frozen': true,
            },
            'settings': {
              'active_features': [
                'pos',
                'double_authorization',
                'inventory_management',
                'stock_adjustments',
              ],
              'enable_supervisor_pin': true,
              'inventory_sod': {
                'enabled': true,
                'allow_owner_bypass': false,
                'rules': {'stock_adjustment': true},
              },
            },
          },
        );

        expect(settingsService.isStockFrozen(), isTrue);
        expect(settingsService.isSupervisorPinEnabled(), isTrue);
        final sod = settingsService.getInventorySodSettings();
        expect(sod['enabled'], isTrue);
        expect(sod['allow_owner_bypass'], isFalse);
        expect((sod['rules'] as Map)['stock_adjustment'], isTrue);
      },
    );

    test(
      'Policy enforces Terapkan vs Ajukan Persetujuan, SoD self-approval block, and Void without PIN re-prompt',
      () {
        final staffWithDelete = {
          'id': 'u-spv',
          'name': 'Supervisor',
          'role': 'Supervisor',
          'is_root_user': false,
          'is_owner': false,
          'permissions': [
            InventoryAdjustmentPermissions.view,
            InventoryAdjustmentPermissions.create,
            InventoryAdjustmentPermissions.update,
            InventoryAdjustmentPermissions.delete,
            InventoryAdjustmentPermissions.validate,
          ],
        };

        final regularCashier = {
          'id': 'u-cashier',
          'name': 'Kasir',
          'role': 'Kasir',
          'is_root_user': false,
          'is_owner': false,
          'permissions': [
            InventoryAdjustmentPermissions.view,
            InventoryAdjustmentPermissions.create,
          ],
        };

        final rootUser = {
          'id': 'u-root',
          'name': 'Owner Root',
          'role': 'Akun Utama',
          'is_root_user': true,
          'is_owner': true,
          'permissions': ['*'],
        };

        // 1. SoD ON + enableSupervisorPin ON for Supervisor
        final spvPolicy = InventoryAdjustmentAccessPolicy(
          activeEmployee: staffWithDelete,
          sodSettings: const InventorySodSettings(
            enabled: true,
            allowOwnerBypass: true,
            stockAdjustmentRule: true,
          ),
          enableSupervisorPin: true,
          isStockFrozen: false,
        );

        expect(spvPolicy.requiresSupervisionOnSubmit, isTrue);
        // Permitted user does NOT need PIN re-prompt for Void even when enableSupervisorPin is true
        expect(spvPolicy.needsSupervisorPinForVoid, isFalse);

        final ownAdjustment = StockAdjustmentRow(
          id: 'adj-1',
          outletId: 'outlet-1',
          adjustmentNumber: 'ADJ-20261205-001',
          status: AdjustmentStatus.pendingApproval.value,
          requiresApproval: true,
          createdBy: 'u-spv',
          itemsCount: 1,
          createdAt: DateTime.now(),
          isOffline: false,
          syncStatus: 'synced',
        );
        // Self-approval blocked by SoD -> needs another supervisor's PIN
        expect(spvPolicy.isBlockedBySelfApprovalSod(ownAdjustment), isTrue);
        expect(spvPolicy.needsSupervisorPinForApprove(ownAdjustment), isTrue);

        // 2. Regular cashier without delete perm:
        //    Void visible via fallback when enableSupervisorPin == true, hidden when false
        final cashierWithPin = InventoryAdjustmentAccessPolicy(
          activeEmployee: regularCashier,
          sodSettings: const InventorySodSettings(enabled: false),
          enableSupervisorPin: true,
          isStockFrozen: false,
        );
        expect(cashierWithPin.canShowVoidAction, isTrue);
        expect(cashierWithPin.needsSupervisorPinForVoid, isTrue);

        final cashierNoPin = InventoryAdjustmentAccessPolicy(
          activeEmployee: regularCashier,
          sodSettings: const InventorySodSettings(enabled: false),
          enableSupervisorPin: false,
          isStockFrozen: false,
        );
        expect(cashierNoPin.canShowVoidAction, isFalse);

        // 3. Root user always bypasses SoD even when allowOwnerBypass == false
        final rootPolicy = InventoryAdjustmentAccessPolicy(
          activeEmployee: rootUser,
          sodSettings: const InventorySodSettings(
            enabled: true,
            allowOwnerBypass: false,
            stockAdjustmentRule: true,
          ),
          enableSupervisorPin: true,
          isStockFrozen: false,
        );
        expect(rootPolicy.requiresSupervisionOnSubmit, isFalse);
      },
    );

    test('Drift v18 creates stock_adjustments & stock_adjustment_items tables cleanly', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await db.into(db.stockAdjustments).insert(
            StockAdjustmentsCompanion.insert(
              id: 'adj-test-1',
              outletId: 'outlet-1',
              adjustmentNumber: 'ADJ-LOCAL-001',
              createdAt: DateTime.now(),
            ),
          );
      await db.into(db.stockAdjustmentItems).insert(
            StockAdjustmentItemsCompanion.insert(
              id: 'item-test-1',
              stockAdjustmentId: 'adj-test-1',
              inventoryItemId: 'inv-1',
              itemName: 'Kopi Arabika',
              reason: AdjustmentReason.waste.value,
              qtyChange: -2.0,
            ),
          );

      final rows = await db.select(db.stockAdjustments).get();
      final items = await db.select(db.stockAdjustmentItems).get();
      expect(rows.length, 1);
      expect(items.length, 1);
      expect(items.first.qtyChange, -2.0);
    });
  });
}
