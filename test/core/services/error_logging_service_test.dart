import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/services/error_logging_service.dart';
import 'package:sollu_pos_client/core/services/local_error_log_service.dart';
import 'package:sollu_pos_client/core/services/secure_storage_service.dart';

class _FakeSecureStorage extends Fake implements SecureStorageService {
  String? token;

  _FakeSecureStorage({this.token});

  @override
  Future<String?> getToken() async => token;

  @override
  Future<String?> getDeviceUuid() async => 'dev-uuid';

  @override
  Future<String?> getHardwareSignature() async => 'hw-sig';
}

class _CapturingHttpAdapter implements HttpClientAdapter {
  RequestOptions? lastOptions;
  int statusCodeToReturn;
  bool throwNetworkError;

  _CapturingHttpAdapter({
    this.statusCodeToReturn = 200,
    this.throwNetworkError = false,
  });

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    if (throwNetworkError) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        message: 'No internet',
      );
    }
    return ResponseBody.fromString(
      jsonEncode({'message': 'Error logged successfully.'}),
      statusCodeToReturn,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

void main() {
  setUp(() {
    dotenv.testLoad(
      mergeWith: {
        'API_BASE_URL': 'https://api.sollu.test',
        'APP_VERSION': '1.2.5',
        'BUILD_NUMBER': '12',
        'ENABLE_LOGGING': 'false',
      },
    );
  });

  test('ErrorLoggingService skips sending and returns false when device has no token', () async {
    final storage = _FakeSecureStorage(token: null);
    final dioClient = DioClient(storage);
    final adapter = _CapturingHttpAdapter();
    dioClient.dio.httpClientAdapter = adapter;

    final service = ErrorLoggingService(dioClient, storage: storage);
    final ok = await service.logError(
      'Update failed',
      StackTrace.current,
      extraContext: {'update_stage': 'post_exit_script'},
      releaseModeOverride: true,
    );

    expect(ok, isFalse);
    expect(adapter.lastOptions, isNull);
  });

  test('ErrorLoggingService posts payload with extraContext and returns true on 200', () async {
    final storage = _FakeSecureStorage(token: 'valid-token');
    final dioClient = DioClient(storage);
    final adapter = _CapturingHttpAdapter(statusCodeToReturn: 200);
    dioClient.dio.httpClientAdapter = adapter;

    final service = ErrorLoggingService(dioClient, storage: storage);
    final ok = await service.logError(
      'Update failed',
      StackTrace.fromString('robocopy error 16'),
      extraContext: {'update_stage': 'post_exit_script', 'target_version': '1.3.0'},
      releaseModeOverride: true,
    );

    expect(ok, isTrue);
    expect(adapter.lastOptions, isNotNull);
    expect(adapter.lastOptions!.path, '/v1/pos/logs/error');
    final data = adapter.lastOptions!.data as Map<String, dynamic>;
    expect(data['error'], 'Update failed');
    expect(data['stack_trace'], 'robocopy error 16');
    expect(data['app_version'], '1.2.5 (12)');
    final deviceInfo = data['device_info'] as Map<String, dynamic>;
    expect(deviceInfo['update_stage'], 'post_exit_script');
    expect(deviceInfo['target_version'], '1.3.0');
  });

  test('ErrorLoggingService returns false when network error occurs', () async {
    final storage = _FakeSecureStorage(token: 'valid-token');
    final dioClient = DioClient(storage);
    final adapter = _CapturingHttpAdapter(throwNetworkError: true);
    dioClient.dio.httpClientAdapter = adapter;

    final service = ErrorLoggingService(dioClient, storage: storage);
    final ok = await service.logError(
      'Update failed',
      null,
      releaseModeOverride: true,
    );

    expect(ok, isFalse);
  });

  test('ErrorLoggingService writes local log in release mode even when unpaired or offline', () async {
    final tempDir = await Directory.systemTemp.createTemp('sollu_err_svc_');
    try {
      final storage = _FakeSecureStorage(token: null);
      final dioClient = DioClient(storage);
      final localLogger = LocalErrorLogService(
        getSupportDir: () async => tempDir,
        now: () => DateTime(2026, 12, 5, 16, 0),
      );

      final service = ErrorLoggingService(
        dioClient,
        storage: storage,
        localLogger: localLogger,
      );
      final ok = await service.logError(
        'Offline crash',
        StackTrace.fromString('#0 main (main.dart:10)'),
        extraContext: {'screen': 'pos'},
        releaseModeOverride: true,
      );

      expect(ok, isFalse);
      final logFile = File(p.join(tempDir.path, 'logs', 'error-2026-12-05.log'));
      expect(await logFile.exists(), isTrue);
      final content = await logFile.readAsString();
      expect(content, contains('Offline crash'));
      expect(content, contains('#0 main (main.dart:10)'));
      expect(content, contains('"screen":"pos"'));
    } finally {
      await tempDir.delete(recursive: true);
    }
  });

  test('ErrorLoggingService does not write local log when not in release mode', () async {
    final tempDir = await Directory.systemTemp.createTemp('sollu_err_dbg_');
    try {
      final storage = _FakeSecureStorage(token: 'valid-token');
      final dioClient = DioClient(storage);
      final localLogger = LocalErrorLogService(
        getSupportDir: () async => tempDir,
        now: () => DateTime(2026, 12, 5, 16, 0),
      );

      final service = ErrorLoggingService(
        dioClient,
        storage: storage,
        localLogger: localLogger,
      );
      final ok = await service.logError(
        'Debug error',
        null,
        releaseModeOverride: false,
      );

      expect(ok, isFalse);
      final logFile = File(p.join(tempDir.path, 'logs', 'error-2026-12-05.log'));
      expect(await logFile.exists(), isFalse);
    } finally {
      await tempDir.delete(recursive: true);
    }
  });
}
