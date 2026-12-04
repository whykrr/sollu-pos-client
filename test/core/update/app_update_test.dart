import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sollu_pos_client/core/update/app_update_manifest.dart';
import 'package:sollu_pos_client/core/update/app_update_service.dart';

void main() {
  group('AppUpdateManifest', () {
    test('parses valid manifest json', () {
      final manifest = AppUpdateManifest.fromJson({
        'version': '1.2.0',
        'build_number': 42,
        'tag': 'v1.2.0',
        'url': 'https://releases.sollu.id/windows/sollu-pos-windows-v1.2.0.zip',
        'sha256': 'ABCDEF123456',
        'release_notes': 'Perbaikan bug',
      });

      expect(manifest.version, '1.2.0');
      expect(manifest.buildNumber, 42);
      expect(manifest.tag, 'v1.2.0');
      expect(manifest.sha256, 'abcdef123456');
    });

    test('throws FormatException when required fields are missing', () {
      expect(
        () => AppUpdateManifest.fromJson({'version': '1.0.0'}),
        throwsFormatException,
      );
    });

    test('isNewerThan compares SemVer and buildNumber accurately', () {
      const manifest = AppUpdateManifest(
        version: '1.2.0',
        buildNumber: 10,
        tag: 'v1.2.0',
        url: 'https://example.com/update.zip',
        sha256: 'abc',
      );

      expect(manifest.isNewerThan('1.1.9', '99'), isTrue);
      expect(manifest.isNewerThan('1.2.0', '9'), isTrue);
      expect(manifest.isNewerThan('1.2.0', '10'), isFalse);
      expect(manifest.isNewerThan('1.2.0', '11'), isFalse);
      expect(manifest.isNewerThan('1.2.1', '1'), isFalse);
      expect(manifest.isNewerThan('2.0.0', '1'), isFalse);
    });
  });

  group('AppUpdateService.verifyFileSha256', () {
    test('returns true when file checksum matches and false otherwise', () async {
      final tempDir = await Directory.systemTemp.createTemp('sollu_update_test_');
      try {
        final file = File(p.join(tempDir.path, 'sample.zip'));
        final bytes = 'sollu-pos-windows-zip-payload'.codeUnits;
        await file.writeAsBytes(bytes);

        final expectedHash = sha256.convert(bytes).toString();
        final service = AppUpdateService();

        expect(await service.verifyFileSha256(file, expectedHash), isTrue);
        expect(
          await service.verifyFileSha256(file, expectedHash.toUpperCase()),
          isTrue,
        );
        expect(await service.verifyFileSha256(file, 'deadbeef'), isFalse);
      } finally {
        await tempDir.delete(recursive: true);
      }
    });
  });
}
