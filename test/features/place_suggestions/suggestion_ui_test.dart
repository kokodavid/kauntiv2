import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaunti47_v2/src/features/auth/application/auth_providers.dart';
import 'package:kaunti47_v2/src/features/place_suggestions/application/place_suggestions_providers.dart';
import 'package:kaunti47_v2/src/features/place_suggestions/domain/place_suggestion.dart';
import 'package:kaunti47_v2/src/features/place_suggestions/presentation/my_suggestions_screen.dart';
import 'package:kaunti47_v2/src/features/place_suggestions/presentation/suggest_place_entry.dart';
import 'package:kaunti47_v2/src/features/place_suggestions/presentation/suggest_place_screen.dart';
import 'package:kaunti47_v2/src/widgets/app_progress_indicator.dart';

void main() {
  testWidgets('entry is absent during flag resolution and when disabled', (
    tester,
  ) async {
    final flag = Completer<bool>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          placeSuggestionsEnabledProvider.overrideWith((ref) => flag.future),
        ],
        child: MaterialApp(
          home: Scaffold(body: SuggestPlaceEntry(onTap: () {})),
        ),
      ),
    );
    expect(find.text("Know a place we're missing?"), findsNothing);
    flag.complete(false);
    await tester.pump();
    expect(find.text("Know a place we're missing?"), findsNothing);
  });
  testWidgets('required photo prevents leaving the first step', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SuggestionForm(
              owner: 'test',
              onOpenMine: () {},
              onOpenPlace: (_) {},
            ),
          ),
        ),
      ),
    );
    final next = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Continue'),
    );
    expect(next.onPressed, isNull);
    expect(find.text('Send for review'), findsNothing);
  });
  testWidgets('loading never presents an empty suggestions result', (
    tester,
  ) async {
    final rows = Completer<List<PlaceSuggestion>>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authUserIdProvider.overrideWith((ref) => Stream.value('one')),
          placeSuggestionsEnabledProvider.overrideWith((ref) async => false),
          mySuggestionsProvider('one').overrideWith((ref) => rows.future),
        ],
        child: MaterialApp(
          home: MySuggestionsScreen(onOpenPlace: (_) {}, onSuggest: () {}),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(AppProgressIndicator), findsOneWidget);
    expect(find.textContaining('suggested a place yet'), findsNothing);
    rows.complete([]);
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('suggested a place yet'), findsOneWidget);
  });
  testWidgets(
    'account switch clears the previous account before new results arrive',
    (tester) async {
      final auth = StreamController<String?>();
      addTearDown(auth.close);
      final next = Completer<List<PlaceSuggestion>>();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authUserIdProvider.overrideWith((ref) => auth.stream),
            placeSuggestionsEnabledProvider.overrideWith((ref) async => false),
            mySuggestionsProvider('one').overrideWith(
              (ref) async => [
                const PlaceSuggestion(
                  id: 'a',
                  name: 'Private first account place',
                  status: 'pending',
                  countyName: 'Kilifi',
                ),
              ],
            ),
            mySuggestionsProvider('two').overrideWith((ref) => next.future),
          ],
          child: MaterialApp(
            home: MySuggestionsScreen(onOpenPlace: (_) {}, onSuggest: () {}),
          ),
        ),
      );
      auth.add('one');
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.text('Private first account place'), findsOneWidget);
      auth.add('two');
      await tester.pump();
      await tester.pump();
      expect(find.text('Private first account place'), findsNothing);
      expect(find.byType(AppProgressIndicator), findsOneWidget);
      next.complete([]);
      await tester.pump();
    },
  );
}
