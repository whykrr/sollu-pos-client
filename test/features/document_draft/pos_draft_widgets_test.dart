import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sollu_pos_client/features/document_draft/presentation/widgets/pos_draft_dirty_guard_dialog.dart';
import 'package:sollu_pos_client/features/document_draft/presentation/widgets/pos_draft_form_footer.dart';

void main() {
  testWidgets('PosDraftFormFooter renders Batal left, Simpan Draf enabled even when primary is disabled', (tester) async {
    bool draftTapped = false;
    bool cancelTapped = false;
    bool primaryTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: 800,
              child: PosDraftFormFooter(
                onCancel: () => cancelTapped = true,
                onSaveDraft: () => draftTapped = true,
                onPrimary: () => primaryTapped = true,
                primaryLabel: 'Terapkan',
                primaryEnabled: false,
              ),
            ),
          ),
        ),
      ),
    );

    final cancelPos = tester.getCenter(find.text('Batal'));
    final draftPos = tester.getCenter(find.text('Simpan Draf'));
    final primaryPos = tester.getCenter(find.text('Terapkan'));

    expect(cancelPos.dx, lessThan(draftPos.dx));
    expect(draftPos.dx, lessThan(primaryPos.dx));

    await tester.tap(find.text('Simpan Draf'));
    expect(draftTapped, isTrue);

    await tester.tap(find.text('Batal'));
    expect(cancelTapped, isTrue);

    await tester.tap(find.text('Terapkan'));
    expect(primaryTapped, isFalse);
  });

  testWidgets('PosDraftDirtyGuardDialog returns all 3 user actions', (tester) async {
    PosDraftDirtyAction? picked;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                picked = await PosDraftDirtyGuardDialog.show(context);
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Simpan ke Draf'), findsOneWidget);
    expect(find.text('Buang Perubahan'), findsOneWidget);
    expect(find.text('Lanjut Mengisi'), findsOneWidget);

    await tester.tap(find.text('Simpan ke Draf'));
    await tester.pumpAndSettle();
    expect(picked, equals(PosDraftDirtyAction.saveDraft));

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buang Perubahan'));
    await tester.pumpAndSettle();
    expect(picked, equals(PosDraftDirtyAction.discard));

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut Mengisi'));
    await tester.pumpAndSettle();
    expect(picked, equals(PosDraftDirtyAction.continueEditing));
  });
}
