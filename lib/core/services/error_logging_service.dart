import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sollu_pos_client/core/config/app_config.dart';
import 'package:sollu_pos_client/core/network/api_endpoints.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/services/secure_storage_service.dart';

class ErrorLoggingService {
  final DioClient _dioClient;
  final SecureStorageService? _secureStorage;

  ErrorLoggingService(this._dioClient, {SecureStorageService? storage})
    : _secureStorage = storage;

  /// Mengirim log error ke backend `/v1/pos/logs/error` (diteruskan ke Discord pada production).
  /// Mengembalikan `true` jika berhasil terkirim (`2xx`), atau `false` jika dilewati/gagal.
  Future<bool> logError(
    dynamic exception,
    StackTrace? stackTrace, {
    Map<String, dynamic>? extraContext,
    bool? releaseModeOverride,
  }) async {
    final isRelease = releaseModeOverride ?? kReleaseMode;

    // Only forward logs to Discord if running in release mode
    if (!isRelease) {
      debugPrint(
        'ErrorLoggingService: Not in release mode, ignoring error log.',
      );
      debugPrint('Exception: $exception');
      if (stackTrace != null) {
        debugPrint('StackTrace: $stackTrace');
      }
      return false;
    }

    try {
      if (_secureStorage != null) {
        final token = await _secureStorage.getToken();
        if (token == null || token.isEmpty) {
          debugPrint(
            'ErrorLoggingService: Device belum memiliki token pairing, tunda pengiriman log.',
          );
          return false;
        }
      }

      String appVersionString =
          '${AppConfig.appVersion} (${AppConfig.buildNumber})';
      try {
        final packageInfo = await PackageInfo.fromPlatform();
        if (packageInfo.version.isNotEmpty) {
          appVersionString =
              '${packageInfo.version} (${packageInfo.buildNumber})';
        }
      } catch (_) {}

      final deviceData = await _collectDeviceData();
      if (extraContext != null && extraContext.isNotEmpty) {
        deviceData.addAll(extraContext);
      }

      final payload = {
        'error': exception.toString(),
        'stack_trace': stackTrace?.toString(),
        'device_info': deviceData,
        'app_version': appVersionString,
      };

      final response = await _dioClient.dio.post<dynamic>(
        ApiEndpoints.logsError,
        data: payload,
      );
      final statusCode = response.statusCode ?? 0;
      return statusCode >= 200 && statusCode < 300;
    } catch (e) {
      // Failed to send error log, avoid infinite loop
      debugPrint('Failed to send error log to backend: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>> _collectDeviceData() async {
    final deviceInfo = DeviceInfoPlugin();
    final Map<String, dynamic> deviceData = {
      'platform': Platform.operatingSystem,
    };

    try {
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        deviceData.addAll({
          'model': androidInfo.model,
          'brand': androidInfo.brand,
          'device': androidInfo.device,
          'version': androidInfo.version.release,
          'sdk': androidInfo.version.sdkInt,
        });
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        deviceData.addAll({
          'model': iosInfo.model,
          'name': iosInfo.name,
          'systemName': iosInfo.systemName,
          'systemVersion': iosInfo.systemVersion,
        });
      } else if (Platform.isWindows) {
        final windowsInfo = await deviceInfo.windowsInfo;
        deviceData.addAll({
          'computerName': windowsInfo.computerName,
          'productName': windowsInfo.productName,
          'displayVersion': windowsInfo.displayVersion,
          'buildNumber': windowsInfo.buildNumber,
          'numberOfCores': windowsInfo.numberOfCores,
          'systemMemoryInMegabytes': windowsInfo.systemMemoryInMegabytes,
        });
      } else if (Platform.isMacOS) {
        final macInfo = await deviceInfo.macOsInfo;
        deviceData.addAll({
          'computerName': macInfo.computerName,
          'model': macInfo.model,
          'osRelease': macInfo.osRelease,
        });
      }
    } catch (e) {
      deviceData['device_info_error'] = e.toString();
    }

    return deviceData;
  }
}
