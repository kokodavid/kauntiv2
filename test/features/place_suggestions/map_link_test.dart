import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaunti47_v2/src/features/place_suggestions/domain/place_suggestion.dart';
import 'package:kaunti47_v2/src/features/place_suggestions/presentation/suggest_map_link_card.dart';

void main() {
  test('accepts Google Maps share links and rejects everything else', () {
    expect(isGoogleMapsLink('https://maps.app.goo.gl/abc123'), isTrue);
    expect(isGoogleMapsLink('https://goo.gl/maps/xyz'), isTrue);
    expect(
      isGoogleMapsLink('https://www.google.com/maps/@-1.29,36.82,15z'),
      isTrue,
    );
    expect(
      isGoogleMapsLink('https://www.google.com/maps?q=-1.29,36.82'),
      isTrue,
    );
    expect(isGoogleMapsLink(' https://maps.google.com/?q=Karura '), isTrue);
    expect(isGoogleMapsLink('http://maps.app.goo.gl/abc'), isFalse);
    expect(isGoogleMapsLink('https://evil.example/maps'), isFalse);
    expect(isGoogleMapsLink('https://google.com.evil.example/maps'), isFalse);
    expect(isGoogleMapsLink('Karura forest gate'), isFalse);
  });

  testWidgets('card flags a link that is not from Google Maps', (tester) async {
    final controller = TextEditingController(text: 'https://example.com');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SuggestMapLinkCard(controller: controller, onChanged: () {}),
        ),
      ),
    );
    expect(find.textContaining('not a Google Maps link'), findsOneWidget);
    expect(find.text('Open Google Maps'), findsOneWidget);
  });
}
