import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/core/sync/services/sync_diagnostic_service.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/settings/presentation/widgets/developer_outbox_inspector_dialog.dart';

/// Pusat Sinkronisasi terpusat untuk memantau antrean pengiriman,
/// mencoba ulang data tertunda, dan melihat riwayat sinkronisasi.
class SyncCenterDialog extends ConsumerStatefulWidget {
  const SyncCenterDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (_) => const SyncCenterDialog(),
    );
  }

  @override
  ConsumerState<SyncCenterDialog> createState() => _SyncCenterDialogState();
}

class _SyncCenterDialogState extends ConsumerState<SyncCenterDialog> {
  int _selectedTabIndex = 0;
  bool _showAdvanced = false;

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(syncStatusProvider);
    final engine = ref.read(syncEngineProvider);
    final outboxAsync = ref.watch(unsyncedOutboxStreamProvider);
    final logsAsync = ref.watch(syncActivityLogsProvider);
    final syncStateAsync = ref.watch(syncStateStreamProvider);
    final isDeveloperMode = ref.watch(developerModeProvider);

    final lastSuccess =
        (syncStateAsync.value?.lastSuccessSyncAt ?? status.lastSuccessSyncAt)
            ?.toLocal();
    final formattedLastSync = lastSuccess != null
        ? DateFormat('dd MMM yyyy, HH:mm:ss').format(lastSuccess)
        : 'Belum pernah sinkronisasi';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: SolluColors.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: (status.hasFailed
                              ? SolluColors.danger
                              : SolluColors.primary)
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.sync_rounded,
                      color: status.hasFailed
                          ? SolluColors.danger
                          : SolluColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Pusat Sinkronisasi',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: SolluColors.textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: SolluColors.textMuted,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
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
                      runSpacing: 8,
                      children: [
                        _StatusChip(
                          label: status.isOnline ? 'Terhubung' : 'Offline',
                          color: status.isOnline
                              ? SolluColors.success
                              : SolluColors.warning,
                        ),
                        _StatusChip(
                          label: 'Menunggu Terkirim: ${status.pendingCount}',
                          color: status.pendingCount > 0
                              ? SolluColors.warning
                              : SolluColors.textMuted,
                        ),
                        if (status.failedCount > 0)
                          _StatusChip(
                            label: 'Gagal: ${status.failedCount}',
                            color: SolluColors.danger,
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Sinkron terakhir: $formattedLastSync',
                      style: const TextStyle(
                        fontSize: 12,
                        color: SolluColors.textMuted,
                      ),
                    ),
                    if (status.lastError != null &&
                        status.lastError!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Kendala terakhir: ${status.lastError}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: SolluColors.danger,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ElevatedButton.icon(
                          onPressed: status.isSyncing
                              ? null
                              : () => engine.syncNow(
                                    trigger: SyncTrigger.manual,
                                  ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: SolluColors.primary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: status.isSyncing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.sync_rounded, size: 18),
                          label: Text(
                            status.isSyncing
                                ? 'Menyinkronkan...'
                                : 'Sinkron Sekarang',
                          ),
                        ),
                        if (status.hasFailed)
                          OutlinedButton.icon(
                            onPressed: status.isSyncing
                                ? null
                                : () => engine.retryAllFailed(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: SolluColors.danger,
                              side: const BorderSide(color: SolluColors.danger),
                              minimumSize: const Size(0, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.replay_rounded, size: 18),
                            label: const Text('Coba Ulang Semua'),
                          ),
                        if (isDeveloperMode)
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.of(context).pop();
                              DeveloperOutboxInspectorDialog.show(context);
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: SolluColors.warning,
                              side: const BorderSide(
                                color: SolluColors.warning,
                              ),
                              minimumSize: const Size(0, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(
                              Icons.bug_report_outlined,
                              size: 18,
                            ),
                            label: const Text('Inspector Developer'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: () =>
                          setState(() => _showAdvanced = !_showAdvanced),
                      borderRadius: BorderRadius.circular(12),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.tune_rounded,
                                size: 18,
                                color: SolluColors.textMuted,
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'Pengaturan Lanjutan',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: SolluColors.textDark,
                                  ),
                                ),
                              ),
                              Icon(
                                _showAdvanced
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                                color: SolluColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_showAdvanced) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Pembaruan Otomatis',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: SolluColors.textDark,
                              ),
                            ),
                          ),
                          _StatusChip(
                            label:
                                status.isReverbConnected ? 'Aktif' : 'Siaga',
                            color: status.isReverbConnected
                                ? SolluColors.primary
                                : SolluColors.textMuted,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Gunakan opsi di bawah jika daftar produk, stok, atau karyawan perlu dimuat ulang seluruhnya dari pusat.',
                        style: TextStyle(
                          fontSize: 12,
                          color: SolluColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: status.isSyncing
                            ? null
                            : () => engine.fullResync(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: SolluColors.primary,
                          side: const BorderSide(color: SolluColors.primary),
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(
                          Icons.cloud_download_outlined,
                          size: 18,
                        ),
                        label: const Text('Muat Ulang Semua Data'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                height: 48,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: SolluColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: SolluColors.neutral),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildSegmentTab(
                        label: 'Antrean Data (${status.totalUnsynced})',
                        isSelected: _selectedTabIndex == 0,
                        onTap: () => setState(() => _selectedTabIndex = 0),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _buildSegmentTab(
                        label: 'Riwayat',
                        isSelected: _selectedTabIndex == 1,
                        onTap: () => setState(() => _selectedTabIndex = 1),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (_selectedTabIndex == 0)
                _OutboxListSection(
                  outboxAsync: outboxAsync,
                  isSyncing: status.isSyncing,
                  onRetry: (key) => engine.retryItem(key),
                )
              else
                _LogsListSection(logsAsync: logsAsync),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSegmentTab({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? SolluColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : SolluColors.textDark,
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _OutboxListSection extends StatelessWidget {
  final AsyncValue<List<SyncOutboxEntry>> outboxAsync;
  final bool isSyncing;
  final Future<void> Function(String idempotencyKey) onRetry;

  const _OutboxListSection({
    required this.outboxAsync,
    required this.isSyncing,
    required this.onRetry,
  });

  String _formatOperationLabel(String operationType) {
    switch (operationType) {
      case 'transaction.create':
        return 'Transaksi Penjualan';
      case 'transaction.void':
        return 'Pembatalan Transaksi';
      case 'shift.open':
        return 'Buka Shift Kasir';
      case 'shift.close':
        return 'Tutup Shift Kasir';
      case 'shift.cash_log':
        return 'Catatan Kas Shift';
      case 'shift.cash_log.update':
        return 'Perubahan Kas Shift';
      case 'shift.cash_log.delete':
        return 'Hapus Kas Shift';
      default:
        return 'Aktivitas Kasir';
    }
  }

  String _formatStatusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'Menunggu';
      case 'syncing':
        return 'Mengirim';
      case 'failed':
        return 'Gagal';
      default:
        return 'Tertunda';
    }
  }

  @override
  Widget build(BuildContext context) {
    return outboxAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            'Gagal memuat daftar antrean data.',
            style: TextStyle(color: SolluColors.danger),
          ),
        ),
      ),
      data: (items) {
        if (items.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 40,
                    color: SolluColors.success,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Semua data sudah tersinkron.',
                    style: TextStyle(color: SolluColors.textMuted),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final item = items[index];
            final isFailed = item.status == 'failed';
            final timeStr = DateFormat('dd/MM HH:mm:ss').format(item.occurredAt.toLocal());
            final statusLabel = _formatStatusLabel(item.status);
            final attemptsText =
                item.attempts > 0 ? ' • Percobaan: ${item.attempts}' : '';

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    isFailed
                        ? Icons.error_outline_rounded
                        : Icons.schedule_rounded,
                    color: isFailed ? SolluColors.danger : SolluColors.warning,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _formatOperationLabel(item.operationType),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: SolluColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Waktu: $timeStr • Status: $statusLabel$attemptsText',
                          style: const TextStyle(
                            fontSize: 12,
                            color: SolluColors.textMuted,
                          ),
                        ),
                        if (item.lastErrorMessage != null &&
                            item.lastErrorMessage!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            item.lastErrorMessage!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: SolluColors.danger,
                            ),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        if (isFailed) ...[
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (item.lastErrorCode != null &&
                                  item.lastErrorCode!.isNotEmpty)
                                _StatusChip(
                                  label: 'Kode: ${item.lastErrorCode}',
                                  color: SolluColors.danger,
                                ),
                              if (item.lastTraceId != null &&
                                  item.lastTraceId!.isNotEmpty)
                                _StatusChip(
                                  label:
                                      'Ref: ${item.lastTraceId!.substring(0, item.lastTraceId!.length.clamp(0, 8))}',
                                  color: SolluColors.textMuted,
                                ),
                              if (item.serverDeadLetterId != null &&
                                  item.serverDeadLetterId!.isNotEmpty)
                                const _StatusChip(
                                  label: 'Tercatat di Server',
                                  color: SolluColors.success,
                                ),
                              InkWell(
                                onTap: () async {
                                  await Clipboard.setData(
                                    ClipboardData(
                                      text: SyncDiagnosticService
                                          .formatErrorReference(item),
                                    ),
                                  );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Info referensi error disalin.',
                                        ),
                                      ),
                                    );
                                  }
                                },
                                borderRadius: BorderRadius.circular(6),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  child: Text(
                                    'Salin Info',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: SolluColors.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (isFailed) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: isSyncing
                          ? null
                          : () => onRetry(item.idempotencyKey),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _LogsListSection extends StatelessWidget {
  final AsyncValue<List<SyncActivityLog>> logsAsync;

  const _LogsListSection({required this.logsAsync});

  String _formatTriggerSource(String triggerSource) {
    switch (triggerSource) {
      case 'manual':
        return 'Sinkron Manual';
      case 'checkout':
        return 'Setelah Transaksi';
      case 'voidTx':
      case 'void_tx':
        return 'Pembatalan Transaksi';
      case 'shift':
        return 'Aktivitas Shift';
      case 'reverb':
        return 'Pembaruan Otomatis';
      case 'reconnect':
        return 'Terkoneksi Kembali';
      case 'heartbeat':
        return 'Sinkron Berkala';
      case 'fullResync':
      case 'full_resync':
        return 'Muat Ulang Data';
      case 'retry':
        return 'Kirim Ulang';
      case 'startup':
        return 'Saat Aplikasi Dibuka';
      default:
        return 'Sinkronisasi Data';
    }
  }

  String _formatPulledSummary(String rawSummary) {
    if (rawSummary.isEmpty) return '';
    if (rawSummary == 'Delta: tidak ada perubahan') {
      return 'Tidak ada perubahan data';
    }
    if (rawSummary.startsWith('Full: ')) {
      return 'Pembaruan penuh: ${rawSummary.substring(6)}';
    }
    if (rawSummary.startsWith('Delta: ')) {
      return 'Pembaruan: ${rawSummary.substring(7)}';
    }
    return rawSummary;
  }

  String _buildTitle(SyncActivityLog log) {
    final triggerLabel = _formatTriggerSource(log.triggerSource);
    if (log.pushedCount > 0 && log.failedCount > 0) {
      return '$triggerLabel • ${log.pushedCount} terkirim, ${log.failedCount} gagal';
    }
    if (log.pushedCount > 0) {
      return '$triggerLabel • ${log.pushedCount} data terkirim';
    }
    if (log.failedCount > 0) {
      return '$triggerLabel • ${log.failedCount} gagal dikirim';
    }
    return triggerLabel;
  }

  @override
  Widget build(BuildContext context) {
    return logsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            'Gagal memuat riwayat sinkronisasi.',
            style: TextStyle(color: SolluColors.danger),
          ),
        ),
      ),
      data: (logs) {
        if (logs.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(
              child: Text(
                'Belum ada riwayat sinkronisasi.',
                style: TextStyle(color: SolluColors.textMuted),
              ),
            ),
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: logs.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final log = logs[index];
            final color = log.status == 'success'
                ? SolluColors.success
                : (log.status == 'partial'
                    ? SolluColors.warning
                    : SolluColors.danger);
            final timeStr = DateFormat('dd/MM HH:mm:ss').format(log.createdAt.toLocal());
            final summary = _formatPulledSummary(log.pulledSummary);

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      log.status == 'success'
                          ? Icons.check_circle_rounded
                          : Icons.warning_amber_rounded,
                      color: color,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _buildTitle(log),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: SolluColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$timeStr${summary.isNotEmpty ? ' • $summary' : ''}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: SolluColors.textMuted,
                          ),
                        ),
                        if (log.errorMessage != null &&
                            log.errorMessage!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            log.errorMessage!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: SolluColors.danger,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
