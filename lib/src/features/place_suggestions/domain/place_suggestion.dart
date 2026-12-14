import 'dart:typed_data';

/// True for a Google Maps share link (the same rule the database enforces).
bool isGoogleMapsLink(String value) {
  final uri = Uri.tryParse(value.trim());
  if (uri == null || uri.scheme.toLowerCase() != 'https') return false;

  final host = uri.host.toLowerCase();
  if (host == 'maps.app.goo.gl') return true;
  if (host == 'goo.gl') return uri.path.toLowerCase().startsWith('/maps');
  if (RegExp(r'^maps\.google\.(?:[a-z]{2,}|co\.[a-z]{2,})$').hasMatch(host)) {
    return true;
  }
  if (RegExp(
    r'^(?:www\.)?google\.(?:[a-z]{2,}|co\.[a-z]{2,})$',
  ).hasMatch(host)) {
    return uri.path.toLowerCase().startsWith('/maps');
  }
  return false;
}

/// Most photos one suggestion can carry; the first is the cover.
const maxSuggestionPhotos = 5;

class SuggestionPhoto {
  const SuggestionPhoto(
    this.bytes, {
    this.latitude,
    this.longitude,
    this.takenAt,
  });
  final Uint8List bytes;
  final double? latitude, longitude;
  final String? takenAt;
}

/// Optional text from the server; blank counts as not provided.
String? _text(Object? value) {
  final text = value is String ? value.trim() : '';
  return text.isEmpty ? null : text;
}

class PlaceSuggestion {
  const PlaceSuggestion({
    required this.id,
    required this.name,
    required this.status,
    required this.countyName,
    this.reason,
    this.placeId,
    this.type,
    this.createdAt,
    this.thumbPath,
    this.imageUrl,
    this.reviewedAt,
    this.note,
    this.locationHelp,
    this.mapLink,
    this.extraThumbs = const [],
    this.hasMapLink = false,
    this.photoCount = 1,
    this.unseen = false,
  });
  final String id, name, status, countyName;
  final String? reason, placeId, type, thumbPath, imageUrl;
  final DateTime? createdAt, reviewedAt;
  final String? note, locationHelp, mapLink;
  final List<String> extraThumbs;
  final bool hasMapLink, unseen;
  final int photoCount;
  bool get canWithdraw => status == 'pending' || status == 'needs_location';
  String get statusHint => switch (status) {
    'pending' => 'Our team reviews suggestions in the order they arrive.',
    'needs_location' =>
      "We're confirming where this is before it can be published.",
    'approved' => 'Live on Kaunti47, with your photo credited to you.',
    'rejected' => 'It was not published this time.',
    _ => '',
  };
  String get statusLabel => switch (status) {
    'pending' => 'Awaiting review',
    'needs_location' => 'Location being checked',
    'approved' => 'Published',
    'rejected' => 'Not published',
    _ => 'Withdrawn',
  };
  factory PlaceSuggestion.fromJson(Map<String, dynamic> row) => PlaceSuggestion(
    id: row['id'] as String,
    name: row['name'] as String,
    status: row['status'] as String,
    countyName: row['county_name'] as String,
    reason: row['reject_reason'] as String?,
    placeId: row['published_place_id'] as String?,
    type: row['type'] as String?,
    thumbPath: row['thumb_path'] as String?,
    imageUrl: row['image_url'] as String?,
    createdAt: DateTime.tryParse(row['created_at'] as String? ?? '')?.toLocal(),
    reviewedAt: DateTime.tryParse(
      row['reviewed_at'] as String? ?? '',
    )?.toLocal(),
    note: _text(row['note']),
    locationHelp: _text(row['location_help']),
    mapLink: row['map_link'] as String?,
    extraThumbs: [
      for (final path in row['extra_thumbs'] as List? ?? const []) '$path',
    ],
    hasMapLink: row['has_map_link'] == true,
    photoCount: (row['photo_count'] as num?)?.toInt() ?? 1,
    unseen: row['unseen'] == true,
  );
}

class SuggestionFailure implements Exception {
  const SuggestionFailure(this.code, {this.placeId});
  final String code;
  final String? placeId;
  String get message => switch (code) {
    'feature_off' => "Suggesting places isn't open right now.",
    'username_required' =>
      'Choose a username first so we can credit your photo.',
    'already_listed' => 'That place is already on Kaunti47.',
    'too_many_pending' =>
      "You have a few suggestions waiting. We'll review them first.",
    'daily_limit' => "That's enough for today. Try again tomorrow.",
    'duplicate_photo' => "You've already sent this photo.",
    'too_many_photos' => 'You can add up to 5 photos.',
    'image_too_small' =>
      'Choose a photo at least 800 pixels on its longest side.',
    'image_too_large' => 'This photo is too large. Choose a smaller one.',
    'unreadable_photo' => "Couldn't read that photo. Try a JPEG or PNG.",
    'invalid_input' => 'Check the name, place type and county.',
    'account_changed' => 'Your account changed. Reopen this form to continue.',
    _ =>
      'Could not send. Check your connection and retry; your form is still here.',
  };
}
