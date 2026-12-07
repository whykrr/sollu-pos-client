import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

class _RecordingAdapter implements HttpClientAdapter {
  int requestCount = 0;
  String? lastRequestUri;
  List<int> responseBytes;

  _RecordingAdapter(this.responseBytes);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestCount++;
    lastRequestUri = options.uri.toString();
    return ResponseBody.fromBytes(
      responseBytes,
      200,
      headers: {
        Headers.contentTypeHeader: ['image/png'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _StubDioClient implements DioClient {
  @override
  final Dio dio;

  _StubDioClient(this.dio);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OutletSettingsService & enableSupervisorPinProvider', () {
    test('defaults enable_supervisor_pin to false when absent', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = OutletSettingsService(prefs);

      await service.syncSettingsPayload(data: {
        'settings': {
          'tax_percentage': 10.0,
        },
      });

      expect(service.isSupervisorPinEnabled(), false);

      final container = ProviderContainer(
        overrides: [
          outletSettingsServiceProvider.overrideWithValue(service),
        ],
      );

      expect(container.read(enableSupervisorPinProvider), false);
    });

    test('stores and reads enable_supervisor_pin when true in payload', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = OutletSettingsService(prefs);

      await service.syncSettingsPayload(data: {
        'settings': {
          'enable_supervisor_pin': true,
          'tax_percentage': 10.0,
        },
      });

      expect(service.isSupervisorPinEnabled(), true);

      final container = ProviderContainer(
        overrides: [
          outletSettingsServiceProvider.overrideWithValue(service),
        ],
      );

      expect(container.read(enableSupervisorPinProvider), true);
    });
  });

  group('OutletSettingsService allowSellNegativeStock Tests', () {
    test('allowSellNegativeStock returns correct boolean from unified key in outlet_settings list', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = OutletSettingsService(prefs);

      final payload = {
        'settings': {},
        'outlet_settings': [
          {'key': 'allow_sell_negative_stock', 'value': false},
        ],
        'outlet': {'id': 'outlet-1', 'name': 'Outlet Test'},
      };

      await service.syncSettingsPayload(data: payload);

      expect(service.allowSellNegativeStock, false);
      expect(service.allowNegativeStock, false);

      final container = ProviderContainer(
        overrides: [
          outletSettingsServiceProvider.overrideWithValue(service),
        ],
      );
      expect(container.read(allowNegativeStockProvider), false);
      expect(container.read(allowSellNegativeStockProvider), false);
    });

    test('allowSellNegativeStock returns correct boolean from structured settings', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = OutletSettingsService(prefs);

      final payload = {
        'settings': {
          'allow_sell_negative_stock': false,
        },
        'outlet_settings': [],
        'outlet': {'id': 'outlet-1'},
      };

      await service.syncSettingsPayload(data: payload);

      expect(service.allowSellNegativeStock, false);
      expect(service.allowNegativeStock, false);
    });

    test('allowSellNegativeStock falls back safely when key is not present (defaults to true)', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = OutletSettingsService(prefs);

      expect(service.allowSellNegativeStock, true);
      expect(service.allowNegativeStock, true);

      final payload = {
        'settings': {
          'tax_percentage': 11.0,
        },
        'outlet_settings': [],
        'outlet': {'id': 'outlet-1'},
      };

      await service.syncSettingsPayload(data: payload);

      expect(service.allowSellNegativeStock, true);
      expect(service.allowNegativeStock, true);

      final container = ProviderContainer(
        overrides: [
          outletSettingsServiceProvider.overrideWithValue(service),
        ],
      );
      expect(container.read(allowNegativeStockProvider), true);
      expect(container.read(allowSellNegativeStockProvider), true);
    });

    test('clears stale customHeaderTitle, socialMediaInfo, and wifiInfo when server sets them to null or empty', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = OutletSettingsService(prefs);

      await service.syncSettingsPayload(data: {
        'settings': {
          'receipt': {
            'custom_header_title': 'Header Custom Lama',
            'social_media_info': '@tokolama',
            'wifi_info': 'WiFiLama',
          },
        },
        'outlet': {'id': 'outlet-1', 'name': 'Outlet Resmi'},
      });

      expect(
        service.getOutletSettings()?['customHeaderTitle'],
        equals('Header Custom Lama'),
      );

      // Admin mengosongkan custom_header_title, social_media_info, dan wifi_info di portal web
      await service.syncSettingsPayload(data: {
        'settings': {
          'receipt': {
            'custom_header_title': null,
            'social_media_info': '',
            'wifi_info': null,
          },
        },
        'outlet': {'id': 'outlet-1', 'name': 'Outlet Resmi'},
      });

      final updated = service.getOutletSettings();
      expect(updated?['customHeaderTitle'], isNull);
      expect(updated?['socialMediaInfo'], isNull);
      expect(updated?['wifiInfo'], isNull);
    });
  });

  group('OutletSettingsService logo sync & cache lifecycle', () {
    test('downloads logo on new URL, skips redundant download when unchanged, and deletes file when cleared to null', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = OutletSettingsService(prefs);

      final tempDir = await Directory.systemTemp.createTemp('sollu_logo_sync_test');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final adapter = _RecordingAdapter(utf8.encode('fake-png-v1'));
      final dio = Dio(BaseOptions(baseUrl: 'http://api.sollu.test'))
        ..httpClientAdapter = adapter;
      final dioClient = _StubDioClient(dio);

      // 1. Initial sync with outlet logo overriding business logo
      await service.syncSettingsPayload(
        dioClient: dioClient,
        getDocumentsDir: () async => tempDir,
        data: {
          'outlet': {
            'id': 'outlet-1',
            'name': 'Outlet A',
            'logo_url': 'http://app.sollu.test/storage/outlets/image/o1.webp',
          },
          'settings': {
            'receipt': {
              'show_logo': true,
              'logo_source': 'outlet',
              'resolved_logo_source': 'outlet',
              'logo_url': 'http://app.sollu.test/storage/outlets/image/o1.webp',
            },
          },
        },
      );

      expect(adapter.requestCount, 1);
      final saved1 = service.getOutletSettings()!;
      expect(saved1['logoSource'], 'outlet');
      expect(saved1['resolvedLogoSource'], 'outlet');
      expect(saved1['logoUrl'], 'http://app.sollu.test/storage/outlets/image/o1.webp');
      final logoFile = File('${tempDir.path}/outlet_logo.png');
      expect(await logoFile.exists(), isTrue);
      expect(saved1['localLogoPath'], logoFile.path);

      // 2. Re-sync with identical logo_url -> skips redundant download
      await service.syncSettingsPayload(
        dioClient: dioClient,
        getDocumentsDir: () async => tempDir,
        data: {
          'outlet': {
            'id': 'outlet-1',
            'name': 'Outlet A',
            'logo_url': 'http://app.sollu.test/storage/outlets/image/o1.webp',
          },
          'settings': {
            'receipt': {
              'show_logo': true,
              'logo_source': 'outlet',
              'resolved_logo_source': 'outlet',
              'logo_url': 'http://app.sollu.test/storage/outlets/image/o1.webp',
            },
          },
        },
      );
      expect(adapter.requestCount, 1);

      // 3. Switch to business mode when business has NO logo -> receipt.logo_url = null
      // Even though outlet.logo_url still exists in profile, receipt.logo_url: null MUST win & delete cache!
      await service.syncSettingsPayload(
        dioClient: dioClient,
        getDocumentsDir: () async => tempDir,
        data: {
          'outlet': {
            'id': 'outlet-1',
            'name': 'Outlet A',
            'logo_url': 'http://app.sollu.test/storage/outlets/image/o1.webp',
          },
          'settings': {
            'receipt': {
              'show_logo': true,
              'logo_source': 'business',
              'resolved_logo_source': null,
              'logo_url': null,
            },
          },
        },
      );

      final saved3 = service.getOutletSettings()!;
      expect(saved3['logoSource'], 'business');
      expect(saved3['resolvedLogoSource'], isNull);
      expect(saved3['logoUrl'], isNull);
      expect(saved3['localLogoPath'], isNull);
      expect(service.getOutletProfile()?['local_logo_path'], isNull);
      expect(await logoFile.exists(), isFalse);
    });
  });
}
