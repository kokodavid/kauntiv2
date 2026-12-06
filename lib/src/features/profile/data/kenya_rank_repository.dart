import 'package:supabase_flutter/supabase_flutter.dart';

abstract interface class KenyaRankRepository {
  /// The caller's place on the Kenya board, or null when they are not on it
  /// (under 4 counties, or leaderboards switched off).
  Future<int?> fetch();
}

class SupabaseKenyaRankRepository implements KenyaRankRepository {
  const SupabaseKenyaRankRepository(this.client);

  final SupabaseClient client;

  static const _timeout = Duration(seconds: 8);

  @override
  Future<int?> fetch() async {
    final value = await client
        .rpc<dynamic>('profile_kenya_rank')
        .timeout(_timeout);
    return (value as num?)?.toInt();
  }
}
