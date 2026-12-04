import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/widgets/outlet_inactive_dialog.dart';
import '../routing/app_router.dart';
import '../services/secure_storage_service.dart';

class AuthInterceptor extends Interceptor {
  final SecureStorageService _storage;

  AuthInterceptor(this._storage);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _storage.getToken();
    final deviceUuid = await _storage.getDeviceUuid();
    final hardwareSignature = await _storage.getHardwareSignature();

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
    final errorCode = responseData is Map ? responseData['error_code'] : null;
    final serverMessage =
        responseData is Map ? responseData['message'] as String? : null;

    if (err.response?.statusCode == 401) {
      if (errorCode == 'DEVICE_UNPAIRED') {
        // Revoke only the auth token while keeping device UUID and local DB intact
        // so any open shift or unsynced outbox items are preserved on re-pair.
        await _storage.deleteToken();

        // Redirect to login if navigator key is available
        final context = rootNavigatorKey.currentContext;
        if (context != null && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Perangkat ini telah diputus dari outlet oleh manajer.',
              ),
              backgroundColor: Colors.red,
            ),
          );
          context.go('/login');
        }
      }
    } else if (err.response?.statusCode == 403 && errorCode == 'OUTLET_INACTIVE') {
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
