import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sollu_pos_client/core/config/app_config.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/services/error_logging_service.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/core/services/secure_storage_service.dart';
import 'package:sollu_pos_client/core/sync/data/sync_outbox_dao.dart';

/// Builds sanitized diagnostic bundles for hanging/failed POS sync operations,
/// supporting clipboard copy, local JSON file export, and 1-click reporting to backend/Discord.
class SyncDiagnosticService {
  static const Set<String> _sensitiveKeys = {
    'pin',
    'supervisor_pin',
    'password',
    'token',
    'access_token',
    'authorization',
    'hardware_signature',
  };

  final SyncOutboxDao _outboxDao;
  final ErrorLoggingService _errorLoggingService;
  final OutletSettingsService _outletSettingsService;
  final SecureStorageService _secureStorage;

  SyncDiagnosticService({
    required SyncOutboxDao outboxDao,
    required ErrorLoggingService errorLoggingService,
    required OutletSettingsService outletSettingsService,
    required SecureStorageService secureStorage,
  }) : _outboxDao = outboxDao,
       _errorLoggingService = errorLoggingService,
       _outletSettingsService = outletSettingsService,
       _secureStorage = secureStorage;

  /// Recursively redacts sensitive credential keys before exporting or uploading payloads.
  dynamic sanitizeJsonValue(dynamic value) {
    if (value is Map) {
      return value.map((key, val) {
        final keyStr = key.toString();
        if (_sensitiveKeys.contains(keyStr.toLowerCase())) {
          return MapEntry(keyStr, '[REDACTED]');
        }
        return MapEntry(keyStr, sanitizeJsonValue(val));
      });
    }
    if (value is List) {
      return value.map(sanitizeJsonValue).toList();
    }
    return value;
  }

  /// Parses and sanitizes an outbox item's payload JSON string.
  dynamic parseAndSanitizePayload(String payloadJson) {
    try {
      final decoded = jsonDecode(payloadJson);
      return sanitizeJsonValue(decoded);
    } catch (_) {
      return {'_raw_unparseable_payload': payloadJson};
    }
  }

  Future<Map<String, dynamic>> buildDiagnosticBundle({
    String? developerNote,
    String? onlyIdempotencyKey,
  }) async {
    final syncState = await _outboxDao.getSyncState();
    final allManageable = await _outboxDao.watchAllManageableOutbox().first;
    final items = onlyIdempotencyKey == null
        ? allManageable
        : allManageable
              .where((e) => e.idempotencyKey == onlyIdempotencyKey)
              .toList();
    final logs = await _outboxDao.watchRecentLogs(limit: 20).first;
    final profile = _outletSettingsService.getOutletProfile();
    final deviceUuid = await _secureStorage.getDeviceUuid();
    final outletDeviceId = await _secureStorage.getOutletDeviceId();

    final serializedOutbox = <Map<String, dynamic>>[];
    for (final entry in items) {
      final reservations = await _outboxDao.getReservationsForOutboxKey(
        entry.idempotencyKey,
      );
      serializedOutbox.add({
        'sequence': entry.sequence,
        'idempotency_key': entry.idempotencyKey,
        'operation_type': entry.operationType,
        'entity_id': entry.entityId,
        'status': entry.status,
        'attempts': entry.attempts,
        'occurred_at': entry.occurredAt.toIso8601String(),
        'next_retry_at': entry.nextRetryAt?.toIso8601String(),
        'last_error_code': entry.lastErrorCode,
        'last_error_message': entry.lastErrorMessage,
        'server_dead_letter_id': entry.serverDeadLetterId,
        'last_trace_id': entry.lastTraceId,
        'quarantined_at': entry.quarantinedAt?.toIso8601String(),
        'quarantine_note': entry.quarantineNote,
        'payload': parseAndSanitizePayload(entry.payloadJson),
        'local_stock_reservations': reservations
            .map(
              (r) => {
                'inventory_item_id': r.inventoryItemId,
                'delta_qty': r.deltaQty,
              },
            )
            .toList(),
      });
    }

    return {
      'generated_at': DateTime.now().toUtc().toIso8601String(),
      if (developerNote != null && developerNote.trim().isNotEmpty)
        'developer_note': developerNote.trim(),
      'app': {
        'name': AppConfig.appName,
        'version': AppConfig.appVersion,
        'build_number': AppConfig.buildNumber,
        'env': AppConfig.appEnv,
        'api_base_url': AppConfig.apiBaseUrl,
        'platform': Platform.operatingSystem,
      },
      'device': {
        'device_uuid': deviceUuid,
        'outlet_device_id': outletDeviceId,
        'outlet_id': profile?['id']?.toString(),
        'outlet_name': profile?['name']?.toString(),
      },
      'sync_state': {
        'server_cursor': syncState?.serverCursor,
        'last_full_sync_at': syncState?.lastFullSyncAt?.toIso8601String(),
        'last_success_sync_at': syncState?.lastSuccessSyncAt?.toIso8601String(),
        'last_error': syncState?.lastError,
      },
      'outbox_summary': {
        'total_items': serializedOutbox.length,
        'failed': serializedOutbox.where((e) => e['status'] == 'failed').length,
        'pending': serializedOutbox
            .where((e) => e['status'] == 'pending' || e['status'] == 'syncing')
            .length,
        'quarantined': serializedOutbox
            .where((e) => e['status'] == 'quarantined')
            .length,
      },
      'outbox_items': serializedOutbox,
      'recent_activity_logs': logs
          .map(
            (l) => {
              'id': l.id,
              'trigger_source': l.triggerSource,
              'status': l.status,
              'pushed_count': l.pushedCount,
              'failed_count': l.failedCount,
              'pulled_summary': l.pulledSummary,
              'duration_ms': l.durationMs,
              'error_message': l.errorMessage,
              'created_at': l.createdAt.toIso8601String(),
            },
          )
          .toList(),
    };
  }

  Future<String> copyDiagnosticJson({String? onlyIdempotencyKey}) async {
    final bundle = await buildDiagnosticBundle(
      onlyIdempotencyKey: onlyIdempotencyKey,
    );
    final pretty = const JsonEncoder.withIndent('  ').convert(bundle);
    await Clipboard.setData(ClipboardData(text: pretty));
    return pretty;
  }

  Future<String> exportDiagnosticFile({String? onlyIdempotencyKey}) async {
    final bundle = await buildDiagnosticBundle(
      onlyIdempotencyKey: onlyIdempotencyKey,
    );
    final pretty = const JsonEncoder.withIndent('  ').convert(bundle);
    final docsDir = await getApplicationDocumentsDirectory();
    final ts = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = 'sollu_pos_diagnostics_$ts.json';
    final file = File(p.join(docsDir.path, fileName));
    await file.writeAsString(pretty, flush: true);
    return file.path;
  }

  /// Sends a concise diagnostic report of failed/stuck outbox items to `/v1/pos/logs/error`.
  Future<bool> sendDiagnosticReportToServer({
    String? developerNote,
    String? onlyIdempotencyKey,
  }) async {
    final bundle = await buildDiagnosticBundle(
      developerNote: developerNote,
      onlyIdempotencyKey: onlyIdempotencyKey,
    );
    final summary = bundle['outbox_summary'] as Map<String, dynamic>;
    final items = (bundle['outbox_items'] as List).cast<Map<String, dynamic>>();
    final firstProblem = items.firstWhere(
      (e) => e['status'] == 'failed' || e['status'] == 'quarantined',
      orElse: () => items.isNotEmpty ? items.first : const <String, dynamic>{},
    );

    final traceId = firstProblem['last_trace_id']?.toString();
    final message =
        'POS Sync Diagnostic Report (failed=${summary['failed']}, pending=${summary['pending']}, quarantined=${summary['quarantined']})'
        '${developerNote != null && developerNote.trim().isNotEmpty ? ' | Note: ${developerNote.trim()}' : ''}';

    final compactStack = const JsonEncoder.withIndent('  ').convert({
      'problem_items': items
          .take(5)
          .map(
            (e) => {
              'type': e['operation_type'],
              'entity_id': e['entity_id'],
              'status': e['status'],
              'error_code': e['last_error_code'],
              'error_message': e['last_error_message'],
              'dead_letter_id': e['server_dead_letter_id'],
              'trace_id': e['last_trace_id'],
              'attempts': e['attempts'],
            },
          )
          .toList(),
    });

    return _errorLoggingService.logError(
      message,
      StackTrace.fromString(compactStack),
      extraContext: {
        'report_type': 'developer_sync_diagnostic',
        'trace_id': ?traceId,
        'sync_state': bundle['sync_state'],
        'outbox_summary': summary,
      },
      forceSend: true,
    );
  }

  /// Formats a single outbox item error reference snippet for cashier/support clipboard sharing.
  static String formatErrorReference(SyncOutboxEntry entry) {
    final buf = StringBuffer()
      ..writeln('Operasi: ${entry.operationType}')
      ..writeln('ID Entitas: ${entry.entityId}')
      ..writeln('Key: ${entry.idempotencyKey}')
      ..writeln('Kode Error: ${entry.lastErrorCode ?? '-'}');
    if (entry.lastTraceId != null && entry.lastTraceId!.isNotEmpty) {
      buf.writeln('Trace ID: ${entry.lastTraceId}');
    }
    if (entry.serverDeadLetterId != null &&
        entry.serverDeadLetterId!.isNotEmpty) {
      buf.writeln('DLQ Server ID: ${entry.serverDeadLetterId}');
    }
    if (entry.lastErrorMessage != null && entry.lastErrorMessage!.isNotEmpty) {
      buf.writeln('Pesan: ${entry.lastErrorMessage}');
    }
    return buf.toString().trim();
  }
}
