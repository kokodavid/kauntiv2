/// Builds the links behind an operator's contact buttons. Plain Dart so the
/// number and website clean-up is easy to test.
abstract final class OperatorContact {
  /// A WhatsApp chat with [message] filled in, or null without a usable
  /// number. A local Kenyan number (0712...) becomes +254712...
  static Uri? whatsapp(String? number, String message) {
    final digits = _digits(number);
    if (digits == null) return null;
    return Uri.https('wa.me', '/$digits', {'text': message});
  }

  /// A phone call link, or null without a usable number.
  static Uri? call(String? number) {
    final digits = _digits(number);
    return digits == null ? null : Uri(scheme: 'tel', path: '+$digits');
  }

  /// A web link; adds https:// when missing and refuses anything that is not
  /// http or https.
  static Uri? website(String? address) {
    final trimmed = address?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final withScheme = trimmed.contains('://') ? trimmed : 'https://$trimmed';
    final uri = Uri.tryParse(withScheme);
    if (uri == null || uri.host.isEmpty) return null;
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    return uri;
  }

  static String? _digits(String? number) {
    var digits = (number ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length == 10 && digits.startsWith('0')) {
      digits = '254${digits.substring(1)}';
    }
    // Shortest real international number is well over 8 digits.
    return digits.length < 9 ? null : digits;
  }
}
