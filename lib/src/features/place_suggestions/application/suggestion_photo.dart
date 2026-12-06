import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import '../domain/place_suggestion.dart';

Future<SuggestionPhoto> prepareSuggestionPhoto(Uint8List bytes) =>
    compute(prepareSuggestionPhotoSync, bytes);

@visibleForTesting
SuggestionPhoto prepareSuggestionPhotoSync(Uint8List bytes) {
  final source = img.decodeImage(bytes);
  if (source == null) throw const SuggestionFailure('unreadable_photo');
  if (source.width < 800 && source.height < 800) {
    throw const SuggestionFailure('image_too_small');
  }
  double? lat, lng;
  String? takenAt;
  try {
    final gps = source.exif.gpsIfd;
    double? coordinate(int tag, int reference) {
      final value = gps[tag];
      final ref = gps[reference]?.toString().replaceAll('\u0000', '').trim();
      if (value == null ||
          value.length < 3 ||
          !['N', 'S', 'E', 'W'].contains(ref)) {
        return null;
      }
      final magnitude =
          value.toDouble(0) + value.toDouble(1) / 60 + value.toDouble(2) / 3600;
      return ['S', 'W'].contains(ref) ? -magnitude : magnitude;
    }

    lat = coordinate(2, 1);
    lng = coordinate(4, 3);
    if (lat == null ||
        lng == null ||
        !lat.isFinite ||
        !lng.isFinite ||
        lat.abs() > 90 ||
        lng.abs() > 180) {
      lat = null;
      lng = null;
    }
    // EXIF dates have no reliable time zone: preserve the original hint.
    takenAt = source.exif.exifIfd[0x9003]
        ?.toString()
        .replaceAll('\u0000', '')
        .trim();
    if (takenAt != null && takenAt.length > 40) takenAt = null;
  } on Object {
    lat = null;
    lng = null;
    takenAt = null;
  }
  final upright = img.bakeOrientation(source);
  final resized = upright.width >= upright.height
      ? img.copyResize(
          upright,
          width: upright.width > 1600 ? 1600 : upright.width,
        )
      : img.copyResize(
          upright,
          height: upright.height > 1600 ? 1600 : upright.height,
        );
  final clean = img.Image(
    width: resized.width,
    height: resized.height,
    numChannels: 3,
  );
  for (final pixel in resized) {
    clean.setPixelRgb(pixel.x, pixel.y, pixel.r, pixel.g, pixel.b);
  }
  return SuggestionPhoto(
    Uint8List.fromList(img.encodeJpg(clean, quality: 85)),
    latitude: lat,
    longitude: lng,
    takenAt: takenAt,
  );
}
