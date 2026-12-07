import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/enums/stock_conversion_enums.dart';
import 'package:sollu_pos_client/core/sync/engine/sync_engine.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/features/inventory_conversion/data/stock_conversion_repository.dart';
import 'package:sollu_pos_client/features/inventory_conversion/domain/stock_conversion_models.dart';
import 'package:sollu_pos_client/features/inventory_conversion/presentation/pages/stock_conversions_screen.dart';
import 'package:sollu_pos_client/features/inventory_conversion/presentation/providers/stock_conversion_providers.dart';
import 'package:sollu_pos_client/features/inventory_conversion/presentation/widgets/conversion_detail_dialog.dart';
import 'package:sollu_pos_client/features/inventory_conversion/presentation/widgets/conversion_form_dialog.dart';
import 'package:sollu_pos_client/features/inventory_conversion/presentation/widgets/conversion_receive_dialog.dart';
import 'package:sollu_pos_client/features/inventory_conversion/presentation/widgets/conversion_template_manager_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

class _FakeSyncEngine extends Fake implements SyncEngine {
  @override
  Future<SyncRunResult> syncNow({
    SyncTrigger trigger = SyncTrigger.manual,
    List<String>? entities,
  }) async => const SyncRunResult(success: true);
}

class _FixedSyncStatusNotifier extends SyncStatusNotifier {
  @override
  SyncStatusState build() => const SyncStatusState(
    isOnline: true,
    isReverbConnected: true,
  );
}

class _FakeStockConversionRepository extends Fake
    implements StockConversionRepository {
  List<DestinationOutletModel> outlets = const [
    DestinationOutletModel(id: 'outlet-b', name: 'Cabang Selatan'),
  ];
  List<ConversionTemplateModel> templates = const [];
  List<StockConversionRow> localConversions = const [];
  StockConversionWithItems? detailResult;

  @override
  String? get currentOutletId => 'outlet-a';

  @override
  Future<({bool allowCrossOutlet, List<DestinationOutletModel> outlets})>
  fetchDestinationOutlets({String? actorId}) async {
    return (allowCrossOutlet: true, outlets: outlets);
  }

  @override
  Future<List<ConversionTemplateModel>> fetchTemplates({
    String? actorId,
    String search = '',
    bool filterByOutlet = true,
    String? toOutletId,
    bool? isActive,
    int limit = 30,
  }) async {
    return templates;
  }

  @override
  Future<RemoteConversionFetchResult> fetchRemoteConversions({
    required StockConversionFilterState filter,
    String? actorId,
    int page = 1,
    int perPage = 25,
  }) async {
    return const RemoteConversionFetchResult(success: true);
  }

  @override
  Future<StockConversionWithItems?> fetchRemoteConversionDetail(
    String conversionId, {
    String? actorId,
  }) async {
    return detailResult;
  }

  @override
  Stream<List<StockConversionRow>> watchLocalConversions() {
    return Stream.value(localConversions);
  }

  @override
  Stream<StockConversionWithItems?> watchConversionDetail(String id) {
    return Stream.value(detailResult);
  }

  @override
  Stream<List<ConvertibleInventoryItem>> watchLocalConvertibleItems({
    bool includeCost = false,
  }) {
    return Stream.value(const []);
  }
}

InventoryConversionAccessPolicy _makePolicy({
  bool canViewHpp = true,
  bool allowCrossOutlet = true,
  String workflowMode = 'direct',
  bool requiresSupervision = false,
}) {
  return InventoryConversionAccessPolicy(
    activeEmployee: {
      'id': 'emp-1',
      'name': 'Kasir Budi',
      'is_root_user': !requiresSupervision,
      'permissions': [
        InventoryConversionPermissions.view,
        InventoryConversionPermissions.create,
        InventoryConversionPermissions.update,
        InventoryConversionPermissions.delete,
        InventoryConversionPermissions.validate,
        InventoryConversionPermissions.receive,
        if (canViewHpp) InventoryConversionPermissions.viewCost,
      ],
    },
    sodSettings: InventorySodSettings(
      enabled: requiresSupervision,
      allowOwnerBypass: true,
      stockConversionApprovalRule: requiresSupervision,
    ),
    conversionSettings: InventoryConversionSettings(
      workflowMode: workflowMode,
      allowCrossOutlet: allowCrossOutlet,
      showHpp: canViewHpp,
    ),
    enableSupervisorPin: requiresSupervision,
    isStockFrozen: false,
  );
}

void main() {
  group('Stock Conversion UI 1:1 Parity with Cloud Web', () {
    testWidgets(
      'ConversionFormDialog Desktop matches Web layout, 0-row empty state, bidirectional template flip, PSAK 14 HPP, and dirty guard',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final fakeRepo = _FakeStockConversionRepository()
          ..templates = const [
            ConversionTemplateModel(
              id: 'tpl-1',
              name: 'Pecah Dus Aqua',
              sourceInventoryItemId: 'item-dus',
              sourceName: 'Aqua Dus',
              sourceCode: 'AQ-DUS',
              sourceUom: 'Dus',
              sourceCurrentStock: 10,
              sourceAverageCost: 48000,
              targetInventoryItemId: 'item-pcs',
              targetName: 'Aqua 600ml',
              targetCode: 'AQ-PCS',
              targetUom: 'Pcs',
              targetCurrentStock: 5,
              targetAverageCost: 2000,
              sourceQty: 1,
              targetQty: 24,
              isBidirectional: true,
            ),
          ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              stockConversionRepositoryProvider.overrideWithValue(fakeRepo),
              inventoryConversionPolicyProvider.overrideWithValue(
                _makePolicy(canViewHpp: true, allowCrossOutlet: true),
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(body: ConversionFormDialog()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Header & Active Flow Banner
        expect(find.text('Buat Konversi Stok'), findsOneWidget);
        expect(find.text('Opsi 1: Langsung Selesai'), findsOneWidget);
        expect(
          find.textContaining('Draf → Terapkan → Selesai', findRichText: true),
          findsOneWidget,
        );

        // 2. Lokasi Konversi Cards
        expect(find.text('Dalam Outlet yang Sama'), findsOneWidget);
        expect(find.text('Lintas Outlet (Ke Cabang Lain)'), findsOneWidget);

        // 3. DisclosureSection starts collapsed
        expect(find.text('Catatan & Info Tambahan'), findsOneWidget);
        expect(find.text('Catatan Dokumen'), findsNothing);
        await tester.tap(find.text('Catatan & Info Tambahan'));
        await tester.pumpAndSettle();
        expect(find.text('Catatan Dokumen'), findsOneWidget);

        // 4. Starts with 0 rows empty state
        expect(
          find.text('Belum ada baris konversi nih. Yuk, tambah baris pertamamu!'),
          findsOneWidget,
        );

        // 5. Add a row -> renders 9-column horizontal table & PSAK 14 summary
        await tester.tap(find.text('Tambah Baris').first);
        await tester.pumpAndSettle();

        expect(find.text('Template (Opsional)'), findsOneWidget);
        expect(find.text('Estimasi HPP Hasil'), findsOneWidget);
        expect(find.text('Simpan Preset'), findsOneWidget);
        expect(
          find.text(
            'Total Nilai Persediaan Keluar = Total Nilai Persediaan Masuk (PSAK 14)',
          ),
          findsOneWidget,
        );

        // 6. Pick bidirectional template -> populates source/target and shows Flip icon
        await tester.tap(find.text('Pilih template...'));
        await tester.pumpAndSettle();
        expect(find.text('Pilih Template Rasio Konversi'), findsOneWidget);
        expect(find.text('Pecah Dus Aqua'), findsOneWidget);

        await tester.tap(find.text('Pecah Dus Aqua'));
        await tester.pumpAndSettle();

        expect(find.text('Aqua Dus'), findsOneWidget);
        expect(find.text('Aqua 600ml'), findsOneWidget);
        expect(find.byIcon(Icons.swap_horiz), findsOneWidget);

        // Flip direction
        await tester.tap(find.byIcon(Icons.swap_horiz));
        await tester.pumpAndSettle();
        // Both still rendered (flipped roles)
        expect(find.text('Aqua 600ml'), findsOneWidget);
        expect(find.text('Aqua Dus'), findsOneWidget);

        // 7. Toggle Lintas Outlet clears rows & demands destination outlet
        await tester.tap(find.text('Lintas Outlet (Ke Cabang Lain)'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Pilih outlet tujuan terlebih dahulu untuk mulai memilih barang.',
          ),
          findsOneWidget,
        );

        // 8. Dirty guard when tapping Batal
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();
        expect(find.text('Buang Perubahan?'), findsOneWidget);
        await tester.tap(find.text('Lanjut Edit'));
        await tester.pumpAndSettle();
        expect(find.text('Buat Konversi Stok'), findsOneWidget);
      },
    );

    testWidgets(
      'ConversionFormDialog hides HPP columns when Dual-Gate canViewHpp is false and adapts to Mobile (< 600px)',
      (tester) async {
        tester.view.physicalSize = const Size(420, 820);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final fakeRepo = _FakeStockConversionRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              stockConversionRepositoryProvider.overrideWithValue(fakeRepo),
              inventoryConversionPolicyProvider.overrideWithValue(
                _makePolicy(
                  canViewHpp: false,
                  allowCrossOutlet: false,
                  workflowMode: 'with_receipt',
                  requiresSupervision: true,
                ),
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(body: ConversionFormDialog()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Opsi 2: Konfirmasi Terima'), findsOneWidget);
        expect(find.text('Ajukan Persetujuan'), findsOneWidget);

        await tester.tap(find.text('Tambah Baris').first);
        await tester.pumpAndSettle();

        // Mobile card view renders #1, no HPP banner
        expect(find.text('#1'), findsOneWidget);
        expect(find.text('Estimasi HPP Hasil'), findsNothing);
        expect(
          find.text(
            'Total Nilai Persediaan Keluar = Total Nilai Persediaan Masuk (PSAK 14)',
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Detail, Receive, Template Manager dialogs and StockConversionsScreen render Web-aligned tables & tabs',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final doc = StockConversionWithItems(
          header: StockConversionRow(
            id: 'conv-1',
            conversionNumber: 'CNV-2026-001',
            fromOutletId: 'outlet-a',
            fromOutletName: 'Outlet Pusat',
            toOutletId: 'outlet-b',
            toOutletName: 'Cabang Selatan',
            isCrossOutlet: true,
            conversionMode: 'with_receipt',
            status: 'waiting_receipt',
            requiresApproval: false,
            creatorName: 'Kasir Budi',
            itemsCount: 1,
            canViewHpp: true,
            createdAt: DateTime(2026, 12, 7, 10, 0),
            isOffline: false,
            syncStatus: 'synced',
          ),
          items: const [
            StockConversionItemRow(
              id: 'item-1',
              stockConversionId: 'conv-1',
              sourceInventoryItemId: 'src-1',
              sourceName: 'Aqua Dus',
              sourceCode: 'AQ-DUS',
              sourceUom: 'Dus',
              sourceQty: 2,
              totalSourceCost: 96000,
              targetInventoryItemId: 'tgt-1',
              targetName: 'Aqua 600ml',
              targetCode: 'AQ-PCS',
              targetUom: 'Pcs',
              targetQty: 48,
              targetUnitCost: 2000,
              qtyReceived: 48,
              qtyDifference: 0,
            ),
          ],
        );

        final fakeRepo = _FakeStockConversionRepository()
          ..detailResult = doc
          ..localConversions = [doc.header];

        // 1. ConversionDetailDialog
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              stockConversionRepositoryProvider.overrideWithValue(fakeRepo),
              inventoryConversionPolicyProvider.overrideWithValue(
                _makePolicy(canViewHpp: true),
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(
                body: ConversionDetailDialog(conversionId: 'conv-1'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Detail Konversi Stok'), findsOneWidget);
        expect(find.text('Daftar Barang Konversi'), findsOneWidget);
        expect(find.text('Total HPP'), findsOneWidget);
        expect(find.text('HPP / Unit'), findsOneWidget);
        expect(find.text('Unduh PDF'), findsOneWidget);

        // 2. ConversionReceiveDialog
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              stockConversionRepositoryProvider.overrideWithValue(fakeRepo),
              inventoryConversionPolicyProvider.overrideWithValue(
                _makePolicy(),
              ),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: ConversionReceiveDialog(conversion: doc),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Konfirmasi Penerimaan Konversi'), findsOneWidget);
        expect(find.text('Alasan Selisih'), findsOneWidget);
        expect(find.text('Pas'), findsOneWidget);
        expect(find.text('Konfirmasi Penerimaan'), findsOneWidget);

        // 3. ConversionTemplateManagerDialog
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              stockConversionRepositoryProvider.overrideWithValue(fakeRepo),
              inventoryConversionPolicyProvider.overrideWithValue(
                _makePolicy(),
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(body: ConversionTemplateManagerDialog()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Template Rasio Konversi'), findsOneWidget);
        expect(find.text('Tambah Template Rasio Baru'), findsOneWidget);
        expect(find.text('Bisa Dibalik (Bidirectional)'), findsOneWidget);
        expect(find.text('Aktif'), findsOneWidget);

        // 4. StockConversionsScreen
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              stockConversionRepositoryProvider.overrideWithValue(fakeRepo),
              inventoryConversionPolicyProvider.overrideWithValue(
                _makePolicy(allowCrossOutlet: true),
              ),
              syncEngineProvider.overrideWithValue(_FakeSyncEngine()),
              syncStatusProvider.overrideWith(_FixedSyncStatusNotifier.new),
            ],
            child: const MaterialApp(home: StockConversionsScreen()),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Konversi Masuk'), findsOneWidget);
        expect(find.text('Konversi Keluar'), findsOneWidget);
        expect(find.text('Outlet / Rute'), findsOneWidget);
        expect(find.text('Tipe'), findsOneWidget);
        expect(find.text('Jumlah Baris'), findsOneWidget);
        expect(find.text('1 Item'), findsOneWidget);
        expect(find.text('Lintas Outlet'), findsOneWidget);
      },
    );
  });
}
