import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/services.dart';

class SecureStorageService {
  final FlutterSecureStorage _storage;
  bool _isStorageReady = false;

  SecureStorageService({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            mOptions: MacOsOptions(usesDataProtectionKeychain: false),
          );

  static const String _keyToken = 'auth_token';
  static const String _keyDeviceUuid = 'device_uuid';
  static const String _keyHardwareSignature = 'hardware_signature';
  static const String _keyOutletDeviceId = 'outlet_device_id';
  static const String _keyOutletDeviceName = 'outlet_device_name';
  static const String _keyLastAuthVerifiedAt = 'last_auth_verified_at';

  // Ensure storage is accessible, handle incompatible model configurations
  Future<void> _ensureReady() async {
    if (_isStorageReady) return;
    try {
      await _storage.read(key: 'dummy_check_key');
      _isStorageReady = true;
    } on PlatformException catch (e) {
      if (e.message != null && e.message!.contains('model configuration')) {
        await _storage.deleteAll();
      }
      _isStorageReady = true;
    } catch (_) {
      // Do not wipe stored credentials on transient platform/storage errors.
      _isStorageReady = true;
    }
  }

  // Token
  Future<void> saveToken(String token) async {
    await _ensureReady();
    await _storage.write(key: _keyToken, value: token);
  }

  Future<String?> getToken() async {
    await _ensureReady();
    return await _storage.read(key: _keyToken);
  }

  Future<void> deleteToken() async {
    await _ensureReady();
    await _storage.delete(key: _keyToken);
  }

  // Device UUID
  Future<void> saveDeviceUuid(String uuid) async {
    await _ensureReady();
    await _storage.write(key: _keyDeviceUuid, value: uuid);
  }

  Future<String?> getDeviceUuid() async {
    await _ensureReady();
    return await _storage.read(key: _keyDeviceUuid);
  }

  // Hardware Signature
  Future<void> saveHardwareSignature(String signature) async {
    await _ensureReady();
    await _storage.write(key: _keyHardwareSignature, value: signature);
  }

  Future<String?> getHardwareSignature() async {
    await _ensureReady();
    return await _storage.read(key: _keyHardwareSignature);
  }

  // Outlet device metadata (from pair / sync v2)
  Future<void> saveOutletDeviceInfo({
    required String id,
    String? name,
  }) async {
    await _ensureReady();
    await _storage.write(key: _keyOutletDeviceId, value: id);
    if (name != null && name.isNotEmpty) {
      await _storage.write(key: _keyOutletDeviceName, value: name);
    }
  }

  Future<String?> getOutletDeviceId() async {
    await _ensureReady();
    return await _storage.read(key: _keyOutletDeviceId);
  }

  Future<String?> getOutletDeviceName() async {
    await _ensureReady();
    return await _storage.read(key: _keyOutletDeviceName);
  }

  // Last successful server auth verification timestamp
  Future<void> saveLastAuthVerifiedAt(DateTime timestamp) async {
    await _ensureReady();
    await _storage.write(
      key: _keyLastAuthVerifiedAt,
      value: timestamp.toUtc().toIso8601String(),
    );
  }

  Future<DateTime?> getLastAuthVerifiedAt() async {
    await _ensureReady();
    final raw = await _storage.read(key: _keyLastAuthVerifiedAt);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  // Clear all
  Future<void> clearAll() async {
    await _ensureReady();
    await _storage.deleteAll();
  }
}
