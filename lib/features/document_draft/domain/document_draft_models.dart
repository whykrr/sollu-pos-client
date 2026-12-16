import 'dart:convert';

import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/enums/document_draft_enums.dart';

/// Unified domain model representing a document draft from either Drift SQLite or API V2.
class DocumentDraftItem {
  final String id;
  final String? businessId;
  final String? outletId;
  final String? outletName;
  final PosDraftDocumentType documentType;
  final String title;
  final Map<String, dynamic> summaryMeta;
  final Map<String, dynamic> payload;
  final int schemaVersion;

  final String createdBy;
  final String? createdByName;
  final String assignedTo;
  final String? assignedToName;
  final String? assignedBy;
  final String? assignedByName;
  final DateTime? assignedAt;
  final String? handoverNote;

  final String? lastEditedBy;
  final String? lastEditedByName;
  final DateTime lastEditedAt;
  final DateTime? expiresAt;

  final bool isOffline;
  final String syncStatus;
  final String? lastSyncError;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<String> staleWarnings;

  const DocumentDraftItem({
    required this.id,
    this.businessId,
    this.outletId,
    this.outletName,
    required this.documentType,
    required this.title,
    this.summaryMeta = const {},
    this.payload = const {},
    this.schemaVersion = 1,
    required this.createdBy,
    this.createdByName,
    required this.assignedTo,
    this.assignedToName,
    this.assignedBy,
    this.assignedByName,
    this.assignedAt,
    this.handoverNote,
    this.lastEditedBy,
    this.lastEditedByName,
    required this.lastEditedAt,
    this.expiresAt,
    this.isOffline = false,
    this.syncStatus = 'synced',
    this.lastSyncError,
    required this.createdAt,
    required this.updatedAt,
    this.staleWarnings = const [],
  });

  bool get isHandedOver => assignedTo != createdBy;

  bool get isPendingSync => isOffline || syncStatus == 'pending';

  bool get isSyncFailed => syncStatus == 'failed';

  /// True when remaining retention is < 7 days (triggers amber expiring badge).
  bool get isExpiringSoon {
    final exp = expiresAt;
    if (exp == null) return false;
    final diff = exp.difference(DateTime.now());
    return !diff.isNegative && diff.inDays < 7;
  }

  int get itemCount {
    final raw = summaryMeta['item_count'];
    if (raw is num) return raw.toInt();
    final items = payload['items'];
    if (items is List && items.isNotEmpty) return items.length;
    final inputs = payload['input_items'];
    final outputs = payload['output_items'];
    final multiCount =
        (inputs is List ? inputs.length : 0) +
        (outputs is List ? outputs.length : 0);
    return multiCount;
  }

  factory DocumentDraftItem.fromRow(DocumentDraftRow row) {
    final type =
        PosDraftDocumentType.fromValue(row.documentType) ??
        PosDraftDocumentType.stockAdjustment;
    return DocumentDraftItem(
      id: row.id,
      businessId: row.businessId,
      outletId: row.outletId,
      outletName: row.outletName,
      documentType: type,
      title: row.title,
      summaryMeta: _safeDecodeMap(row.summaryMetaJson),
      payload: _safeDecodeMap(row.payloadJson),
      schemaVersion: row.schemaVersion,
      createdBy: row.createdBy,
      createdByName: row.createdByName,
      assignedTo: row.assignedTo,
      assignedToName: row.assignedToName,
      assignedBy: row.assignedBy,
      assignedByName: row.assignedByName,
      assignedAt: row.assignedAt,
      handoverNote: row.handoverNote,
      lastEditedBy: row.lastEditedBy,
      lastEditedByName: row.lastEditedByName,
      lastEditedAt: row.lastEditedAt,
      expiresAt: row.expiresAt,
      isOffline: row.isOffline,
      syncStatus: row.syncStatus,
      lastSyncError: row.lastSyncError,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  factory DocumentDraftItem.fromApiJson(Map<String, dynamic> json) {
    final type =
        PosDraftDocumentType.fromValue(json['document_type']?.toString()) ??
        PosDraftDocumentType.stockAdjustment;
    final now = DateTime.now();
    final updatedAt = _parseDate(json['updated_at']) ?? now;
    final createdAt = _parseDate(json['created_at']) ?? updatedAt;
    final lastEditedAt = _parseDate(json['last_edited_at']) ?? updatedAt;
    final rawMeta = json['summary_meta'];
    final rawPayload = json['payload'];
    final rawWarnings = json['stale_warnings'];

    return DocumentDraftItem(
      id: json['id']?.toString() ?? '',
      businessId: json['business_id']?.toString(),
      outletId: json['outlet_id']?.toString(),
      outletName: json['outlet_name']?.toString(),
      documentType: type,
      title: json['title']?.toString() ?? type.label,
      summaryMeta: rawMeta is Map
          ? Map<String, dynamic>.from(rawMeta)
          : const {},
      payload: rawPayload is Map
          ? Map<String, dynamic>.from(rawPayload)
          : const {},
      schemaVersion: (json['schema_version'] as num?)?.toInt() ?? 1,
      createdBy: json['created_by']?.toString() ?? '',
      createdByName: json['created_by_name']?.toString(),
      assignedTo: json['assigned_to']?.toString() ?? '',
      assignedToName: json['assigned_to_name']?.toString(),
      assignedBy: json['assigned_by']?.toString(),
      assignedByName: json['assigned_by_name']?.toString(),
      assignedAt: _parseDate(json['assigned_at']),
      handoverNote: json['handover_note']?.toString(),
      lastEditedBy: json['last_edited_by']?.toString(),
      lastEditedByName: json['last_edited_by_name']?.toString(),
      lastEditedAt: lastEditedAt,
      expiresAt: _parseDate(json['expires_at']),
      isOffline: false,
      syncStatus: 'synced',
      createdAt: createdAt,
      updatedAt: updatedAt,
      staleWarnings: rawWarnings is List
          ? rawWarnings.map((e) => e.toString()).toList()
          : const [],
    );
  }

  static Map<String, dynamic> _safeDecodeMap(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return const {};
  }

  static DateTime? _parseDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw;
    return DateTime.tryParse(raw.toString())?.toLocal();
  }
}

/// Candidate recipient returned by `GET /v2/pos/drafts/{id}/assignable-users`.
class AssignableDraftUser {
  final String id;
  final String name;
  final String? email;

  const AssignableDraftUser({
    required this.id,
    required this.name,
    this.email,
  });

  factory AssignableDraftUser.fromApiJson(Map<String, dynamic> json) {
    return AssignableDraftUser(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Pengguna',
      email: json['email']?.toString(),
    );
  }
}

/// Generic result envelope for draft repository mutations.
class DraftActionResult {
  final bool success;
  final bool queuedOffline;
  final String message;
  final DocumentDraftItem? draft;

  const DraftActionResult({
    required this.success,
    this.queuedOffline = false,
    required this.message,
    this.draft,
  });
}

/// Zero-dependency pure Dart title & summary builder mirroring `DraftSummaryBuilder.php`.
class PosDraftSummaryBuilder {
  static const int maxPayloadBytes = 1024 * 1024; // 1 MB

  static ({String title, Map<String, dynamic> summaryMeta}) build({
    required PosDraftDocumentType type,
    required Map<String, dynamic> payload,
    String? customTitle,
  }) {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final dd = now.day.toString().padLeft(2, '0');
    final mo = now.month.toString().padLeft(2, '0');
    final stamp = '$dd/$mo $hh:$mm';

    final String autoTitle;
    final Map<String, dynamic> meta;

    switch (type) {
      case PosDraftDocumentType.stockAdjustment:
        final items = payload['items'] is List
            ? (payload['items'] as List).length
            : 0;
        autoTitle = items > 0
            ? 'Penyesuaian Stok - Draf $stamp ($items barang)'
            : 'Penyesuaian Stok - Draf $stamp';
        meta = {'item_count': items};
        break;
      case PosDraftDocumentType.stockConversion:
        final mode = payload['mode']?.toString();
        final inputs = payload['input_items'] is List
            ? (payload['input_items'] as List).length
            : 0;
        final outputs = payload['output_items'] is List
            ? (payload['output_items'] as List).length
            : 0;
        final pairs = payload['items'] is List
            ? (payload['items'] as List).length
            : 0;
        final count = (inputs + outputs) > 0 ? (inputs + outputs) : pairs;
        final base = (mode != null && mode.isNotEmpty)
            ? 'Konversi ($mode)'
            : 'Konversi Stok - Draf $stamp';
        autoTitle = count > 0 ? '$base ($count baris)' : base;
        meta = {
          'mode': mode,
          'item_count': count,
          'input_count': inputs,
          'output_count': outputs,
        };
        break;
      case PosDraftDocumentType.stockTransfer:
        final dest = payload['to_outlet_name']?.toString().trim();
        final items = payload['items'] is List
            ? (payload['items'] as List).length
            : 0;
        final base = (dest != null && dest.isNotEmpty)
            ? 'Transfer ke $dest'
            : 'Transfer Stok - Draf $stamp';
        autoTitle = items > 0 ? '$base ($items barang)' : base;
        meta = {
          'counterparty': dest,
          'to_outlet_id': payload['to_outlet_id']?.toString(),
          'item_count': items,
        };
        break;
    }

    final cleanCustom = customTitle?.trim();
    return (
      title: (cleanCustom != null && cleanCustom.isNotEmpty)
          ? cleanCustom
          : autoTitle,
      summaryMeta: meta,
    );
  }
}
