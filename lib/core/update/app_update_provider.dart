import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/config/app_config.dart';
import 'package:sollu_pos_client/core/database/database_provider.dart';
import 'package:sollu_pos_client/core/providers/connectivity_provider.dart';
import 'package:sollu_pos_client/core/providers/error_logging_provider.dart';
import 'package:sollu_pos_client/core/services/window_service.dart';
import 'package:sollu_pos_client/core/update/app_update_manifest.dart';
import 'package:sollu_pos_client/core/update/app_update_service.dart';

enum AppUpdateStatus {
  idle,
  checking,
  upToDate,
  downloading,
  readyToInstall,
  installing,
  error,
}

class AppUpdateState {
  final AppUpdateStatus status;
  final double progress;
  final AppUpdateManifest? manifest;
  final String? downloadedZipPath;
  final String? errorMessage;
  final bool bannerDismissed;

  const AppUpdateState({
    this.status = AppUpdateStatus.idle,
    this.progress = 0.0,
    this.manifest,
    this.downloadedZipPath,
    this.errorMessage,
    this.bannerDismissed = false,
  });

  AppUpdateState copyWith({
    AppUpdateStatus? status,
    double? progress,
    AppUpdateManifest? manifest,
    String? downloadedZipPath,
    String? errorMessage,
    bool? bannerDismissed,
  }) {
    return AppUpdateState(
      status: status ?? this.status,
      progress: progress ?? this.progress,
      manifest: manifest ?? this.manifest,
      downloadedZipPath: downloadedZipPath ?? this.downloadedZipPath,
      errorMessage: errorMessage,
      bannerDismissed: bannerDismissed ?? this.bannerDismissed,
    );
  }
}

final appUpdateServiceProvider = Provider<AppUpdateService>((ref) {
  return AppUpdateService();
});

final appUpdateProvider = NotifierProvider<AppUpdateNotifier, AppUpdateState>(
  AppUpdateNotifier.new,
);

class AppUpdateNotifier extends Notifier<AppUpdateState> {
  @override
  AppUpdateState build() {
    if (!kIsWeb && Platform.isWindows) {
      try {
        ref.listen<bool>(connectivityProvider, (prev, isOnline) {
          if (prev != true && isOnline) {
            unawaited(flushPendingUpdateErrorReports());
          }
        });
      } catch (_) {}
    }
    return const AppUpdateState();
  }

  /// Mengecek dan mengunduh pembaruan di background saat startup (khusus Windows).
  /// Sekaligus mengevaluasi kegagalan update sebelumnya dan mengirim log error.
  Future<void> checkAndDownloadInBackground() async {
    if (!Platform.isWindows) return;

    final startupReport = await evaluateAndReportStartupUpdate();
    if (startupReport != null) {
      state = state.copyWith(
        status: AppUpdateStatus.error,
        errorMessage:
            'Pembaruan sebelumnya gagal diterapkan (${startupReport.stage}). Silakan coba perbarui ulang.',
      );
      return;
    }

    final manifestUrl = AppConfig.appUpdateManifestUrl;
    if (manifestUrl.isEmpty) return;
    if (state.status == AppUpdateStatus.checking ||
        state.status == AppUpdateStatus.downloading ||
        state.status == AppUpdateStatus.readyToInstall ||
        state.status == AppUpdateStatus.installing) {
      return;
    }

    await checkForUpdates(silentOnError: true);
  }

  /// Mengevaluasi hasil update sebelumnya (script error / version mismatch)
  /// dan mencoba mengirim laporan ke backend/Discord.
  Future<UpdateFailureReport?> evaluateAndReportStartupUpdate({
    String? currentVersionOverride,
    String? currentBuildNumberOverride,
    Directory? tempRootOverride,
    bool? releaseModeOverride,
  }) async {
    final service = ref.read(appUpdateServiceProvider);
    final report = await service.evaluateStartupUpdateResult(
      currentVersion: currentVersionOverride ?? AppConfig.appVersion,
      currentBuildNumber: currentBuildNumberOverride ?? AppConfig.buildNumber,
      tempRootOverride: tempRootOverride,
    );

    await flushPendingUpdateErrorReports(
      tempRootOverride: tempRootOverride,
      releaseModeOverride: releaseModeOverride,
    );

    return report;
  }

  /// Mengirim ulang laporan kegagalan update yang masih tertunda saat offline/belum pairing.
  Future<bool> flushPendingUpdateErrorReports({
    Directory? tempRootOverride,
    bool? releaseModeOverride,
  }) async {
    final service = ref.read(appUpdateServiceProvider);
    final pending = await service.loadPendingErrorReport(
      tempRootOverride: tempRootOverride,
    );
    if (pending == null) return true;

    final sent = await _dispatchErrorReport(
      pending,
      releaseModeOverride: releaseModeOverride,
    );
    if (sent) {
      await service.clearPendingErrorReport(tempRootOverride: tempRootOverride);
    }
    return sent;
  }

  Future<bool> _dispatchErrorReport(
    UpdateFailureReport report, {
    StackTrace? stackTrace,
    bool? releaseModeOverride,
  }) async {
    final logger = ref.read(errorLoggingServiceProvider);
    final summary =
        '[Windows Auto-Update Failed | ${report.stage}] '
        '${report.fromVersion} (${report.fromBuildNumber}) -> '
        '${report.targetVersion} (${report.targetBuildNumber}): ${report.message}';
    final traceText = report.logTail != null && report.logTail!.isNotEmpty
        ? StackTrace.fromString(report.logTail!)
        : stackTrace;

    return logger.logError(
      summary,
      traceText,
      extraContext: report.toErrorContext(),
      releaseModeOverride: releaseModeOverride,
    );
  }

  /// Mengecek ketersediaan pembaruan (dapat dipanggil manual dari Settings).
  Future<void> checkForUpdates({bool silentOnError = false}) async {
    if (!Platform.isWindows) return;

    unawaited(flushPendingUpdateErrorReports());

    final manifestUrl = AppConfig.appUpdateManifestUrl;
    if (manifestUrl.isEmpty) {
      if (!silentOnError) {
        state = state.copyWith(
          status: AppUpdateStatus.error,
          errorMessage: 'Layanan pembaruan otomatis belum tersedia.',
        );
      }
      return;
    }

    state = state.copyWith(
      status: AppUpdateStatus.checking,
      progress: 0.0,
      errorMessage: null,
    );

    try {
      final service = ref.read(appUpdateServiceProvider);
      final manifest = await service.fetchManifest(manifestUrl);

      if (!manifest.isNewerThan(AppConfig.appVersion, AppConfig.buildNumber)) {
        state = state.copyWith(
          status: AppUpdateStatus.upToDate,
          manifest: manifest,
        );
        return;
      }

      state = state.copyWith(
        status: AppUpdateStatus.downloading,
        manifest: manifest,
        progress: 0.0,
      );

      final zipPath = await service.downloadAndVerify(
        manifest,
        onProgress: (progress) {
          state = state.copyWith(
            status: AppUpdateStatus.downloading,
            progress: progress,
          );
        },
      );

      state = state.copyWith(
        status: AppUpdateStatus.readyToInstall,
        progress: 1.0,
        manifest: manifest,
        downloadedZipPath: zipPath,
        bannerDismissed: false,
      );
    } catch (e) {
      debugPrint('Info Auto-Update: $e');
      if (silentOnError) {
        state = const AppUpdateState(status: AppUpdateStatus.idle);
      } else {
        state = state.copyWith(
          status: AppUpdateStatus.error,
          errorMessage:
              'Gagal memeriksa pembaruan. Periksa koneksi internet dan coba lagi.',
        );
      }
    }
  }

  void dismissBanner() {
    state = state.copyWith(bannerDismissed: true);
  }

  Future<void> restartAndInstall({
    Directory? tempRootOverride,
    bool? releaseModeOverride,
  }) async {
    final zipPath = state.downloadedZipPath;
    if (zipPath == null || zipPath.isEmpty) return;
    if (state.status == AppUpdateStatus.installing) return;

    final previousManifest = state.manifest;
    state = state.copyWith(
      status: AppUpdateStatus.installing,
      errorMessage: null,
    );

    final service = ref.read(appUpdateServiceProvider);
    try {
      await service.applyWindowsUpdateAndRestart(
        zipPath,
        manifest: previousManifest,
        currentVersion: AppConfig.appVersion,
        currentBuildNumber: AppConfig.buildNumber,
        onBeforeExit: () async {
          try {
            await ref.read(databaseProvider).close();
          } catch (_) {}
          await WindowService.prepareForUpdateExit();
        },
      );
    } catch (e, stackTrace) {
      debugPrint('Gagal menerapkan pembaruan Windows: $e');
      final report = UpdateFailureReport(
        stage: 'pre_exit',
        message: e.toString(),
        logTail: stackTrace.toString(),
        targetVersion: previousManifest?.version ?? 'unknown',
        targetBuildNumber: previousManifest?.buildNumber ?? 0,
        targetTag: previousManifest?.tag ?? 'unknown',
        fromVersion: AppConfig.appVersion,
        fromBuildNumber: AppConfig.buildNumber,
        installDir: File(Platform.resolvedExecutable).parent.path,
        occurredAt: DateTime.now().toUtc().toIso8601String(),
      );
      await service.savePendingErrorReport(
        report,
        tempRootOverride: tempRootOverride,
      );
      final sent = await _dispatchErrorReport(
        report,
        stackTrace: stackTrace,
        releaseModeOverride: releaseModeOverride,
      );
      if (sent) {
        await service.clearPendingErrorReport(
          tempRootOverride: tempRootOverride,
        );
      }

      state = state.copyWith(
        status: AppUpdateStatus.error,
        manifest: previousManifest,
        downloadedZipPath: zipPath,
        errorMessage:
            'Gagal memulai pembaruan aplikasi. Silakan periksa log atau coba lagi.',
      );
    }
  }
}
