import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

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
}
