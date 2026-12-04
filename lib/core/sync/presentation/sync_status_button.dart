import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_center_dialog.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';

/// Centralized physical sync button for POS headers, dashboard, and settings.
/// - 1-tap: immediately triggers `SyncEngine.syncNow(trigger: SyncTrigger.manual)`
/// - Long-press or tapping the detail/error badge: opens `SyncCenterDialog`
class SyncStatusButton extends ConsumerWidget {
  final bool compact;

  const SyncStatusButton({super.key, this.compact = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(syncStatusProvider);
    final engine = ref.read(syncEngineProvider);

    final Color accentColor;
    final IconData icon;
    final String tooltip;

    if (status.isSyncing) {
      accentColor = SolluColors.primary;
      icon = Icons.sync_rounded;
      tooltip = status.message;
    } else if (status.hasFailed) {
      accentColor = SolluColors.danger;
      icon = Icons.sync_problem_rounded;
      tooltip = '${status.failedCount} gagal sinkron — ketuk detail untuk Sync Center';
    } else if (!status.isOnline) {
      accentColor = SolluColors.warning;
      icon = Icons.cloud_off_rounded;
      tooltip = 'Mode Offline (${status.pendingCount} antrean lokal)';
    } else if (status.hasPending) {
      accentColor = SolluColors.warning;
      icon = Icons.cloud_upload_rounded;
      tooltip = '${status.pendingCount} menunggu sinkron — ketuk untuk sync';
    } else {
      accentColor = SolluColors.success;
      icon = Icons.cloud_done_rounded;
      tooltip = 'Tersinkron — ketuk untuk sync, tahan untuk Sync Center';
    }

    return Tooltip(
      message: tooltip,
      child: Material(
        color: accentColor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: status.isSyncing
              ? () => SyncCenterDialog.show(context)
              : () async {
                  final res = await engine.syncNow(trigger: SyncTrigger.manual);
                  if (!context.mounted) return;
                  if (!res.success && res.errorMessage != null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(res.errorMessage!),
                        backgroundColor: SolluColors.danger,
                        action: SnackBarAction(
                          label: 'Detail',
                          textColor: Colors.white,
                          onPressed: () => SyncCenterDialog.show(context),
                        ),
                      ),
                    );
                  }
                },
          onLongPress: () => SyncCenterDialog.show(context),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 10,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: accentColor.withValues(alpha: 0.35)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (status.isSyncing)
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: accentColor,
                    ),
                  )
                else
                  Icon(icon, size: 18, color: accentColor),
                if (!compact) ...[
                  const SizedBox(width: 6),
                  Text(
                    status.isSyncing
                        ? 'Sync...'
                        : (status.hasFailed
                              ? '${status.failedCount} Gagal'
                              : (status.hasPending
                                    ? '${status.pendingCount} Antre'
                                    : (status.isOnline ? 'Sync' : 'Offline'))),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: accentColor,
                    ),
                  ),
                ] else if (status.totalUnsynced > 0) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: accentColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${status.totalUnsynced}',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 4),
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => SyncCenterDialog.show(context),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(
                      Icons.tune_rounded,
                      size: 14,
                      color: accentColor.withValues(alpha: 0.8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
