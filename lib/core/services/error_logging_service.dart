import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:uuid/uuid.dart';
import 'package:sollu_pos_client/core/config/app_config.dart';
import 'package:sollu_pos_client/core/network/api_endpoints.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/services/local_error_log_service.dart';
import 'package:sollu_pos_client/core/services/secure_storage_service.dart';

class ErrorLoggingService {
  final DioClient _dioClient;
  final SecureStorageService? _secureStorage;
  final LocalErrorLogService _localLogger;

  ErrorLoggingService(
    this._dioClient, {
    SecureStorageService? storage,
    LocalErrorLogService? localLogger,
  }) : _secureStorage = storage,
       _localLogger = localLogger ?? LocalErrorLogService();

  /// Membersihkan file log error lokal yang melewati masa retensi.
  Future<int> cleanupOldLocalLogs() => _localLogger.cleanupOldLogs();

  /// Mencatat log error ke file lokal dan mengirimnya ke backend `/v1/pos/logs/error`
  /// (diteruskan ke Discord pada production).
  /// Mengembalikan `true` jika berhasil terkirim ke backend (`2xx`), atau `false` jika dilewati/gagal.
  Future<bool> logError(
    dynamic exception,
    StackTrace? stackTrace, {
    Map<String, dynamic>? extraContext,
    bool? releaseModeOverride,
    bool forceSend = false,
  }) async {
    final isRelease = releaseModeOverride ?? kReleaseMode;

    // Only forward/persist production logs when running in release mode,
    // unless explicitly requested via Developer Mode manual diagnostics.
    if (!isRelease && !forceSend) {
      debugPrint(
        'ErrorLoggingService: Not in release mode, ignoring error log.',
      );
      debugPrint('Exception: $exception');
      if (stackTrace != null) {
        debugPrint('StackTrace: $stackTrace');
      }
      return false;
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

    // Tulis ke log lokal terlebih dahulu agar tetap tercatat saat offline / belum pairing
    try {
      await _localLogger.writeError(
        exception: exception ?? 'Unknown error',
        stackTrace: stackTrace,
        appVersion: appVersionString,
        deviceInfo: deviceData,
        extraContext: extraContext,
      );
    } catch (e) {
      debugPrint('Failed to write local error log: $e');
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

      if (extraContext != null && extraContext.isNotEmpty) {
        deviceData.addAll(extraContext);
      }

      final traceId = _resolveTraceId(exception, extraContext);

      final payload = {
        'error': exception.toString(),
        'stack_trace': stackTrace?.toString(),
        'device_info': deviceData,
        'app_version': appVersionString,
        'trace_id': traceId,
      };

      final response = await _dioClient.dio.post<dynamic>(
        ApiEndpoints.logsError,
        data: payload,
        options: Options(headers: {'X-Trace-Id': traceId}),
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

  String _resolveTraceId(
    dynamic exception,
    Map<String, dynamic>? extraContext,
  ) {
    final contextTrace = extraContext?['trace_id']?.toString();
    if (contextTrace != null && contextTrace.isNotEmpty) {
      return contextTrace;
    }

    if (exception is DioException) {
      final responseTrace = exception.response?.headers.value('x-trace-id');
      if (responseTrace != null && responseTrace.isNotEmpty) {
        return responseTrace;
      }
      final requestTrace =
          exception.requestOptions.headers['X-Trace-Id']?.toString();
      if (requestTrace != null && requestTrace.isNotEmpty) {
        return requestTrace;
      }
    }

    return const Uuid().v4();
  }
}
