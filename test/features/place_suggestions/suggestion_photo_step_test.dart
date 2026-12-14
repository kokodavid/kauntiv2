import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaunti47_v2/src/features/place_suggestions/domain/place_suggestion.dart';
import 'package:kaunti47_v2/src/features/place_suggestions/presentation/suggest_photo_step.dart';

// A valid 1x1 PNG.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

Widget _step(List<SuggestionPhoto> photos, {void Function(int)? onCover}) =>
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: SuggestPhotoStep(
            photos: photos,
            busy: false,
            error: null,
            onAdd: (_) {},
            onRemove: (_) {},
            onMakeCover: onCover ?? (_) {},
          ),
        ),
      ),
    );

void main() {
  testWidgets('empty step offers one add tile', (tester) async {
    await tester.pumpWidget(_step([]));
    expect(find.text('Add a photo'), findsOneWidget);
    expect(find.text('Cover'), findsNothing);
  });

  testWidgets('several photos show the cover and a count', (tester) async {
    await tester.pumpWidget(
      _step([
        SuggestionPhoto(_png),
        SuggestionPhoto(_png),
        SuggestionPhoto(_png),
      ]),
    );
    expect(find.text('Cover'), findsOneWidget);
    expect(find.textContaining('3 of 5 photos'), findsOneWidget);
  });

  testWidgets('tapping a thumbnail makes it the cover', (tester) async {
    int? chosen;
    await tester.pumpWidget(
      _step([
        SuggestionPhoto(_png),
        SuggestionPhoto(_png),
      ], onCover: (i) => chosen = i),
    );
    await tester.tap(find.bySemanticsLabel('Make this the cover photo'));
    expect(chosen, 1);
  });

  testWidgets('add button disappears at the photo limit', (tester) async {
    await tester.pumpWidget(
      _step([
        for (var i = 0; i < maxSuggestionPhotos; i++) SuggestionPhoto(_png),
      ]),
    );
    expect(find.bySemanticsLabel('Add another photo'), findsNothing);
  });
}
