import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../config/app_config.dart';
import '../services/device_info_service.dart';
import '../services/secure_storage_service.dart';
import 'auth_interceptor.dart';

class DioClient {
  late final Dio dio;

  static String get baseUrl => AppConfig.apiBaseUrl;

  DioClient(
    SecureStorageService secureStorage, {
    DeviceInfoService? deviceInfoService,
    UnauthorizedCallback? onUnauthorized,
  }) {
    dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: Duration(seconds: AppConfig.connectTimeoutSeconds),
        receiveTimeout: Duration(seconds: AppConfig.receiveTimeoutSeconds),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    if (kReleaseMode && !AppConfig.allowInsecureHttp) {
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.uri.scheme.toLowerCase() == 'http') {
              handler.reject(
                DioException(
                  requestOptions: options,
                  type: DioExceptionType.badCertificate,
                  error:
                      'Insecure HTTP requests are blocked in release builds. Use HTTPS.',
                ),
              );
              return;
            }
            handler.next(options);
          },
        ),
      );
    }

    dio.interceptors.add(_TraceIdInterceptor());

    dio.interceptors.add(
      AuthInterceptor(
        secureStorage,
        deviceInfoService: deviceInfoService,
        onUnauthorized: onUnauthorized,
      ),
    );

    // Add redacted logging interceptor only in non-release builds
    if (!kReleaseMode && AppConfig.enableLogging) {
      dio.interceptors.add(_RedactingLogInterceptor());
    }
  }
}

class _TraceIdInterceptor extends Interceptor {
  static const Uuid _uuid = Uuid();

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['X-Trace-Id'] ??= _uuid.v4();
    handler.next(options);
  }
}

class _RedactingLogInterceptor extends Interceptor {
  static const _sensitiveHeaders = {
    'authorization',
    'x-hardware-signature',
    'cookie',
    'set-cookie',
  };

  static const _sensitiveBodyKeys = {
    'otp',
    'pin',
    'current_pin',
    'pin_confirmation',
    'password',
    'token',
    'hardware_fingerprint',
  };

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final redactedHeaders = <String, dynamic>{};
    options.headers.forEach((key, value) {
      redactedHeaders[key] = _sensitiveHeaders.contains(key.toLowerCase())
          ? '[REDACTED]'
          : value;
    });
    debugPrint('[DIO REQ] ${options.method} ${options.uri}');
    debugPrint('[DIO HDR] $redactedHeaders');
    if (options.data != null) {
      debugPrint('[DIO BODY] ${_redactData(options.data)}');
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    debugPrint(
      '[DIO RES] ${response.statusCode} ${response.requestOptions.method} ${response.requestOptions.uri}',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint(
      '[DIO ERR] ${err.response?.statusCode} ${err.requestOptions.method} ${err.requestOptions.uri}: ${err.message}',
    );
    handler.next(err);
  }

  dynamic _redactData(dynamic data) {
    if (data is Map) {
      return data.map((key, value) {
        final k = key.toString().toLowerCase();
        if (_sensitiveBodyKeys.contains(k)) {
          return MapEntry(key, '[REDACTED]');
        }
        return MapEntry(key, _redactData(value));
      });
    }
    if (data is List) {
      return data.map(_redactData).toList();
    }
    return data;
  }
}
