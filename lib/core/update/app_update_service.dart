import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import 'package:sollu_pos_client/core/update/app_update_manifest.dart';

class PendingUpdateAttempt {
  final String targetVersion;
  final int targetBuildNumber;
  final String targetTag;
  final String fromVersion;
  final String fromBuildNumber;
  final String installDir;
  final String attemptedAt;

  const PendingUpdateAttempt({
    required this.targetVersion,
    required this.targetBuildNumber,
    required this.targetTag,
    required this.fromVersion,
    required this.fromBuildNumber,
    required this.installDir,
    required this.attemptedAt,
  });

  Map<String, dynamic> toJson() => {
    'target_version': targetVersion,
    'target_build_number': targetBuildNumber,
    'target_tag': targetTag,
    'from_version': fromVersion,
    'from_build_number': fromBuildNumber,
    'install_dir': installDir,
    'attempted_at': attemptedAt,
  };

  factory PendingUpdateAttempt.fromJson(Map<String, dynamic> json) {
    return PendingUpdateAttempt(
      targetVersion: (json['target_version'] ?? '').toString(),
      targetBuildNumber:
          int.tryParse((json['target_build_number'] ?? '0').toString()) ?? 0,
      targetTag: (json['target_tag'] ?? '').toString(),
      fromVersion: (json['from_version'] ?? '').toString(),
      fromBuildNumber: (json['from_build_number'] ?? '0').toString(),
      installDir: (json['install_dir'] ?? '').toString(),
      attemptedAt: (json['attempted_at'] ?? '').toString(),
    );
  }
}

class UpdateFailureReport {
  final String stage;
  final String message;
  final String? logTail;
  final String targetVersion;
  final int targetBuildNumber;
  final String targetTag;
  final String fromVersion;
  final String fromBuildNumber;
  final String installDir;
  final String occurredAt;

  const UpdateFailureReport({
    required this.stage,
    required this.message,
    this.logTail,
    required this.targetVersion,
    required this.targetBuildNumber,
    required this.targetTag,
    required this.fromVersion,
    required this.fromBuildNumber,
    required this.installDir,
    required this.occurredAt,
  });

  Map<String, dynamic> toJson() => {
    'stage': stage,
    'message': message,
    'log_tail': logTail,
    'target_version': targetVersion,
    'target_build_number': targetBuildNumber,
    'target_tag': targetTag,
    'from_version': fromVersion,
    'from_build_number': fromBuildNumber,
    'install_dir': installDir,
    'occurred_at': occurredAt,
  };

  factory UpdateFailureReport.fromJson(Map<String, dynamic> json) {
    return UpdateFailureReport(
      stage: (json['stage'] ?? 'unknown').toString(),
      message: (json['message'] ?? '').toString(),
      logTail: json['log_tail']?.toString(),
      targetVersion: (json['target_version'] ?? '').toString(),
      targetBuildNumber:
          int.tryParse((json['target_build_number'] ?? '0').toString()) ?? 0,
      targetTag: (json['target_tag'] ?? '').toString(),
      fromVersion: (json['from_version'] ?? '').toString(),
      fromBuildNumber: (json['from_build_number'] ?? '0').toString(),
      installDir: (json['install_dir'] ?? '').toString(),
      occurredAt: (json['occurred_at'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toErrorContext() => {
    'update_stage': stage,
    'target_version': targetVersion,
    'target_build_number': targetBuildNumber,
    'target_tag': targetTag,
    'from_version': fromVersion,
    'from_build_number': fromBuildNumber,
    'install_dir': installDir,
    'occurred_at': occurredAt,
  };
}

/// Service untuk mengecek, mengunduh, memverifikasi, dan menerapkan pembaruan
/// aplikasi Windows secara otomatis dari Cloudflare R2 tanpa melalui installer.
class AppUpdateService {
  static const String updateFolderName = 'sollu_pos_update';
  static const String stagingFolderName = 'staging';
  static const String scriptFileName = 'apply_update.ps1';
  static const String logFileName = 'apply_update.log';
  static const String errorMarkerFileName = 'last_update_error.txt';
  static const String pendingAttemptFileName = 'pending_update_attempt.json';
  static const String pendingErrorReportFileName =
      'pending_update_error_report.json';

  final Dio _dio;

  AppUpdateService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(minutes: 5),
            ),
          );

  Directory getUpdateDirectory({Directory? tempRootOverride}) {
    final tempRoot = tempRootOverride ?? Directory.systemTemp;
    return Directory(p.join(tempRoot.path, updateFolderName));
  }

  /// Mengambil metadata versi terbaru dari R2 `windows/latest.json`.
  Future<AppUpdateManifest> fetchManifest(String manifestUrl) async {
    final trimmedUrl = manifestUrl.trim();
    if (trimmedUrl.isEmpty) {
      throw StateError('APP_UPDATE_MANIFEST_URL belum dikonfigurasi.');
    }

    final uri = Uri.parse(trimmedUrl);
    final cacheBustedUri = uri.replace(
      queryParameters: {
        ...uri.queryParameters,
        '_t': DateTime.now().millisecondsSinceEpoch.toString(),
      },
    );

    final response = await _dio.getUri<dynamic>(
      cacheBustedUri,
      options: Options(
        headers: const {'Cache-Control': 'no-cache'},
        responseType: ResponseType.json,
      ),
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      return AppUpdateManifest.fromJson(data);
    }
    if (data is String) {
      final decoded = jsonDecode(data);
      if (decoded is Map<String, dynamic>) {
        return AppUpdateManifest.fromJson(decoded);
      }
    }

    throw const FormatException('Format response manifest tidak dikenali.');
  }

  /// Mengunduh file ZIP ke direktori sementara dan memverifikasi SHA-256 checksum.
  Future<String> downloadAndVerify(
    AppUpdateManifest manifest, {
    void Function(double progress)? onProgress,
    Directory? tempRootOverride,
  }) async {
    final updateDir = getUpdateDirectory(tempRootOverride: tempRootOverride);
    if (!await updateDir.exists()) {
      await updateDir.create(recursive: true);
    }

    final zipPath = p.join(updateDir.path, 'update-${manifest.tag}.zip');
    final zipFile = File(zipPath);
    if (await zipFile.exists()) {
      final isAlreadyValid = await verifyFileSha256(zipFile, manifest.sha256);
      if (isAlreadyValid) {
        onProgress?.call(1.0);
        return zipPath;
      }
      await zipFile.delete();
    }

    await _dio.download(
      manifest.url,
      zipPath,
      deleteOnError: true,
      onReceiveProgress: (received, total) {
        if (total > 0) {
          onProgress?.call((received / total).clamp(0.0, 1.0));
        }
      },
    );

    final isValid = await verifyFileSha256(zipFile, manifest.sha256);
    if (!isValid) {
      if (await zipFile.exists()) {
        await zipFile.delete();
      }
      throw const FormatException(
        'Verifikasi SHA-256 gagal. File pembaruan mungkin korup.',
      );
    }

    return zipPath;
  }

  /// Memvalidasi hash SHA-256 dari sebuah file secara streaming.
  Future<bool> verifyFileSha256(File file, String expectedSha256) async {
    if (!await file.exists()) return false;
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString().toLowerCase() ==
        expectedSha256.trim().toLowerCase();
  }

  /// Mengekstrak paket ZIP ke direktori staging sebelum aplikasi ditutup,
  /// lalu memverifikasi keberadaan executable target.
  Future<Directory> prepareStagingDirectory(
    String zipPath, {
    required String expectedExeName,
    Directory? tempRootOverride,
    Future<void> Function(String zipPath, String stagingPath)?
    extractZipOverride,
  }) async {
    final zipFile = File(zipPath);
    if (!await zipFile.exists()) {
      throw FileSystemException(
        'File ZIP pembaruan tidak ditemukan.',
        zipPath,
      );
    }

    final updateDir = getUpdateDirectory(tempRootOverride: tempRootOverride);
    if (!await updateDir.exists()) {
      await updateDir.create(recursive: true);
    }

    final stagingDir = Directory(p.join(updateDir.path, stagingFolderName));
    if (await stagingDir.exists()) {
      await stagingDir.delete(recursive: true);
    }
    await stagingDir.create(recursive: true);

    if (extractZipOverride != null) {
      await extractZipOverride(zipPath, stagingDir.path);
    } else {
      await _extractZipWithPowerShell(zipPath, stagingDir.path);
    }

    final directExe = File(p.join(stagingDir.path, expectedExeName));
    if (await directExe.exists()) {
      return stagingDir;
    }

    // Fallback jika ZIP memiliki 1 folder pembungkus tunggal
    final children = await stagingDir.list(followLinks: false).toList();
    final subDirs = children.whereType<Directory>().toList();
    if (subDirs.length == 1) {
      final nestedExe = File(p.join(subDirs.first.path, expectedExeName));
      if (await nestedExe.exists()) {
        return subDirs.first;
      }
    }

    throw FormatException(
      'Paket pembaruan tidak valid: $expectedExeName tidak ditemukan di dalam arsip.',
    );
  }

  Future<void> _extractZipWithPowerShell(
    String zipPath,
    String stagingPath,
  ) async {
    String escapePs(String value) => value.replaceAll("'", "''");
    final command = '''
\$ErrorActionPreference = 'Stop'
\$ProgressPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::ExtractToDirectory('${escapePs(zipPath)}', '${escapePs(stagingPath)}')
''';
    final result = await Process.run('powershell.exe', [
      '-NoProfile',
      '-NonInteractive',
      '-ExecutionPolicy',
      'Bypass',
      '-WindowStyle',
      'Hidden',
      '-Command',
      command,
    ]);

    if (result.exitCode != 0) {
      final stderrText = result.stderr.toString().trim();
      final stdoutText = result.stdout.toString().trim();
      final detail = stderrText.isNotEmpty ? stderrText : stdoutText;
      throw FormatException(
        'Gagal mengekstrak file pembaruan (kode ${result.exitCode}): $detail',
      );
    }
  }

  Future<void> recordPendingUpdateAttempt({
    required AppUpdateManifest manifest,
    required String currentVersion,
    required String currentBuildNumber,
    required String installDir,
    Directory? tempRootOverride,
  }) async {
    final updateDir = getUpdateDirectory(tempRootOverride: tempRootOverride);
    if (!await updateDir.exists()) {
      await updateDir.create(recursive: true);
    }
    final attemptFile = File(p.join(updateDir.path, pendingAttemptFileName));
    final attempt = PendingUpdateAttempt(
      targetVersion: manifest.version,
      targetBuildNumber: manifest.buildNumber,
      targetTag: manifest.tag,
      fromVersion: currentVersion,
      fromBuildNumber: currentBuildNumber,
      installDir: installDir,
      attemptedAt: DateTime.now().toUtc().toIso8601String(),
    );
    await attemptFile.writeAsString(jsonEncode(attempt.toJson()), flush: true);
  }

  Future<void> savePendingErrorReport(
    UpdateFailureReport report, {
    Directory? tempRootOverride,
  }) async {
    final updateDir = getUpdateDirectory(tempRootOverride: tempRootOverride);
    if (!await updateDir.exists()) {
      await updateDir.create(recursive: true);
    }
    final file = File(p.join(updateDir.path, pendingErrorReportFileName));
    await file.writeAsString(jsonEncode(report.toJson()), flush: true);
  }

  Future<UpdateFailureReport?> loadPendingErrorReport({
    Directory? tempRootOverride,
  }) async {
    final updateDir = getUpdateDirectory(tempRootOverride: tempRootOverride);
    final file = File(p.join(updateDir.path, pendingErrorReportFileName));
    if (!await file.exists()) return null;

    try {
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return UpdateFailureReport.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }

  Future<void> clearPendingErrorReport({Directory? tempRootOverride}) async {
    final updateDir = getUpdateDirectory(tempRootOverride: tempRootOverride);
    final file = File(p.join(updateDir.path, pendingErrorReportFileName));
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<String?> readUpdateLogTail({
    Directory? tempRootOverride,
    int maxChars = 900,
  }) async {
    final updateDir = getUpdateDirectory(tempRootOverride: tempRootOverride);
    final logFile = File(p.join(updateDir.path, logFileName));
    if (!await logFile.exists()) return null;

    try {
      final content = await logFile.readAsString();
      final trimmed = content.trim();
      if (trimmed.isEmpty) return null;
      if (trimmed.length <= maxChars) return trimmed;
      return trimmed.substring(trimmed.length - maxChars);
    } catch (_) {
      return null;
    }
  }

  /// Mengevaluasi hasil percobaan update sebelumnya saat startup.
  /// Mengembalikan [UpdateFailureReport] jika script menulis error atau
  /// aplikasi restart ke versi yang masih lebih lama dari target.
  Future<UpdateFailureReport?> evaluateStartupUpdateResult({
    required String currentVersion,
    required String currentBuildNumber,
    Directory? tempRootOverride,
  }) async {
    final updateDir = getUpdateDirectory(tempRootOverride: tempRootOverride);
    final errorMarkerFile = File(p.join(updateDir.path, errorMarkerFileName));
    final attemptFile = File(p.join(updateDir.path, pendingAttemptFileName));

    PendingUpdateAttempt? attempt;
    if (await attemptFile.exists()) {
      try {
        final raw = await attemptFile.readAsString();
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          attempt = PendingUpdateAttempt.fromJson(decoded);
        }
      } catch (_) {}
      await attemptFile.delete();
    }

    final logTail = await readUpdateLogTail(tempRootOverride: tempRootOverride);

    if (await errorMarkerFile.exists()) {
      final errorMessage = (await errorMarkerFile.readAsString()).trim();
      await errorMarkerFile.delete();

      final report = UpdateFailureReport(
        stage: 'post_exit_script',
        message: errorMessage.isNotEmpty
            ? errorMessage
            : 'Script pembaruan gagal diterapkan pada Windows.',
        logTail: logTail,
        targetVersion: attempt?.targetVersion ?? 'unknown',
        targetBuildNumber: attempt?.targetBuildNumber ?? 0,
        targetTag: attempt?.targetTag ?? 'unknown',
        fromVersion: attempt?.fromVersion ?? currentVersion,
        fromBuildNumber: attempt?.fromBuildNumber ?? currentBuildNumber,
        installDir: attempt?.installDir ?? '',
        occurredAt: DateTime.now().toUtc().toIso8601String(),
      );
      await savePendingErrorReport(report, tempRootOverride: tempRootOverride);
      return report;
    }

    if (attempt != null && attempt.targetVersion.isNotEmpty) {
      final targetManifest = AppUpdateManifest(
        version: attempt.targetVersion,
        buildNumber: attempt.targetBuildNumber,
        tag: attempt.targetTag,
        url: 'https://local.sollu.pos/update.zip',
        sha256: 'local',
      );

      final stillOutdated = targetManifest.isNewerThan(
        currentVersion,
        currentBuildNumber,
      );

      if (stillOutdated) {
        final report = UpdateFailureReport(
          stage: 'version_mismatch',
          message:
              'Aplikasi restart kembali pada versi $currentVersion ($currentBuildNumber), bukan versi target ${attempt.targetVersion} (${attempt.targetBuildNumber}).',
          logTail: logTail,
          targetVersion: attempt.targetVersion,
          targetBuildNumber: attempt.targetBuildNumber,
          targetTag: attempt.targetTag,
          fromVersion: attempt.fromVersion,
          fromBuildNumber: attempt.fromBuildNumber,
          installDir: attempt.installDir,
          occurredAt: DateTime.now().toUtc().toIso8601String(),
        );
        await savePendingErrorReport(
          report,
          tempRootOverride: tempRootOverride,
        );
        return report;
      }

      // Pembaruan berhasil diterapkan: bersihkan laporan tertunda untuk versi ini
      final pendingReport = await loadPendingErrorReport(
        tempRootOverride: tempRootOverride,
      );
      if (pendingReport != null &&
          pendingReport.targetVersion == attempt.targetVersion) {
        await clearPendingErrorReport(tempRootOverride: tempRootOverride);
      }
    }

    return null;
  }

  /// Mengekstrak pembaruan ke staging sebelum keluar, lalu menjalankan helper
  /// PowerShell secara detached untuk mengganti file instalasi dan me-restart aplikasi.
  Future<void> applyWindowsUpdateAndRestart(
    String zipPath, {
    AppUpdateManifest? manifest,
    String? currentVersion,
    String? currentBuildNumber,
    Future<void> Function()? onBeforeExit,
  }) async {
    if (!Platform.isWindows) {
      throw UnsupportedError(
        'Self-replacing ZIP update hanya didukung pada platform Windows.',
      );
    }

    final exeFile = File(Platform.resolvedExecutable);
    final installDir = exeFile.parent.path;
    final exeName = p.basename(exeFile.path);
    final updateDir = getUpdateDirectory();
    if (!await updateDir.exists()) {
      await updateDir.create(recursive: true);
    }

    // 1. Ekstrak & verifikasi staging sebelum menutup aplikasi
    final sourceDir = await prepareStagingDirectory(
      zipPath,
      expectedExeName: exeName,
    );

    if (manifest != null &&
        currentVersion != null &&
        currentBuildNumber != null) {
      await recordPendingUpdateAttempt(
        manifest: manifest,
        currentVersion: currentVersion,
        currentBuildNumber: currentBuildNumber,
        installDir: installDir,
      );
    }

    final stagingRootDir = p.join(updateDir.path, stagingFolderName);
    final scriptPath = p.join(updateDir.path, scriptFileName);
    final logPath = p.join(updateDir.path, logFileName);
    final errorMarkerPath = p.join(updateDir.path, errorMarkerFileName);

    final errorMarkerFile = File(errorMarkerPath);
    if (await errorMarkerFile.exists()) {
      await errorMarkerFile.delete();
    }

    final scriptContent = buildPowerShellUpdaterScript(
      targetPid: pid,
      zipPath: zipPath,
      stagingRootDir: stagingRootDir,
      sourceDir: sourceDir.path,
      installDir: installDir,
      exeName: exeName,
      logPath: logPath,
      errorMarkerPath: errorMarkerPath,
    );

    // Tulis dengan UTF-8 BOM agar Windows PowerShell 5.1 membaca karakter non-ASCII dengan benar
    final scriptBytes = <int>[0xEF, 0xBB, 0xBF, ...utf8.encode(scriptContent)];
    await File(scriptPath).writeAsBytes(scriptBytes, flush: true);

    // 2. Luncurkan updater secara terpisah melalui cmd start agar tetap hidup setelah exit(0)
    await Process.start(
      'cmd.exe',
      [
        '/c',
        'start',
        '""',
        '/min',
        'powershell.exe',
        '-NoProfile',
        '-ExecutionPolicy',
        'Bypass',
        '-WindowStyle',
        'Hidden',
        '-File',
        scriptPath,
      ],
      mode: ProcessStartMode.detached,
    );

    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (onBeforeExit != null) {
      await onBeforeExit();
    }

    exit(0);
  }

  @visibleForTesting
  String buildPowerShellUpdaterScript({
    required int targetPid,
    required String zipPath,
    required String stagingRootDir,
    required String sourceDir,
    required String installDir,
    required String exeName,
    required String logPath,
    required String errorMarkerPath,
  }) {
    String escapePs(String value) => value.replaceAll("'", "''");

    return '''
param([switch]\$Elevated)

\$ErrorActionPreference = 'Stop'
\$ProgressPreference = 'SilentlyContinue'

\$targetPid = $targetPid
\$zipPath = '${escapePs(zipPath)}'
\$stagingRootDir = '${escapePs(stagingRootDir)}'
\$sourceDir = '${escapePs(sourceDir)}'
\$installDir = '${escapePs(installDir)}'
\$exeName = '${escapePs(exeName)}'
\$exePath = Join-Path \$installDir \$exeName
\$logPath = '${escapePs(logPath)}'
\$errorMarkerPath = '${escapePs(errorMarkerPath)}'

function Write-UpdateLog {
  param([string]\$Message)
  \$ts = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss.fff')
  Add-Content -Path \$logPath -Value "[\$ts] \$Message" -Encoding UTF8 -ErrorAction SilentlyContinue
}

function Test-DirectoryWritable {
  param([string]\$DirPath)
  try {
    \$probe = Join-Path \$DirPath ('.sollu_write_test_' + [System.Guid]::NewGuid().ToString('N') + '.tmp')
    [System.IO.File]::WriteAllText(\$probe, 'ok')
    Remove-Item -Path \$probe -Force -ErrorAction SilentlyContinue
    return \$true
  } catch {
    return \$false
  }
}

function Get-InstallDirProcesses {
  \$prefix = \$installDir.TrimEnd('\\') + '\\'
  return @(Get-Process -ErrorAction SilentlyContinue | Where-Object {
    try {
      if (\$_.Id -eq \$PID) { return \$false }
      \$procPath = \$_.Path
      \$procPath -and (
        \$procPath.Equals(\$exePath, [System.StringComparison]::OrdinalIgnoreCase) -or
        \$procPath.StartsWith(\$prefix, [System.StringComparison]::OrdinalIgnoreCase)
      )
    } catch {
      \$false
    }
  })
}

if (-not \$Elevated) {
  Set-Content -Path \$logPath -Value "=== Sollu POS Auto-Update Started ===" -Encoding UTF8 -ErrorAction SilentlyContinue
}

Write-UpdateLog "PID target: \$targetPid | InstallDir: \$installDir | SourceDir: \$sourceDir | Elevated: \$Elevated"

# 1. Tunggu proses aplikasi POS & helper di installDir berhenti (maks 15 detik), lalu paksa tutup bila masih aktif
for (\$i = 0; \$i -lt 30; \$i++) {
  \$byPid = Get-Process -Id \$targetPid -ErrorAction SilentlyContinue
  \$inDir = Get-InstallDirProcesses
  if (-not \$byPid -and \$inDir.Count -eq 0) {
    break
  }
  Start-Sleep -Milliseconds 500
}

\$remaining = @()
\$byPid = Get-Process -Id \$targetPid -ErrorAction SilentlyContinue
if (\$byPid) { \$remaining += \$byPid }
\$remaining += Get-InstallDirProcesses
\$remaining = \$remaining | Sort-Object Id -Unique

if (\$remaining.Count -gt 0) {
  foreach (\$proc in \$remaining) {
    Write-UpdateLog "Menghentikan paksa proses yang masih mengunci file: \$(\$proc.ProcessName) (PID \$(\$proc.Id))"
    Stop-Process -Id \$proc.Id -Force -ErrorAction SilentlyContinue
  }
  Start-Sleep -Milliseconds 1000
} else {
  Start-Sleep -Milliseconds 500
}
Write-UpdateLog "Proses aplikasi target telah berhenti."

# 2. Jika direktori instalasi tidak writable (mis. Program Files), jalankan ulang dengan elevasi UAC
if (-not \$Elevated -and -not (Test-DirectoryWritable -DirPath \$installDir)) {
  Write-UpdateLog "Direktori instalasi memerlukan hak administrator. Meminta elevasi UAC..."
  try {
    \$proc = Start-Process -FilePath "powershell.exe" -ArgumentList @(
      "-NoProfile",
      "-ExecutionPolicy", "Bypass",
      "-WindowStyle", "Hidden",
      "-File", \$PSCommandPath,
      "-Elevated"
    ) -Verb RunAs -Wait -PassThru
    if (\$proc.ExitCode -ne 0) {
      throw "Updater elevated keluar dengan kode \$(\$proc.ExitCode)"
    }
    exit 0
  } catch {
    \$errMsg = "Elevasi UAC gagal atau dibatalkan: \$(\$_.Exception.Message)"
    Write-UpdateLog \$errMsg
    Set-Content -Path \$errorMarkerPath -Value \$errMsg -Encoding UTF8
    Start-Process -FilePath \$exePath -WorkingDirectory \$installDir
    exit 1
  }
}

\$updateSucceeded = \$false
try {
  if (-not (Test-Path \$sourceDir)) {
    throw "Direktori staging sumber tidak ditemukan: \$sourceDir"
  }

  # 3. Bersihkan aset Flutter lama bila staging membawa folder data\\flutter_assets baru
  \$newAssetsDir = Join-Path \$sourceDir "data\\flutter_assets"
  \$oldAssetsDir = Join-Path \$installDir "data\\flutter_assets"
  if ((Test-Path \$newAssetsDir) -and (Test-Path \$oldAssetsDir)) {
    Write-UpdateLog "Membersihkan aset lama di \$oldAssetsDir"
    Remove-Item -Path \$oldAssetsDir -Recurse -Force -ErrorAction SilentlyContinue
  }

  # 4. Salin seluruh file baru ke direktori instalasi menggunakan robocopy dengan retry
  Write-UpdateLog "Menyalin file pembaruan ke \$installDir..."
  \$roboOutput = & robocopy \$sourceDir \$installDir /E /R:15 /W:2 /NP /NJH /NJS 2>&1
  \$roboExit = \$LASTEXITCODE
  \$roboErrors = @()
  foreach (\$line in \$roboOutput) {
    \$lineStr = \$line.ToString().Trim()
    if (\$lineStr) {
      Write-UpdateLog "robocopy: \$lineStr"
      if (\$lineStr -match 'ERROR') {
        \$roboErrors += \$lineStr
      }
    }
  }
  if (\$roboExit -ge 8) {
    if (\$roboErrors.Count -gt 0) {
      \$summary = (\$roboErrors | Select-Object -First 5) -join ' | '
      Write-UpdateLog "Ringkasan error robocopy: \$summary"
    }
    throw "Robocopy gagal menyalin file pembaruan (kode keluar: \$roboExit)"
  }

  # 5. Bersihkan file sementara hanya ketika penyalinan berhasil
  Remove-Item -Path \$stagingRootDir -Recurse -Force -ErrorAction SilentlyContinue
  Remove-Item -Path \$zipPath -Force -ErrorAction SilentlyContinue
  \$updateSucceeded = \$true
  Write-UpdateLog "Pembaruan selesai diterapkan (robocopy exit \$roboExit)."
} catch {
  \$errMsg = \$_.Exception.Message
  Write-UpdateLog "ERROR pembaruan: \$errMsg"
  Set-Content -Path \$errorMarkerPath -Value \$errMsg -Encoding UTF8
} finally {
  Write-UpdateLog "Menjalankan ulang aplikasi: \$exePath (success=\$updateSucceeded)"
  Start-Process -FilePath \$exePath -WorkingDirectory \$installDir
}

if (-not \$updateSucceeded) {
  exit 1
}
''';
  }
}
