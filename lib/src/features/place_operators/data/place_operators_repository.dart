import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/place_operator.dart';

/// Verified guides and agencies for a place or county, and a count of taps
/// on their contact buttons. The server returns nothing while the dashboard
/// has the feature switched off.
abstract interface class PlaceOperatorsRepository {
  Future<List<PlaceOperator>> forPlace(String placeId);

  Future<List<PlaceOperator>> forCounty(int countyId);

  /// Records a tap on a contact button. Never throws: a failed log must not
  /// get in the way of the call or chat.
  Future<void> logTap({
    required String operatorId,
    required String kind,
    required String surface,
    String? serviceId,
  });
}

class SupabasePlaceOperatorsRepository implements PlaceOperatorsRepository {
  const SupabasePlaceOperatorsRepository(this.client);

  final SupabaseClient client;

  static const bucket = 'operator-images';
  static const _timeout = Duration(seconds: 15);

  String? _imageUrl(String? path) =>
      path == null ? null : client.storage.from(bucket).getPublicUrl(path);

  List<PlaceOperator> _parse(Object? data) {
    if (data is! List) return const [];
    return [
      for (final row in data)
        if (row is Map<String, dynamic>)
          PlaceOperator.fromJson(row, imageUrl: _imageUrl),
    ];
  }

  @override
  Future<List<PlaceOperator>> forPlace(String placeId) async {
    final data = await client
        .rpc<dynamic>(
          'get_place_operators_for_place',
          params: {'p_place_id': placeId},
        )
        .timeout(_timeout);
    return _parse(data);
  }

  @override
  Future<List<PlaceOperator>> forCounty(int countyId) async {
    final data = await client
        .rpc<dynamic>(
          'get_place_operators_for_county',
          params: {'p_county_id': countyId},
        )
        .timeout(_timeout);
    return _parse(data);
  }

  @override
  Future<void> logTap({
    required String operatorId,
    required String kind,
    required String surface,
    String? serviceId,
  }) async {
    try {
      await client
          .rpc<dynamic>(
            'log_place_operator_tap',
            params: {
              'p_operator_id': operatorId,
              'p_service_id': serviceId,
              'p_kind': kind,
              'p_surface': surface,
            },
          )
          .timeout(_timeout);
    } on Object {
      // Logging is best effort.
    }
  }
}
