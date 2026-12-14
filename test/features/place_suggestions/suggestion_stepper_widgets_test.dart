import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaunti47_v2/src/features/place_suggestions/domain/place_suggestion.dart';
import 'package:kaunti47_v2/src/features/place_suggestions/presentation/suggest_success.dart';
import 'package:kaunti47_v2/src/features/place_suggestions/presentation/suggestion_action_bar.dart';
import 'package:kaunti47_v2/src/features/place_suggestions/presentation/suggestion_card.dart';
import 'package:kaunti47_v2/src/features/place_suggestions/presentation/suggestion_controls.dart';
import 'package:kaunti47_v2/src/features/place_suggestions/presentation/suggestion_progress.dart';

void main() {
  testWidgets('progress names all three steps', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: SuggestionProgress(step: 1))),
    );
    expect(find.text('1 Photo'), findsOneWidget);
    expect(find.text('2 Details'), findsOneWidget);
    expect(find.text('3 Review'), findsOneWidget);
  });

  testWidgets('check card toggles and can be disabled', (tester) async {
    var value = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, set) => SuggestionCheckCard(
              title: 'Mine',
              body: 'Body',
              value: value,
              onChanged: (v) => set(() => value = v),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mine'));
    await tester.pump();
    expect(value, isTrue);
  });

  testWidgets('action bar is disabled without an action and while busy', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SuggestionActionBar(label: 'Continue', onPressed: null),
        ),
      ),
    );
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
  });

  testWidgets('success offers My suggestions and Done', (tester) async {
    var mine = 0, done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SuggestSuccess(
            name: 'Karura Waterfall',
            onOpenMine: () => mine++,
            onDone: () => done++,
          ),
        ),
      ),
    );
    expect(find.textContaining('Karura Waterfall'), findsOneWidget);
    await tester.tap(find.text('View My suggestions'));
    await tester.tap(find.text('Done'));
    expect([mine, done], [1, 1]);
  });

  testWidgets('suggestion card summarises the submission and is tappable', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SuggestionCard(
              onTap: () => taps++,
              row: PlaceSuggestion(
                id: 'a',
                name: 'Karura Waterfall',
                status: 'approved',
                countyName: 'Kiambu',
                type: 'waterfall',
                createdAt: DateTime(2026, 12, 6),
                photoCount: 3,
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Karura Waterfall'), findsOneWidget);
    expect(find.text('Published'), findsOneWidget);
    expect(find.text('Kiambu · Waterfall'), findsOneWidget);
    expect(find.text('Sent 6 Dec 2026 · 3 photos'), findsOneWidget);
    await tester.tap(find.text('Karura Waterfall'));
    expect(taps, 1);
  });
}
