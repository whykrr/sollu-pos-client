import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Centralized Application Configuration & Semantic Versioning
/// Loads properties from .env file, PackageInfo, and compile-time --dart-define.
class AppConfig {
  static PackageInfo? _packageInfo;

  /// Initialize dotenv and PackageInfo. Call this in main() before runApp().
  static Future<void> initialize() async {
    try {
      await dotenv.load(fileName: ".env");
    } catch (e) {
      debugPrint(
        "Info: .env file not found or could not be loaded ($e). Using default environment values.",
      );
    }

    try {
      _packageInfo = await PackageInfo.fromPlatform();
    } catch (e) {
      debugPrint(
        "Info: Could not load PackageInfo ($e). Using fallback version info.",
      );
    }
  }

  /// PackageInfo instance (null if not initialized or on unsupported mock tests)
  static PackageInfo? get packageInfo => _packageInfo;

  /// Nama Aplikasi
  static String get appName {
    final envName = dotenv.env['APP_NAME'];
    if (envName != null && envName.isNotEmpty) return envName;
    if (_packageInfo != null && _packageInfo!.appName.isNotEmpty) {
      return _packageInfo!.appName;
    }
    return const String.fromEnvironment(
      'APP_NAME',
      defaultValue: 'Sollu POS Client',
    );
  }

  /// Nama Publisher Aplikasi (dapat dikonfigurasi via .env `APP_PUBLISHER` atau `--dart-define`)
  static String get appPublisher {
    if (dotenv.isInitialized) {
      final envPublisher = dotenv.env['APP_PUBLISHER']?.trim();
      if (envPublisher != null && envPublisher.isNotEmpty) {
        return envPublisher;
      }
    }
    const definedPublisher = String.fromEnvironment(
      'APP_PUBLISHER',
      defaultValue: 'Sollu',
    );
    return definedPublisher.trim().isNotEmpty ? definedPublisher.trim() : 'Sollu';
  }

  /// Package Name / Bundle ID (misal: com.sollu.pos)
  static String get packageName =>
      _packageInfo?.packageName ?? 'com.sollu.pos_client';

  /// Semantic Version Name (misal: 1.0.0)
  static String get appVersion {
    if (_packageInfo != null && _packageInfo!.version.isNotEmpty) {
      return _packageInfo!.version;
    }
    return dotenv.env['APP_VERSION'] ??
        const String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0');
  }

  /// Build Number / Version Code (misal: 1)
  static String get buildNumber {
    if (_packageInfo != null && _packageInfo!.buildNumber.isNotEmpty) {
      return _packageInfo!.buildNumber;
    }
    return dotenv.env['BUILD_NUMBER'] ??
        const String.fromEnvironment('BUILD_NUMBER', defaultValue: '1');
  }

  /// Full SemVer String (misal: "v1.0.0 (1)")
  static String get fullVersionString => 'v$appVersion ($buildNumber)';

  /// Environment Name (development, staging, production)
  static String get appEnv =>
      dotenv.env['APP_ENV'] ??
      const String.fromEnvironment('APP_ENV', defaultValue: 'development');

  /// Base URL API Backend POS
  static String get apiBaseUrl =>
      dotenv.env['API_BASE_URL'] ??
      const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://api.sollu.test',
      );

  /// Batas waktu koneksi ke API (detik)
  static int get connectTimeoutSeconds =>
      int.tryParse(dotenv.env['CONNECT_TIMEOUT_SECONDS'] ?? '') ??
      const int.fromEnvironment('CONNECT_TIMEOUT_SECONDS', defaultValue: 30);

  /// Batas waktu penerimaan data dari API (detik)
  static int get receiveTimeoutSeconds =>
      int.tryParse(dotenv.env['RECEIVE_TIMEOUT_SECONDS'] ?? '') ??
      const int.fromEnvironment('RECEIVE_TIMEOUT_SECONDS', defaultValue: 30);

  /// Mengaktifkan logging request/response HTTP Dio
  static bool get enableLogging {
    final envVal = dotenv.env['ENABLE_LOGGING'];
    if (envVal != null) {
      return envVal.toLowerCase() == 'true';
    }
    return const bool.fromEnvironment('ENABLE_LOGGING', defaultValue: true);
  }

  /// Cek apakah berjalan di environment production
  static bool get isProduction => appEnv.toLowerCase() == 'production';

  /// Mengizinkan HTTP cleartext di build release (hanya untuk on-premise LAN)
  static bool get allowInsecureHttp {
    if (dotenv.isInitialized) {
      final envVal = dotenv.env['ALLOW_INSECURE_HTTP'];
      if (envVal != null) {
        return envVal.toLowerCase() == 'true';
      }
    }
    return const bool.fromEnvironment(
      'ALLOW_INSECURE_HTTP',
      defaultValue: false,
    );
  }

  /// Reverb WebSocket Configuration
  static String get reverbHost =>
      dotenv.env['REVERB_HOST'] ??
      const String.fromEnvironment('REVERB_HOST', defaultValue: '127.0.0.1');

  static int get reverbPort =>
      int.tryParse(dotenv.env['REVERB_PORT'] ?? '') ??
      const int.fromEnvironment('REVERB_PORT', defaultValue: 8088);

  static String get reverbAppKey =>
      dotenv.env['REVERB_APP_KEY'] ??
      const String.fromEnvironment(
        'REVERB_APP_KEY',
        defaultValue: 'z6p5lzt5ezllisvnvecs',
      );

  static String get reverbScheme =>
      dotenv.env['REVERB_SCHEME'] ??
      const String.fromEnvironment('REVERB_SCHEME', defaultValue: 'http');

  /// URL Manifest Auto-Update (R2 latest.json) untuk Windows
  static String get appUpdateManifestUrl {
    if (dotenv.isInitialized) {
      final envUrl = dotenv.env['APP_UPDATE_MANIFEST_URL'];
      if (envUrl != null && envUrl.isNotEmpty) return envUrl;
    }
    return const String.fromEnvironment(
      'APP_UPDATE_MANIFEST_URL',
      defaultValue: '',
    );
  }
}
