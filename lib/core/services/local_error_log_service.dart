import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Menyimpan log error aplikasi secara lokal di `<appSupportDir>/logs/`
/// dengan rotasi file harian (`error-YYYY-MM-DD.log`), batas ukuran per file,
/// dan pembersihan otomatis log yang lebih tua dari [retentionDays].
class LocalErrorLogService {
  static const int defaultMaxFileSizeBytes = 5 * 1024 * 1024; // 5 MB
  static const int defaultRetentionDays = 14;
  static const String _capMarker =
      '[LOG_CAP_REACHED] Ukuran maksimum log harian tercapai; entri berikutnya diabaikan.';

  static final RegExp _logFilePattern = RegExp(
    r'^error-(\d{4})-(\d{2})-(\d{2})\.log$',
  );

  final Future<Directory> Function() _getSupportDir;
  final DateTime Function() _now;
  final int _maxFileSizeBytes;
  final int _retentionDays;

  Future<void> _writeQueue = Future<void>.value();

  LocalErrorLogService({
    Future<Directory> Function()? getSupportDir,
    DateTime Function()? now,
    this._maxFileSizeBytes = defaultMaxFileSizeBytes,
    this._retentionDays = defaultRetentionDays,
  }) : _getSupportDir = getSupportDir ?? getApplicationSupportDirectory,
       _now = now ?? DateTime.now;

  /// Mengembalikan nama file log untuk tanggal [date], mis. `error-2026-12-05.log`.
  static String fileNameForDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return 'error-$y-$m-$d.log';
  }

  /// Mengembalikan direktori `<appSupportDir>/logs`.
  Future<Directory> getLogsDirectory() async {
    final supportDir = await _getSupportDir();
    return Directory(p.join(supportDir.path, 'logs'));
  }

  /// Mengembalikan file log untuk hari ini (`_now()`).
  Future<File> getTodayLogFile() async {
    final logsDir = await getLogsDirectory();
    return File(p.join(logsDir.path, fileNameForDate(_now())));
  }

  /// Menambahkan satu entri error ke file log harian secara berurutan (serialized).
  /// Tidak melempar exception agar tidak memicu infinite error loop.
  Future<void> writeError({
    required Object exception,
    StackTrace? stackTrace,
    String? appVersion,
    Map<String, dynamic>? deviceInfo,
    Map<String, dynamic>? extraContext,
  }) {
    final completer = Completer<void>();
    _writeQueue = _writeQueue
        .then(
          (_) => _writeEntry(
            exception: exception,
            stackTrace: stackTrace,
            appVersion: appVersion,
            deviceInfo: deviceInfo,
            extraContext: extraContext,
          ),
        )
        .catchError((Object e) {
          debugPrint('[LocalErrorLogService] Gagal menulis log lokal: $e');
        })
        .whenComplete(completer.complete);
    return completer.future;
  }

  Future<void> _writeEntry({
    required Object exception,
    StackTrace? stackTrace,
    String? appVersion,
    Map<String, dynamic>? deviceInfo,
    Map<String, dynamic>? extraContext,
  }) async {
    if (kIsWeb) return;

    final logsDir = await getLogsDirectory();
    if (!await logsDir.exists()) {
      await logsDir.create(recursive: true);
    }

    final file = File(p.join(logsDir.path, fileNameForDate(_now())));
    final exists = await file.exists();
    if (exists) {
      final currentSize = await file.length();
      if (currentSize >= _maxFileSizeBytes) {
        await _appendCapMarkerOnceIfNeeded(file);
        return;
      }
    }

    final entry = _formatEntry(
      timestamp: _now(),
      exception: exception,
      stackTrace: stackTrace,
      appVersion: appVersion,
      deviceInfo: deviceInfo,
      extraContext: extraContext,
    );

    final entryBytes = utf8.encode(entry).length;
    final currentSize = exists ? await file.length() : 0;
    if (currentSize > 0 && currentSize + entryBytes > _maxFileSizeBytes) {
      await _appendCapMarkerOnceIfNeeded(file);
      return;
    }

    await file.writeAsString(entry, mode: FileMode.append, flush: true);
  }

  Future<void> _appendCapMarkerOnceIfNeeded(File file) async {
    try {
      final tail = await _readTail(file, 512);
      if (tail.contains(_capMarker)) return;
      await file.writeAsString(
        '\n$_capMarker\n',
        mode: FileMode.append,
        flush: true,
      );
    } catch (_) {}
  }

  Future<String> _readTail(File file, int maxBytes) async {
    final len = await file.length();
    final start = len > maxBytes ? len - maxBytes : 0;
    final raf = await file.open();
    try {
      await raf.setPosition(start);
      final bytes = await raf.read(len - start);
      return utf8.decode(bytes, allowMalformed: true);
    } finally {
      await raf.close();
    }
  }

  String _formatEntry({
    required DateTime timestamp,
    required Object exception,
    StackTrace? stackTrace,
    String? appVersion,
    Map<String, dynamic>? deviceInfo,
    Map<String, dynamic>? extraContext,
  }) {
    final buf = StringBuffer()
      ..writeln('=' * 80)
      ..writeln('[${timestamp.toIso8601String()}] ERROR');

    if (appVersion != null && appVersion.isNotEmpty) {
      buf.writeln('AppVersion: $appVersion');
    }

    if (deviceInfo != null && deviceInfo.isNotEmpty) {
      final summaryParts = <String>[];
      final platform = deviceInfo['platform'];
      final computerName = deviceInfo['computerName'];
      final productName = deviceInfo['productName'];
      final displayVersion = deviceInfo['displayVersion'];
      final model = deviceInfo['model'];
      if (platform != null) summaryParts.add('Platform: $platform');
      if (computerName != null) summaryParts.add('Computer: $computerName');
      if (productName != null) {
        final ver = displayVersion != null ? ' $displayVersion' : '';
        summaryParts.add('OS: $productName$ver');
      } else if (model != null) {
        summaryParts.add('Model: $model');
      }
      if (summaryParts.isNotEmpty) {
        buf.writeln(summaryParts.join(' | '));
      }
    }

    if (extraContext != null && extraContext.isNotEmpty) {
      try {
        buf.writeln('Context: ${jsonEncode(extraContext)}');
      } catch (_) {
        buf.writeln('Context: $extraContext');
      }
    }

    buf.writeln('Exception: $exception');
    if (stackTrace != null && stackTrace.toString().trim().isNotEmpty) {
      buf.writeln('StackTrace:');
      buf.writeln(stackTrace.toString().trimRight());
    }
    buf.writeln();
    return buf.toString();
  }

  /// Menghapus file log `error-YYYY-MM-DD.log` yang berusia lebih dari [_retentionDays].
  Future<int> cleanupOldLogs() async {
    if (kIsWeb) return 0;
    try {
      final logsDir = await getLogsDirectory();
      if (!await logsDir.exists()) return 0;

      final today = _now();
      final todayDate = DateTime(today.year, today.month, today.day);
      final cutoffDate = todayDate.subtract(Duration(days: _retentionDays));
      var deletedCount = 0;

      await for (final entity in logsDir.list(followLinks: false)) {
        if (entity is! File) continue;
        final name = p.basename(entity.path);
        final match = _logFilePattern.firstMatch(name);
        if (match == null) continue;

        final year = int.tryParse(match.group(1)!);
        final month = int.tryParse(match.group(2)!);
        final day = int.tryParse(match.group(3)!);
        if (year == null || month == null || day == null) continue;

        final fileDate = DateTime(year, month, day);
        if (fileDate.isBefore(cutoffDate)) {
          try {
            await entity.delete();
            deletedCount++;
          } catch (_) {}
        }
      }
      return deletedCount;
    } catch (e) {
      debugPrint('[LocalErrorLogService] Gagal membersihkan log lama: $e');
      return 0;
    }
  }
}
