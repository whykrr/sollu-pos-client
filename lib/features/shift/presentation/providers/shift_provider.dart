import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/providers/preferences_provider.dart';
import '../../../../core/sync/models/sync_models.dart';
import '../../../../core/sync/providers/sync_providers.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../settings/presentation/providers/outlet_settings_provider.dart';
import '../../data/shift_repository.dart';

final shiftRepositoryProvider = Provider<ShiftRepository>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  final database = ref.watch(databaseProvider);
  final outletSettingsService = ref.watch(outletSettingsServiceProvider);
  final outboxDao = ref.watch(syncOutboxDaoProvider);
  final secureStorage = ref.watch(secureStorageProvider);
  return ShiftRepository(
    dioClient,
    database,
    outletSettingsService,
    outboxDao,
    () => unawaited(
      ref.read(syncEngineProvider).schedulePush(trigger: SyncTrigger.shift),
    ),
    secureStorage,
  );
});

/// StreamProvider untuk memantau shift aktif di UI secara live
final activeShiftProvider = StreamProvider<Shift?>((ref) {
  final repository = ref.watch(shiftRepositoryProvider);
  return repository.watchActiveShift();
});

/// Provider shift terakhir yang sudah ditutup (carry-over saldo kas ditahan)
final lastClosedShiftProvider = FutureProvider.autoDispose<Shift?>((ref) async {
  try {
    final repository = ref.watch(shiftRepositoryProvider);
    final outletId = ref.watch(currentOutletIdProvider);
    return await repository.getLastClosedShift(outletId: outletId);
  } catch (_) {
    return null;
  }
});

/// Provider ringkasan finansial shift (autoDispose agar selalu segar saat dialog dibuka)
final shiftSummaryProvider =
    FutureProvider.autoDispose.family<ShiftSummary, String>((
  ref,
  shiftId,
) async {
  final repository = ref.watch(shiftRepositoryProvider);
  return await repository.calculateShiftSummary(shiftId);
});

/// Provider untuk resolve nama kasir dari userId (UUID) ke nama karyawan
final cashierNameProvider = FutureProvider.family<String, String>((
  ref,
  userId,
) async {
  final database = ref.watch(databaseProvider);
  final employee = await (database.select(
    database.employees,
  )..where((e) => e.id.equals(userId))).getSingleOrNull();
  return employee?.name ?? 'Kasir';
});
