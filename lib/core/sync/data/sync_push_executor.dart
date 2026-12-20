import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/network/api_endpoints.dart';
import 'package:sollu_pos_client/core/sync/data/sync_outbox_dao.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';

class SyncPushExecutor {
  static const int batchSize = 30;

  final Dio _dio;
  final AppDatabase _db;
  final SyncOutboxDao _outboxDao;
  final Uuid _uuid = const Uuid();

  SyncPushExecutor(this._dio, this._db, this._outboxDao);

  /// Drains all eligible pending outbox entries in strict FIFO batches
  /// via `POST /v2/pos/sync/push`.
  Future<SyncPushBatchResult> pushPendingOutbox({
    bool ignoreBackoff = false,
  }) async {
    int totalApplied = 0;
    int totalDuplicate = 0;
    int totalRejected = 0;
    int totalUpdatedBalances = 0;

    while (true) {
      final batch = await _outboxDao.getPendingBatch(
        limit: batchSize,
        ignoreBackoff: ignoreBackoff,
      );
      if (batch.isEmpty) break;

      final keys = batch.map((e) => e.idempotencyKey).toList();
      final entryByKey = {for (final e in batch) e.idempotencyKey: e};

      await _outboxDao.markAsSyncing(keys);

      final requestPayload = {
        'batch_id': _uuid.v4(),
        'operations': batch.map((e) {
          Map<String, dynamic> decodedPayload = {};
          try {
            decodedPayload = jsonDecode(e.payloadJson) as Map<String, dynamic>;
          } catch (_) {}
          return {
            'idempotency_key': e.idempotencyKey,
            'type': e.operationType,
            'entity_id': e.entityId,
            'occurred_at': e.occurredAt.toIso8601String(),
            'payload': decodedPayload,
          };
        }).toList(),
      };

      try {
        final response = await _dio.post(
          ApiEndpoints.syncV2Push,
          data: requestPayload,
        );

        final data = response.data?['data'] as Map<String, dynamic>? ?? {};
        final results = (data['results'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>();
        final updatedBalances =
            (data['updated_inventory_balances'] as List<dynamic>? ?? [])
                .cast<Map<String, dynamic>>();

        // Atomic commit: update outbox statuses, clear reservations, and apply authoritative server stock
        await _db.transaction(() async {
          for (final res in results) {
            final key = res['idempotency_key']?.toString();
            if (key == null || !entryByKey.containsKey(key)) continue;
            final entry = entryByKey[key]!;
            final status = res['status']?.toString() ?? 'rejected';

            if (status == 'applied' || status == 'duplicate') {
              await _outboxDao.markOperationSynced(
                entry: entry,
                responseResult: res,
              );
              if (status == 'applied') {
                totalApplied++;
              } else {
                totalDuplicate++;
              }
            } else {
              totalRejected++;
              await _outboxDao.markOperationRejected(
                entry: entry,
                errorCode: res['error_code']?.toString() ?? 'PROCESSING_ERROR',
                errorMessage:
                    res['error_message']?.toString() ??
                    'Operasi ditolak server',
                serverDeadLetterId: res['dead_letter_id']?.toString(),
                traceId:
                    res['trace_id']?.toString() ?? data['trace_id']?.toString(),
                retryable: res['retryable'] == true,
              );
            }
          }

          if (updatedBalances.isNotEmpty) {
            await _outboxDao.applyAuthoritativeBalances(updatedBalances);
            totalUpdatedBalances += updatedBalances.length;
          }
        });

        // If fewer than batchSize were fetched, we've drained the queue
        if (batch.length < batchSize) break;
      } on DioException catch (e) {
        final isNetwork = _isTransientNetworkError(e);
        final errMsg = _formatDioError(e);
        debugPrint('[SyncPushExecutor] Push failed (network=$isNetwork): $errMsg');

        if (isNetwork) {
          await _outboxDao.resetToPendingWithBackoff(
            keys,
            backoff: const Duration(seconds: 15),
            errorMessage: errMsg,
          );
          return SyncPushBatchResult(
            appliedCount: totalApplied,
            duplicateCount: totalDuplicate,
            rejectedCount: totalRejected,
            updatedBalancesCount: totalUpdatedBalances,
            networkError: true,
            errorMessage: errMsg,
          );
        }

        // Non-network HTTP error (e.g. 422 envelope / 500)
        await _outboxDao.resetToPendingWithBackoff(
          keys,
          backoff: const Duration(seconds: 30),
          errorMessage: errMsg,
        );
        return SyncPushBatchResult(
          appliedCount: totalApplied,
          duplicateCount: totalDuplicate,
          rejectedCount: totalRejected + batch.length,
          updatedBalancesCount: totalUpdatedBalances,
          networkError: false,
          errorMessage: errMsg,
        );
      } catch (e) {
        final errMsg = e.toString();
        debugPrint('[SyncPushExecutor] Unexpected push error: $errMsg');
        await _outboxDao.resetToPendingWithBackoff(
          keys,
          backoff: const Duration(seconds: 30),
          errorMessage: errMsg,
        );
        return SyncPushBatchResult(
          appliedCount: totalApplied,
          duplicateCount: totalDuplicate,
          rejectedCount: totalRejected,
          updatedBalancesCount: totalUpdatedBalances,
          networkError: false,
          errorMessage: errMsg,
        );
      }
    }

    return SyncPushBatchResult(
      appliedCount: totalApplied,
      duplicateCount: totalDuplicate,
      rejectedCount: totalRejected,
      updatedBalancesCount: totalUpdatedBalances,
    );
  }

  bool _isTransientNetworkError(DioException e) {
    return e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError ||
        e.error is SocketException;
  }

  String _formatDioError(DioException e) {
    if (_isTransientNetworkError(e)) {
      return 'Tidak dapat terhubung ke server (offline/timeout).';
    }
    final statusCode = e.response?.statusCode;
    final serverMsg = e.response?.data is Map
        ? (e.response?.data['message']?.toString())
        : null;
    return serverMsg ?? 'HTTP ${statusCode ?? 'Error'}: ${e.message ?? 'Gagal push'}';
  }
}
