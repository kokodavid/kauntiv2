import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaunti47_v2/src/features/place_operators/domain/place_operator.dart';
import 'package:kaunti47_v2/src/features/place_operators/presentation/operator_card.dart';

const _service = OperatorService(
  id: 's1',
  title: 'Kericho weekend',
  serviceType: 'weekend_trip',
  summary: 'Tea and hikes.',
  priceFromKes: 12000,
  durationText: '2 days, 1 night',
  includes: ['Transport', 'Guide'],
);

PlaceOperator _operator({
  String? whatsapp = '0700000000',
  String? phone = '0711111111',
  String? website = 'safari.co.ke',
}) => PlaceOperator(
  id: 'op1',
  name: 'Safari Co',
  kind: 'agency',
  licensed: true,
  whatsapp: whatsapp,
  phone: phone,
  website: website,
  services: const [_service],
);

Future<void> _pump(
  WidgetTester tester,
  PlaceOperator operator,
  OperatorContactTap onTap,
) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: OperatorCard(operator: operator, onTap: onTap),
      ),
    ),
  ),
);

void main() {
  testWidgets('shows the operator, licence and the service details', (
    tester,
  ) async {
    await _pump(tester, _operator(), (_, _, _, {service}) {});
    expect(find.text('Safari Co'), findsOneWidget);
    expect(find.text('Travel agency · Licensed'), findsOneWidget);
    expect(find.text('Kericho weekend'), findsOneWidget);
    expect(
      find.text('Weekend trip · 2 days, 1 night · From KES 12,000'),
      findsOneWidget,
    );
    expect(find.text('Includes Transport, Guide'), findsOneWidget);
  });

  testWidgets('contact buttons report the kind and the link', (tester) async {
    final taps = <(OperatorContactKind, Uri, String?)>[];
    await _pump(
      tester,
      _operator(),
      (operator, kind, uri, {service}) => taps.add((kind, uri, service?.id)),
    );
    await tester.tap(find.text('WhatsApp'));
    await tester.tap(find.text('Call'));
    await tester.tap(find.text('Website'));
    await tester.tap(find.text('Ask about this'));
    expect(taps.map((tap) => tap.$1), [
      OperatorContactKind.whatsapp,
      OperatorContactKind.call,
      OperatorContactKind.web,
      OperatorContactKind.whatsapp,
    ]);
    expect(taps[0].$2.host, 'wa.me');
    expect(taps[1].$2.scheme, 'tel');
    expect(taps[2].$2.host, 'safari.co.ke');
    // Only "Ask about this" names the service.
    expect(taps.map((tap) => tap.$3), [null, null, null, 's1']);
    expect(taps[3].$2.queryParameters['text'], contains('Kericho weekend'));
  });

  testWidgets('hides buttons the operator has no contact for', (tester) async {
    await _pump(
      tester,
      _operator(whatsapp: null, phone: null, website: null),
      (_, _, _, {service}) {},
    );
    expect(find.text('WhatsApp'), findsNothing);
    expect(find.text('Call'), findsNothing);
    expect(find.text('Website'), findsNothing);
    expect(find.text('Ask about this'), findsNothing);
  });
}
