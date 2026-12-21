import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/enums/stock_adjustment_enums.dart';
import 'package:sollu_pos_client/core/enums/stock_conversion_enums.dart';
import 'package:sollu_pos_client/core/enums/stock_transfer_enums.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/domain/stock_adjustment_models.dart';
import 'package:sollu_pos_client/features/inventory_conversion/domain/stock_conversion_models.dart';
import 'package:sollu_pos_client/features/inventory_transfer/domain/stock_transfer_models.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

void main() {
  late AppDatabase db;

  final rootEmployee = <String, dynamic>{
    'id': 'root-1',
    'name': 'Owner',
    'is_root_user': true,
    'permissions': const <String>[],
  };

  final makerCreateOnly = <String, dynamic>{
    'id': 'maker-1',
    'name': 'Maker',
    'is_root_user': false,
    'permissions': const <String>[
      InventoryAdjustmentPermissions.create,
      InventoryConversionPermissions.create,
      InventoryTransferPermissions.create,
    ],
  };

  final otherUpdateDelete = <String, dynamic>{
    'id': 'other-1',
    'name': 'Other Staff',
    'is_root_user': false,
    'permissions': const <String>[
      InventoryAdjustmentPermissions.update,
      InventoryAdjustmentPermissions.delete,
      InventoryConversionPermissions.update,
      InventoryConversionPermissions.delete,
      InventoryTransferPermissions.update,
      InventoryTransferPermissions.delete,
    ],
  };

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('InventorySodSettings defaults non-owner rejected flags to false', () {
    const defaults = InventorySodSettings();
    expect(defaults.allowNonOwnerRejectedEdit, isFalse);
    expect(defaults.allowNonOwnerRejectedDelete, isFalse);
  });

  test('Drift v23 persists rejection metadata on adjustments and conversions', () async {
    final now = DateTime(2026, 12, 18, 10, 0);

    await db.into(db.stockAdjustments).insert(
          StockAdjustmentsCompanion.insert(
            id: 'adj-1',
            outletId: 'outlet-a',
            adjustmentNumber: 'ADJ-001',
            status: const Value('rejected'),
            notes: const Value('Original note'),
            createdBy: const Value('maker-1'),
            rejectedBy: const Value('root-1'),
            rejecterName: const Value('Owner'),
            rejectedAt: Value(now),
            rejectionReason: const Value('Foto kurang jelas'),
            createdAt: now,
          ),
        );

    final adj = await (db.select(
      db.stockAdjustments,
    )..where((t) => t.id.equals('adj-1'))).getSingle();
    expect(adj.notes, 'Original note');
    expect(adj.rejectedBy, 'root-1');
    expect(adj.rejecterName, 'Owner');
    expect(adj.rejectionReason, 'Foto kurang jelas');

    await db.into(db.stockConversions).insert(
          StockConversionsCompanion.insert(
            id: 'cnv-1',
            conversionNumber: 'CNV-001',
            fromOutletId: 'outlet-a',
            toOutletId: 'outlet-a',
            status: const Value('rejected'),
            notes: const Value('Conv note'),
            createdBy: const Value('maker-1'),
            rejectedBy: const Value('root-1'),
            rejecterName: const Value('Owner'),
            rejectedAt: Value(now),
            rejectionReason: const Value('Rasio salah'),
            createdAt: now,
          ),
        );

    final cnv = await (db.select(
      db.stockConversions,
    )..where((t) => t.id.equals('cnv-1'))).getSingle();
    expect(cnv.notes, 'Conv note');
    expect(cnv.rejectedBy, 'root-1');
    expect(cnv.rejecterName, 'Owner');
    expect(cnv.rejectionReason, 'Rasio salah');
  });

  test('Adjustment, Conversion, and Transfer policies enforce rejected ownership and config toggles', () async {
    final now = DateTime(2026, 12, 18, 10, 0);
    const strictSod = InventorySodSettings(enabled: true);
    const relaxedSod = InventorySodSettings(
      enabled: true,
      allowNonOwnerRejectedEdit: true,
      allowNonOwnerRejectedDelete: true,
    );

    final adj = StockAdjustmentRow(
      id: 'adj-r',
      outletId: 'outlet-a',
      adjustmentNumber: 'ADJ-R',
      status: 'rejected',
      requiresApproval: true,
      createdBy: 'maker-1',
      itemsCount: 1,
      createdAt: now,
      isOffline: false,
      syncStatus: 'synced',
    );

    expect(
      InventoryAdjustmentAccessPolicy(
        activeEmployee: rootEmployee,
        sodSettings: strictSod,
        enableSupervisorPin: false,
        isStockFrozen: false,
      ).canEditRejected(adj),
      isTrue,
    );
    expect(
      InventoryAdjustmentAccessPolicy(
        activeEmployee: makerCreateOnly,
        sodSettings: strictSod,
        enableSupervisorPin: false,
        isStockFrozen: false,
      ).canEditRejected(adj),
      isTrue,
    );
    expect(
      InventoryAdjustmentAccessPolicy(
        activeEmployee: makerCreateOnly,
        sodSettings: strictSod,
        enableSupervisorPin: false,
        isStockFrozen: false,
      ).canDeleteRejected(adj),
      isTrue,
    );
    expect(
      InventoryAdjustmentAccessPolicy(
        activeEmployee: otherUpdateDelete,
        sodSettings: strictSod,
        enableSupervisorPin: false,
        isStockFrozen: false,
      ).canEditRejected(adj),
      isFalse,
    );
    expect(
      InventoryAdjustmentAccessPolicy(
        activeEmployee: otherUpdateDelete,
        sodSettings: relaxedSod,
        enableSupervisorPin: false,
        isStockFrozen: false,
      ).canEditRejected(adj),
      isTrue,
    );
    expect(
      InventoryAdjustmentAccessPolicy(
        activeEmployee: otherUpdateDelete,
        sodSettings: relaxedSod,
        enableSupervisorPin: false,
        isStockFrozen: false,
      ).canDeleteRejected(adj),
      isTrue,
    );

    final cnv = StockConversionRow(
      id: 'cnv-r',
      conversionNumber: 'CNV-R',
      conversionType: 'one_to_one',
      fromOutletId: 'outlet-a',
      toOutletId: 'outlet-b',
      isCrossOutlet: true,
      conversionMode: 'direct',
      initiationType: 'push',
      status: 'rejected',
      requiresApproval: true,
      createdBy: 'maker-1',
      itemsCount: 1,
      canViewHpp: false,
      createdAt: now,
      isOffline: false,
      syncStatus: 'synced',
    );
    final cnvMaker = InventoryConversionAccessPolicy(
      activeEmployee: makerCreateOnly,
      sodSettings: strictSod,
      conversionSettings: const InventoryConversionSettings(),
      enableSupervisorPin: false,
      isStockFrozen: false,
    );
    expect(cnvMaker.canEditRejected(cnv, currentOutletId: 'outlet-a'), isTrue);
    expect(cnvMaker.canEditRejected(cnv, currentOutletId: 'outlet-b'), isFalse);
    expect(cnvMaker.canDeleteRejected(cnv, currentOutletId: 'outlet-a'), isTrue);
    expect(cnvMaker.canDeleteRejected(cnv, currentOutletId: 'outlet-b'), isFalse);

    final tf = StockTransferRow(
      id: 'tf-r',
      transferNumber: 'TF-R',
      fromOutletId: 'outlet-a',
      toOutletId: 'outlet-b',
      transferMode: 'direct',
      initiationType: 'push',
      status: 'rejected',
      requiresApproval: true,
      requestedBy: 'maker-1',
      itemsCount: 1,
      canViewHpp: false,
      totalCost: 0,
      createdAt: now,
    );
    final tfOtherStrict = InventoryTransferAccessPolicy(
      activeEmployee: otherUpdateDelete,
      sodSettings: strictSod,
      transferSettings: const InventoryTransferSettings(),
      enableSupervisorPin: false,
      isStockFrozen: false,
    );
    final tfOtherRelaxed = InventoryTransferAccessPolicy(
      activeEmployee: otherUpdateDelete,
      sodSettings: relaxedSod,
      transferSettings: const InventoryTransferSettings(),
      enableSupervisorPin: false,
      isStockFrozen: false,
    );
    final tfMaker = InventoryTransferAccessPolicy(
      activeEmployee: makerCreateOnly,
      sodSettings: strictSod,
      transferSettings: const InventoryTransferSettings(),
      enableSupervisorPin: false,
      isStockFrozen: false,
    );
    expect(tfMaker.canEditAtCurrentOutlet(tf, 'outlet-a'), isTrue);
    expect(tfMaker.canDeleteRejected(tf, 'outlet-a'), isTrue);
    expect(tfMaker.canEditAtCurrentOutlet(tf, 'outlet-b'), isFalse);
    expect(tfOtherStrict.canEditAtCurrentOutlet(tf, 'outlet-a'), isFalse);
    expect(tfOtherStrict.canDeleteRejected(tf, 'outlet-a'), isFalse);
    expect(tfOtherRelaxed.canEditAtCurrentOutlet(tf, 'outlet-a'), isTrue);
    expect(tfOtherRelaxed.canDeleteRejected(tf, 'outlet-a'), isTrue);

    // Non-root business owner bypasses rejected edit/delete restrictions
    final ownerNonRoot = <String, dynamic>{
      'id': 'owner-2',
      'name': 'Business Owner',
      'is_root_user': false,
      'is_owner': true,
      'permissions': const <String>[],
    };
    expect(
      InventoryAdjustmentAccessPolicy(
        activeEmployee: ownerNonRoot,
        sodSettings: strictSod,
        enableSupervisorPin: false,
        isStockFrozen: false,
      ).canEditRejected(adj),
      isTrue,
    );
    expect(
      InventoryAdjustmentAccessPolicy(
        activeEmployee: ownerNonRoot,
        sodSettings: strictSod,
        enableSupervisorPin: false,
        isStockFrozen: false,
      ).canDeleteRejected(adj),
      isTrue,
    );
    final cnvOwner = InventoryConversionAccessPolicy(
      activeEmployee: ownerNonRoot,
      sodSettings: strictSod,
      conversionSettings: const InventoryConversionSettings(),
      enableSupervisorPin: false,
      isStockFrozen: false,
    );
    expect(cnvOwner.canEditRejected(cnv, currentOutletId: 'outlet-a'), isTrue);
    expect(cnvOwner.canDeleteRejected(cnv, currentOutletId: 'outlet-a'), isTrue);
    final tfOwner = InventoryTransferAccessPolicy(
      activeEmployee: ownerNonRoot,
      sodSettings: strictSod,
      transferSettings: const InventoryTransferSettings(),
      enableSupervisorPin: false,
      isStockFrozen: false,
    );
    expect(tfOwner.canEditAtCurrentOutlet(tf, 'outlet-a'), isTrue);
    expect(tfOwner.canDeleteRejected(tf, 'outlet-a'), isTrue);

    // Strict button hiding: enableSupervisorPin MUST NOT leak approve/reject/receive
    final spvWithPinNoValidate = InventoryAdjustmentAccessPolicy(
      activeEmployee: makerCreateOnly,
      sodSettings: strictSod,
      enableSupervisorPin: true,
      isStockFrozen: false,
    );
    expect(
      spvWithPinNoValidate.canShowReviewActionsFor(
        adj.copyWith(status: 'pending_approval'),
      ),
      isFalse,
    );

    final cnvMakerWithPin = InventoryConversionAccessPolicy(
      activeEmployee: {
        'id': 'maker-1',
        'name': 'Maker',
        'is_root_user': false,
        'permissions': const [
          InventoryConversionPermissions.validate,
          InventoryConversionPermissions.receive,
        ],
      },
      sodSettings: const InventorySodSettings(
        enabled: true,
        allowOwnerBypass: false,
        stockConversionApprovalRule: true,
        stockConversionReceiveRule: true,
      ),
      conversionSettings: const InventoryConversionSettings(),
      enableSupervisorPin: true,
      isStockFrozen: false,
    );
    expect(
      cnvMakerWithPin.canShowReviewActionsFor(
        cnv.copyWith(status: 'pending_approval'),
        'outlet-a',
      ),
      isFalse,
    );
    expect(
      cnvMakerWithPin.canShowReceiveActionsFor(
        cnv.copyWith(status: 'waiting_receipt'),
        'outlet-b',
      ),
      isFalse,
    );

    final tfMakerWithPin = InventoryTransferAccessPolicy(
      activeEmployee: {
        'id': 'maker-1',
        'name': 'Maker',
        'is_root_user': false,
        'permissions': const [
          InventoryTransferPermissions.validate,
          InventoryTransferPermissions.receive,
        ],
      },
      sodSettings: const InventorySodSettings(
        enabled: true,
        allowOwnerBypass: false,
        stockTransferApprovalRule: true,
        stockTransferReceiveRule: true,
      ),
      transferSettings: const InventoryTransferSettings(),
      enableSupervisorPin: true,
      isStockFrozen: false,
    );
    expect(
      tfMakerWithPin.canShowReviewActionsFor(
        tf.copyWith(status: 'pending'),
        'outlet-a',
      ),
      isFalse,
    );
    expect(
      tfMakerWithPin.canShowReceiveActionsFor(
        tf.copyWith(status: 'in_transit'),
        'outlet-b',
      ),
      isFalse,
    );
  });
}
