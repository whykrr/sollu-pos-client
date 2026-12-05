import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/network/api_endpoints.dart';
import 'package:sollu_pos_client/core/network/auth_interceptor.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/services/device_info_service.dart';
import 'package:sollu_pos_client/core/services/secure_storage_service.dart';
import 'package:sollu_pos_client/features/auth/data/auth_repository.dart';

class _FakeHttpClientAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;

  _FakeHttpClientAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SecureStorageService secureStorage;
  late AppDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.testLoad(
      mergeWith: {
        'API_BASE_URL': 'https://api.sollu.test',
        'APP_NAME': 'Sollu POS',
      },
    );
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    secureStorage = SecureStorageService();
  });

  tearDown(() async {
    await db.close();
  });

  group('DeviceInfoService hardware binding', () {
    test('deterministic fallback binds to device UUID instead of timestamp', () async {
      final service = DeviceInfoService(
        secureStorage,
        hardwareDataOverride: () async => '',
      );

      final sig1 = await service.computeCurrentHardwareSignature();
      service.clearRuntimeCache();
      final sig2 = await service.computeCurrentHardwareSignature();

      expect(sig1, equals(sig2));
      expect(sig1, hasLength(64));
    });

    test('verifyLocalDeviceIntegrity detects cloned storage hardware mismatch', () async {
      final originalService = DeviceInfoService(
        secureStorage,
        hardwareDataOverride: () async => 'MACHINE-A-SERIAL',
      );
      await originalService.getOrCreateDeviceUuid();
      await originalService.getOrCreateHardwareSignature();

      expect(
        await originalService.verifyLocalDeviceIntegrity(),
        equals(DeviceIntegrityResult.valid),
      );

      // Simulate storage copied to a different machine
      final clonedService = DeviceInfoService(
        secureStorage,
        hardwareDataOverride: () async => 'MACHINE-B-SERIAL',
      );
      expect(
        await clonedService.verifyLocalDeviceIntegrity(),
        equals(DeviceIntegrityResult.mismatch),
      );
    });

    test('verifyLocalDeviceIntegrity returns missingIdentity when UUID or signature missing', () async {
      final service = DeviceInfoService(
        secureStorage,
        hardwareDataOverride: () async => 'MACHINE-A-SERIAL',
      );
      expect(
        await service.verifyLocalDeviceIntegrity(),
        equals(DeviceIntegrityResult.missingIdentity),
      );
    });
  });

  group('AuthRepository startup & reconnect verification', () {
    test('verifyStartupAuth returns unpaired immediately on local hardware mismatch', () async {
      var networkCalled = false;
      final deviceInfo = DeviceInfoService(
        secureStorage,
        hardwareDataOverride: () async => 'MACHINE-B',
      );
      await secureStorage.saveToken('token-123');
      await secureStorage.saveDeviceUuid('uuid-123');
      await secureStorage.saveHardwareSignature('stale-or-cloned-signature');

      final dioClient = DioClient(secureStorage, deviceInfoService: deviceInfo);
      dioClient.dio.httpClientAdapter = _FakeHttpClientAdapter((_) async {
        networkCalled = true;
        return _jsonResponse({'success': true}, 200);
      });

      final repo = AuthRepository(dioClient, deviceInfo, secureStorage, db, prefs);
      final result = await repo.verifyStartupAuth();

      expect(result, equals(DeviceAuthCheckResult.unpaired));
      expect(networkCalled, isFalse);
    });

    test('verifyStartupAuth returns unpaired on any 401 including fingerprint mismatch', () async {
      final deviceInfo = DeviceInfoService(
        secureStorage,
        hardwareDataOverride: () async => 'MACHINE-A',
      );
      await secureStorage.saveToken('token-123');
      await deviceInfo.getOrCreateDeviceUuid();
      await deviceInfo.getOrCreateHardwareSignature();

      final dioClient = DioClient(secureStorage, deviceInfoService: deviceInfo);
      dioClient.dio.httpClientAdapter = _FakeHttpClientAdapter((_) async {
        return _jsonResponse({
          'success': false,
          'error_code': 'DEVICE_FINGERPRINT_MISMATCH',
          'message': 'Device fingerprint mismatch.',
        }, 401);
      });

      final repo = AuthRepository(dioClient, deviceInfo, secureStorage, db, prefs);
      expect(
        await repo.verifyStartupAuth(),
        equals(DeviceAuthCheckResult.unpaired),
      );
    });

    test('verifyStartupAuth preserves offline session as unreachable on 503', () async {
      final deviceInfo = DeviceInfoService(
        secureStorage,
        hardwareDataOverride: () async => 'MACHINE-A',
      );
      await secureStorage.saveToken('token-123');
      await deviceInfo.getOrCreateDeviceUuid();
      await deviceInfo.getOrCreateHardwareSignature();

      final dioClient = DioClient(secureStorage, deviceInfoService: deviceInfo);
      dioClient.dio.httpClientAdapter = _FakeHttpClientAdapter((_) async {
        return _jsonResponse({'message': 'Service Unavailable'}, 503);
      });

      final repo = AuthRepository(dioClient, deviceInfo, secureStorage, db, prefs);
      expect(
        await repo.verifyStartupAuth(),
        equals(DeviceAuthCheckResult.unreachable),
      );
    });

    test('verifyOnlineStatusIfStale skips server call within cooldown interval', () async {
      var callCount = 0;
      final deviceInfo = DeviceInfoService(
        secureStorage,
        hardwareDataOverride: () async => 'MACHINE-A',
      );
      await secureStorage.saveToken('token-123');
      await deviceInfo.getOrCreateDeviceUuid();
      await deviceInfo.getOrCreateHardwareSignature();
      await secureStorage.saveLastAuthVerifiedAt(DateTime.now());

      final dioClient = DioClient(secureStorage, deviceInfoService: deviceInfo);
      dioClient.dio.httpClientAdapter = _FakeHttpClientAdapter((_) async {
        callCount++;
        return _jsonResponse({'success': true}, 200);
      });

      final repo = AuthRepository(dioClient, deviceInfo, secureStorage, db, prefs);
      final result = await repo.verifyOnlineStatusIfStale(
        minInterval: const Duration(minutes: 5),
      );

      expect(result, equals(DeviceAuthCheckResult.valid));
      expect(callCount, equals(0));
    });
  });

  group('AuthInterceptor single-flight 401 handling', () {
    test('fires onUnauthorized once for concurrent 401 responses and skips connect endpoint', () async {
      var revokedCount = 0;
      final deviceInfo = DeviceInfoService(
        secureStorage,
        hardwareDataOverride: () async => 'MACHINE-A',
      );
      await secureStorage.saveToken('token-123');
      await deviceInfo.getOrCreateDeviceUuid();
      await deviceInfo.getOrCreateHardwareSignature();

      final dio = Dio(BaseOptions(baseUrl: 'https://api.sollu.test'));
      dio.interceptors.add(
        AuthInterceptor(
          secureStorage,
          deviceInfoService: deviceInfo,
          onUnauthorized: (msg, code) async {
            revokedCount++;
            await Future<void>.delayed(const Duration(milliseconds: 20));
          },
        ),
      );
      dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse({
          'error_code': 'DEVICE_TOKEN_INVALID',
          'message': 'Unauthorized device token.',
        }, 401);
      });

      await Future.wait([
        dio.get(ApiEndpoints.deviceStatus).catchError((_) => Response(requestOptions: RequestOptions())),
        dio.get(ApiEndpoints.employees).catchError((_) => Response(requestOptions: RequestOptions())),
        dio.get(ApiEndpoints.syncV2Pull).catchError((_) => Response(requestOptions: RequestOptions())),
      ]);

      expect(revokedCount, equals(1));

      // Connect endpoint 401 should NOT trigger session revocation
      await dio.post(ApiEndpoints.deviceConnect).catchError(
        (_) => Response(requestOptions: RequestOptions()),
      );
      expect(revokedCount, equals(1));
    });
  });
}
