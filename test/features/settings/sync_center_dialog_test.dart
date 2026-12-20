import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/sync/engine/sync_engine.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_center_dialog.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';

class _FakeSyncEngine extends Fake implements SyncEngine {
  bool syncNowCalled = false;
  bool fullResyncCalled = false;
  bool retryAllCalled = false;

  @override
  Future<SyncRunResult> syncNow({
    SyncTrigger trigger = SyncTrigger.manual,
    List<String>? entities,
  }) async {
    syncNowCalled = true;
    return const SyncRunResult(success: true);
  }

  @override
  Future<SyncRunResult> fullResync({
    SyncTrigger trigger = SyncTrigger.fullResync,
  }) async {
    fullResyncCalled = true;
    return const SyncRunResult(success: true);
  }

  @override
  Future<SyncRunResult> retryAllFailed() async {
    retryAllCalled = true;
    return const SyncRunResult(success: true);
  }

  @override
  Future<SyncRunResult> retryItem(String keyOrEntityId) async {
    return const SyncRunResult(success: true);
  }
}

class _FixedSyncStatusNotifier extends SyncStatusNotifier {
  final SyncStatusState _initial;

  _FixedSyncStatusNotifier(this._initial);

  @override
  SyncStatusState build() => _initial;
}

void main() {
  testWidgets(
    'SyncCenterDialog uses segmented switcher without TabBarView, hides advanced actions by default, and eliminates technical jargon',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final fakeEngine = _FakeSyncEngine();
      final outboxItem = SyncOutboxEntry(
        sequence: 1,
        idempotencyKey: 'key-1',
        operationType: 'transaction.create',
        entityId: '12345678-90ab-cdef-1234-567890abcdef',
        payloadJson: '{}',
        occurredAt: DateTime(2026, 12, 5, 9, 30),
        status: 'failed',
        attempts: 2,
        lastErrorMessage: 'Koneksi terputus',
        createdAt: DateTime(2026, 12, 5, 9, 30),
      );
      final activityLog = SyncActivityLog(
        id: 1,
        triggerSource: 'reverb',
        status: 'success',
        pushedCount: 2,
        failedCount: 0,
        pulledSummary: 'Delta: 3 produk diperbarui',
        durationMs: 142,
        createdAt: DateTime(2026, 12, 5, 9, 35),
      );

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            syncEngineProvider.overrideWithValue(fakeEngine),
            syncStatusProvider.overrideWith(
              () => _FixedSyncStatusNotifier(
                const SyncStatusState(
                  isOnline: true,
                  isReverbConnected: true,
                  pendingCount: 0,
                  failedCount: 1,
                ),
              ),
            ),
            unsyncedOutboxStreamProvider.overrideWith(
              (ref) => Stream.value([outboxItem]),
            ),
            syncActivityLogsProvider.overrideWith(
              (ref) => Stream.value([activityLog]),
            ),
            syncStateStreamProvider.overrideWith(
              (ref) => Stream.value(null),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(body: SyncCenterDialog()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Anti nested-scroll: no TabBarView or TabBar
      expect(find.byType(TabBarView), findsNothing);
      expect(find.byType(TabBar), findsNothing);

      // Clean primary UI
      expect(find.text('Pusat Sinkronisasi'), findsOneWidget);
      expect(find.text('Terhubung'), findsOneWidget);
      expect(find.text('Menunggu Terkirim: 0'), findsOneWidget);
      expect(find.text('Gagal: 1'), findsOneWidget);
      expect(find.text('Sinkron Sekarang'), findsOneWidget);
      expect(find.text('Coba Ulang Semua'), findsOneWidget);
      expect(find.text('Antrean Data (1)'), findsOneWidget);
      expect(find.text('Riwayat'), findsOneWidget);
      expect(find.text('Transaksi Penjualan'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);

      // Technical jargon must not appear
      expect(find.textContaining('API Online'), findsNothing);
      expect(find.textContaining('Realtime'), findsNothing);
      expect(find.textContaining('Antrean Outbox'), findsNothing);
      expect(find.textContaining('Full Resync Master'), findsNothing);
      expect(find.textContaining('transaction.create'), findsNothing);
      expect(find.textContaining('REVERB'), findsNothing);

      // Advanced disclosure collapsed by default
      expect(find.text('Muat Ulang Semua Data'), findsNothing);
      expect(find.text('Pembaruan Otomatis'), findsNothing);

      // Expand Pengaturan Lanjutan
      await tester.tap(find.text('Pengaturan Lanjutan'));
      await tester.pumpAndSettle();
      expect(find.text('Pembaruan Otomatis'), findsOneWidget);
      expect(find.text('Muat Ulang Semua Data'), findsOneWidget);

      await tester.tap(find.text('Muat Ulang Semua Data'));
      await tester.pumpAndSettle();
      expect(fakeEngine.fullResyncCalled, isTrue);

      // Switch to Riwayat tab via segmented switcher
      await tester.ensureVisible(find.text('Riwayat'));
      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();

      expect(
        find.text('Pembaruan Otomatis • 2 data terkirim'),
        findsOneWidget,
      );
      expect(find.textContaining('142ms'), findsNothing);
      expect(find.textContaining('Push:'), findsNothing);
    },
  );
}
