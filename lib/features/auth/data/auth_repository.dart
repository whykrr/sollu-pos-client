import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/services/device_info_service.dart';
import '../../../core/services/secure_storage_service.dart';

import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/database/app_database.dart';

enum DeviceAuthCheckResult {
  valid,
  unpaired,
  unreachable,
}

class OpenShiftUnpairException implements Exception {
  final String message;
  final String? shiftId;
  final String? shiftNumber;

  OpenShiftUnpairException(
    this.message, {
    this.shiftId,
    this.shiftNumber,
  });

  @override
  String toString() => message;
}

class UnpairNetworkException implements Exception {
  final String message;

  UnpairNetworkException(this.message);

  @override
  String toString() => message;
}

class AuthRepository {
  static const String needsWipeOnRepairKey = 'auth_needs_wipe_on_repair';

  final DioClient _dioClient;
  final DeviceInfoService _deviceInfoService;
  final SecureStorageService _secureStorage;
  final AppDatabase _database;
  final SharedPreferences? _prefs;

  AuthRepository(
    this._dioClient,
    this._deviceInfoService,
    this._secureStorage,
    this._database, [
    this._prefs,
  ]);

  bool get needsWipeOnRepair => _prefs?.getBool(needsWipeOnRepairKey) ?? false;

  Future<void> markNeedsWipeOnRepair(bool value) async {
    if (_prefs == null) return;
    if (value) {
      await _prefs.setBool(needsWipeOnRepairKey, true);
    } else {
      await _prefs.remove(needsWipeOnRepairKey);
    }
  }

  /// Hapus seluruh data operasional & cache outlet lokal (database Drift,
  /// outlet_profile, outlet_settings, last_sync_at, outlet_logo.png)
  /// sambil mempertahankan konfigurasi hardware lokal (printer & preferensi UI).
  Future<void> wipeOperationalDataForRepair({
    Future<Directory> Function()? getDocumentsDir,
  }) async {
    try {
      await _database.clearAllData();
    } catch (_) {}

    if (_prefs != null) {
      await _prefs.remove('outlet_profile');
      await _prefs.remove('outlet_settings');
      await _prefs.remove('last_sync_at');
      await _prefs.remove('last_synced_at');
    }

    try {
      final docsDir =
          await (getDocumentsDir ?? getApplicationDocumentsDirectory)();
      final logoFile = File(p.join(docsDir.path, 'outlet_logo.png'));
      if (await logoFile.exists()) {
        await logoFile.delete();
      }
    } catch (_) {}
  }

  /// Pair device using OTP
  Future<bool> connectDevice(String otp) async {
    try {
      _deviceInfoService.clearRuntimeCache();
      final deviceUuid = await _deviceInfoService.getOrCreateDeviceUuid();
      final hardwareSignature = await _deviceInfoService
          .getOrCreateHardwareSignature();
      final appVersion = await _deviceInfoService.getAppVersion();
      final platformType = _deviceInfoService.getPlatformType();

      final response = await _dioClient.dio.post(
        ApiEndpoints.deviceConnect,
        data: {
          'otp': otp,
          'device_uuid': deviceUuid,
          'hardware_fingerprint': hardwareSignature,
          'app_version': appVersion,
          'platform_type': platformType,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data['data'];
        if (data != null && data['token'] != null) {
          // Save the token & authenticated outlet device identity returned by server
          await _secureStorage.saveToken(data['token'].toString());
          await _secureStorage.saveLastAuthVerifiedAt(DateTime.now());
          final device = data['device'];
          if (device is Map && device['id'] != null) {
            await _secureStorage.saveOutletDeviceInfo(
              id: device['id'].toString(),
              name: (device['name'] ?? device['device_name'])?.toString(),
            );
          }
          return true;
        }
      }
      return false;
    } on DioException catch (e) {
      throw Exception(
        'Failed to connect device: ${e.response?.data['message'] ?? e.message}',
      );
    } catch (e) {
      throw Exception('An unexpected error occurred: $e');
    }
  }

  /// Verify local hardware binding and server device status on startup without
  /// misinterpreting transient network errors or server restarts as unpair revocations.
  Future<DeviceAuthCheckResult> verifyStartupAuth() async {
    final integrity = await _deviceInfoService.verifyLocalDeviceIntegrity();
    if (integrity != DeviceIntegrityResult.valid) {
      return DeviceAuthCheckResult.unpaired;
    }

    try {
      final appVersion = await _deviceInfoService.getAppVersion();
      final platformType = _deviceInfoService.getPlatformType();

      final response = await _dioClient.dio.get(
        ApiEndpoints.deviceStatus,
        queryParameters: {
          'app_version': appVersion,
          'platform_type': platformType,
        },
      );
      if (response.statusCode == 200) {
        await _secureStorage.saveLastAuthVerifiedAt(DateTime.now());
        return DeviceAuthCheckResult.valid;
      }
      return DeviceAuthCheckResult.unreachable;
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode;
      final data = e.response?.data;
      final errorCode = data is Map ? data['error_code']?.toString() : null;
      if (statusCode == 401 ||
          errorCode == 'DEVICE_UNPAIRED' ||
          errorCode == 'DEVICE_FINGERPRINT_MISMATCH' ||
          errorCode == 'DEVICE_TOKEN_INVALID' ||
          errorCode == 'DEVICE_HEADERS_MISSING') {
        return DeviceAuthCheckResult.unpaired;
      }
      // Network timeout, DNS failure, 5xx, or offline boot: preserve local session & data
      return DeviceAuthCheckResult.unreachable;
    } catch (_) {
      return DeviceAuthCheckResult.unreachable;
    }
  }

  /// Lightweight background verification when returning online, skipped if verified recently.
  Future<DeviceAuthCheckResult> verifyOnlineStatusIfStale({
    Duration minInterval = const Duration(minutes: 5),
  }) async {
    final lastVerified = await _secureStorage.getLastAuthVerifiedAt();
    if (lastVerified != null &&
        DateTime.now().toUtc().difference(lastVerified.toUtc()) < minInterval) {
      return DeviceAuthCheckResult.valid;
    }
    return verifyStartupAuth();
  }

  /// Check if the device is currently online, connected, and valid
  Future<bool> checkDeviceStatus() async {
    return (await verifyStartupAuth()) == DeviceAuthCheckResult.valid;
  }

  /// Disconnect/Logout device.
  /// When [clearDatabase] is false (e.g. remote unpair while offline shift/ops may still exist),
  /// only the revoked auth token is cleared so local SQLite state & device identity survive for recovery.
  Future<void> disconnect({
    bool clearDatabase = true,
    Future<Directory> Function()? getDocumentsDir,
  }) async {
    if (clearDatabase) {
      await _secureStorage.clearAll();
      await wipeOperationalDataForRepair(getDocumentsDir: getDocumentsDir);
      return;
    }

    await _secureStorage.deleteToken();
  }

  /// Hapus paksa seluruh data lokal (Developer Mode Force Reset) tanpa
  /// memeriksa shift aktif, antrean outbox, atau memanggil API server.
  Future<void> forceResetAllLocalData({
    Future<Directory> Function()? getDocumentsDir,
  }) async {
    try {
      await _database.clearAllData();
    } catch (_) {}

    try {
      await _secureStorage.clearAll();
    } catch (_) {}

    if (_prefs != null) {
      await _prefs.clear();
    }

    try {
      final docsDir = await (getDocumentsDir ?? getApplicationDocumentsDirectory)();
      final logoFile = File(p.join(docsDir.path, 'outlet_logo.png'));
      if (await logoFile.exists()) {
        await logoFile.delete();
      }
    } catch (_) {}
  }

  /// Unpair device from server (optional [userId] for audit if authorized)
  Future<bool> unpairDevice({String? userId}) async {
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.deviceUnpair,
        data: userId != null
            ? {
                'user_id': userId,
              }
            : null,
      );

      if (response.statusCode == 200) {
        await markNeedsWipeOnRepair(false);
        await disconnect(clearDatabase: true);
        return true;
      }

      final data = response.data;
      final errorMsg = (data is Map ? data['message']?.toString() : null) ??
          'Gagal memutuskan sambungan perangkat (status ${response.statusCode}).';
      throw Exception(errorMsg);
    } on DioException catch (e) {
      final data = e.response?.data;
      final errorCode = data is Map ? data['error_code']?.toString() : null;
      final errorMsg =
          (data is Map ? data['message']?.toString() : null) ??
          e.message ??
          'Gagal memutuskan perangkat.';

      if (e.response?.statusCode == 409 && errorCode == 'OPEN_SHIFT_EXISTS') {
        final payloadData = data is Map && data['data'] is Map
            ? data['data'] as Map
            : null;
        throw OpenShiftUnpairException(
          errorMsg,
          shiftId: payloadData?['shift_id']?.toString(),
          shiftNumber: payloadData?['shift_number']?.toString(),
        );
      }

      final statusCode = e.response?.statusCode;
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.connectionError ||
          e.error is SocketException ||
          (statusCode != null && statusCode >= 500)) {
        throw UnpairNetworkException(
          'Tidak dapat terhubung ke server ($errorMsg).',
        );
      }

      throw Exception(errorMsg);
    } catch (e) {
      if (e is OpenShiftUnpairException || e is UnpairNetworkException) {
        rethrow;
      }
      throw Exception('Terjadi kesalahan: $e');
    }
  }
}
