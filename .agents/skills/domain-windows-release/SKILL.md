---
name: domain-windows-release
description: >-
  Zero-scan technical reference for Sollu POS Windows ZIP self-update, failed update error reporting
  to /v1/pos/logs/error, APP_PUBLISHER .env wiring with AppData migration, and Settings Developer Mode
  storage diagnostics. Activate when modifying Windows auto-update, installer/CMake metadata,
  ErrorLoggingService, or Developer Mode.
---
# Windows Self-Update, Publisher `.env`, Error Reporting & Mode Developer

## 1. Windows ZIP Self-Update Pipeline (`AppUpdateService` & `AppUpdateNotifier`)
- **Pre-Exit (Apps masih berjalan):**
  1. `downloadAndVerify()` simpan ZIP di `%TEMP%\sollu_pos_update\update-<tag>.zip` & cek SHA-256.
  2. `prepareStagingDirectory()` ekstrak via `.NET [System.IO.Compression.ZipFile]::ExtractToDirectory` ke `staging\`, cek `sollu_pos_app.exe` (mendukung flat atau 1 sub-folder pembungkus). Gagal ekstrak/EXE hilang → abort sebelum `exit(0)`.
  3. `recordPendingUpdateAttempt()` tulis `pending_update_attempt.json` (`target_version`, `target_build_number`, `target_tag`, `from_version`, `install_dir`).
  4. Tulis `apply_update.ps1` dengan **UTF-8 BOM (`0xEF 0xBB 0xBF`)** agar PowerShell 5.1 aman terhadap path non-ASCII.
  5. Luncurkan via `cmd.exe /c start "" /min powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File <script>` (`ProcessStartMode.detached`), tunggu `200ms`, jalankan `onBeforeExit` (`databaseProvider.close()` + `WindowService.prepareForUpdateExit()`), lalu `exit(0)`.
- **Post-Exit (`apply_update.ps1`):**
  - Wajib `$ProgressPreference = 'SilentlyContinue'` & log ke `%TEMP%\sollu_pos_update\apply_update.log`.
  - Tunggu PID target + seluruh proses `sollu_pos_app.exe` di `$installDir` berhenti (maks 30s + jeda 500ms).
  - Cek tulis (`Test-DirectoryWritable`); jika ditolak (mis. `Program Files`), re-run via `Start-Process powershell.exe -Verb RunAs -Wait -PassThru` (`-Elevated`).
  - Hapus `data\flutter_assets` lama bila staging membawanya, lalu salin via `robocopy <source> <installDir> /E /R:10 /W:1 /NP /NJH /NJS`. **Exit code `< 8` = sukses; `>= 8` = error.**
  - Bungkus dalam `try { ... } catch { Set-Content last_update_error.txt } finally { Start-Process $exePath }` agar aplikasi selalu terbuka ulang.

## 2. Pelaporan Log Error Gagal Update (`ErrorLoggingService`)
- **3 Skenario Terdeteksi:**
  - `pre_exit`: exception pada `restartAndInstall()` sebelum keluar.
  - `post_exit_script`: `evaluateStartupUpdateResult()` menemukan `last_update_error.txt` saat startup.
  - `version_mismatch`: `pending_update_attempt.json` ada tanpa error marker, namun `targetManifest.isNewerThan(currentVersion, currentBuildNumber)` masih `true` (script mati paksa di tengah jalan).
- **Kontrak `/v1/pos/logs/error` (`LogController.php`):**
  - Dilindungi `auth:sanctum` + `pos.device`; Discord embed memotong `error` (1024), `stack_trace` (1018), dan `device_info` (1010) serta hanya forward di production (`kReleaseMode` di klien).
  - `ErrorLoggingService.logError(...)` wajib mengisi `deviceInfo.windowsInfo`, menggabungkan `extraContext`, mengecek `secureStorage.getToken()`, dan mengembalikan `Future<bool>`.
  - Gunakan tail `apply_update.log` (maks ~900 chars) sebagai `stack_trace`.
- **Offline/Unpaired Retry:** Jika `logError` mengembalikan `false`, pertahankan `pending_update_error_report.json`; flush ulang pada startup, `checkForUpdates()`, dan listener `connectivityProvider` saat kembali online.

## 3. Publisher via `.env` & Migrasi `AppData`
- Sumber SSOT: `APP_PUBLISHER` di `.env` / `.env.example` / `.env.prod` (default `'Sollu'`).
- **Build Wiring:**
  - Dart runtime: `AppConfig.appPublisher` (`.env` → `--dart-define=APP_PUBLISHER`).
  - Windows Binary: `windows/runner/CMakeLists.txt` mem-parse `.env` → `FLUTTER_APP_PUBLISHER` → `Runner.rc` (`CompanyName` & `LegalCopyright`).
  - Installer: `sollu_pos_setup.iss` (`#ifndef MyAppPublisher`) menerima `/DMyAppPublisher` dari `build_and_deploy.yml`.
- **Migrasi Wajib:** Sebelum `SharedPreferences.getInstance()`, `main()` memanggil `WindowsStorageMigration.migrateLegacyAppDataIfNeeded()` untuk menyalin `shared_preferences.json` dari `%APPDATA%\com.example\sollu_pos_app\` ke `%APPDATA%\<APP_PUBLISHER>\sollu_pos_app\` bila target belum ada.

## 4. Mode Developer & Path Penyimpanan Windows
- **Aktivasi:** Tap 7x (jeda ≤ 2s) pada `Key('settings_app_version_tile')` → toggle `developerModeProvider` (`SharedPreferences`: `is_developer_mode`), nonaktifkan via `Key('developer_mode_switch')`.
- **7 Path di `StoragePathsService`:** `install_dir` (`Platform.resolvedExecutable` parent), `sqlite_db` (`Documents\sollu_pos.sqlite`), `documents_dir`, `app_support_dir` (`AppData\Roaming\<Publisher>\sollu_pos_app`), `update_cache_dir` (`%TEMP%\sollu_pos_update`), `update_log_file` (`apply_update.log`), `system_temp_dir` — masing-masing dengan aksi Salin & Buka di `explorer.exe` (`/select,<file>` untuk file).

## 5. File Map
- Update: `lib/core/update/{app_update_service.dart,app_update_provider.dart,update_banner.dart}`, `lib/core/services/window_service.dart`
- Error Log: `lib/core/services/error_logging_service.dart`, `lib/core/providers/error_logging_provider.dart`
- Publisher & Migration: `lib/core/config/app_config.dart`, `lib/core/services/windows_storage_migration.dart`, `windows/runner/{CMakeLists.txt,Runner.rc}`, `windows/installer/sollu_pos_setup.iss`, `.github/workflows/build_and_deploy.yml`
- Developer Mode: `lib/core/services/storage_paths_service.dart`, `lib/core/providers/preferences_provider.dart`, `lib/features/settings/presentation/pages/settings_screen.dart`
