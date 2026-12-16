import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:sollu_pos_client/core/enums/document_draft_enums.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/document_draft/domain/document_draft_models.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/providers/document_draft_providers.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/widgets/assign_draft_dialog.dart';

/// Quick modal/sheet displaying active employee drafts for a single module.
class ModuleDraftsSheet extends ConsumerStatefulWidget {
  final PosDraftDocumentType documentType;
  final ValueChanged<DocumentDraftItem> onResumeDraft;

  const ModuleDraftsSheet({
    super.key,
    required this.documentType,
    required this.onResumeDraft,
  });

  static Future<void> show(
    BuildContext context, {
    required PosDraftDocumentType documentType,
    required ValueChanged<DocumentDraftItem> onResumeDraft,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => ModuleDraftsSheet(
        documentType: documentType,
        onResumeDraft: onResumeDraft,
      ),
    );
  }

  @override
  ConsumerState<ModuleDraftsSheet> createState() => _ModuleDraftsSheetState();
}

class _ModuleDraftsSheetState extends ConsumerState<ModuleDraftsSheet> {
  bool _refreshing = false;
  String? _busyDraftId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() async {
    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString() ?? '';
    if (actorId.isEmpty || _refreshing) return;
    setState(() => _refreshing = true);
    await ref
        .read(documentDraftRepositoryProvider)
        .refreshMyDraftsFromServer(actorId: actorId);
    if (mounted) setState(() => _refreshing = false);
  }

  Future<void> _confirmDelete(DocumentDraftItem draft) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Hapus Draf?',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        content: Text(
          'Draf "${draft.title}" akan dihapus secara permanen dari Pusat Draf.',
          style: const TextStyle(color: SolluColors.textMuted, fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: SolluColors.danger,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString() ?? '';
    setState(() => _busyDraftId = draft.id);
    final res = await ref
        .read(documentDraftRepositoryProvider)
        .deleteDraft(draftId: draft.id, actorId: actorId);
    if (!mounted) return;
    setState(() => _busyDraftId = null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? SolluColors.success : SolluColors.danger,
      ),
    );
  }

  Future<void> _openAssign(DocumentDraftItem draft) async {
    final assigned = await AssignDraftDialog.show(context, draft: draft);
    if (assigned == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Draf berhasil diserahkan ke pengguna tujuan.'),
          backgroundColor: SolluColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final draftsAsync = ref.watch(myDraftsProvider(widget.documentType));
    final drafts = draftsAsync.value ?? const <DocumentDraftItem>[];
    final dateFmt = DateFormat('dd MMM yyyy, HH:mm');

    return Dialog(
      backgroundColor: SolluColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: SolluColors.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 560),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
              decoration: const BoxDecoration(
                color: SolluColors.surfaceMuted,
                border: Border(bottom: BorderSide(color: SolluColors.border)),
                borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: widget.documentType.backgroundColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      widget.documentType.icon,
                      color: widget.documentType.color,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Draf ${widget.documentType.label}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: SolluColors.textDark,
                          ),
                        ),
                        const Text(
                          'Lanjutkan pengisian draf milik Anda tanpa mencampuri dokumen resmi',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: SolluColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Muat ulang dari server',
                    onPressed: _refreshing ? null : _refresh,
                    icon: _refreshing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh_rounded, size: 20),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
            ),
            Expanded(
              child: drafts.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.bookmark_border_rounded,
                              size: 40,
                              color: SolluColors.neutralMuted,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Belum ada draf ${widget.documentType.shortLabel.toLowerCase()}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: SolluColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Gunakan tombol "Simpan Draf" di dalam formulir untuk menyimpan sementara.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: SolluColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(14),
                      itemCount: drafts.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final draft = drafts[index];
                        final isBusy = _busyDraftId == draft.id;
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: SolluColors.surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: SolluColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      draft.title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13.5,
                                        color: SolluColors.textDark,
                                      ),
                                    ),
                                  ),
                                  if (draft.isPendingSync) ...[
                                    const SizedBox(width: 6),
                                    _MiniBadge(
                                      label: draft.isSyncFailed
                                          ? 'Gagal Sync'
                                          : 'Offline',
                                      color: draft.isSyncFailed
                                          ? SolluColors.danger
                                          : SolluColors.warning,
                                    ),
                                  ],
                                  if (draft.isExpiringSoon) ...[
                                    const SizedBox(width: 6),
                                    const _MiniBadge(
                                      label: 'Segera Kadaluarsa',
                                      color: SolluColors.warning,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Diubah ${dateFmt.format(draft.lastEditedAt)}'
                                '${draft.itemCount > 0 ? ' • ${draft.itemCount} baris' : ''}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: SolluColors.textMuted,
                                ),
                              ),
                              if (draft.assignedBy != null &&
                                  draft.assignedBy != draft.assignedTo) ...[
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: SolluColors.primaryTint,
                                    borderRadius: BorderRadius.circular(7),
                                    border: Border.all(
                                      color: SolluColors.primaryBorder,
                                    ),
                                  ),
                                  child: Text(
                                    'Dari: ${draft.assignedByName ?? 'Rekan'}'
                                    '${draft.handoverNote?.isNotEmpty == true ? ' — "${draft.handoverNote}"' : ''}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: SolluColors.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  IconButton(
                                    tooltip: 'Hapus draf',
                                    visualDensity: VisualDensity.compact,
                                    onPressed: isBusy
                                        ? null
                                        : () => _confirmDelete(draft),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                      color: SolluColors.danger,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  OutlinedButton.icon(
                                    onPressed: isBusy || draft.isPendingSync
                                        ? null
                                        : () => _openAssign(draft),
                                    icon: const Icon(
                                      Icons.forward_to_inbox_outlined,
                                      size: 15,
                                    ),
                                    label: const Text('Serahkan'),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 36),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                      ),
                                      textStyle: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton.icon(
                                    onPressed: isBusy
                                        ? null
                                        : () {
                                            Navigator.of(context).pop();
                                            widget.onResumeDraft(draft);
                                          },
                                    icon: const Icon(
                                      Icons.edit_note_rounded,
                                      size: 16,
                                    ),
                                    label: const Text('Lanjutkan'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: SolluColors.primary,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      minimumSize: const Size(0, 36),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      textStyle: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _MiniBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.35)),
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
