import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';

/// Centralized Sync Center modal for inspecting offline outbox queue,
/// retrying failed operations, triggering Full Resync, and viewing the last 20 sync logs.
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

class _SyncCenterDialogState extends ConsumerState<SyncCenterDialog>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(syncStatusProvider);
    final engine = ref.read(syncEngineProvider);
    final outboxAsync = ref.watch(unsyncedOutboxStreamProvider);
    final logsAsync = ref.watch(syncActivityLogsProvider);
    final syncStateAsync = ref.watch(syncStateStreamProvider);

    final lastSuccess =
        syncStateAsync.value?.lastSuccessSyncAt ?? status.lastSuccessSyncAt;
    final formattedLastSync = lastSuccess != null
        ? DateFormat('dd MMM yyyy, HH:mm:ss').format(lastSuccess)
        : 'Belum pernah sinkron';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 620),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  Icon(
                    Icons.sync_rounded,
                    color: status.hasFailed
                        ? SolluColors.danger
                        : SolluColors.primary,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Pusat Sinkronisasi POS',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Status summary card
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: SolluColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: SolluColors.neutral),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        _StatusChip(
                          label: status.isOnline ? 'API Online' : 'Offline',
                          color: status.isOnline
                              ? SolluColors.success
                              : SolluColors.warning,
                        ),
                        _StatusChip(
                          label: status.isReverbConnected
                              ? 'Realtime Aktif'
                              : 'Realtime Standby',
                          color: status.isReverbConnected
                              ? SolluColors.primary
                              : SolluColors.textMuted,
                        ),
                        _StatusChip(
                          label: 'Antrean: ${status.pendingCount}',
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
                    const SizedBox(height: 8),
                    Text(
                      'Sinkron terakhir (Server): $formattedLastSync',
                      style: TextStyle(
                        fontSize: 12,
                        color: SolluColors.textMuted,
                      ),
                    ),
                    if (status.lastError != null &&
                        status.lastError!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Error terakhir: ${status.lastError}',
                        style: TextStyle(
                          fontSize: 12,
                          color: SolluColors.danger,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton.icon(
                          onPressed: status.isSyncing
                              ? null
                              : () => engine.syncNow(
                                  trigger: SyncTrigger.manual,
                                ),
                          icon: status.isSyncing
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.sync_rounded, size: 16),
                          label: const Text('Sinkron Sekarang'),
                        ),
                        OutlinedButton.icon(
                          onPressed: status.isSyncing
                              ? null
                              : () => engine.fullResync(),
                          icon: const Icon(Icons.cloud_download_outlined, size: 16),
                          label: const Text('Full Resync Master'),
                        ),
                        if (status.hasFailed)
                          TextButton.icon(
                            onPressed: status.isSyncing
                                ? null
                                : () => engine.retryAllFailed(),
                            icon: Icon(
                              Icons.replay_rounded,
                              size: 16,
                              color: SolluColors.danger,
                            ),
                            label: Text(
                              'Coba Ulang Semua Gagal',
                              style: TextStyle(color: SolluColors.danger),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),
            TabBar(
              controller: _tabController,
              tabs: [
                Tab(text: 'Antrean Outbox (${status.totalUnsynced})'),
                const Tab(text: '20 Log Terakhir'),
              ],
            ),

            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _OutboxListTab(
                    outboxAsync: outboxAsync,
                    isSyncing: status.isSyncing,
                    onRetry: (key) => engine.retryItem(key),
                  ),
                  _LogsListTab(logsAsync: logsAsync),
                ],
              ),
            ),
          ],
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _OutboxListTab extends StatelessWidget {
  final AsyncValue<List<SyncOutboxEntry>> outboxAsync;
  final bool isSyncing;
  final Future<void> Function(String idempotencyKey) onRetry;

  const _OutboxListTab({
    required this.outboxAsync,
    required this.isSyncing,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return outboxAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Gagal memuat antrean: $err')),
      data: (items) {
        if (items.isEmpty) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle_outline, size: 40, color: Colors.green),
                SizedBox(height: 8),
                Text('Semua data lokal sudah tersinkron ke cloud.'),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final item = items[index];
            final isFailed = item.status == 'failed';
            final timeStr = DateFormat('dd/MM HH:mm:ss').format(item.occurredAt);
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                isFailed
                    ? Icons.error_outline_rounded
                    : Icons.schedule_rounded,
                color: isFailed ? SolluColors.danger : SolluColors.warning,
              ),
              title: Text(
                '${item.operationType} • ${item.entityId.substring(0, 8)}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Waktu: $timeStr • Percobaan: ${item.attempts} • Status: ${item.status}',
                    style: const TextStyle(fontSize: 11),
                  ),
                  if (item.lastErrorMessage != null &&
                      item.lastErrorMessage!.isNotEmpty)
                    Text(
                      item.lastErrorMessage!,
                      style: TextStyle(fontSize: 11, color: SolluColors.danger),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
              trailing: isFailed
                  ? TextButton(
                      onPressed: isSyncing
                          ? null
                          : () => onRetry(item.idempotencyKey),
                      child: const Text('Coba Lagi'),
                    )
                  : null,
            );
          },
        );
      },
    );
  }
}

class _LogsListTab extends StatelessWidget {
  final AsyncValue<List<SyncActivityLog>> logsAsync;

  const _LogsListTab({required this.logsAsync});

  @override
  Widget build(BuildContext context) {
    return logsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Gagal memuat log: $err')),
      data: (logs) {
        if (logs.isEmpty) {
          return const Center(child: Text('Belum ada riwayat aktivitas sync.'));
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: logs.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final log = logs[index];
            final color = log.status == 'success'
                ? SolluColors.success
                : (log.status == 'partial'
                      ? SolluColors.warning
                      : SolluColors.danger);
            final timeStr = DateFormat('dd/MM HH:mm:ss').format(log.createdAt);

            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                log.status == 'success'
                    ? Icons.check_circle_rounded
                    : Icons.warning_amber_rounded,
                color: color,
                size: 18,
              ),
              title: Text(
                '${log.triggerSource.toUpperCase()} • ${log.durationMs}ms • Push: ${log.pushedCount} (Gagal: ${log.failedCount})',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$timeStr${log.pulledSummary.isNotEmpty ? ' • ${log.pulledSummary}' : ''}',
                    style: const TextStyle(fontSize: 11),
                  ),
                  if (log.errorMessage != null && log.errorMessage!.isNotEmpty)
                    Text(
                      log.errorMessage!,
                      style: TextStyle(fontSize: 11, color: SolluColors.danger),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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
