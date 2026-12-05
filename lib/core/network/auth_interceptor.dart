import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../features/auth/presentation/widgets/outlet_inactive_dialog.dart';
import '../routing/app_router.dart';
import '../services/device_info_service.dart';
import '../services/secure_storage_service.dart';
import 'api_endpoints.dart';

typedef UnauthorizedCallback =
    Future<void> Function(String? message, String? errorCode);

class AuthInterceptor extends Interceptor {
  final SecureStorageService _storage;
  final DeviceInfoService? _deviceInfoService;
  final UnauthorizedCallback? _onUnauthorized;
  bool _isHandlingUnauthorized = false;

  AuthInterceptor(
    this._storage, {
    DeviceInfoService? deviceInfoService,
    UnauthorizedCallback? onUnauthorized,
  }) : _deviceInfoService = deviceInfoService,
       _onUnauthorized = onUnauthorized;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _storage.getToken();
    final deviceUuid = await _storage.getDeviceUuid();
    final hardwareSignature = _deviceInfoService != null
        ? await _deviceInfoService.computeCurrentHardwareSignature()
        : await _storage.getHardwareSignature();

    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    if (deviceUuid != null && deviceUuid.isNotEmpty) {
      options.headers['X-DEVICE-UUID'] = deviceUuid;
    }

    if (hardwareSignature != null && hardwareSignature.isNotEmpty) {
      options.headers['X-HARDWARE-SIGNATURE'] = hardwareSignature;
    }

    super.onRequest(options, handler);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final responseData = err.response?.data;
    final errorCode = responseData is Map
        ? responseData['error_code']?.toString()
        : null;
    final serverMessage = responseData is Map
        ? responseData['message']?.toString()
        : null;

    final isConnectEndpoint = err.requestOptions.path.contains(
      ApiEndpoints.deviceConnect,
    );

    if (err.response?.statusCode == 401 && !isConnectEndpoint) {
      if (!_isHandlingUnauthorized) {
        _isHandlingUnauthorized = true;
        try {
          final reasonMessage = errorCode == 'DEVICE_UNPAIRED'
              ? 'Perangkat ini telah diputus dari outlet oleh manajer.'
              : (serverMessage ??
                    'Sesi autentikasi perangkat tidak valid. Silakan hubungkan ulang.');

          if (_onUnauthorized != null) {
            await _onUnauthorized(reasonMessage, errorCode);
          } else {
            await _storage.deleteToken();
          }
        } finally {
          _isHandlingUnauthorized = false;
        }
      }
    } else if (err.response?.statusCode == 403 &&
        errorCode == 'OUTLET_INACTIVE') {
      final context = rootNavigatorKey.currentContext;
      if (context != null && context.mounted) {
        OutletInactiveDialog.show(context, message: serverMessage);
      }
    } else if (err.response?.statusCode == 402 && errorCode == 'SUBSCRIPTION_EXPIRED') {
      final context = rootNavigatorKey.currentContext;
      if (context != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              serverMessage ??
                  'Masa berlaku langganan toko telah berakhir. Silakan hubungi pemilik usaha.',
            ),
            backgroundColor: Colors.amber.shade900,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }

    super.onError(err, handler);
  }
}
