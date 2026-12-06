import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:kaunti47_v2/src/features/place_suggestions/application/suggestion_photo.dart';
import 'package:kaunti47_v2/src/features/place_suggestions/domain/place_suggestion.dart';

void main() {
  test(
    'extracts private GPS hint, strips EXIF and limits the uploaded image',
    () {
      final image = img.Image(width: 2000, height: 1000);
      image.exif.gpsIfd[1] = img.IfdValueAscii('S');
      image.exif.gpsIfd[2] = img.IfdValueRational.list([
        for (final n in [1, 30, 0]) img.IfdValueRational(n, 1).toRational(),
      ]);
      image.exif.gpsIfd[3] = img.IfdValueAscii('E');
      image.exif.gpsIfd[4] = img.IfdValueRational.list([
        for (final n in [36, 15, 0]) img.IfdValueRational(n, 1).toRational(),
      ]);
      image.exif.exifIfd[0x9003] = '2026:12:05 12:00:00';
      final result = prepareSuggestionPhotoSync(
        Uint8List.fromList(img.encodeJpg(image)),
      );
      expect(result.latitude, -1.5);
      expect(result.longitude, 36.25);
      expect(result.takenAt, '2026:12:05 12:00:00');
      final uploaded = img.decodeJpg(result.bytes)!;
      expect(uploaded.width, 1600);
      expect(uploaded.exif.gpsIfd[2], isNull);
      expect(uploaded.exif.exifIfd[0x9003], isNull);
    },
  );
  test('missing metadata is nonblocking', () {
    final result = prepareSuggestionPhotoSync(
      Uint8List.fromList(img.encodePng(img.Image(width: 800, height: 600))),
    );
    expect(result.latitude, isNull);
    expect(result.longitude, isNull);
    expect(result.takenAt, isNull);
  });
  test('invalid and undersized images fail before uploading', () {
    expect(
      () => prepareSuggestionPhotoSync(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<SuggestionFailure>()),
    );
    expect(
      () => prepareSuggestionPhotoSync(
        Uint8List.fromList(img.encodeJpg(img.Image(width: 799, height: 300))),
      ),
      throwsA(
        isA<SuggestionFailure>().having(
          (e) => e.code,
          'code',
          'image_too_small',
        ),
      ),
    );
  });
  test(
    'known refusals remain useful and unknown errors do not expose internals',
    () {
      expect(
        const SuggestionFailure('too_many_pending').message,
        contains('review'),
      );
      expect(
        const SuggestionFailure('SQL internal credentials').message,
        isNot(contains('SQL')),
      );
    },
  );
}
