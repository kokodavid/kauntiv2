import 'dart:math';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/services/supabase_client_provider.dart';
import '../../auth/application/auth_providers.dart';
import '../data/place_suggestions_repository.dart';
import '../domain/place_suggestion.dart';

part 'place_suggestions_providers.g.dart';

@riverpod
PlaceSuggestionsRepository? placeSuggestionsRepository(Ref ref) {
  final client = ref.watch(supabaseClientProvider);
  return client == null ? null : PlaceSuggestionsRepository(client);
}

@Riverpod(keepAlive: true)
Future<bool> placeSuggestionsEnabled(Ref ref) async {
  ref.watch(authUserIdProvider);
  try {
    return await ref.watch(placeSuggestionsRepositoryProvider)?.enabled() ??
        false;
  } on Object {
    return false;
  }
}

@riverpod
Future<List<({int id, String name})>> suggestionCounties(Ref ref) async =>
    await ref.watch(placeSuggestionsRepositoryProvider)?.counties() ?? [];

@riverpod
Future<List<PlaceSuggestion>> mySuggestions(Ref ref, String owner) async {
  final user = await ref.watch(authUserIdProvider.future);
  if (user != owner) return [];
  return await ref.watch(placeSuggestionsRepositoryProvider)?.mine() ?? [];
}

@riverpod
class SuggestPlaceController extends _$SuggestPlaceController {
  String _id = _newId();
  @override
  AsyncValue<bool> build(String owner) => const AsyncData(false);

  /// Extra photos that did not upload after the suggestion was sent.
  int missedPhotos = 0;

  Future<void> send(
    List<SuggestionPhoto> photos,
    Map<String, dynamic> fields,
    bool atPlace,
  ) async {
    if (state.isLoading) return;
    final repository = ref.read(placeSuggestionsRepositoryProvider);
    if (repository == null) return;
    state = const AsyncLoading();
    try {
      final missed = await repository.submit(
        owner: owner,
        id: _id,
        photos: photos,
        fields: fields,
        atPlace: atPlace,
      );
      if (!ref.mounted) return;
      missedPhotos = missed;
      ref.invalidate(mySuggestionsProvider(owner));
      state = const AsyncData(true);
    } on Object catch (error, stack) {
      if (ref.mounted) state = AsyncError(error, stack);
    }
  }

  void reset() {
    _id = _newId();
    state = const AsyncData(false);
  }
}

String _newId() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
