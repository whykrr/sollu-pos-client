import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/providers/connectivity_provider.dart';
import '../../../core/providers/preferences_provider.dart';
import '../../../core/services/device_info_service.dart';
import '../../../core/services/secure_storage_service.dart';
import '../../../core/services/storage_paths_service.dart';
import '../../../core/sync/providers/sync_providers.dart';
import '../../pos/presentation/providers/cart_provider.dart';
import '../../pos/presentation/providers/pos_provider.dart';
import '../../pos/presentation/providers/promo_provider.dart';
import '../../pos/presentation/providers/transaction_provider.dart';
import '../../settings/presentation/providers/outlet_settings_provider.dart';
import '../../settings/presentation/providers/printer_provider.dart';
import '../../shift/presentation/providers/shift_provider.dart';
import '../data/auth_repository.dart';
import '../presentation/providers/auth_provider.dart';

// --- Dependency Providers ---

final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

final deviceInfoServiceProvider = Provider<DeviceInfoService>((ref) {
  final storage = ref.watch(secureStorageProvider);
  return DeviceInfoService(storage);
});

final dioClientProvider = Provider<DioClient>((ref) {
  final storage = ref.watch(secureStorageProvider);
  final deviceInfoService = ref.watch(deviceInfoServiceProvider);
  return DioClient(
    storage,
    deviceInfoService: deviceInfoService,
    onUnauthorized: (message, errorCode) async {
      await ref
          .read(authNotifierProvider.notifier)
          .handleSessionRevoked(message: message, errorCode: errorCode);
    },
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  final deviceInfoService = ref.watch(deviceInfoServiceProvider);
  final secureStorage = ref.watch(secureStorageProvider);
  final database = ref.watch(databaseProvider);
  final prefs = ref.watch(sharedPreferencesProvider);

  return AuthRepository(
    dioClient,
    deviceInfoService,
    secureStorage,
    database,
    prefs,
  );
});

// --- State Management ---

enum AuthState { initial, loading, authenticated, unauthenticated, error }

class LoginFeedback {
  final String message;
  final bool isError;

  const LoginFeedback(this.message, {this.isError = true});
}

class AuthNotifier extends Notifier<AuthState> {
  String? errorMessage;
  String? sessionRevokedMessage;
  bool _loginFeedbackIsError = true;

  @override
  AuthState build() {
    ref.listen<bool>(connectivityProvider, (previous, next) {
      if (previous == false &&
          next == true &&
          state == AuthState.authenticated) {
        unawaited(_verifyOnReconnect());
      }
    });
    _checkInitialAuth();
    return AuthState.initial;
  }

  Future<void> _verifyOnReconnect() async {
    final result = await ref
        .read(authRepositoryProvider)
        .verifyOnlineStatusIfStale();
    if (result == DeviceAuthCheckResult.unpaired) {
      await handleSessionRevoked();
    }
  }

  Future<void> _checkInitialAuth() async {
    // We delay slightly to avoid modifying state during build
    Future.microtask(() async {
      state = AuthState.loading;
      final storage = ref.read(secureStorageProvider);
      final repo = ref.read(authRepositoryProvider);
      final token = await storage.getToken();
      if (token != null && token.isNotEmpty) {
        // Verify local hardware integrity + server device status safely:
        // offline / unreachable server keeps local session & data
        final status = await repo.verifyStartupAuth();
        if (status == DeviceAuthCheckResult.unpaired) {
          await repo.markNeedsWipeOnRepair(true);
          await repo.disconnect(clearDatabase: false);
          _invalidateOperationalProviders();
          state = AuthState.unauthenticated;
        } else {
          state = AuthState.authenticated;
        }
      } else {
        state = AuthState.unauthenticated;
      }
    });
  }

  /// Centralized revocation handler called by AuthInterceptor on any 401.
  /// Marks local operational data to be wiped on next re-pairing.
  Future<void> handleSessionRevoked({
    String? message,
    String? errorCode,
  }) async {
    if (state == AuthState.unauthenticated) return;

    final repo = ref.read(authRepositoryProvider);
    await repo.markNeedsWipeOnRepair(true);
    await repo.disconnect(clearDatabase: false);

    try {
      ref.read(syncEngineProvider).pauseOnAuthRevoked();
    } catch (_) {}

    _invalidateOperationalProviders();

    sessionRevokedMessage =
        message ??
        'Perangkat ini telah diputus atau sesi autentikasi tidak valid.';
    _loginFeedbackIsError = true;
    state = AuthState.unauthenticated;
  }

  String? consumeSessionRevokedMessage() {
    final msg = sessionRevokedMessage;
    sessionRevokedMessage = null;
    return msg;
  }

  LoginFeedback? consumeLoginFeedback() {
    final msg = sessionRevokedMessage;
    if (msg == null || msg.isEmpty) return null;
    sessionRevokedMessage = null;
    final isError = _loginFeedbackIsError;
    _loginFeedbackIsError = true;
    return LoginFeedback(msg, isError: isError);
  }

  Future<void> connectDevice(String otp) async {
    state = AuthState.loading;
    errorMessage = null;
    try {
      final repo = ref.read(authRepositoryProvider);
      final success = await repo.connectDevice(otp);
      if (success) {
        if (repo.needsWipeOnRepair) {
          await repo.wipeOperationalDataForRepair();
          await ref.read(lastSyncProvider.notifier).clearTimestamp();
          await ref.read(syncEngineProvider).resetStateOnUnpair();
          _invalidateOperationalProviders();
          await repo.markNeedsWipeOnRepair(false);
        }

        // Await initial full snapshot sync (catalog + device open shift recovery)
        // before navigating away from login/splash so PosLayout never falsely
        // prompts to open a new shift while data is still arriving.
        try {
          await ref.read(syncEngineProvider).fullResync();
        } catch (_) {}
        state = AuthState.authenticated;
      } else {
        errorMessage = 'Failed to connect. Please try again.';
        state = AuthState.error;
      }
    } catch (e) {
      errorMessage = e.toString();
      state = AuthState.error;
    }
  }

  Future<void> disconnect() async {
    final repo = ref.read(authRepositoryProvider);
    await repo.disconnect();
    await ref.read(lastSyncProvider.notifier).clearTimestamp();
    await ref.read(syncEngineProvider).resetStateOnUnpair();
    _invalidateOperationalProviders();
    state = AuthState.unauthenticated;
  }

  Future<void> unpairDevice({String? userId}) async {
    final previousState = state;
    errorMessage = null;
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.markNeedsWipeOnRepair(true);
      await repo.unpairDevice(userId: userId);
      await ref.read(lastSyncProvider.notifier).clearTimestamp();
      await ref.read(syncEngineProvider).resetStateOnUnpair();
      _invalidateOperationalProviders();
      sessionRevokedMessage = 'Koneksi perangkat berhasil diputuskan.';
      _loginFeedbackIsError = false;
      state = AuthState.unauthenticated;
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      state = previousState;
      rethrow;
    }
  }

  /// Putuskan koneksi secara lokal saat offline / server tidak dapat dihubungi.
  /// Data operasional lokal ditandai untuk dihapus saat penyambungan ulang.
  Future<void> disconnectLocallyForRepair() async {
    errorMessage = null;
    final repo = ref.read(authRepositoryProvider);
    await repo.markNeedsWipeOnRepair(true);
    await repo.disconnect(clearDatabase: false);
    try {
      ref.read(syncEngineProvider).pauseOnAuthRevoked();
    } catch (_) {}
    _invalidateOperationalProviders();
    sessionRevokedMessage =
        'Perangkat diputuskan secara lokal. Data lama akan dibersihkan saat penyambungan ulang.';
    _loginFeedbackIsError = false;
    state = AuthState.unauthenticated;
  }

  void _invalidateOperationalProviders() {
    ref.read(activeEmployeeProvider.notifier).logout();
    ref.read(cartProvider.notifier).clearCart();
    ref.read(appliedDiscountProvider.notifier).clearDiscount();
    ref.read(selectedCustomerProvider.notifier).clearCustomer();

    ref.invalidate(outletProfileProvider);
    ref.invalidate(outletSettingsProvider);
    ref.invalidate(activeShiftProvider);
    ref.invalidate(lastClosedShiftProvider);
    ref.invalidate(shiftSummaryProvider);
    ref.invalidate(posItemsProvider);
    ref.invalidate(productsManagementItemsProvider);
    ref.invalidate(posCategoriesProvider);
    ref.invalidate(activePaymentMethodsProvider);
    ref.invalidate(unsyncedTransactionsCountProvider);
    ref.invalidate(failedTransactionsCountProvider);
    ref.invalidate(currentShiftTransactionsProvider);
    ref.invalidate(allTransactionsProvider);
    ref.invalidate(historyTransactionsProvider);
    ref.invalidate(transactionPaymentMethodsProvider);
    ref.invalidate(paymentMethodSummaryProvider);
  }

  /// Hapus paksa seluruh data lokal (Mode Developer Force Reset)
  /// tanpa menghubungi server dan tanpa blokir shift terbuka.
  Future<void> forceResetAllLocalData() async {
    errorMessage = null;
    final repo = ref.read(authRepositoryProvider);
    await repo.markNeedsWipeOnRepair(false);
    await repo.forceResetAllLocalData();

    await ref.read(lastSyncProvider.notifier).clearTimestamp();
    await ref.read(syncEngineProvider).resetStateOnUnpair();
    await ref.read(selectedPrinterProvider.notifier).removePrinter();
    await ref.read(developerModeProvider.notifier).setEnabled(false);

    _invalidateOperationalProviders();
    ref.invalidate(storagePathsProvider);

    state = AuthState.unauthenticated;
  }
}

final authNotifierProvider = NotifierProvider<AuthNotifier, AuthState>(() {
  return AuthNotifier();
});
