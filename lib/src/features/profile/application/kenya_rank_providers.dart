import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/services/supabase_client_provider.dart';
import '../../auth/application/auth_providers.dart';
import '../data/kenya_rank_repository.dart';

part 'kenya_rank_providers.g.dart';

@riverpod
KenyaRankRepository? kenyaRankRepository(Ref ref) {
  final client = ref.watch(supabaseClientProvider);
  return client == null ? null : SupabaseKenyaRankRepository(client);
}

/// The signed-in account's Kenya rank, or null when none should show.
/// A failed or offline load also gives null: the chip is a bonus, so it
/// simply stays hidden rather than showing an error.
@riverpod
Future<int?> kenyaRank(Ref ref) async {
  ref.watch(authUserIdProvider);
  final repository = ref.watch(kenyaRankRepositoryProvider);
  if (repository == null) return null;
  try {
    return await repository.fetch();
  } on Object {
    return null;
  }
}
