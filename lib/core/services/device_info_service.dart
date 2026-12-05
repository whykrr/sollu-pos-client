import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:uuid/uuid.dart';
import 'secure_storage_service.dart';

enum DeviceIntegrityResult {
  valid,
  missingIdentity,
  mismatch,
}

class DeviceInfoService {
  final SecureStorageService _storage;
  final DeviceInfoPlugin _deviceInfoPlugin;
  final Future<String?> Function()? _hardwareDataOverride;
  String? _cachedRuntimeHardwareSignature;

  DeviceInfoService(
    this._storage, {
    DeviceInfoPlugin? deviceInfoPlugin,
    Future<String?> Function()? hardwareDataOverride,
  }) : _deviceInfoPlugin = deviceInfoPlugin ?? DeviceInfoPlugin(),
       _hardwareDataOverride = hardwareDataOverride;

  /// Get or create Device UUID
  Future<String> getOrCreateDeviceUuid() async {
    String? uuid = await _storage.getDeviceUuid();
    if (uuid == null || uuid.isEmpty) {
      uuid = const Uuid().v4();
      await _storage.saveDeviceUuid(uuid);
    }
    return uuid;
  }

  /// Get or create Hardware Signature (SHA-256).
  /// Recomputes live hardware signature and persists it when not yet stored.
  Future<String> getOrCreateHardwareSignature() async {
    String? stored = await _storage.getHardwareSignature();
    if (stored == null || stored.isEmpty) {
      final computed = await computeCurrentHardwareSignature();
      await _storage.saveHardwareSignature(computed);
      _cachedRuntimeHardwareSignature = computed;
      return computed;
    }
    return stored;
  }

  /// Compute current device hardware signature (SHA-256) in-memory from live hardware.
  Future<String> computeCurrentHardwareSignature() async {
    if (_cachedRuntimeHardwareSignature != null) {
      return _cachedRuntimeHardwareSignature!;
    }

    String hardwareData = '';

    try {
      if (_hardwareDataOverride != null) {
        hardwareData = (await _hardwareDataOverride()) ?? '';
      } else if (Platform.isAndroid) {
        final androidInfo = await _deviceInfoPlugin.androidInfo;
        hardwareData =
            '${androidInfo.board}-${androidInfo.model}-${androidInfo.id}';
      } else if (Platform.isIOS) {
        final iosInfo = await _deviceInfoPlugin.iosInfo;
        hardwareData = iosInfo.identifierForVendor ?? '';
      } else if (Platform.isWindows) {
        final windowsInfo = await _deviceInfoPlugin.windowsInfo;
        hardwareData = windowsInfo.deviceId;
      } else if (Platform.isMacOS) {
        final macOsInfo = await _deviceInfoPlugin.macOsInfo;
        hardwareData = macOsInfo.systemGUID ?? '';
      } else if (Platform.isLinux) {
        final linuxInfo = await _deviceInfoPlugin.linuxInfo;
        hardwareData = linuxInfo.machineId ?? '';
      }
    } catch (_) {
      hardwareData = '';
    }

    // Deterministic fallback bound to stored device UUID (never timestamp-based)
    if (hardwareData.isEmpty || hardwareData == 'null-null-null') {
      final deviceUuid = await getOrCreateDeviceUuid();
      hardwareData = 'fallback-device-$deviceUuid';
    }

    final bytes = utf8.encode(hardwareData);
    final digest = sha256.convert(bytes).toString();
    _cachedRuntimeHardwareSignature = digest;
    return digest;
  }

  /// Verify that stored device identity exists and matches live hardware.
  /// Detects cloned app data / storage copied from another machine.
  Future<DeviceIntegrityResult> verifyLocalDeviceIntegrity() async {
    final deviceUuid = await _storage.getDeviceUuid();
    final storedSignature = await _storage.getHardwareSignature();

    if (deviceUuid == null ||
        deviceUuid.isEmpty ||
        storedSignature == null ||
        storedSignature.isEmpty) {
      return DeviceIntegrityResult.missingIdentity;
    }

    final liveSignature = await computeCurrentHardwareSignature();
    if (!_constantTimeEquals(storedSignature, liveSignature)) {
      return DeviceIntegrityResult.mismatch;
    }

    return DeviceIntegrityResult.valid;
  }

  void clearRuntimeCache() {
    _cachedRuntimeHardwareSignature = null;
  }

  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  /// Get App Version
  Future<String> getAppVersion() async {
    try {
      PackageInfo packageInfo = await PackageInfo.fromPlatform();
      return packageInfo.version;
    } catch (e) {
      return 'unknown';
    }
  }

  /// Get Platform Type
  String getPlatformType() {
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    if (Platform.isWindows) return 'windows';
    if (Platform.isMacOS) return 'macos';
    if (Platform.isLinux) return 'linux';
    return 'unknown';
  }
}
