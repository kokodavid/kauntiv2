import 'package:flutter_test/flutter_test.dart';
import 'package:kaunti47_v2/src/features/place_operators/domain/operator_contact.dart';

void main() {
  group('whatsapp', () {
    test('turns a local Kenyan number into an international chat link', () {
      final uri = OperatorContact.whatsapp('0712 345 678', 'Hi there')!;
      expect(uri.host, 'wa.me');
      expect(uri.path, '/254712345678');
      expect(uri.queryParameters['text'], 'Hi there');
    });

    test('keeps an international number and drops the formatting', () {
      final uri = OperatorContact.whatsapp('+254 (700) 000-000', 'x')!;
      expect(uri.path, '/254700000000');
    });

    test('is null without a usable number', () {
      expect(OperatorContact.whatsapp(null, 'x'), isNull);
      expect(OperatorContact.whatsapp('', 'x'), isNull);
      expect(OperatorContact.whatsapp('12', 'x'), isNull);
    });
  });

  group('call', () {
    test('builds a tel link with a plus', () {
      expect(
        OperatorContact.call('0700000000').toString(),
        'tel:+254700000000',
      );
    });

    test('is null without a number', () {
      expect(OperatorContact.call('  '), isNull);
    });
  });

  group('website', () {
    test('adds https when the scheme is missing', () {
      expect(
        OperatorContact.website('safari.co.ke')!.toString(),
        'https://safari.co.ke',
      );
    });

    test('keeps http and https links', () {
      expect(OperatorContact.website('http://a.co')!.scheme, 'http');
      expect(OperatorContact.website('https://a.co')!.scheme, 'https');
    });

    test('refuses other schemes and empty text', () {
      expect(OperatorContact.website('javascript://x.com'), isNull);
      expect(OperatorContact.website('ftp://x.com'), isNull);
      expect(OperatorContact.website(''), isNull);
      expect(OperatorContact.website(null), isNull);
    });
  });
}
