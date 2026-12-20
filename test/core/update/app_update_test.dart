import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sollu_pos_client/core/config/app_config.dart';
import 'package:sollu_pos_client/core/providers/error_logging_provider.dart';
import 'package:sollu_pos_client/core/services/error_logging_service.dart';
import 'package:sollu_pos_client/core/update/app_update_manifest.dart';
import 'package:sollu_pos_client/core/update/app_update_provider.dart';
import 'package:sollu_pos_client/core/update/app_update_service.dart';

class _RecordingErrorLoggingService extends Fake
    implements ErrorLoggingService {
  bool shouldSucceed;
  final List<Map<String, dynamic>> calls = [];

  _RecordingErrorLoggingService({this.shouldSucceed = true});

  @override
  Future<bool> logError(
    dynamic exception,
    StackTrace? stackTrace, {
    Map<String, dynamic>? extraContext,
    bool forceSend = false,
    bool? releaseModeOverride,
  }) async {
    calls.add({
      'exception': exception.toString(),
      'stackTrace': stackTrace?.toString(),
      'extraContext': extraContext,
      'releaseModeOverride': releaseModeOverride,
    });
    return shouldSucceed;
  }
}

void main() {
  group('AppConfig.appPublisher', () {
    test('reads APP_PUBLISHER from dotenv and falls back to Sollu', () {
      dotenv.testLoad(mergeWith: {'APP_PUBLISHER': 'PT Sollu Nusantara'});
      expect(AppConfig.appPublisher, 'PT Sollu Nusantara');

      dotenv.testLoad(mergeWith: {'APP_PUBLISHER': '   '});
      expect(AppConfig.appPublisher, 'Sollu');
    });
  });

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

  group('AppUpdateService', () {
    test('verifyFileSha256 returns true on match and false otherwise', () async {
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

    test('buildPowerShellUpdaterScript includes UAC elevation, robocopy retry, logging, and guaranteed relaunch', () {
      final service = AppUpdateService();
      final script = service.buildPowerShellUpdaterScript(
        targetPid: 4321,
        zipPath: r'C:\Temp\update.zip',
        stagingRootDir: r'C:\Temp\staging',
        sourceDir: r'C:\Temp\staging',
        installDir: r'C:\Program Files\Sollu POS',
        exeName: 'sollu_pos_app.exe',
        logPath: r'C:\Temp\apply_update.log',
        errorMarkerPath: r'C:\Temp\last_update_error.txt',
      );

      expect(script, contains(r'param([switch]$Elevated)'));
      expect(script, contains(r"$ProgressPreference = 'SilentlyContinue'"));
      expect(script, contains('Test-DirectoryWritable'));
      expect(script, contains('Get-InstallDirProcesses'));
      expect(script, contains('Stop-Process -Id'));
      expect(script, contains('-Verb RunAs'));
      expect(script, contains('robocopy'));
      expect(script, contains('/E /R:15 /W:2'));
      expect(script, contains('Ringkasan error robocopy'));
      expect(script, contains(r'if ($roboExit -ge 8)'));
      expect(script, contains('finally {'));
      expect(script, contains(r'Start-Process -FilePath $exePath -WorkingDirectory $installDir'));
      expect(script, contains('last_update_error.txt'));
    });

    test('prepareStagingDirectory supports flat and nested root archives and rejects missing exe', () async {
      final tempDir = await Directory.systemTemp.createTemp('sollu_staging_test_');
      try {
        final zipFile = File(p.join(tempDir.path, 'update.zip'));
        await zipFile.writeAsString('dummy-zip');
        final service = AppUpdateService();

        // 1. Flat extraction
        final flatDir = await service.prepareStagingDirectory(
          zipFile.path,
          expectedExeName: 'sollu_pos_app.exe',
          tempRootOverride: tempDir,
          extractZipOverride: (_, stagingPath) async {
            await File(p.join(stagingPath, 'sollu_pos_app.exe')).writeAsString('exe');
          },
        );
        expect(
          p.basename(flatDir.path),
          AppUpdateService.stagingFolderName,
        );

        // 2. Single nested folder extraction
        final nestedDir = await service.prepareStagingDirectory(
          zipFile.path,
          expectedExeName: 'sollu_pos_app.exe',
          tempRootOverride: tempDir,
          extractZipOverride: (_, stagingPath) async {
            final sub = Directory(p.join(stagingPath, 'Release'));
            await sub.create(recursive: true);
            await File(p.join(sub.path, 'sollu_pos_app.exe')).writeAsString('exe');
          },
        );
        expect(p.basename(nestedDir.path), 'Release');

        // 3. Missing exe throws FormatException
        await expectLater(
          () => service.prepareStagingDirectory(
            zipFile.path,
            expectedExeName: 'sollu_pos_app.exe',
            tempRootOverride: tempDir,
            extractZipOverride: (_, stagingPath) async {
              await File(p.join(stagingPath, 'readme.txt')).writeAsString('nope');
            },
          ),
          throwsFormatException,
        );
      } finally {
        await tempDir.delete(recursive: true);
      }
    });

    test('evaluateStartupUpdateResult detects post_exit_script, version_mismatch, and successful update', () async {
      final tempDir = await Directory.systemTemp.createTemp('sollu_eval_test_');
      try {
        final service = AppUpdateService();
        final updateDir = service.getUpdateDirectory(tempRootOverride: tempDir);
        await updateDir.create(recursive: true);
        final logFile = File(p.join(updateDir.path, AppUpdateService.logFileName));
        await logFile.writeAsString('[2026-12-05] robocopy: Access denied');

        const manifest = AppUpdateManifest(
          version: '1.3.0',
          buildNumber: 20,
          tag: 'v1.3.0',
          url: 'https://cdn.sollu.id/windows/v1.3.0.zip',
          sha256: 'abc',
        );

        // Case 1: Error marker written by apply_update.ps1
        await service.recordPendingUpdateAttempt(
          manifest: manifest,
          currentVersion: '1.2.5',
          currentBuildNumber: '10',
          installDir: r'C:\Users\Kasir\AppData\Local\Programs\SolluPOS',
          tempRootOverride: tempDir,
        );
        await File(p.join(updateDir.path, AppUpdateService.errorMarkerFileName))
            .writeAsString('Robocopy gagal (kode keluar: 16)');

        final scriptReport = await service.evaluateStartupUpdateResult(
          currentVersion: '1.2.5',
          currentBuildNumber: '10',
          tempRootOverride: tempDir,
        );
        expect(scriptReport, isNotNull);
        expect(scriptReport!.stage, 'post_exit_script');
        expect(scriptReport.message, contains('Robocopy gagal'));
        expect(scriptReport.logTail, contains('Access denied'));
        expect(
          await service.loadPendingErrorReport(tempRootOverride: tempDir),
          isNotNull,
        );

        // Case 2: Version mismatch (script killed silently before writing error marker)
        await service.clearPendingErrorReport(tempRootOverride: tempDir);
        await service.recordPendingUpdateAttempt(
          manifest: manifest,
          currentVersion: '1.2.5',
          currentBuildNumber: '10',
          installDir: r'C:\Users\Kasir\AppData\Local\Programs\SolluPOS',
          tempRootOverride: tempDir,
        );

        final mismatchReport = await service.evaluateStartupUpdateResult(
          currentVersion: '1.2.5',
          currentBuildNumber: '10',
          tempRootOverride: tempDir,
        );
        expect(mismatchReport, isNotNull);
        expect(mismatchReport!.stage, 'version_mismatch');
        expect(mismatchReport.targetVersion, '1.3.0');

        // Case 3: Update succeeded (current version matches target)
        await service.recordPendingUpdateAttempt(
          manifest: manifest,
          currentVersion: '1.2.5',
          currentBuildNumber: '10',
          installDir: r'C:\Users\Kasir\AppData\Local\Programs\SolluPOS',
          tempRootOverride: tempDir,
        );
        final okReport = await service.evaluateStartupUpdateResult(
          currentVersion: '1.3.0',
          currentBuildNumber: '20',
          tempRootOverride: tempDir,
        );
        expect(okReport, isNull);
        expect(
          await service.loadPendingErrorReport(tempRootOverride: tempDir),
          isNull,
        );
      } finally {
        await tempDir.delete(recursive: true);
      }
    });
  });

  group('AppUpdateNotifier error reporting & retry', () {
    test('queues failed update error report when offline/unpaired and flushes when online', () async {
      final tempDir = await Directory.systemTemp.createTemp('sollu_notifier_test_');
      try {
        final service = AppUpdateService();
        final logger = _RecordingErrorLoggingService(shouldSucceed: false);
        final container = ProviderContainer(
          overrides: [
            appUpdateServiceProvider.overrideWithValue(service),
            errorLoggingServiceProvider.overrideWithValue(logger),
          ],
        );
        addTearDown(container.dispose);

        await service.recordPendingUpdateAttempt(
          manifest: const AppUpdateManifest(
            version: '1.3.0',
            buildNumber: 20,
            tag: 'v1.3.0',
            url: 'https://cdn.sollu.id/windows/v1.3.0.zip',
            sha256: 'abc',
          ),
          currentVersion: '1.2.5',
          currentBuildNumber: '10',
          installDir: r'C:\SolluPOS',
          tempRootOverride: tempDir,
        );
        final updateDir = service.getUpdateDirectory(tempRootOverride: tempDir);
        await File(p.join(updateDir.path, AppUpdateService.errorMarkerFileName))
            .writeAsString('Access denied');

        final notifier = container.read(appUpdateProvider.notifier);

        // First attempt fails to send -> report remains persisted
        final report = await notifier.evaluateAndReportStartupUpdate(
          currentVersionOverride: '1.2.5',
          currentBuildNumberOverride: '10',
          tempRootOverride: tempDir,
          releaseModeOverride: true,
        );
        expect(report, isNotNull);
        expect(logger.calls.length, 1);
        expect(
          await service.loadPendingErrorReport(tempRootOverride: tempDir),
          isNotNull,
        );

        // Network returns -> flush succeeds and clears pending report
        logger.shouldSucceed = true;
        final flushed = await notifier.flushPendingUpdateErrorReports(
          tempRootOverride: tempDir,
          releaseModeOverride: true,
        );
        expect(flushed, isTrue);
        expect(logger.calls.length, 2);
        expect(
          logger.calls.last['extraContext'],
          containsPair('update_stage', 'post_exit_script'),
        );
        expect(
          await service.loadPendingErrorReport(tempRootOverride: tempDir),
          isNull,
        );
      } finally {
        await tempDir.delete(recursive: true);
      }
    });

    test('restartAndInstall sends pre_exit error log when update cannot launch', () async {
      dotenv.testLoad(mergeWith: {'APP_VERSION': '1.2.5', 'BUILD_NUMBER': '10'});
      final tempDir = await Directory.systemTemp.createTemp('sollu_preexit_test_');
      try {
        final logger = _RecordingErrorLoggingService(shouldSucceed: true);
        final service = AppUpdateService();
        final container = ProviderContainer(
          overrides: [
            appUpdateServiceProvider.overrideWithValue(service),
            errorLoggingServiceProvider.overrideWithValue(logger),
          ],
        );
        addTearDown(container.dispose);

        final notifier = container.read(appUpdateProvider.notifier);
        notifier.state = AppUpdateState(
          status: AppUpdateStatus.readyToInstall,
          downloadedZipPath: p.join(tempDir.path, 'missing.zip'),
          manifest: const AppUpdateManifest(
            version: '1.3.0',
            buildNumber: 20,
            tag: 'v1.3.0',
            url: 'https://cdn.sollu.id/windows/v1.3.0.zip',
            sha256: 'abc',
          ),
        );

        await notifier.restartAndInstall(
          tempRootOverride: tempDir,
          releaseModeOverride: true,
        );

        final currentState = container.read(appUpdateProvider);
        expect(currentState.status, AppUpdateStatus.error);
        expect(currentState.errorMessage, isNotNull);
        expect(logger.calls.length, 1);
        expect(
          logger.calls.single['extraContext'],
          containsPair('update_stage', 'pre_exit'),
        );
        // Sent successfully so pending file is cleared
        expect(
          await service.loadPendingErrorReport(tempRootOverride: tempDir),
          isNull,
        );
      } finally {
        await tempDir.delete(recursive: true);
      }
    });
  });
}
