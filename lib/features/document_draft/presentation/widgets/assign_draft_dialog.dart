import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/providers/connectivity_provider.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/document_draft/domain/document_draft_models.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/providers/document_draft_providers.dart';

/// Online-only Single-Holder Handover dialog to assign a draft to another
/// eligible user who has create permission and outlet access.
class AssignDraftDialog extends ConsumerStatefulWidget {
  final DocumentDraftItem draft;

  const AssignDraftDialog({super.key, required this.draft});

  static Future<bool?> show(
    BuildContext context, {
    required DocumentDraftItem draft,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => AssignDraftDialog(draft: draft),
    );
  }

  @override
  ConsumerState<AssignDraftDialog> createState() => _AssignDraftDialogState();
}

class _AssignDraftDialogState extends ConsumerState<AssignDraftDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();
  Timer? _debounce;

  List<AssignableDraftUser> _users = const [];
  String? _selectedUserId;
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUsers({String? search}) async {
    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString() ?? '';
    if (actorId.isEmpty) return;

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await ref
          .read(documentDraftRepositoryProvider)
          .fetchAssignableUsers(
            draftId: widget.draft.id,
            actorId: actorId,
            search: search,
          );
      if (!mounted) return;
      setState(() {
        _users = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Gagal memuat daftar penerima. Pastikan perangkat online.';
      });
    }
  }

  Future<void> _submit() async {
    final recipientId = _selectedUserId;
    if (recipientId == null || recipientId.isEmpty) {
      setState(() => _error = 'Pilih pengguna tujuan terlebih dahulu.');
      return;
    }
    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString() ?? '';
    setState(() {
      _submitting = true;
      _error = null;
    });
    final res = await ref
        .read(documentDraftRepositoryProvider)
        .assignDraft(
          draftId: widget.draft.id,
          actorId: actorId,
          assigneeId: recipientId,
          handoverNote: _noteCtrl.text.trim(),
        );
    if (!mounted) return;
    if (res.success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _submitting = false;
        _error = res.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOnline = ref.watch(connectivityProvider);

    return Dialog(
      backgroundColor: SolluColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: SolluColors.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 580),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
                  const Icon(
                    Icons.forward_to_inbox_outlined,
                    color: SolluColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Serahkan Draf',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: SolluColors.textDark,
                          ),
                        ),
                        Text(
                          widget.draft.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: SolluColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _submitting
                        ? null
                        : () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!isOnline)
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: const Text(
                          'Fitur serah terima draf membutuhkan koneksi internet aktif.',
                          style: TextStyle(
                            fontSize: 12,
                            color: SolluColors.warning,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    TextField(
                      controller: _searchCtrl,
                      decoration: InputDecoration(
                        hintText: 'Cari nama atau email rekan...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 18),
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                      onChanged: (val) {
                        _debounce?.cancel();
                        _debounce = Timer(
                          const Duration(milliseconds: 300),
                          () => _loadUsers(search: val),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    Container(
                      constraints: const BoxConstraints(
                        minHeight: 110,
                        maxHeight: 200,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: SolluColors.border),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: _loading
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.all(20),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : _users.isEmpty
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: Text(
                                  'Tidak ada rekan yang memiliki izin & akses outlet untuk draf ini.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: SolluColors.textMuted,
                                  ),
                                ),
                              ),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              itemCount: _users.length,
                              itemBuilder: (context, idx) {
                                final u = _users[idx];
                                final selected = _selectedUserId == u.id;
                                return ListTile(
                                  dense: true,
                                  selected: selected,
                                  selectedTileColor: SolluColors.primaryTint,
                                  leading: CircleAvatar(
                                    radius: 15,
                                    backgroundColor: selected
                                        ? SolluColors.primary
                                        : SolluColors.border,
                                    child: Text(
                                      u.name.isNotEmpty
                                          ? u.name[0].toUpperCase()
                                          : 'U',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: selected
                                            ? Colors.white
                                            : SolluColors.textDark,
                                      ),
                                    ),
                                  ),
                                  title: Text(
                                    u.name,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: u.email != null
                                      ? Text(
                                          u.email!,
                                          style: const TextStyle(fontSize: 11),
                                        )
                                      : null,
                                  trailing: selected
                                      ? const Icon(
                                          Icons.check_circle_rounded,
                                          color: SolluColors.primary,
                                          size: 18,
                                        )
                                      : null,
                                  onTap: () =>
                                      setState(() => _selectedUserId = u.id),
                                );
                              },
                            ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _noteCtrl,
                      maxLines: 2,
                      maxLength: 500,
                      decoration: InputDecoration(
                        labelText: 'Catatan Serah Terima (Opsional)',
                        hintText: 'Contoh: Tolong cek fisik rak belakang dulu',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _error!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: SolluColors.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: SolluColors.surfaceMuted,
                border: Border(top: BorderSide(color: SolluColors.border)),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(14)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _submitting
                        ? null
                        : () => Navigator.of(context).pop(false),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: (_submitting || !isOnline) ? null : _submit,
                    icon: _submitting
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_rounded, size: 15),
                    label: const Text('Serahkan Draf'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SolluColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size(0, 42),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
