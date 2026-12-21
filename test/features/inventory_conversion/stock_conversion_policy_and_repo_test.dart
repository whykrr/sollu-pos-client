import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/enums/stock_conversion_enums.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/core/services/secure_storage_service.dart';
import 'package:sollu_pos_client/core/sync/data/sync_outbox_dao.dart';
import 'package:sollu_pos_client/features/inventory_conversion/data/stock_conversion_pdf_service.dart';
import 'package:sollu_pos_client/features/inventory_conversion/data/stock_conversion_repository.dart';
import 'package:sollu_pos_client/features/inventory_conversion/domain/stock_conversion_models.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

class _OfflineInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    handler.reject(
      DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        error: const SocketException('Simulated offline mode'),
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    dotenv.testLoad(fileInput: 'API_BASE_URL=http://api.sollu.test\n');
  });

  group('Stock Conversion Cloud Sync, Policy, Drift v19 & Offline Fallback', () {
    late SharedPreferences prefs;
    late OutletSettingsService settingsService;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      settingsService = OutletSettingsService(prefs);
    });

    test(
      'OutletSettingsService syncs inventory_conversion and stock_conversion SoD rules from Cloud payload',
      () async {
        await settingsService.syncSettingsPayload(
          data: {
            'outlet': {
              'id': 'outlet-a',
              'name': 'Outlet Pusat',
              'is_stock_frozen': false,
            },
            'settings': {
              'active_features': [
                'pos',
                'double_authorization',
                'inventory_management',
                'stock_conversions',
              ],
              'enable_supervisor_pin': true,
              'inventory_sod': {
                'enabled': true,
                'allow_owner_bypass': true,
                'rules': {
                  'stock_conversion_approval': true,
                  'stock_conversion_receive': true,
                },
              },
              'inventory_conversion': {
                'workflow_mode': 'with_receipt',
                'allow_cross_outlet': true,
                'show_hpp': false,
              },
            },
          },
        );

        final conv = settingsService.getInventoryConversionSettings();
        expect(conv['workflow_mode'], 'with_receipt');
        expect(conv['allow_cross_outlet'], isTrue);
        expect(conv['show_hpp'], isFalse);

        final sod = settingsService.getInventorySodSettings();
        expect(sod['enabled'], isTrue);
        expect((sod['rules'] as Map)['stock_conversion_approval'], isTrue);
        expect((sod['rules'] as Map)['stock_conversion_receive'], isTrue);
      },
    );

    test(
      'AccessPolicy enforces Dual-Gate AND HPP visibility, SoD self-approval/receive, and destination outlet guard',
      () {
        final staffWithoutViewCost = {
          'id': 'u-staff',
          'name': 'Staf Gudang',
          'role': 'Staf',
          'is_root_user': false,
          'is_owner': false,
          'permissions': [
            InventoryConversionPermissions.view,
            InventoryConversionPermissions.create,
            InventoryConversionPermissions.validate,
            InventoryConversionPermissions.receive,
          ],
        };

        final supervisorWithViewCost = {
          'id': 'u-spv',
          'name': 'Supervisor',
          'role': 'Supervisor',
          'is_root_user': false,
          'is_owner': false,
          'permissions': [
            InventoryConversionPermissions.view,
            InventoryConversionPermissions.create,
            InventoryConversionPermissions.validate,
            InventoryConversionPermissions.receive,
            InventoryConversionPermissions.delete,
            InventoryConversionPermissions.viewCost,
          ],
        };

        final rootOwner = {
          'id': 'u-owner',
          'name': 'Owner Root',
          'role': 'Akun Utama',
          'is_root_user': true,
          'is_owner': true,
          'permissions': ['*'],
        };

        // 1. Dual-Gate HPP: show_hpp = false hides HPP even for Root Owner
        final ownerHiddenHpp = InventoryConversionAccessPolicy(
          activeEmployee: rootOwner,
          sodSettings: const InventorySodSettings(),
          conversionSettings: const InventoryConversionSettings(showHpp: false),
          enableSupervisorPin: true,
          isStockFrozen: false,
        );
        expect(ownerHiddenHpp.canViewHpp, isFalse);

        // 2. show_hpp = true: Supervisor with view_cost sees HPP; Staff without view_cost does NOT
        final spvVisibleHpp = InventoryConversionAccessPolicy(
          activeEmployee: supervisorWithViewCost,
          sodSettings: const InventorySodSettings(
            enabled: true,
            allowOwnerBypass: true,
            stockConversionApprovalRule: true,
            stockConversionReceiveRule: true,
          ),
          conversionSettings: const InventoryConversionSettings(showHpp: true),
          enableSupervisorPin: true,
          isStockFrozen: false,
        );
        expect(spvVisibleHpp.canViewHpp, isTrue);
        expect(spvVisibleHpp.needsSupervisorPinForVoid, isFalse);

        final staffHiddenHpp = InventoryConversionAccessPolicy(
          activeEmployee: staffWithoutViewCost,
          sodSettings: const InventorySodSettings(),
          conversionSettings: const InventoryConversionSettings(showHpp: true),
          enableSupervisorPin: false,
          isStockFrozen: false,
        );
        expect(staffHiddenHpp.canViewHpp, isFalse);

        // 3. Self-approval/receive SoD + Destination outlet guard
        final crossDoc = StockConversionRow(
          id: 'conv-1',
          conversionNumber: 'CNV-001',
          conversionType: 'one_to_one',
          fromOutletId: 'outlet-a',
          toOutletId: 'outlet-b',
          isCrossOutlet: true,
          conversionMode: StockConversionMode.withReceipt.value,
          initiationType: 'push',
          status: StockConversionStatus.waitingReceipt.value,
          requiresApproval: true,
          createdBy: 'u-spv',
          itemsCount: 1,
          canViewHpp: true,
          createdAt: DateTime.now(),
          isOffline: false,
          syncStatus: 'synced',
        );

        expect(spvVisibleHpp.isBlockedBySelfApprovalSod(crossDoc), isTrue);
        expect(spvVisibleHpp.isBlockedBySelfReceiveSod(crossDoc), isTrue);
        expect(spvVisibleHpp.needsSupervisorPinForReceive(crossDoc), isTrue);
        expect(
          spvVisibleHpp.canReceiveAtCurrentOutlet(crossDoc, 'outlet-a'),
          isFalse,
        );
        expect(
          spvVisibleHpp.canReceiveAtCurrentOutlet(crossDoc, 'outlet-b'),
          isTrue,
        );

        // 4. Forced with_receipt for destination without access & cross-outlet completed void guard
        final noAccessDest = DestinationOutletModel.fromApiJson({
          'id': 'outlet-c',
          'name': 'Cabang C',
          'is_stock_frozen': false,
          'has_access': false,
        });
        expect(
          spvVisibleHpp.requiresForcedReceiptForDestination(noAccessDest),
          isTrue,
        );
        expect(
          ownerHiddenHpp.requiresForcedReceiptForDestination(noAccessDest),
          isFalse,
        );

        final completedCrossDoc = StockConversionRow(
          id: 'conv-done',
          conversionNumber: 'CNV-002',
          conversionType: 'one_to_one',
          fromOutletId: 'outlet-a',
          toOutletId: 'outlet-c',
          isCrossOutlet: true,
          conversionMode: StockConversionMode.withReceipt.value,
          initiationType: 'push',
          status: StockConversionStatus.completed.value,
          requiresApproval: false,
          createdBy: 'u-staff',
          itemsCount: 1,
          canViewHpp: false,
          createdAt: DateTime.now(),
          isOffline: false,
          syncStatus: 'synced',
        );
        expect(
          spvVisibleHpp.needsSupervisorPinForVoidConversion(
            completedCrossDoc,
            actorOutletIds: const ['outlet-a'],
          ),
          isTrue,
        );
        expect(
          spvVisibleHpp.canShowVoidActionFor(
            completedCrossDoc,
            actorOutletIds: const ['outlet-a'],
          ),
          isTrue, // enableSupervisorPin=true allows PIN prompt
        );
        expect(
          staffHiddenHpp.canShowVoidActionFor(
            completedCrossDoc,
            actorOutletIds: const ['outlet-a'],
          ),
          isFalse,
        );
      },
    );

    test(
      'Offline fallback creates intra-outlet conversion in Drift v19, enqueues outbox, reserves stock, and blocks cross-outlet offline',
      () async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);

        await settingsService.saveOutletProfile({
          'id': 'outlet-a',
          'name': 'Outlet Pusat',
        });

        final dioClient = DioClient(SecureStorageService());
        dioClient.dio.interceptors.insert(0, _OfflineInterceptor());

        final outboxDao = SyncOutboxDao(db);
        final repo = StockConversionRepository(
          db: db,
          dioClient: dioClient,
          outboxDao: outboxDao,
          settingsService: settingsService,
        );

        // A. Direct mode intra-outlet offline -> Completed + (-source, +target) reservations
        final directRes = await repo.createConversion(
          actorId: 'u-1',
          actorName: 'Kasir A',
          isDraft: false,
          requiresSupervision: false,
          conversionMode: StockConversionMode.direct,
          canViewHpp: true,
          notes: 'Pecah Dus Aqua',
          items: [
            ConversionFormLineItem(
              sourceInventoryItemId: 'item-dus',
              sourceName: 'Aqua Dus',
              sourceCode: 'AQ-DUS',
              sourceUom: 'Dus',
              currentSourceStock: 10,
              sourceAverageCost: 48000,
              targetInventoryItemId: 'item-pcs',
              targetName: 'Aqua 600ml',
              targetCode: 'AQ-PCS',
              targetUom: 'Pcs',
              currentTargetStock: 5,
              sourceQty: 2,
              targetQty: 48,
            ),
          ],
        );

        expect(directRes.success, isTrue);
        expect(directRes.queuedOffline, isTrue);
        expect(
          directRes.detail?.statusEnum,
          StockConversionStatus.completed,
        );

        final reservations = await db.select(db.localStockReservations).get();
        expect(reservations.length, 2);
        expect(
          reservations
              .firstWhere((r) => r.inventoryItemId == 'item-dus')
              .deltaQty,
          -2.0,
        );
        expect(
          reservations
              .firstWhere((r) => r.inventoryItemId == 'item-pcs')
              .deltaQty,
          48.0,
        );

        final outbox = await db.select(db.syncOutbox).get();
        expect(outbox.length, 1);
        expect(outbox.first.operationType, 'stock_conversion.create');

        // B. Cross-outlet while offline MUST fail cleanly without queueing
        final crossOfflineRes = await repo.createConversion(
          actorId: 'u-1',
          actorName: 'Kasir A',
          toOutletId: 'outlet-b',
          toOutletName: 'Cabang B',
          isDraft: false,
          requiresSupervision: false,
          conversionMode: StockConversionMode.withReceipt,
          canViewHpp: false,
          items: [
            ConversionFormLineItem(
              sourceInventoryItemId: 'item-dus',
              sourceName: 'Aqua Dus',
              sourceUom: 'Dus',
              currentSourceStock: 8,
              targetInventoryItemId: 'item-pcs-b',
              targetName: 'Aqua Cabang',
              targetUom: 'Pcs',
              sourceQty: 1,
              targetQty: 24,
            ),
          ],
        );
        expect(crossOfflineRes.success, isFalse);
        expect(crossOfflineRes.message, contains('koneksi internet'));

        // C. With-receipt intra-outlet offline -> waiting_receipt + ONLY (-sourceQty) reservation
        final receiptRes = await repo.createConversion(
          actorId: 'u-1',
          actorName: 'Kasir A',
          isDraft: false,
          requiresSupervision: false,
          conversionMode: StockConversionMode.withReceipt,
          canViewHpp: false,
          items: [
            ConversionFormLineItem(
              sourceInventoryItemId: 'item-dus-2',
              sourceName: 'Susu Dus',
              sourceUom: 'Dus',
              currentSourceStock: 5,
              targetInventoryItemId: 'item-pcs-2',
              targetName: 'Susu Kotak',
              targetUom: 'Pcs',
              sourceQty: 1,
              targetQty: 12,
            ),
          ],
        );
        expect(receiptRes.success, isTrue);
        expect(
          receiptRes.detail?.statusEnum,
          StockConversionStatus.waitingReceipt,
        );
        final allRes = await db.select(db.localStockReservations).get();
        expect(
          allRes.where((r) => r.inventoryItemId == 'item-dus-2').length,
          1,
        );
        expect(
          allRes.where((r) => r.inventoryItemId == 'item-pcs-2'),
          isEmpty,
        );

        // D. A4 PDF generation succeeds for both HPP visible & hidden
        final pdfBytesVisible =
            await StockConversionPdfService.buildBeritaAcaraPdf(
              detail: directRes.detail!,
              canViewHpp: true,
              outletName: 'Outlet Pusat',
            );
        final pdfBytesHidden =
            await StockConversionPdfService.buildBeritaAcaraPdf(
              detail: directRes.detail!,
              canViewHpp: false,
              outletName: 'Outlet Pusat',
            );
        expect(pdfBytesVisible.isNotEmpty, isTrue);
        expect(pdfBytesHidden.isNotEmpty, isTrue);
      },
    );

    test(
      'OneToManyAllocationCalculator enforces PSAK 14 value conservation, yield levels, and salesValue weighting',
      () {
        // Case A: Exact 100% yield rice 25Kg (1 Karung = Rp 300.000 -> 15 Kg [1:25] + 20 Pouch 500gr [1:50])
        final exactTargets = [
          ConversionFormMultiLine(
            inventoryItemId: 't-kg',
            name: 'Beras 1Kg',
            uom: 'Kg',
            qty: 15,
            conversionFactor: 25,
          ),
          ConversionFormMultiLine(
            inventoryItemId: 't-pouch',
            name: 'Beras 500Gr',
            uom: 'Pcs',
            qty: 20,
            conversionFactor: 50,
          ),
        ];
        final exactYield = OneToManyAllocationCalculator.evaluateYield(
          method: StockConversionAllocationMethod.conversionFactor,
          sourceQty: 1.0,
          targets: exactTargets,
        );
        expect(exactYield, isNotNull);
        expect(exactYield!.yieldPercentage, 100.0);
        expect(exactYield.level, SmartYieldLevel.exact);

        final exactAllocs = OneToManyAllocationCalculator.computeAllocations(
          method: StockConversionAllocationMethod.conversionFactor,
          totalSourceCost: 300000,
          targets: exactTargets,
        );
        expect(exactAllocs.length, 2);
        // 15/25 = 0.6 -> 60% = Rp 180.000 (unit Rp 12.000); 20/50 = 0.4 -> 40% = Rp 120.000 (unit Rp 6.000)
        expect(exactAllocs[0].ratio, closeTo(0.6, 0.0001));
        expect(exactAllocs[0].totalCost, closeTo(180000, 0.01));
        expect(exactAllocs[0].unitCost, closeTo(12000, 0.01));
        expect(exactAllocs[1].ratio, closeTo(0.4, 0.0001));
        expect(exactAllocs[1].totalCost, closeTo(120000, 0.01));
        expect(exactAllocs[1].unitCost, closeTo(6000, 0.01));

        // Case B: Under-yield (< 99.5%) and Over-yield (> 100.5%)
        final underYield = OneToManyAllocationCalculator.evaluateYield(
          method: StockConversionAllocationMethod.conversionFactor,
          sourceQty: 1.0,
          targets: [
            ConversionFormMultiLine(
              inventoryItemId: 't-1',
              qty: 20,
              conversionFactor: 25,
            ),
            ConversionFormMultiLine(
              inventoryItemId: 't-2',
              qty: 5,
              conversionFactor: 50,
            ),
          ],
        );
        expect(underYield!.yieldPercentage, 90.0);
        expect(underYield.level, SmartYieldLevel.under);

        final overYield = OneToManyAllocationCalculator.evaluateYield(
          method: StockConversionAllocationMethod.conversionFactor,
          sourceQty: 1.0,
          targets: [
            ConversionFormMultiLine(
              inventoryItemId: 't-1',
              qty: 22,
              conversionFactor: 25,
            ),
            ConversionFormMultiLine(
              inventoryItemId: 't-2',
              qty: 10,
              conversionFactor: 50,
            ),
          ],
        );
        expect(overYield!.yieldPercentage, 108.0);
        expect(overYield.level, SmartYieldLevel.over);

        // Case C: Sales Value PSAK 14 + residual conservation (3 targets dividing 100.000 evenly by odd prices)
        final salesTargets = [
          ConversionFormMultiLine(
            inventoryItemId: 'dada',
            qty: 2,
            sellingPrice: 35000,
          ),
          ConversionFormMultiLine(
            inventoryItemId: 'paha',
            qty: 2,
            sellingPrice: 25000,
          ),
          ConversionFormMultiLine(
            inventoryItemId: 'ceker',
            qty: 1,
            sellingPrice: 15000,
          ),
        ];
        final salesAllocs = OneToManyAllocationCalculator.computeAllocations(
          method: StockConversionAllocationMethod.salesValue,
          totalSourceCost: 100000,
          targets: salesTargets,
        );
        final sumAllocated = salesAllocs.fold<double>(
          0.0,
          (sum, a) => sum + a.totalCost,
        );
        expect(sumAllocated, closeTo(100000.0, 0.0001));
      },
    );

    test(
      'Repository creates offline Many-to-One & One-to-Many conversions in Drift v20 with lines, reservations & PDF',
      () async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(() async => db.close());

        await settingsService.saveOutletProfile({
          'id': 'outlet-a',
          'name': 'Outlet Pusat',
        });

        final dioClient = DioClient(SecureStorageService())
          ..dio.interceptors.insert(0, _OfflineInterceptor());
        final repo = StockConversionRepository(
          db: db,
          dioClient: dioClient,
          outboxDao: SyncOutboxDao(db),
          settingsService: settingsService,
        );

        // Many-to-One Assembly offline
        final m2oRes = await repo.createConversion(
          actorId: 'u-1',
          actorName: 'Kasir A',
          isDraft: false,
          requiresSupervision: false,
          conversionMode: StockConversionMode.direct,
          canViewHpp: true,
          conversionType: StockConversionType.manyToOne,
          sources: [
            ConversionFormMultiLine(
              inventoryItemId: 'sirup',
              name: 'Sirup Marjan',
              uom: 'Btl',
              currentStock: 10,
              averageCost: 20000,
              qty: 2,
            ),
            ConversionFormMultiLine(
              inventoryItemId: 'biskuit',
              name: 'Biskuit Kaleng',
              uom: 'Klg',
              currentStock: 10,
              averageCost: 30000,
              qty: 1,
            ),
          ],
          targets: [
            ConversionFormMultiLine(
              inventoryItemId: 'parcel',
              name: 'Parcel Lebaran',
              uom: 'Paket',
              currentStock: 0,
              qty: 1,
            ),
          ],
        );

        expect(m2oRes.success, isTrue);
        expect(m2oRes.detail, isNotNull);
        expect(m2oRes.detail!.typeEnum, StockConversionType.manyToOne);
        expect(m2oRes.detail!.sourceLines.length, 2);
        expect(m2oRes.detail!.targetLines.length, 1);
        expect(m2oRes.detail!.targetLines.first.totalCost, closeTo(70000, 0.01));

        // One-to-Many Split offline
        final o2mRes = await repo.createConversion(
          actorId: 'u-1',
          actorName: 'Kasir A',
          isDraft: false,
          requiresSupervision: false,
          conversionMode: StockConversionMode.direct,
          canViewHpp: true,
          conversionType: StockConversionType.oneToMany,
          allocationMethod: StockConversionAllocationMethod.conversionFactor,
          sources: [
            ConversionFormMultiLine(
              inventoryItemId: 'beras-25kg',
              name: 'Beras 25Kg',
              uom: 'Sak',
              currentStock: 5,
              averageCost: 300000,
              qty: 1,
            ),
          ],
          targets: [
            ConversionFormMultiLine(
              inventoryItemId: 'beras-1kg',
              name: 'Beras 1Kg',
              uom: 'Kg',
              qty: 15,
              conversionFactor: 25,
            ),
            ConversionFormMultiLine(
              inventoryItemId: 'beras-500g',
              name: 'Beras 500Gr',
              uom: 'Pcs',
              qty: 20,
              conversionFactor: 50,
            ),
          ],
        );

        expect(o2mRes.success, isTrue);
        expect(o2mRes.detail, isNotNull);
        expect(o2mRes.detail!.typeEnum, StockConversionType.oneToMany);
        expect(o2mRes.detail!.sourceLines.length, 1);
        expect(o2mRes.detail!.targetLines.length, 2);
        expect(o2mRes.detail!.header.yieldPercentage, closeTo(100.0, 0.01));

        final lines = await db.select(db.stockConversionLines).get();
        expect(lines.length, 6); // 3 for M2O + 3 for O2M

        final pdfO2m = await StockConversionPdfService.buildBeritaAcaraPdf(
          detail: o2mRes.detail!,
          canViewHpp: true,
          outletName: 'Outlet Pusat',
        );
        expect(pdfO2m.isNotEmpty, isTrue);
      },
    );

    test(
      'Pull stock conversion request policy enforces pull-aware SoD, Drift v26 columns, and Picking List PDF',
      () async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        addTearDown(db.close);

        final convCols = await db.customSelect('PRAGMA table_info(stock_conversions)').get();
        expect(convCols.map((r) => r.read<String>('name')).toSet(), contains('initiation_type'));
        final ciCols = await db.customSelect('PRAGMA table_info(stock_conversion_items)').get();
        expect(
          ciCols.map((r) => r.read<String>('name')).toSet(),
          containsAll(['requested_source_qty', 'requested_target_qty', 'fulfillment_note']),
        );
        final clCols = await db.customSelect('PRAGMA table_info(stock_conversion_lines)').get();
        expect(
          clCols.map((r) => r.read<String>('name')).toSet(),
          containsAll(['qty_requested', 'fulfillment_note']),
        );

        final requester = {
          'id': 'u-toko',
          'name': 'Toko',
          'is_root_user': false,
          'permissions': [
            InventoryConversionPermissions.view,
            InventoryConversionPermissions.create,
            InventoryConversionPermissions.update,
            InventoryConversionPermissions.receive,
          ],
        };
        final policy = InventoryConversionAccessPolicy(
          activeEmployee: requester,
          sodSettings: const InventorySodSettings(
            enabled: true,
            allowOwnerBypass: false,
            stockConversionApprovalRule: true,
            stockConversionReceiveRule: true,
          ),
          conversionSettings: const InventoryConversionSettings(
            workflowMode: 'with_receipt',
            allowCrossOutlet: true,
            allowStockRequest: true,
            allowPartialFulfillment: true,
            showHpp: true,
          ),
          enableSupervisorPin: true,
          isStockFrozen: false,
        );

        final waitingPull = StockConversionRow(
          id: 'conv-pull-1',
          conversionNumber: 'CNV-REQ-001',
          conversionType: 'one_to_one',
          fromOutletId: 'out-gudang',
          toOutletId: 'out-toko',
          isCrossOutlet: true,
          conversionMode: 'with_receipt',
          initiationType: 'pull',
          status: StockConversionStatus.waitingReceipt.value,
          requiresApproval: true,
          createdBy: 'u-toko',
          approvedBy: 'u-gudang',
          itemsCount: 1,
          canViewHpp: true,
          createdAt: DateTime.now(),
          isOffline: false,
          syncStatus: 'synced',
        );

        // Requester MAY receive pull conversion; approver cannot
        expect(policy.isBlockedBySelfReceiveSod(waitingPull), isFalse);
        expect(
          policy.canAdjustFulfillment(
            waitingPull.copyWith(status: StockConversionStatus.requested.value),
          ),
          isTrue,
        );
        final pickingPdf = await StockConversionPdfService.buildBeritaAcaraPdf(
          detail: StockConversionWithItems(
            header: waitingPull.copyWith(status: StockConversionStatus.requested.value),
            items: const [],
          ),
          canViewHpp: true,
          outletName: 'Gudang Pusat',
        );
        expect(pickingPdf.isNotEmpty, isTrue);
      },
    );
  });
}
