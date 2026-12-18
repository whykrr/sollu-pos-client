import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Bukti otorisasi supervisor device-bound berbasis HMAC-SHA256.
/// Menghilangkan penyimpanan plaintext PIN supervisor di tabel `sync_outbox`.
class SupervisorAuthProof {
  final String supervisorId;
  final String? supervisorName;
  final String authorizedAtIso;
  final String authProof;

  const SupervisorAuthProof({
    required this.supervisorId,
    required this.authorizedAtIso,
    required this.authProof,
    this.supervisorName,
  });

  Map<String, dynamic> toPayloadFields() => {
        'supervisor_id': supervisorId,
        'supervisor_authorized_at': authorizedAtIso,
        'supervisor_auth_proof': authProof,
      };
}

class SupervisorAuthProofHelper {
  const SupervisorAuthProofHelper._();

  /// Format kanonis wajib 1:1 dengan `PosSupervisorAuthService::buildProofMessage()` di Laravel.
  static String buildProofMessage({
    required String outletDeviceId,
    required String action,
    required String entityId,
    required String supervisorId,
    required String authorizedAtIso,
  }) {
    return [
      outletDeviceId,
      action,
      entityId,
      supervisorId,
      authorizedAtIso,
    ].join('|');
  }

  /// Menghasilkan HMAC-SHA256 hex lowercase yang identik dengan `hash_hmac('sha256', ...)`.
  static String generateProof({
    required String hardwareSignature,
    required String outletDeviceId,
    required String action,
    required String entityId,
    required String supervisorId,
    required String authorizedAtIso,
  }) {
    final message = buildProofMessage(
      outletDeviceId: outletDeviceId,
      action: action,
      entityId: entityId,
      supervisorId: supervisorId,
      authorizedAtIso: authorizedAtIso,
    );
    final hmac = Hmac(sha256, utf8.encode(hardwareSignature));
    return hmac.convert(utf8.encode(message)).toString().toLowerCase();
  }

  /// Membangun [SupervisorAuthProof] menggunakan kredensial perangkat saat ini.
  static SupervisorAuthProof create({
    required String hardwareSignature,
    required String outletDeviceId,
    required String action,
    required String entityId,
    required String supervisorId,
    String? supervisorName,
    DateTime? authorizedAt,
  }) {
    final iso = (authorizedAt ?? DateTime.now().toUtc()).toUtc().toIso8601String();
    final proof = generateProof(
      hardwareSignature: hardwareSignature,
      outletDeviceId: outletDeviceId,
      action: action,
      entityId: entityId,
      supervisorId: supervisorId,
      authorizedAtIso: iso,
    );
    return SupervisorAuthProof(
      supervisorId: supervisorId,
      supervisorName: supervisorName,
      authorizedAtIso: iso,
      authProof: proof,
    );
  }
}
