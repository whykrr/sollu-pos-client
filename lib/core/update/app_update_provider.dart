import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/config/app_config.dart';
import 'package:sollu_pos_client/core/update/app_update_manifest.dart';
import 'package:sollu_pos_client/core/update/app_update_service.dart';

enum AppUpdateStatus {
  idle,
  checking,
  upToDate,
  downloading,
  readyToInstall,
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
  AppUpdateState build() => const AppUpdateState();

  /// Mengecek dan mengunduh pembaruan di background saat startup (khusus Windows).
  /// Error jaringan diabaikan secara silent agar tidak mengganggu kasir saat offline.
  Future<void> checkAndDownloadInBackground() async {
    if (!Platform.isWindows) return;
    final manifestUrl = AppConfig.appUpdateManifestUrl;
    if (manifestUrl.isEmpty) return;
    if (state.status == AppUpdateStatus.checking ||
        state.status == AppUpdateStatus.downloading ||
        state.status == AppUpdateStatus.readyToInstall) {
      return;
    }

    await checkForUpdates(silentOnError: true);
  }

  /// Mengecek ketersediaan pembaruan (dapat dipanggil manual dari Settings).
  Future<void> checkForUpdates({bool silentOnError = false}) async {
    if (!Platform.isWindows) return;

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

  Future<void> restartAndInstall() async {
    final zipPath = state.downloadedZipPath;
    if (zipPath == null || zipPath.isEmpty) return;

    final service = ref.read(appUpdateServiceProvider);
    await service.applyWindowsUpdateAndRestart(zipPath);
  }
}
