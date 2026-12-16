import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:sollu_pos_client/core/enums/document_draft_enums.dart';
import 'package:sollu_pos_client/core/providers/connectivity_provider.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_search.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/document_draft/domain/document_draft_models.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/providers/document_draft_providers.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/widgets/assign_draft_dialog.dart';

/// Centralized per-employee Document Draft Center screen (`/drafts`).
class DraftCenterScreen extends ConsumerStatefulWidget {
  const DraftCenterScreen({super.key});

  @override
  ConsumerState<DraftCenterScreen> createState() => _DraftCenterScreenState();
}

class _DraftCenterScreenState extends ConsumerState<DraftCenterScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _searchDebounce;

  DraftCenterTab _activeTab = DraftCenterTab.mine;
  PosDraftDocumentType? _typeFilter;
  String _searchQuery = '';

  bool _refreshingMine = false;
  bool _loadingRemote = false;
  String? _remoteError;
  List<DocumentDraftItem> _remoteDrafts = const [];
  String? _busyDraftId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshCurrentTab());
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshCurrentTab() async {
    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString() ?? '';
    if (actorId.isEmpty) return;

    if (_activeTab == DraftCenterTab.mine) {
      setState(() => _refreshingMine = true);
      await ref
          .read(documentDraftRepositoryProvider)
          .refreshMyDraftsFromServer(actorId: actorId);
      if (mounted) setState(() => _refreshingMine = false);
      return;
    }

    setState(() {
      _loadingRemote = true;
      _remoteError = null;
    });
    final res = await ref
        .read(documentDraftRepositoryProvider)
        .fetchRemoteTabDrafts(
          actorId: actorId,
          tab: _activeTab,
          documentType: _typeFilter,
          search: _searchQuery,
        );
    if (!mounted) return;
    setState(() {
      _loadingRemote = false;
      if (res.success) {
        _remoteDrafts = res.drafts;
      } else {
        _remoteError = res.error;
      }
    });
  }

  void _onSwitchTab(DraftCenterTab tab) {
    if (_activeTab == tab) return;
    setState(() {
      _activeTab = tab;
      _remoteError = null;
      if (tab != DraftCenterTab.mine) {
        _remoteDrafts = const [];
      }
    });
    _refreshCurrentTab();
  }

  Future<void> _resumeDraft(DocumentDraftItem draft) async {
    await context.push(
      draft.documentType.route,
      extra: {'resumeDraft': draft},
    );
    if (mounted) {
      _refreshCurrentTab();
    }
  }

  Future<void> _assignDraft(DocumentDraftItem draft) async {
    final ok = await AssignDraftDialog.show(context, draft: draft);
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Draf berhasil diserahkan.'),
          backgroundColor: SolluColors.success,
        ),
      );
      _refreshCurrentTab();
    }
  }

  Future<void> _reclaimDraft(DocumentDraftItem draft) async {
    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString() ?? '';
    setState(() => _busyDraftId = draft.id);
    final res = await ref
        .read(documentDraftRepositoryProvider)
        .reclaimDraft(draftId: draft.id, actorId: actorId);
    if (!mounted) return;
    setState(() => _busyDraftId = null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? SolluColors.success : SolluColors.danger,
      ),
    );
    if (res.success) {
      _refreshCurrentTab();
    }
  }

  Future<void> _deleteDraft(DocumentDraftItem draft) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Hapus Draf Permanen?',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        content: Text(
          'Draf "${draft.title}" akan dihapus dan tidak dapat dikembalikan.',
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
    if (res.success && _activeTab != DraftCenterTab.mine) {
      _refreshCurrentTab();
    }
  }

  List<DocumentDraftItem> _filterMine(List<DocumentDraftItem> source) {
    final q = _searchQuery.trim().toLowerCase();
    return source.where((d) {
      if (_typeFilter != null && d.documentType != _typeFilter) return false;
      if (q.isNotEmpty) {
        final match =
            d.title.toLowerCase().contains(q) ||
            (d.handoverNote?.toLowerCase().contains(q) ?? false) ||
            (d.assignedByName?.toLowerCase().contains(q) ?? false);
        if (!match) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final activeEmployee = ref.watch(activeEmployeeProvider);
    final canManageTeam = ref.watch(canManageTeamDraftsProvider);
    final isOnline = ref.watch(connectivityProvider);
    final myDraftsAsync = ref.watch(myDraftsProvider(null));
    final myCount = myDraftsAsync.value?.length ?? 0;

    final visibleTabs = <DraftCenterTab>[
      DraftCenterTab.mine,
      DraftCenterTab.handedOver,
      if (canManageTeam) DraftCenterTab.team,
    ];

    final displayed = _activeTab == DraftCenterTab.mine
        ? _filterMine(myDraftsAsync.value ?? const [])
        : _remoteDrafts;

    return Scaffold(
      backgroundColor: SolluColors.background,
      appBar: AppBar(
        backgroundColor: SolluColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: SolluColors.border),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Pusat Draf Dokumen',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
                color: SolluColors.textDark,
              ),
            ),
            Text(
              activeEmployee != null
                  ? 'Draf pribadi milik ${activeEmployee['name']} • Disimpan otomatis selama 90 hari'
                  : 'Masuk dengan PIN karyawan untuk mengelola draf Anda',
              style: const TextStyle(
                fontSize: 11.5,
                color: SolluColors.textMuted,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: (_refreshingMine || _loadingRemote)
                ? null
                : _refreshCurrentTab,
            icon: (_refreshingMine || _loadingRemote)
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Tabs + Filters
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: SolluColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: SolluColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            for (final tab in visibleTabs)
                              ChoiceChip(
                                selected: _activeTab == tab,
                                label: Text(
                                  tab == DraftCenterTab.mine
                                      ? '${tab.label} ($myCount)'
                                      : tab.label,
                                ),
                                selectedColor: SolluColors.primaryTint,
                                labelStyle: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                  color: _activeTab == tab
                                      ? SolluColors.primary
                                      : SolluColors.textMuted,
                                ),
                                side: BorderSide(
                                  color: _activeTab == tab
                                      ? SolluColors.primaryBorder
                                      : SolluColors.border,
                                ),
                                onSelected: (_) => _onSwitchTab(tab),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: SolluFilterSearch(
                                controller: _searchCtrl,
                                value: _searchQuery,
                                placeholder: 'Cari judul atau catatan draf...',
                                width: null,
                                onChanged: (val) {
                                  _searchDebounce?.cancel();
                                  _searchDebounce = Timer(
                                    const Duration(milliseconds: 280),
                                    () {
                                      setState(() => _searchQuery = val);
                                      if (_activeTab != DraftCenterTab.mine) {
                                        _refreshCurrentTab();
                                      }
                                    },
                                  );
                                },
                                onClear: () {
                                  setState(() => _searchQuery = '');
                                  if (_activeTab != DraftCenterTab.mine) {
                                    _refreshCurrentTab();
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            PopupMenuButton<PosDraftDocumentType?>(
                              tooltip: 'Filter Jenis Dokumen',
                              onSelected: (selected) {
                                setState(() => _typeFilter = selected);
                                if (_activeTab != DraftCenterTab.mine) {
                                  _refreshCurrentTab();
                                }
                              },
                              itemBuilder: (_) => [
                                const PopupMenuItem<PosDraftDocumentType?>(
                                  value: null,
                                  child: Text('Semua Jenis Dokumen'),
                                ),
                                for (final t in PosDraftDocumentType.values)
                                  PopupMenuItem<PosDraftDocumentType?>(
                                    value: t,
                                    child: Text(t.label),
                                  ),
                              ],
                              child: Container(
                                height: 38,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: SolluColors.surfaceMuted,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: SolluColors.border),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.filter_list_rounded,
                                      size: 16,
                                      color: SolluColors.textMuted,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _typeFilter?.shortLabel ?? 'Semua Jenis',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: SolluColors.textDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (_activeTab != DraftCenterTab.mine && !isOnline)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: const Text(
                        'Tab ini membutuhkan koneksi internet aktif untuk mengambil data terbaru dari server.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: SolluColors.warning,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                  // List content
                  Expanded(
                    child: _buildListContent(
                      displayed: displayed,
                      isOnline: isOnline,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildListContent({
    required List<DocumentDraftItem> displayed,
    required bool isOnline,
  }) {
    if (_activeTab != DraftCenterTab.mine && _loadingRemote) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_activeTab != DraftCenterTab.mine && _remoteError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 42,
              color: SolluColors.warning,
            ),
            const SizedBox(height: 10),
            Text(
              _remoteError!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.5,
                color: SolluColors.textMuted,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _refreshCurrentTab,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    if (displayed.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.bookmark_border_rounded,
              size: 48,
              color: SolluColors.neutralMuted,
            ),
            const SizedBox(height: 10),
            Text(
              _activeTab == DraftCenterTab.mine
                  ? 'Belum ada draf di kotak Anda'
                  : 'Tidak ada draf pada tab ${_activeTab.label}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: SolluColors.textDark,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Formulir yang Anda simpan ke draf tidak akan muncul di daftar dokumen resmi.',
              style: TextStyle(fontSize: 12.5, color: SolluColors.textMuted),
            ),
          ],
        ),
      );
    }

    final dateFmt = DateFormat('dd MMM yyyy, HH:mm');
    return ListView.separated(
      itemCount: displayed.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final draft = displayed[index];
        final isBusy = _busyDraftId == draft.id;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: SolluColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: SolluColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: draft.documentType.backgroundColor,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      draft.documentType.icon,
                      color: draft.documentType.color,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _Tag(
                              label: draft.documentType.label,
                              color: draft.documentType.color,
                            ),
                            if (draft.isPendingSync)
                              _Tag(
                                label: draft.isSyncFailed
                                    ? 'Gagal Sinkronisasi'
                                    : 'Menunggu Sinkronisasi',
                                color: draft.isSyncFailed
                                    ? SolluColors.danger
                                    : SolluColors.warning,
                              ),
                            if (draft.isExpiringSoon)
                              const _Tag(
                                label: 'Hapus < 7 hari',
                                color: SolluColors.warning,
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          draft.title,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: SolluColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Diperbarui ${dateFmt.format(draft.lastEditedAt)}'
                          '${draft.itemCount > 0 ? ' • ${draft.itemCount} baris' : ''}'
                          '${_activeTab != DraftCenterTab.mine ? ' • Pemegang: ${draft.assignedToName ?? '-'}' : ''}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: SolluColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (draft.assignedBy != null &&
                  (_activeTab != DraftCenterTab.mine ||
                      draft.assignedBy != draft.assignedTo)) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: SolluColors.primaryTint,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: SolluColors.primaryBorder),
                  ),
                  child: Text(
                    _activeTab == DraftCenterTab.mine
                        ? 'Diserahkan oleh ${draft.assignedByName ?? 'Rekan'}'
                              '${draft.handoverNote?.isNotEmpty == true ? ' — "${draft.handoverNote}"' : ''}'
                        : 'Pembuat: ${draft.createdByName ?? '-'}'
                              '${draft.handoverNote?.isNotEmpty == true ? ' • Catatan: "${draft.handoverNote}"' : ''}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: SolluColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: isBusy ? null : () => _deleteDraft(draft),
                    icon: const Icon(Icons.delete_outline_rounded, size: 17),
                    label: const Text('Hapus'),
                    style: TextButton.styleFrom(
                      foregroundColor: SolluColors.danger,
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (_activeTab == DraftCenterTab.mine) ...[
                    OutlinedButton.icon(
                      onPressed: (isBusy || !isOnline || draft.isPendingSync)
                          ? null
                          : () => _assignDraft(draft),
                      icon: const Icon(
                        Icons.forward_to_inbox_outlined,
                        size: 16,
                      ),
                      label: const Text('Serahkan'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 38),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: isBusy ? null : () => _resumeDraft(draft),
                      icon: const Icon(Icons.edit_note_rounded, size: 17),
                      label: const Text('Lanjutkan'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SolluColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size(0, 38),
                      ),
                    ),
                  ] else ...[
                    ElevatedButton.icon(
                      onPressed: (isBusy || !isOnline)
                          ? null
                          : () => _reclaimDraft(draft),
                      icon: const Icon(Icons.replay_rounded, size: 16),
                      label: const Text('Tarik Kembali'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SolluColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size(0, 38),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final Color color;

  const _Tag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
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
