import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sollu_pos_client/core/services/storage_paths_service.dart';

void main() {
  test('StoragePathsService resolves all expected storage paths and existence flags', () async {
    final root = await Directory.systemTemp.createTemp('sollu_paths_test_');
    try {
      final installDir = Directory(p.join(root.path, 'install'))..createSync();
      final docsDir = Directory(p.join(root.path, 'docs'))..createSync();
      final supportDir = Directory(p.join(root.path, 'support'))..createSync();
      final tempDir = Directory(p.join(root.path, 'temp'))..createSync();
      final sysTempDir = Directory(p.join(root.path, 'sys_temp'))..createSync();

      await File(p.join(docsDir.path, 'sollu_pos.sqlite')).writeAsString('db');
      final logsDir = Directory(p.join(supportDir.path, 'logs'))..createSync();
      await File(p.join(logsDir.path, 'error-2026-12-05.log')).writeAsString('err');
      final updateDir = Directory(p.join(sysTempDir.path, 'sollu_pos_update'))
        ..createSync();
      await File(p.join(updateDir.path, 'apply_update.log')).writeAsString('log');

      final service = StoragePathsService(
        getDocumentsDir: () async => docsDir,
        getSupportDir: () async => supportDir,
        getTempDir: () async => tempDir,
        getExecutablePath: () => p.join(installDir.path, 'sollu_pos_app.exe'),
        getSystemTempDir: () => sysTempDir,
        now: () => DateTime(2026, 12, 5),
      );

      final items = await service.getStoragePaths();
      expect(items.map((e) => e.id).toList(), [
        'install_dir',
        'sqlite_db',
        'documents_dir',
        'app_support_dir',
        'error_logs_dir',
        'error_log_file',
        'update_cache_dir',
        'update_log_file',
        'system_temp_dir',
      ]);

      final dbItem = items.firstWhere((e) => e.id == 'sqlite_db');
      expect(dbItem.exists, isTrue);
      expect(dbItem.isFile, isTrue);
      expect(dbItem.path, p.join(docsDir.path, 'sollu_pos.sqlite'));

      final errorLogsDirItem = items.firstWhere((e) => e.id == 'error_logs_dir');
      expect(errorLogsDirItem.exists, isTrue);
      expect(errorLogsDirItem.isFile, isFalse);
      expect(errorLogsDirItem.path, logsDir.path);

      final errorLogFileItem = items.firstWhere((e) => e.id == 'error_log_file');
      expect(errorLogFileItem.exists, isTrue);
      expect(errorLogFileItem.isFile, isTrue);
      expect(
        errorLogFileItem.path,
        p.join(logsDir.path, 'error-2026-12-05.log'),
      );

      final updateLogItem = items.firstWhere((e) => e.id == 'update_log_file');
      expect(updateLogItem.exists, isTrue);
      expect(updateLogItem.path, p.join(updateDir.path, 'apply_update.log'));
    } finally {
      await root.delete(recursive: true);
    }
  });
}
