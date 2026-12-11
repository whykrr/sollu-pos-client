import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Menangani migrasi data `AppData\Roaming` satu kali pada Windows saat
/// `CompanyName` atau `ProductName` di `Runner.rc` berubah dari nilai lama
/// (`com.example` / `sollu_pos_app`) ke `APP_PUBLISHER` / `APP_NAME`.
class WindowsStorageMigration {
  static const String legacyCompanyFolder = 'com.example';
  static const String legacyAppFolder = 'sollu_pos_app';

  /// Menyalin `shared_preferences.json` (dan file konfigurasi lain yang belum ada)
  /// dari folder AppData lama ke direktori `ApplicationSupport` baru.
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
      final companyFolderName = p.basename(companyDir.path);
      final appDataRoot = companyDir.parent;

      if (appFolderName.isEmpty) return false;

      final targetPrefs = File(
        p.join(targetDir.path, 'shared_preferences.json'),
      );
      if (await targetPrefs.exists()) {
        return false;
      }

      // Urutan prioritas: folder terbaru (<Publisher>\sollu_pos_app) lalu com.example
      final candidates = <Directory>[
        if (appFolderName.toLowerCase() != legacyAppFolder)
          Directory(p.join(appDataRoot.path, companyFolderName, legacyAppFolder)),
        if (companyFolderName.toLowerCase() != legacyCompanyFolder)
          Directory(p.join(appDataRoot.path, legacyCompanyFolder, appFolderName)),
        if (companyFolderName.toLowerCase() != legacyCompanyFolder &&
            appFolderName.toLowerCase() != legacyAppFolder)
          Directory(
            p.join(appDataRoot.path, legacyCompanyFolder, legacyAppFolder),
          ),
      ];

      Directory? legacyDir;
      File? legacyPrefs;
      for (final candidate in candidates) {
        if (p.equals(candidate.path, targetDir.path)) continue;
        final candidatePrefs = File(
          p.join(candidate.path, 'shared_preferences.json'),
        );
        if (await candidate.exists() && await candidatePrefs.exists()) {
          legacyDir = candidate;
          legacyPrefs = candidatePrefs;
          break;
        }
      }

      if (legacyDir == null || legacyPrefs == null) {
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
