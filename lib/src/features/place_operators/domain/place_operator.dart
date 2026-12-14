/// One thing an operator offers: a trip, a transfer, a stay or a guide.
class OperatorService {
  const OperatorService({
    required this.id,
    required this.title,
    required this.serviceType,
    this.summary,
    this.details,
    this.priceFromKes,
    this.priceNote,
    this.durationText,
    this.includes = const [],
    this.coverImageUrl,
  });

  /// [imageUrl] turns a stored image path into a public link.
  factory OperatorService.fromJson(
    Map<String, dynamic> json, {
    required String? Function(String? path) imageUrl,
  }) {
    final includes = json['includes'];
    return OperatorService(
      id: json['id'] as String,
      title: (json['title'] as String?)?.trim() ?? '',
      serviceType: json['service_type'] as String? ?? 'other',
      summary: _clean(json['summary']),
      details: _clean(json['details']),
      priceFromKes: (json['price_from_kes'] as num?)?.toInt(),
      priceNote: _clean(json['price_note']),
      durationText: _clean(json['duration_text']),
      includes: includes is List
          ? [
              for (final item in includes)
                if (item is String) item,
            ]
          : const [],
      coverImageUrl: imageUrl(_clean(json['cover_image_path'])),
    );
  }

  final String id;
  final String title;
  final String serviceType;
  final String? summary;
  final String? details;
  final int? priceFromKes;
  final String? priceNote;
  final String? durationText;
  final List<String> includes;
  final String? coverImageUrl;

  /// "From KES 12,000 per person", the note alone, or "Ask for a quote".
  String get priceLabel {
    final price = priceFromKes;
    if (price == null) return priceNote ?? 'Ask for a quote';
    final base = 'From KES ${_thousands(price)}';
    return priceNote == null ? base : '$base $priceNote';
  }

  String get typeLabel => switch (serviceType) {
    'day_trip' => 'Day trip',
    'weekend_trip' => 'Weekend trip',
    'multi_day' => 'Multi-day trip',
    'transfer' => 'Transfer',
    'stay' => 'Stay',
    'guide' => 'Guide',
    _ => 'Service',
  };
}

/// A verified guide, agency, transfer company or place to stay, with the
/// services it offers here. Kaunti47 only lists them: people contact the
/// operator directly.
class PlaceOperator {
  const PlaceOperator({
    required this.id,
    required this.name,
    required this.kind,
    required this.services,
    this.description,
    this.phone,
    this.whatsapp,
    this.website,
    this.licensed = false,
    this.logoUrl,
  });

  factory PlaceOperator.fromJson(
    Map<String, dynamic> json, {
    required String? Function(String? path) imageUrl,
  }) {
    final services = json['services'];
    return PlaceOperator(
      id: json['id'] as String,
      name: (json['name'] as String?)?.trim() ?? '',
      kind: json['kind'] as String? ?? 'agency',
      description: _clean(json['description']),
      phone: _clean(json['phone']),
      whatsapp: _clean(json['whatsapp']),
      website: _clean(json['website']),
      licensed: json['licensed'] == true,
      logoUrl: imageUrl(_clean(json['logo_path'])),
      services: services is List
          ? [
              for (final item in services)
                if (item is Map<String, dynamic>)
                  OperatorService.fromJson(item, imageUrl: imageUrl),
            ]
          : const [],
    );
  }

  final String id;
  final String name;
  final String kind;
  final List<OperatorService> services;
  final String? description;
  final String? phone;
  final String? whatsapp;
  final String? website;
  final bool licensed;
  final String? logoUrl;

  String get kindLabel => switch (kind) {
    'agency' => 'Travel agency',
    'guide' => 'Guide',
    'transfer' => 'Transfers',
    'accommodation' => 'Accommodation',
    _ => 'Operator',
  };
}

String? _clean(Object? value) {
  final text = value is String ? value.trim() : '';
  return text.isEmpty ? null : text;
}

String _thousands(int value) {
  final digits = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}
