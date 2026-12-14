/// 1 -> "I", 4 -> "IV", 14 -> "XIV". Positive whole numbers only; anything
/// else returns an empty string so a bad value can never render.
String romanNumeral(int value) {
  if (value < 1 || value > 3999) return '';
  const steps = <(int, String)>[
    (1000, 'M'),
    (900, 'CM'),
    (500, 'D'),
    (400, 'CD'),
    (100, 'C'),
    (90, 'XC'),
    (50, 'L'),
    (40, 'XL'),
    (10, 'X'),
    (9, 'IX'),
    (5, 'V'),
    (4, 'IV'),
    (1, 'I'),
  ];
  final out = StringBuffer();
  var rest = value;
  for (final (amount, symbol) in steps) {
    while (rest >= amount) {
      out.write(symbol);
      rest -= amount;
    }
  }
  return out.toString();
}
