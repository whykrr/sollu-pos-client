import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/core/utils/supervisor_auth_proof_helper.dart';

void main() {
  group('SupervisorAuthProofHelper', () {
    test('produces deterministic HMAC-SHA256 matching Laravel contract', () {
      const hardwareSignature = 'pos-sm-sig-secret-001';
      const outletDeviceId = 'device-uuid-123';
      const action = 'transaction.payment_update';
      const entityId = 'tx-uuid-456';
      const supervisorId = 'spv-uuid-789';
      const authorizedAt = '2026-12-19T00:00:00.000Z';

      final message = SupervisorAuthProofHelper.buildProofMessage(
        outletDeviceId: outletDeviceId,
        action: action,
        entityId: entityId,
        supervisorId: supervisorId,
        authorizedAtIso: authorizedAt,
      );

      expect(
        message,
        '$outletDeviceId|$action|$entityId|$supervisorId|$authorizedAt',
      );

      final expected = Hmac(sha256, utf8.encode(hardwareSignature))
          .convert(utf8.encode(message))
          .toString()
          .toLowerCase();

      final actual = SupervisorAuthProofHelper.generateProof(
        hardwareSignature: hardwareSignature,
        outletDeviceId: outletDeviceId,
        action: action,
        entityId: entityId,
        supervisorId: supervisorId,
        authorizedAtIso: authorizedAt,
      );

      expect(actual, expected);
    });

    test('payload fields never contain plaintext supervisor_pin', () {
      final proof = SupervisorAuthProofHelper.create(
        hardwareSignature: 'secret-key',
        outletDeviceId: 'dev-1',
        action: 'transaction.void',
        entityId: 'tx-1',
        supervisorId: 'spv-1',
        supervisorName: 'Supervisor A',
        authorizedAt: DateTime.utc(2026, 12, 19, 1, 0, 0),
      );

      final payload = proof.toPayloadFields();
      expect(payload['supervisor_id'], 'spv-1');
      expect(payload['supervisor_authorized_at'], '2026-12-19T01:00:00.000Z');
      expect(payload['supervisor_auth_proof'], isA<String>());
      expect((payload['supervisor_auth_proof'] as String).length, 64);
      expect(payload.containsKey('supervisor_pin'), isFalse);
      expect(payload.containsKey('pin'), isFalse);
    });
  });
}
