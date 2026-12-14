import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/services/fail_fast.dart';
import '../../../core/services/supabase_client_provider.dart';
import '../data/place_operators_repository.dart';
import '../domain/place_operator.dart';

part 'place_operators_providers.g.dart';

/// Null when the build has no Supabase. Tests override it.
@riverpod
PlaceOperatorsRepository? placeOperatorsRepository(Ref ref) {
  final client = ref.watch(supabaseClientProvider);
  return client == null ? null : SupabasePlaceOperatorsRepository(client);
}

/// Operators offering something at one place. A failed load counts as none,
/// so the section stays hidden rather than showing an error for a listing.
@riverpod
Future<List<PlaceOperator>> placeOperatorsForPlace(
  Ref ref,
  String placeId,
) async {
  final repository = ref.watch(placeOperatorsRepositoryProvider);
  if (repository == null) return const [];
  try {
    return await failFast(ref, () => repository.forPlace(placeId));
  } on Object {
    return const [];
  }
}

/// Operators offering something anywhere in one county.
@riverpod
Future<List<PlaceOperator>> placeOperatorsForCounty(
  Ref ref,
  int countyCode,
) async {
  final repository = ref.watch(placeOperatorsRepositoryProvider);
  if (repository == null) return const [];
  try {
    return await failFast(ref, () => repository.forCounty(countyCode));
  } on Object {
    return const [];
  }
}
