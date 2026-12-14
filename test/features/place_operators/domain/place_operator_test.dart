import 'package:flutter_test/flutter_test.dart';
import 'package:kaunti47_v2/src/features/place_operators/domain/place_operator.dart';

String? _url(String? path) => path == null ? null : 'https://img/$path';

const _operatorJson = {
  'id': 'op1',
  'name': ' Safari Co ',
  'kind': 'agency',
  'description': 'We run trips.',
  'phone': null,
  'whatsapp': '0700000000',
  'website': '',
  'licensed': true,
  'logo_path': 'op1/logo.png',
  'services': [
    {
      'id': 's1',
      'title': 'Kericho weekend',
      'summary': 'Tea and hikes.',
      'service_type': 'weekend_trip',
      'price_from_kes': 12000,
      'price_note': 'per person',
      'duration_text': '2 days, 1 night',
      'includes': ['Transport', 'Guide'],
      'cover_image_path': 's1/cover.jpg',
    },
    {'id': 's2', 'title': 'Airport transfer', 'service_type': 'transfer'},
  ],
};

void main() {
  test('parses an operator with its services and public image links', () {
    final operator = PlaceOperator.fromJson(_operatorJson, imageUrl: _url);
    expect(operator.name, 'Safari Co');
    expect(operator.kindLabel, 'Travel agency');
    expect(operator.licensed, isTrue);
    expect(operator.logoUrl, 'https://img/op1/logo.png');
    expect(operator.phone, isNull);
    expect(operator.website, isNull);
    expect(operator.services, hasLength(2));
    expect(operator.services.first.coverImageUrl, 'https://img/s1/cover.jpg');
    expect(operator.services.first.includes, ['Transport', 'Guide']);
  });

  test('a service with no price asks for a quote', () {
    final operator = PlaceOperator.fromJson(_operatorJson, imageUrl: _url);
    expect(operator.services.last.priceLabel, 'Ask for a quote');
    expect(operator.services.last.typeLabel, 'Transfer');
  });

  test('prices read From KES with thousands and an optional note', () {
    final operator = PlaceOperator.fromJson(_operatorJson, imageUrl: _url);
    expect(operator.services.first.priceLabel, 'From KES 12,000 per person');
    const plain = OperatorService(
      id: 'x',
      title: 'Stay',
      serviceType: 'stay',
      priceFromKes: 950,
    );
    expect(plain.priceLabel, 'From KES 950');
    const million = OperatorService(
      id: 'y',
      title: 'Big',
      serviceType: 'other',
      priceFromKes: 1250000,
    );
    expect(million.priceLabel, 'From KES 1,250,000');
  });

  test('missing lists and unknown types fall back safely', () {
    final operator = PlaceOperator.fromJson(const {
      'id': 'op2',
      'name': 'Guide',
      'kind': 'mystery',
    }, imageUrl: _url);
    expect(operator.services, isEmpty);
    expect(operator.kindLabel, 'Operator');
    expect(operator.licensed, isFalse);
  });
}
