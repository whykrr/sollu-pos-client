import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class StoragePathItem {
  final String id;
  final String label;
  final String description;
  final String path;
  final bool isFile;
  final bool exists;

  const StoragePathItem({
    required this.id,
    required this.label,
    required this.description,
    required this.path,
    required this.isFile,
    required this.exists,
  });
}

final storagePathsServiceProvider = Provider<StoragePathsService>((ref) {
  return StoragePathsService();
});

final storagePathsProvider = FutureProvider<List<StoragePathItem>>((ref) async {
  final service = ref.watch(storagePathsServiceProvider);
  return service.getStoragePaths();
});

/// Mengumpulkan daftar lokasi penyimpanan aplikasi (khususnya untuk diagnostik
/// Mode Developer pada Windows) serta menyediakan aksi membuka folder di Explorer.
class StoragePathsService {
  final Future<Directory> Function() _getDocumentsDir;
  final Future<Directory> Function() _getSupportDir;
  final Future<Directory> Function() _getTempDir;
  final String Function() _getExecutablePath;
  final Directory Function() _getSystemTempDir;

  StoragePathsService({
    Future<Directory> Function()? getDocumentsDir,
    Future<Directory> Function()? getSupportDir,
    Future<Directory> Function()? getTempDir,
    String Function()? getExecutablePath,
    Directory Function()? getSystemTempDir,
  }) : _getDocumentsDir = getDocumentsDir ?? getApplicationDocumentsDirectory,
       _getSupportDir = getSupportDir ?? getApplicationSupportDirectory,
       _getTempDir = getTempDir ?? getTemporaryDirectory,
       _getExecutablePath =
           getExecutablePath ?? (() => Platform.resolvedExecutable),
       _getSystemTempDir = getSystemTempDir ?? (() => Directory.systemTemp);

  Future<List<StoragePathItem>> getStoragePaths() async {
    if (kIsWeb) return const [];

    final docsDir = await _getDocumentsDir();
    final supportDir = await _getSupportDir();
    final tempDir = await _getTempDir();
    final systemTemp = _getSystemTempDir();
    final exeDir = File(_getExecutablePath()).parent;

    final dbPath = p.join(docsDir.path, 'sollu_pos.sqlite');
    final updateDirPath = p.join(systemTemp.path, 'sollu_pos_update');
    final updateLogPath = p.join(updateDirPath, 'apply_update.log');

    return [
      StoragePathItem(
        id: 'install_dir',
        label: 'Folder Instalasi Aplikasi',
        description: 'Lokasi executable sollu_pos_app.exe dan file biner',
        path: exeDir.path,
        isFile: false,
        exists: await exeDir.exists(),
      ),
      StoragePathItem(
        id: 'sqlite_db',
        label: 'Database Lokal (SQLite)',
        description: 'Penyimpanan transaksi, produk, stok, dan shift offline',
        path: dbPath,
        isFile: true,
        exists: await File(dbPath).exists(),
      ),
      StoragePathItem(
        id: 'documents_dir',
        label: 'Folder Dokumen & Aset Outlet',
        description: 'Lokasi database dan aset lokal seperti logo struk outlet',
        path: docsDir.path,
        isFile: false,
        exists: await docsDir.exists(),
      ),
      StoragePathItem(
        id: 'app_support_dir',
        label: 'Folder Data Aplikasi (AppData)',
        description: 'Lokasi shared_preferences.json dan konfigurasi lokal',
        path: supportDir.path,
        isFile: false,
        exists: await supportDir.exists(),
      ),
      StoragePathItem(
        id: 'update_cache_dir',
        label: 'Folder Cache Pembaruan',
        description: 'Lokasi paket ZIP pembaruan dan staging sementara',
        path: updateDirPath,
        isFile: false,
        exists: await Directory(updateDirPath).exists(),
      ),
      StoragePathItem(
        id: 'update_log_file',
        label: 'Log Pembaruan Windows',
        description: 'Catatan eksekusi script apply_update.ps1 saat update',
        path: updateLogPath,
        isFile: true,
        exists: await File(updateLogPath).exists(),
      ),
      StoragePathItem(
        id: 'system_temp_dir',
        label: 'Folder Temporary Sistem',
        description: 'Lokasi file sementara cetak struk & operasi sistem',
        path: tempDir.path,
        isFile: false,
        exists: await tempDir.exists(),
      ),
    ];
  }

  /// Membuka folder (atau menyorot file) di Windows Explorer / macOS Finder.
  Future<bool> openInFileExplorer(
    String targetPath, {
    bool isFile = false,
  }) async {
    if (kIsWeb) return false;
    try {
      final normalized = p.normalize(targetPath);
      final fileExists = isFile && await File(normalized).exists();
      final targetDirPath = isFile ? p.dirname(normalized) : normalized;
      final dirExists = await Directory(targetDirPath).exists();

      if (!fileExists && !dirExists) {
        return false;
      }

      if (Platform.isWindows) {
        if (fileExists) {
          await Process.start('explorer.exe', ['/select,$normalized']);
        } else {
          await Process.start('explorer.exe', [targetDirPath]);
        }
        return true;
      }

      if (Platform.isMacOS) {
        if (fileExists) {
          await Process.start('open', ['-R', normalized]);
        } else {
          await Process.start('open', [targetDirPath]);
        }
        return true;
      }

      return false;
    } catch (e) {
      debugPrint('[StoragePathsService] Gagal membuka explorer: $e');
      return false;
    }
  }
}
