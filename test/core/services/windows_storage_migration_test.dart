import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sollu_pos_client/core/services/windows_storage_migration.dart';

void main() {
  group('WindowsStorageMigration', () {
    test('migrates shared_preferences.json from com.example when target does not have it', () async {
      final root = await Directory.systemTemp.createTemp('sollu_win_mig_');
      try {
        final legacyDir = Directory(
          p.join(root.path, 'com.example', 'sollu_pos_app'),
        );
        final targetDir = Directory(
          p.join(root.path, 'Sollu', 'sollu_pos_app'),
        );
        await legacyDir.create(recursive: true);
        await File(
          p.join(legacyDir.path, 'shared_preferences.json'),
        ).writeAsString('{"flutter.user_pos_mode_preference":"fast_retail"}');
        await File(
          p.join(legacyDir.path, 'extra_config.txt'),
        ).writeAsString('keep-me');

        final migrated = await WindowsStorageMigration.migrateLegacyAppDataIfNeeded(
          appSupportDirOverride: targetDir,
          isWindowsOverride: true,
        );

        expect(migrated, isTrue);
        final targetPrefs = File(
          p.join(targetDir.path, 'shared_preferences.json'),
        );
        expect(await targetPrefs.exists(), isTrue);
        expect(await targetPrefs.readAsString(), contains('fast_retail'));
        expect(
          await File(p.join(targetDir.path, 'extra_config.txt')).exists(),
          isTrue,
        );
      } finally {
        await root.delete(recursive: true);
      }
    });

    test('does not overwrite existing shared_preferences.json in target directory', () async {
      final root = await Directory.systemTemp.createTemp('sollu_win_mig_skip_');
      try {
        final legacyDir = Directory(
          p.join(root.path, 'com.example', 'sollu_pos_app'),
        );
        final targetDir = Directory(
          p.join(root.path, 'Sollu', 'sollu_pos_app'),
        );
        await legacyDir.create(recursive: true);
        await targetDir.create(recursive: true);

        await File(
          p.join(legacyDir.path, 'shared_preferences.json'),
        ).writeAsString('{"old":true}');
        final targetPrefs = File(
          p.join(targetDir.path, 'shared_preferences.json'),
        );
        await targetPrefs.writeAsString('{"new":true}');

        final migrated = await WindowsStorageMigration.migrateLegacyAppDataIfNeeded(
          appSupportDirOverride: targetDir,
          isWindowsOverride: true,
        );

        expect(migrated, isFalse);
        expect(await targetPrefs.readAsString(), '{"new":true}');
      } finally {
        await root.delete(recursive: true);
      }
    });

    test('returns false on non-Windows platforms', () async {
      final root = await Directory.systemTemp.createTemp('sollu_win_mig_mac_');
      try {
        final targetDir = Directory(
          p.join(root.path, 'Sollu', 'sollu_pos_app'),
        );
        final migrated = await WindowsStorageMigration.migrateLegacyAppDataIfNeeded(
          appSupportDirOverride: targetDir,
          isWindowsOverride: false,
        );
        expect(migrated, isFalse);
      } finally {
        await root.delete(recursive: true);
      }
    });
  });
}
