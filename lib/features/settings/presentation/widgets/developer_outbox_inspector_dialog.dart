import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/core/sync/services/sync_diagnostic_service.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';

/// Developer Mode toolkit for inspecting stuck/failed/quarantined sync outbox items,
/// exporting/uploading diagnostic bundles, quarantining items (releasing stock reservations),
/// patching JSON payloads, restoring from quarantine, or permanently deleting items.
class DeveloperOutboxInspectorDialog extends ConsumerStatefulWidget {
  const DeveloperOutboxInspectorDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (_) => const DeveloperOutboxInspectorDialog(),
    );
  }

  @override
  ConsumerState<DeveloperOutboxInspectorDialog> createState() =>
      _DeveloperOutboxInspectorDialogState();
}

class _DeveloperOutboxInspectorDialogState
    extends ConsumerState<DeveloperOutboxInspectorDialog> {
  String _selectedFilter = 'failed'; // failed | pending | quarantined
  bool _isBusy = false;
  final Set<String> _expandedKeys = {};

  void _showSnack(String message, {Color color = SolluColors.textDark}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  Future<void> _sendDiagnosticReport({String? onlyIdempotencyKey}) async {
    final noteController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Kirim Laporan Diagnostik'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Ringkasan antrean sinkronisasi, error code, trace ID, dan referensi DLQ akan dikirim ke server & Discord (data sensitif seperti PIN/token disensor otomatis).',
              style: TextStyle(fontSize: 13, color: SolluColors.textMuted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Catatan developer (opsional)',
                hintText: 'Contoh: Terjadi saat void offline shift pagi',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: SolluColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Kirim Laporan'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      noteController.dispose();
      return;
    }

    setState(() => _isBusy = true);
    try {
      final ok = await ref
          .read(syncDiagnosticServiceProvider)
          .sendDiagnosticReportToServer(
            developerNote: noteController.text,
            onlyIdempotencyKey: onlyIdempotencyKey,
          );
      if (ok) {
        _showSnack(
          'Laporan diagnostik berhasil dikirim ke server.',
          color: SolluColors.success,
        );
      } else {
        _showSnack(
          'Gagal mengirim laporan ke server (cek koneksi / token). Log tetap tersimpan lokal.',
          color: SolluColors.warning,
        );
      }
    } finally {
      noteController.dispose();
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _exportJson() async {
    setState(() => _isBusy = true);
    try {
      final path = await ref
          .read(syncDiagnosticServiceProvider)
          .exportDiagnosticFile();
      _showSnack('Bundle JSON disimpan ke: $path', color: SolluColors.success);
    } catch (e) {
      _showSnack('Gagal mengekspor JSON: $e', color: SolluColors.danger);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _copySummaryJson() async {
    try {
      await ref.read(syncDiagnosticServiceProvider).copyDiagnosticJson();
      _showSnack('Bundle diagnostik disalin ke clipboard.', color: SolluColors.success);
    } catch (e) {
      _showSnack('Gagal menyalin JSON: $e', color: SolluColors.danger);
    }
  }

  Future<void> _quarantineItem(SyncOutboxEntry entry) async {
    final noteController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Karantina Item Antrean?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Item ini akan dipindahkan ke tab Karantina sehingga badge error merah di kasir hilang dan operasional tidak terblokir.\n\n'
              '• Payload asli tetap tersimpan dan bisa dipulihkan kapan saja.\n'
              '• Reservasi stok lokal milik item ini akan dilepas agar stok kasir tidak mengalami drift.',
              style: TextStyle(fontSize: 13, color: SolluColors.textMuted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Alasan / Catatan Karantina',
                hintText: 'Contoh: Sudah dicatat di DLQ server, investigasi lanjutan',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: SolluColors.warning,
              foregroundColor: Colors.white,
            ),
            child: const Text('Karantina'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      noteController.dispose();
      return;
    }

    setState(() => _isBusy = true);
    try {
      await ref.read(syncEngineProvider).quarantineItem(
            entry.idempotencyKey,
            note: noteController.text,
          );
      _showSnack(
        'Item dipindahkan ke Karantina & reservasi stok lokal dilepas.',
        color: SolluColors.success,
      );
    } finally {
      noteController.dispose();
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _editPayloadAndRetry(SyncOutboxEntry entry) async {
    String initialText = entry.payloadJson;
    try {
      initialText = const JsonEncoder.withIndent(
        '  ',
      ).convert(jsonDecode(entry.payloadJson));
    } catch (_) {}

    final controller = TextEditingController(text: initialText);
    String? validationError;

    final savedJson = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Edit JSON Payload & Kirim Ulang'),
          content: SizedBox(
            width: 560,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${entry.operationType} • ${entry.entityId}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: SolluColors.textMuted,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 340),
                  child: TextField(
                    controller: controller,
                    maxLines: null,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      filled: true,
                      fillColor: SolluColors.background,
                    ),
                    onChanged: (val) {
                      String? err;
                      try {
                        final decoded = jsonDecode(val);
                        if (decoded is! Map<String, dynamic>) {
                          err = 'Root JSON wajib berupa objek { ... }.';
                        }
                      } catch (e) {
                        err = 'JSON tidak valid: $e';
                      }
                      setModalState(() => validationError = err);
                    },
                  ),
                ),
                if (validationError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    validationError!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: SolluColors.danger,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: validationError != null
                  ? null
                  : () {
                      try {
                        final decoded = jsonDecode(controller.text);
                        if (decoded is! Map<String, dynamic>) {
                          setModalState(
                            () => validationError =
                                'Root JSON wajib berupa objek { ... }.',
                          );
                          return;
                        }
                        Navigator.of(ctx).pop(controller.text);
                      } catch (e) {
                        setModalState(
                          () => validationError = 'JSON tidak valid: $e',
                        );
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: SolluColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Simpan & Kirim Ulang'),
            ),
          ],
        ),
      ),
    );

    controller.dispose();
    if (savedJson == null) return;

    setState(() => _isBusy = true);
    try {
      final result = await ref
          .read(syncEngineProvider)
          .updatePayloadAndRetry(entry.idempotencyKey, savedJson);
      if (result.success) {
        _showSnack(
          'Payload diperbarui & berhasil disinkronkan.',
          color: SolluColors.success,
        );
      } else {
        _showSnack(
          'Payload disimpan, tetapi kirim ulang belum berhasil: ${result.errorMessage ?? 'cek status item'}',
          color: SolluColors.warning,
        );
      }
    } catch (e) {
      _showSnack('Gagal memperbarui payload: $e', color: SolluColors.danger);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _deletePermanently(SyncOutboxEntry entry) async {
    final confirmController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Hapus Permanen dari Antrean?',
            style: TextStyle(color: SolluColors.danger),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Tindakan ini menghapus data antrean ${entry.operationType} (${entry.entityId}) dan reservasi stok lokalnya secara permanen dari perangkat ini.\n\n'
                'Pastikan data sudah aman di server atau memang data uji/duplikat.\n'
                'Ketik HAPUS untuk konfirmasi:',
                style: const TextStyle(
                  fontSize: 13,
                  color: SolluColors.textMuted,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmController,
                decoration: InputDecoration(
                  hintText: 'Ketik HAPUS',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onChanged: (_) => setModalState(() {}),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: confirmController.text.trim().toUpperCase() == 'HAPUS'
                  ? () => Navigator.of(ctx).pop(true)
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: SolluColors.danger,
                foregroundColor: Colors.white,
              ),
              child: const Text('Hapus Permanen'),
            ),
          ],
        ),
      ),
    );

    confirmController.dispose();
    if (confirmed != true) return;

    setState(() => _isBusy = true);
    try {
      await ref
          .read(syncEngineProvider)
          .deleteOutboxItemPermanently(entry.idempotencyKey);
      _showSnack('Item dihapus permanen dari antrean.', color: SolluColors.success);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final outboxAsync = ref.watch(manageableOutboxStreamProvider);
    final items = outboxAsync.value ?? const <SyncOutboxEntry>[];

    final failedItems = items.where((e) => e.status == 'failed').toList();
    final pendingItems = items
        .where((e) => e.status == 'pending' || e.status == 'syncing')
        .toList();
    final quarantinedItems = items
        .where((e) => e.status == 'quarantined')
        .toList();

    final visibleItems = switch (_selectedFilter) {
      'pending' => pendingItems,
      'quarantined' => quarantinedItems,
      _ => failedItems,
    };

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: SolluColors.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820, maxHeight: 760),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: SolluColors.warning.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.bug_report_outlined,
                      color: SolluColors.warning,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Inspeksi & Pemulihan Antrean Sinkronisasi',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: SolluColors.textDark,
                          ),
                        ),
                        Text(
                          'Mode Developer • Diagnosa root cause, karantina aman, dan patch payload',
                          style: TextStyle(
                            fontSize: 12,
                            color: SolluColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    onPressed: _isBusy ? null : () => _sendDiagnosticReport(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SolluColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.cloud_upload_outlined, size: 17),
                    label: const Text('Kirim Laporan ke Server'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isBusy ? null : _exportJson,
                    icon: const Icon(Icons.download_outlined, size: 17),
                    label: const Text('Export JSON'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isBusy ? null : _copySummaryJson,
                    icon: const Icon(Icons.copy_all_rounded, size: 17),
                    label: const Text('Salin Ringkasan'),
                  ),
                  if (failedItems.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: _isBusy
                          ? null
                          : () => ref.read(syncEngineProvider).retryAllFailed(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: SolluColors.danger,
                        side: const BorderSide(color: SolluColors.danger),
                      ),
                      icon: const Icon(Icons.replay_rounded, size: 17),
                      label: const Text('Coba Ulang Semua Gagal'),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                height: 44,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: SolluColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: SolluColors.border),
                ),
                child: Row(
                  children: [
                    _buildFilterTab(
                      key: 'failed',
                      label: 'Gagal (${failedItems.length})',
                    ),
                    _buildFilterTab(
                      key: 'pending',
                      label: 'Menunggu (${pendingItems.length})',
                    ),
                    _buildFilterTab(
                      key: 'quarantined',
                      label: 'Karantina (${quarantinedItems.length})',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: outboxAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(
                    child: Text(
                      'Gagal memuat antrean: $e',
                      style: const TextStyle(color: SolluColors.danger),
                    ),
                  ),
                  data: (_) {
                    if (visibleItems.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 40,
                              color: SolluColors.success,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tidak ada item pada tab "$_selectedFilter".',
                              style: const TextStyle(
                                color: SolluColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.separated(
                      itemCount: visibleItems.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, idx) =>
                          _buildItemCard(visibleItems[idx]),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterTab({required String key, required String label}) {
    final isSelected = _selectedFilter == key;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedFilter = key),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? SolluColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: isSelected ? Colors.white : SolluColors.textDark,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItemCard(SyncOutboxEntry entry) {
    final isExpanded = _expandedKeys.contains(entry.idempotencyKey);
    final timeStr = DateFormat(
      'dd MMM yyyy HH:mm:ss',
    ).format(entry.occurredAt.toLocal());
    final sanitizedPayload = const JsonEncoder.withIndent('  ').convert(
      ref
          .read(syncDiagnosticServiceProvider)
          .parseAndSanitizePayload(entry.payloadJson),
    );

    final statusColor = switch (entry.status) {
      'failed' => SolluColors.danger,
      'quarantined' => SolluColors.warning,
      _ => SolluColors.info,
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SolluColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SolluColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _chip(entry.operationType, SolluColors.primary),
              _chip(entry.status.toUpperCase(), statusColor),
              if (entry.lastErrorCode != null &&
                  entry.lastErrorCode!.isNotEmpty)
                _chip(entry.lastErrorCode!, SolluColors.danger),
              if (entry.serverDeadLetterId != null &&
                  entry.serverDeadLetterId!.isNotEmpty)
                _chip(
                  'DLQ Server: ${entry.serverDeadLetterId!.substring(0, entry.serverDeadLetterId!.length.clamp(0, 8))}',
                  SolluColors.success,
                ),
              if (entry.lastTraceId != null && entry.lastTraceId!.isNotEmpty)
                _chip(
                  'Trace: ${entry.lastTraceId!.substring(0, entry.lastTraceId!.length.clamp(0, 8))}',
                  SolluColors.textMuted,
                ),
            ],
          ),
          const SizedBox(height: 8),
          SelectableText(
            'Entity: ${entry.entityId}\nKey: ${entry.idempotencyKey}\nWaktu: $timeStr • Percobaan: ${entry.attempts}',
            style: const TextStyle(
              fontSize: 11.5,
              fontFamily: 'monospace',
              color: SolluColors.textMuted,
            ),
          ),
          if (entry.lastErrorMessage != null &&
              entry.lastErrorMessage!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: SolluColors.danger.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: SolluColors.danger.withValues(alpha: 0.25),
                ),
              ),
              child: SelectableText(
                entry.lastErrorMessage!,
                style: const TextStyle(
                  fontSize: 12,
                  color: SolluColors.danger,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
          if (entry.quarantineNote != null &&
              entry.quarantineNote!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Catatan karantina: ${entry.quarantineNote}',
              style: const TextStyle(
                fontSize: 12,
                color: SolluColors.warning,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          const SizedBox(height: 8),
          FutureBuilder<List<LocalStockReservation>>(
            future: ref
                .read(syncOutboxDaoProvider)
                .getReservationsForOutboxKey(entry.idempotencyKey),
            builder: (context, snap) {
              final res = snap.data ?? const [];
              if (res.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Reservasi stok lokal aktif: ${res.map((r) => '${r.inventoryItemId.substring(0, r.inventoryItemId.length.clamp(0, 8))} (${r.deltaQty > 0 ? '+' : ''}${r.deltaQty})').join(', ')}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: SolluColors.textDark,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );
            },
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    if (isExpanded) {
                      _expandedKeys.remove(entry.idempotencyKey);
                    } else {
                      _expandedKeys.add(entry.idempotencyKey);
                    }
                  });
                },
                icon: Icon(
                  isExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.code_rounded,
                  size: 16,
                ),
                label: Text(isExpanded ? 'Tutup Payload' : 'Lihat Payload'),
              ),
              TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(
                      text: SyncDiagnosticService.formatErrorReference(entry),
                    ),
                  );
                  _showSnack('Info error disalin.');
                },
                icon: const Icon(Icons.copy_rounded, size: 15),
                label: const Text('Salin Info'),
              ),
              if (entry.status != 'quarantined')
                TextButton.icon(
                  onPressed: _isBusy
                      ? null
                      : () => ref
                            .read(syncEngineProvider)
                            .retryItem(entry.idempotencyKey),
                  icon: const Icon(Icons.replay_rounded, size: 16),
                  label: const Text('Coba Kirim Ulang'),
                ),
              TextButton.icon(
                onPressed: _isBusy ? null : () => _editPayloadAndRetry(entry),
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Edit Payload'),
              ),
              if (entry.status != 'quarantined')
                TextButton.icon(
                  onPressed: _isBusy ? null : () => _quarantineItem(entry),
                  style: TextButton.styleFrom(
                    foregroundColor: SolluColors.warning,
                  ),
                  icon: const Icon(Icons.shield_outlined, size: 16),
                  label: const Text('Karantina'),
                )
              else
                TextButton.icon(
                  onPressed: _isBusy
                      ? null
                      : () => ref
                            .read(syncEngineProvider)
                            .restoreFromQuarantine(entry.idempotencyKey),
                  style: TextButton.styleFrom(
                    foregroundColor: SolluColors.success,
                  ),
                  icon: const Icon(Icons.restore_rounded, size: 16),
                  label: const Text('Pulihkan & Kirim'),
                ),
              TextButton.icon(
                onPressed: _isBusy ? null : () => _deletePermanently(entry),
                style: TextButton.styleFrom(
                  foregroundColor: SolluColors.danger,
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 16),
                label: const Text('Hapus'),
              ),
            ],
          ),
          if (isExpanded) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: SolluColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: SolluColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: sanitizedPayload),
                        );
                        _showSnack('JSON payload disalin.');
                      },
                      icon: const Icon(Icons.copy_rounded, size: 14),
                      label: const Text('Salin Payload'),
                    ),
                  ),
                  SelectableText(
                    sanitizedPayload,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      color: SolluColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
