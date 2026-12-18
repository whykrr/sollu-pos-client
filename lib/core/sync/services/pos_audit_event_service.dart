import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:sollu_pos_client/core/sync/data/sync_outbox_dao.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';

/// Service ringan untuk mencatat jejak audit aksi sensitif POS ke `sync_outbox`
/// (`operationType: 'pos.audit_event'`). Tidak pernah menyimpan plaintext PIN.
class PosAuditEventService {
  final SyncOutboxDao _outboxDao;
  final void Function(SyncTrigger)? _onEnqueued;
  final Uuid _uuid = const Uuid();

  PosAuditEventService(this._outboxDao, [this._onEnqueued]);

  Future<void> _enqueue({
    required String eventType,
    required String description,
    String? userId,
    String? shiftId,
    Map<String, dynamic>? metadata,
  }) async {
    final eventId = _uuid.v4();
    final now = DateTime.now();
    await _outboxDao.enqueueOperation(
      idempotencyKey: 'pos-audit-$eventId',
      operationType: 'pos.audit_event',
      entityId: eventId,
      occurredAt: now,
      payload: {
        'event_type': eventType,
        'description': description,
        if (userId != null && userId.isNotEmpty) 'user_id': userId,
        if (shiftId != null && shiftId.isNotEmpty) 'shift_id': shiftId,
        'occurred_at': now.toUtc().toIso8601String(),
        if (metadata != null && metadata.isNotEmpty) 'metadata': metadata,
      },
    );
    _onEnqueued?.call(SyncTrigger.shift);
  }

  Future<void> logCashierSwitched({
    String? fromUserId,
    String? fromUserName,
    required String toUserId,
    required String toUserName,
    String? shiftId,
    String source = 'header_switch',
  }) {
    final fromLabel = (fromUserName != null && fromUserName.isNotEmpty)
        ? fromUserName
        : 'Terkunci';
    return _enqueue(
      eventType: 'shift.cashier_switched',
      description: 'Pergantian kasir aktif dari $fromLabel ke $toUserName',
      userId: toUserId,
      shiftId: shiftId,
      metadata: {
        'from_user_id': fromUserId,
        'from_user_name': fromUserName,
        'to_user_id': toUserId,
        'to_user_name': toUserName,
        'source': source,
      },
    );
  }

  Future<void> logDrawerOpened({
    String? userId,
    String? shiftId,
    String reason = 'Buka laci kasir manual',
  }) {
    return _enqueue(
      eventType: 'pos.drawer_opened',
      description: reason,
      userId: userId,
      shiftId: shiftId,
    );
  }

  Future<void> logManualDiscount({
    String? userId,
    String? shiftId,
    String? transactionId,
    required double discountAmount,
    String? reason,
    String? supervisorId,
  }) {
    return _enqueue(
      eventType: 'transaction.discounted',
      description:
          'Pemberian diskon manual sebesar Rp ${discountAmount.round()}',
      userId: userId,
      shiftId: shiftId,
      metadata: {
        'transaction_id': transactionId,
        'discount_amount': discountAmount,
        'reason': reason,
        'supervisor_id': supervisorId,
      },
    );
  }

  Future<void> logPriceOverride({
    String? userId,
    String? shiftId,
    required String productName,
    required double oldPrice,
    required double newPrice,
    String? supervisorId,
  }) {
    return _enqueue(
      eventType: 'transaction.price_overridden',
      description:
          'Perubahan harga manual "$productName" dari Rp ${oldPrice.round()} menjadi Rp ${newPrice.round()}',
      userId: userId,
      shiftId: shiftId,
      metadata: {
        'product_name': productName,
        'old_price': oldPrice,
        'new_price': newPrice,
        'supervisor_id': supervisorId,
      },
    );
  }

  Future<void> logPinLockout({
    String? targetUserId,
    String? targetUserName,
    required int attempts,
  }) {
    return _enqueue(
      eventType: 'auth.pin_lockout',
      description:
          'Batas salah PIN tercapai ($attempts kali) pada akun ${targetUserName ?? 'kasir'}',
      userId: targetUserId,
      metadata: {
        'target_user_id': targetUserId,
        'target_user_name': targetUserName,
        'attempts': attempts,
      },
    );
  }
}

final posAuditEventServiceProvider = Provider<PosAuditEventService>((ref) {
  final outboxDao = ref.watch(syncOutboxDaoProvider);
  return PosAuditEventService(
    outboxDao,
    (trigger) {
      ref.read(syncEngineProvider).schedulePush(trigger: trigger);
    },
  );
});
