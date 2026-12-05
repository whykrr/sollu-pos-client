import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Menangani migrasi data `AppData\Roaming` satu kali pada Windows saat
/// `CompanyName` di `Runner.rc` berubah dari `com.example` ke `APP_PUBLISHER`.
class WindowsStorageMigration {
  static const String legacyCompanyFolder = 'com.example';

  /// Menyalin `shared_preferences.json` (dan file konfigurasi lain yang belum ada)
  /// dari `%APPDATA%\com.example\<AppName>` ke direktori `ApplicationSupport` baru.
  static Future<bool> migrateLegacyAppDataIfNeeded({
    Directory? appSupportDirOverride,
    bool? isWindowsOverride,
  }) async {
    final isWindows = isWindowsOverride ?? (!kIsWeb && Platform.isWindows);
    if (!isWindows) return false;

    try {
      final targetDir =
          appSupportDirOverride ?? await getApplicationSupportDirectory();
      final appFolderName = p.basename(targetDir.path);
      final companyDir = targetDir.parent;
      final appDataRoot = companyDir.parent;

      if (appFolderName.isEmpty ||
          p.basename(companyDir.path).toLowerCase() == legacyCompanyFolder) {
        return false;
      }

      final legacyDir = Directory(
        p.join(appDataRoot.path, legacyCompanyFolder, appFolderName),
      );
      if (!await legacyDir.exists()) return false;

      final legacyPrefs = File(
        p.join(legacyDir.path, 'shared_preferences.json'),
      );
      final targetPrefs = File(
        p.join(targetDir.path, 'shared_preferences.json'),
      );

      if (!await legacyPrefs.exists() || await targetPrefs.exists()) {
        return false;
      }

      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }

      await legacyPrefs.copy(targetPrefs.path);

      // Salin file pendamping di root legacyDir jika belum ada di targetDir
      await for (final entity in legacyDir.list(followLinks: false)) {
        if (entity is File) {
          final fileName = p.basename(entity.path);
          if (fileName == 'shared_preferences.json') continue;
          final dest = File(p.join(targetDir.path, fileName));
          if (!await dest.exists()) {
            await entity.copy(dest.path);
          }
        }
      }

      debugPrint(
        '[WindowsStorageMigration] Migrasi AppData berhasil dari ${legacyDir.path} ke ${targetDir.path}',
      );
      return true;
    } catch (e) {
      debugPrint('[WindowsStorageMigration] Gagal migrasi AppData lama: $e');
      return false;
    }
  }
}
