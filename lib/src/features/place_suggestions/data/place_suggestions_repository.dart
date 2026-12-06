import 'dart:convert';

import 'package:location/location.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/place_suggestion.dart';

class PlaceSuggestionsRepository {
  const PlaceSuggestionsRepository(this.client);
  final SupabaseClient client;
  static const timeout = Duration(seconds: 20);
  Future<bool> enabled() async {
    final row = await client
        .from('app_feature_flags')
        .select('enabled')
        .eq('feature_key', 'place_suggestions')
        .maybeSingle()
        .timeout(timeout);
    return row?['enabled'] == true;
  }

  Future<List<({int id, String name})>> counties() async {
    final rows = await client
        .from('counties')
        .select('id,name')
        .order('name')
        .timeout(timeout);
    return rows
        .map((r) => (id: (r['id'] as num).toInt(), name: r['name'] as String))
        .toList();
  }

  Future<List<PlaceSuggestion>> mine() async {
    final rows = await client
        .rpc<List<dynamic>>('my_place_suggestions')
        .timeout(timeout);
    return rows
        .map(
          (r) => PlaceSuggestion.fromJson(Map<String, dynamic>.from(r as Map)),
        )
        .toList();
  }

  /// A short-lived link to the user's own private cover thumbnail.
  Future<String?> signedThumb(String path) async {
    try {
      return await client.storage
          .from('place-suggestion-photos')
          .createSignedUrl(path, 3600)
          .timeout(timeout);
    } on Object {
      return null;
    }
  }

  Future<void> manage(String id, String action) async {
    if (action == 'withdraw') {
      await client.functions
          .invoke('submit-place-suggestion', body: {'id': id, 'action': action})
          .timeout(timeout);
      return;
    }
    await client
        .rpc<void>(
          'manage_my_place_suggestion',
          params: {'p_id': id, 'p_action': action},
        )
        .timeout(timeout);
  }

  Future<Map<String, double>> currentLocation() async {
    try {
      final location = Location();
      if (!await location.serviceEnabled()) return {};
      var permission = await location.hasPermission();
      if (permission == PermissionStatus.denied) {
        permission = await location.requestPermission();
      }
      if (permission != PermissionStatus.granted &&
          permission != PermissionStatus.grantedLimited) {
        return {};
      }
      final fix = await location.getLocation().timeout(
        const Duration(seconds: 12),
      );
      final lat = fix.latitude, lng = fix.longitude, accuracy = fix.accuracy;
      if (accuracy == null ||
          !accuracy.isFinite ||
          accuracy < 0 ||
          accuracy > 150 ||
          !lat.isFinite ||
          !lng.isFinite ||
          lat.abs() > 90 ||
          lng.abs() > 180) {
        return {};
      }
      return {
        'submit_lat': lat,
        'submit_lng': lng,
        'submit_accuracy': accuracy,
      };
    } on Object {
      return {};
    }
  }

  /// Sends the cover photo with the suggestion, then each extra photo on its
  /// own request (keeps every upload small). Returns how many extras could
  /// not be added: the suggestion itself is already sent by then.
  Future<int> submit({
    required String owner,
    required String id,
    required List<SuggestionPhoto> photos,
    required Map<String, dynamic> fields,
    required bool atPlace,
  }) async {
    final cover = photos.first;
    final pin = atPlace ? await currentLocation() : <String, double>{};
    final token = _tokenFor(owner);
    await _invoke(token, {
      ...fields,
      ...pin,
      'id': id,
      'photo': base64Encode(cover.bytes),
      'exif_lat': cover.latitude,
      'exif_lng': cover.longitude,
      'exif_taken_at': cover.takenAt,
      'consent_version': '2026-12-05',
    });
    var missed = 0;
    for (final extra in photos.skip(1)) {
      try {
        final reply = await _invoke(_tokenFor(owner), {
          'action': 'add_photo',
          'id': id,
          'photo': base64Encode(extra.bytes),
        });
        // An older deployed function answers with the suggestion id and no
        // `attached` flag: treat that as not sent instead of pretending.
        if (reply is! Map || reply['attached'] != true) missed++;
      } on SuggestionFailure catch (e) {
        // A photo that is already attached counts as sent.
        if (e.code != 'duplicate_photo') missed++;
      }
    }
    return missed;
  }

  String _tokenFor(String owner) {
    if (client.auth.currentUser?.id != owner) {
      throw const SuggestionFailure('account_changed');
    }
    final token = client.auth.currentSession?.accessToken;
    if (token == null) throw const SuggestionFailure('account_changed');
    return token;
  }

  Future<Object?> _invoke(String token, Map<String, dynamic> body) async {
    try {
      final response = await client.functions
          .invoke(
            'submit-place-suggestion',
            headers: {'Authorization': 'Bearer $token'},
            body: body,
          )
          .timeout(const Duration(seconds: 90));
      return response.data;
    } on FunctionException catch (e) {
      final details = e.details;
      if (details is Map) {
        throw SuggestionFailure(
          details['error'] as String? ?? 'request_failed',
          placeId: details['place_id'] as String?,
        );
      }
      throw const SuggestionFailure('request_failed');
    }
  }
}
