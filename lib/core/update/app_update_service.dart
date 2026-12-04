import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;

import 'package:sollu_pos_client/core/update/app_update_manifest.dart';

/// Service untuk mengecek, mengunduh, memverifikasi, dan menerapkan pembaruan
/// aplikasi Windows secara otomatis dari Cloudflare R2 tanpa melalui installer.
class AppUpdateService {
  final Dio _dio;

  AppUpdateService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(minutes: 5),
              ),
            );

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
    final tempRoot = tempRootOverride ?? Directory.systemTemp;
    final updateDir = Directory(p.join(tempRoot.path, 'sollu_pos_update'));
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
    return digest.toString().toLowerCase() == expectedSha256.trim().toLowerCase();
  }

  /// Menjalankan helper PowerShell secara detached untuk menimpa file instalasi
  /// setelah proses aplikasi keluar, lalu menutup aplikasi saat ini.
  Future<void> applyWindowsUpdateAndRestart(String zipPath) async {
    if (!Platform.isWindows) {
      throw UnsupportedError(
        'Self-replacing ZIP update hanya didukung pada platform Windows.',
      );
    }

    final exeFile = File(Platform.resolvedExecutable);
    final installDir = exeFile.parent.path;
    final exeName = p.basename(exeFile.path);
    final updateDir = Directory(p.join(Directory.systemTemp.path, 'sollu_pos_update'));
    if (!await updateDir.exists()) {
      await updateDir.create(recursive: true);
    }

    final stagingDir = p.join(updateDir.path, 'staging');
    final scriptPath = p.join(updateDir.path, 'apply_update.ps1');
    final currentPid = pid;

    final scriptContent = _buildPowerShellUpdaterScript(
      targetPid: currentPid,
      zipPath: zipPath,
      stagingDir: stagingDir,
      installDir: installDir,
      exeName: exeName,
    );

    await File(scriptPath).writeAsString(scriptContent, flush: true);

    await Process.start(
      'powershell.exe',
      [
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

    exit(0);
  }

  String _buildPowerShellUpdaterScript({
    required int targetPid,
    required String zipPath,
    required String stagingDir,
    required String installDir,
    required String exeName,
  }) {
    String escapePs(String value) => value.replaceAll("'", "''");

    return '''
\$ErrorActionPreference = 'Stop'
\$targetPid = $targetPid
\$zipPath = '${escapePs(zipPath)}'
\$stagingDir = '${escapePs(stagingDir)}'
\$installDir = '${escapePs(installDir)}'
\$exePath = Join-Path \$installDir '${escapePs(exeName)}'

# 1. Tunggu proses aplikasi POS benar-benar berhenti (maks 20 detik)
for (\$i = 0; \$i -lt 40; \$i++) {
  if (-not (Get-Process -Id \$targetPid -ErrorAction SilentlyContinue)) {
    break
  }
  Start-Sleep -Milliseconds 500
}

# 2. Ekstrak ZIP ke folder staging
if (Test-Path \$stagingDir) {
  Remove-Item -Path \$stagingDir -Recurse -Force
}
Expand-Archive -Path \$zipPath -DestinationPath \$stagingDir -Force

# 3. Salin seluruh file baru ke direktori instalasi
Copy-Item -Path (Join-Path \$stagingDir '*') -Destination \$installDir -Recurse -Force

# 4. Bersihkan file sementara
Remove-Item -Path \$stagingDir -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -Path \$zipPath -Force -ErrorAction SilentlyContinue

# 5. Jalankan ulang aplikasi POS
Start-Process -FilePath \$exePath -WorkingDirectory \$installDir
''';
  }
}
