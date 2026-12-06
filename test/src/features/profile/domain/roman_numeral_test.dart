import 'package:flutter_test/flutter_test.dart';
import 'package:kaunti47_v2/src/features/profile/domain/roman_numeral.dart';

void main() {
  test('converts ranks to Roman numerals', () {
    expect(romanNumeral(1), 'I');
    expect(romanNumeral(4), 'IV');
    expect(romanNumeral(9), 'IX');
    expect(romanNumeral(14), 'XIV');
    expect(romanNumeral(49), 'XLIX');
    expect(romanNumeral(1994), 'MCMXCIV');
  });

  test('gives nothing for values that cannot be shown', () {
    expect(romanNumeral(0), '');
    expect(romanNumeral(-3), '');
    expect(romanNumeral(4000), '');
  });
}
