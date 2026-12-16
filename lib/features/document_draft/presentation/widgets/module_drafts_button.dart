import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/enums/document_draft_enums.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/document_draft/domain/document_draft_models.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/providers/document_draft_providers.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/widgets/module_drafts_sheet.dart';

/// Compact header button showing `Draf (N)` for a single POS inventory module.
class ModuleDraftsButton extends ConsumerWidget {
  final PosDraftDocumentType documentType;
  final ValueChanged<DocumentDraftItem> onResumeDraft;

  const ModuleDraftsButton({
    super.key,
    required this.documentType,
    required this.onResumeDraft,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(moduleDraftCountProvider(documentType)).value ?? 0;

    return OutlinedButton.icon(
      onPressed: () => ModuleDraftsSheet.show(
        context,
        documentType: documentType,
        onResumeDraft: onResumeDraft,
      ),
      icon: const Icon(Icons.bookmark_border_rounded, size: 16),
      label: Text(count > 0 ? 'Draf ($count)' : 'Draf'),
      style: OutlinedButton.styleFrom(
        foregroundColor: count > 0 ? SolluColors.primary : SolluColors.textDark,
        backgroundColor: count > 0
            ? SolluColors.primaryTint
            : SolluColors.surface,
        side: BorderSide(
          color: count > 0 ? SolluColors.primaryBorder : SolluColors.border,
        ),
        minimumSize: const Size(0, 38),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
      ),
    );
  }
}
