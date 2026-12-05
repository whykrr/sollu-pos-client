import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sollu_pos_client/core/services/local_error_log_service.dart';

void main() {
  late Directory tempRoot;

  setUp(() async {
    tempRoot = await Directory.systemTemp.createTemp('sollu_local_log_test_');
  });

  tearDown(() async {
    if (await tempRoot.exists()) {
      await tempRoot.delete(recursive: true);
    }
  });

  test('writes formatted error entry to daily log file', () async {
    final fixedNow = DateTime(2026, 12, 5, 14, 30, 15);
    final service = LocalErrorLogService(
      getSupportDir: () async => tempRoot,
      now: () => fixedNow,
    );

    await service.writeError(
      exception: StateError('Printer timeout'),
      stackTrace: StackTrace.fromString('#0 printReceipt (printer.dart:42)'),
      appVersion: '1.2.0 (1)',
      deviceInfo: {
        'platform': 'windows',
        'computerName': 'KASIR-01',
        'productName': 'Windows 11 Pro',
        'displayVersion': '23H2',
      },
      extraContext: {'outlet_id': 7, 'stage': 'checkout'},
    );

    final logFile = File(p.join(tempRoot.path, 'logs', 'error-2026-12-05.log'));
    expect(await logFile.exists(), isTrue);

    final content = await logFile.readAsString();
    expect(content, contains('[2026-12-05T14:30:15.000] ERROR'));
    expect(content, contains('AppVersion: 1.2.0 (1)'));
    expect(
      content,
      contains('Platform: windows | Computer: KASIR-01 | OS: Windows 11 Pro 23H2'),
    );
    expect(content, contains('Context: {"outlet_id":7,"stage":"checkout"}'));
    expect(content, contains('Exception: Bad state: Printer timeout'));
    expect(content, contains('#0 printReceipt (printer.dart:42)'));
  });

  test('enforces maxFileSizeBytes cap and writes cap marker only once', () async {
    final fixedNow = DateTime(2026, 12, 5, 10, 0);
    final service = LocalErrorLogService(
      getSupportDir: () async => tempRoot,
      now: () => fixedNow,
      maxFileSizeBytes: 350,
    );

    await service.writeError(
      exception: 'First error that fits within cap',
      appVersion: '1.2.0 (1)',
    );
    await service.writeError(
      exception: 'Second error with a very long payload ${'x' * 400}',
      appVersion: '1.2.0 (1)',
    );
    await service.writeError(
      exception: 'Third error after cap reached',
      appVersion: '1.2.0 (1)',
    );

    final logFile = File(p.join(tempRoot.path, 'logs', 'error-2026-12-05.log'));
    final content = await logFile.readAsString();
    expect(content, contains('First error that fits within cap'));
    expect(content, isNot(contains('Second error with a very long payload')));
    expect(content, isNot(contains('Third error after cap reached')));
    expect('[LOG_CAP_REACHED]'.allMatches(content).length, 1);
  });

  test('cleanupOldLogs removes logs older than 14 days and keeps recent/non-log files', () async {
    final fixedNow = DateTime(2026, 12, 20, 9, 0);
    final logsDir = Directory(p.join(tempRoot.path, 'logs'))..createSync();

    final expired1 = File(p.join(logsDir.path, 'error-2026-12-01.log'))
      ..writeAsStringSync('old1');
    final expired2 = File(p.join(logsDir.path, 'error-2026-12-05.log'))
      ..writeAsStringSync('old2');
    final boundaryKeep = File(p.join(logsDir.path, 'error-2026-12-06.log'))
      ..writeAsStringSync('boundary');
    final recentKeep = File(p.join(logsDir.path, 'error-2026-12-19.log'))
      ..writeAsStringSync('recent');
    final unrelatedFile = File(p.join(logsDir.path, 'notes.txt'))
      ..writeAsStringSync('keep');

    final service = LocalErrorLogService(
      getSupportDir: () async => tempRoot,
      now: () => fixedNow,
      retentionDays: 14,
    );

    final deleted = await service.cleanupOldLogs();
    expect(deleted, 2);
    expect(await expired1.exists(), isFalse);
    expect(await expired2.exists(), isFalse);
    expect(await boundaryKeep.exists(), isTrue);
    expect(await recentKeep.exists(), isTrue);
    expect(await unrelatedFile.exists(), isTrue);
  });

  test('serializes concurrent writeError calls without losing entries', () async {
    final fixedNow = DateTime(2026, 12, 5, 15, 0);
    final service = LocalErrorLogService(
      getSupportDir: () async => tempRoot,
      now: () => fixedNow,
    );

    await Future.wait(
      List.generate(
        10,
        (i) => service.writeError(exception: 'Concurrent error #$i'),
      ),
    );

    final logFile = File(p.join(tempRoot.path, 'logs', 'error-2026-12-05.log'));
    final content = await logFile.readAsString();
    for (var i = 0; i < 10; i++) {
      expect(content, contains('Concurrent error #$i'));
    }
  });
}
