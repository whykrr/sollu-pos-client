import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sollu_pos_client/core/database/database_provider.dart';
import 'package:sollu_pos_client/core/enums/document_draft_enums.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/auth/providers/auth_provider.dart'
    show dioClientProvider;
import 'package:sollu_pos_client/features/document_draft/data/document_draft_repository.dart';
import 'package:sollu_pos_client/features/document_draft/domain/document_draft_models.dart';

final documentDraftRepositoryProvider = Provider<DocumentDraftRepository>((
  ref,
) {
  return DocumentDraftRepository(
    db: ref.watch(databaseProvider),
    dioClient: ref.watch(dioClientProvider),
    outboxDao: ref.watch(syncOutboxDaoProvider),
    settingsService: ref.watch(outletSettingsServiceProvider),
    syncEngine: ref.watch(syncEngineProvider),
  );
});

/// Total count of drafts currently assigned to the active PIN employee.
final myDraftCountProvider = StreamProvider<int>((ref) {
  final employee = ref.watch(activeEmployeeProvider);
  final actorId = employee?['id']?.toString() ?? '';
  if (actorId.isEmpty) return Stream.value(0);
  return ref
      .watch(documentDraftRepositoryProvider)
      .watchMyDraftCount(actorId: actorId);
});

/// Module-specific draft count for the active PIN employee (e.g. `Draf (3)`).
final moduleDraftCountProvider =
    StreamProvider.family<int, PosDraftDocumentType>((ref, docType) {
      final employee = ref.watch(activeEmployeeProvider);
      final actorId = employee?['id']?.toString() ?? '';
      if (actorId.isEmpty) return Stream.value(0);
      return ref
          .watch(documentDraftRepositoryProvider)
          .watchModuleDraftCount(actorId: actorId, documentType: docType);
    });

/// Reactive list of drafts held by the active PIN employee (`Draf Saya`).
final myDraftsProvider =
    StreamProvider.family<List<DocumentDraftItem>, PosDraftDocumentType?>((
      ref,
      docType,
    ) {
      final employee = ref.watch(activeEmployeeProvider);
      final actorId = employee?['id']?.toString() ?? '';
      if (actorId.isEmpty) return Stream.value(const <DocumentDraftItem>[]);
      return ref
          .watch(documentDraftRepositoryProvider)
          .watchMyDrafts(actorId: actorId, documentType: docType);
    });

/// Whether the active PIN employee can open the `Draf Tim` tab.
final canManageTeamDraftsProvider = Provider<bool>((ref) {
  final employee = ref.watch(activeEmployeeProvider);
  if (employee == null) return false;
  return employee.isRootUser ||
      employee.hasPermission(DraftPermissions.manageAll);
});
