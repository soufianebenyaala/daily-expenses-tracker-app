import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase queries for the signed-in user's profile and wallets.
/// RLS limits every query to the caller's own rows.
class UserRemoteDataSource {
  UserRemoteDataSource(this._client);

  final SupabaseClient _client;

  /// Creates the default Cash wallet if missing (idempotent RPC, T25).
  Future<void> ensureDefaults() => _client.rpc<void>('ensure_user_defaults');

  Future<Map<String, dynamic>?> fetchProfile(String userId) =>
      _client.from('profiles').select().eq('id', userId).maybeSingle();

  Future<List<Map<String, dynamic>>> fetchWallets(String userId) =>
      _client.from('wallets').select().eq('user_id', userId);
}
