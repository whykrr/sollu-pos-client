import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/core/widgets/filter/sollu_filter_refresh_button.dart';

void main() {
  testWidgets(
    'SolluFilterRefreshButton triggers onPressed when idle and disables with spinner when loading',
    (tester) async {
      var taps = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SolluFilterRefreshButton(
                isLoading: false,
                onPressed: () => taps++,
              ),
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byTooltip('Muat ulang'), findsOneWidget);

      await tester.tap(find.byType(SolluFilterRefreshButton));
      await tester.pump();
      expect(taps, 1);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SolluFilterRefreshButton(
                isLoading: true,
                onPressed: () => taps++,
              ),
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.refresh_rounded), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.tap(find.byType(SolluFilterRefreshButton));
      await tester.pump();
      expect(taps, 1);
    },
  );
}
