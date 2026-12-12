import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Why a remote call failed, in terms the sync engine can act on. Never
/// carries server messages, which may contain internal details.
enum SyncErrorKind {
  /// No connection, timeout, 5xx: retry later.
  network,

  /// Session expired or missing: retry after sign-in.
  auth,

  /// Unique constraint (for example a duplicate category name).
  duplicate,

  /// RLS or ownership check refused the row.
  forbidden,

  /// Check constraint or integrity trigger refused the data.
  invalid,
  unknown;

  bool get isTransient => this == network || this == auth;

  /// Stored in `last_sync_error`.
  String get code => name;
}

class SyncRemoteException implements Exception {
  const SyncRemoteException(this.kind);

  final SyncErrorKind kind;

  @override
  String toString() => 'SyncRemoteException(${kind.code})';
}

/// Remote side of sync for user-owned tables (T53). RLS on the server is
/// the security boundary; queries also filter by user id.
abstract interface class SyncRemoteDataSource {
  /// Inserts or updates [row] by id and returns the server `updated_at`
  /// exactly as Postgres reports it (ISO 8601 with microseconds).
  Future<String> upsert(String table, Map<String, Object?> row);

  /// Updates the existing row with [row]'s id (no insert) and returns the
  /// server `updated_at`. Used for profiles.
  Future<String> update(String table, Map<String, Object?> row);

  /// Rows of [userId] changed after the cursor, oldest first, ordered by
  /// (`updated_at`, `id`).
  Future<List<Map<String, dynamic>>> fetchChanges(
    String table, {
    required String userId,
    required int limit,
    String ownerColumn = 'user_id',
    String? afterUpdatedAt,
    String? afterId,
  });
}

class SupabaseSyncRemoteDataSource implements SyncRemoteDataSource {
  SupabaseSyncRemoteDataSource(this._client);

  final SupabaseClient _client;

  @override
  Future<String> upsert(String table, Map<String, Object?> row) => _guard(
    () async {
      final saved = await _client
          .from(table)
          .upsert(row)
          .select('updated_at')
          .single();
      return saved['updated_at'] as String;
    },
  );

  @override
  Future<String> update(String table, Map<String, Object?> row) => _guard(
    () async {
      final saved = await _client
          .from(table)
          .update(row)
          .eq('id', row['id']! as String)
          .select('updated_at')
          .single();
      return saved['updated_at'] as String;
    },
  );

  @override
  Future<List<Map<String, dynamic>>> fetchChanges(
    String table, {
    required String userId,
    required int limit,
    String ownerColumn = 'user_id',
    String? afterUpdatedAt,
    String? afterId,
  }) => _guard(() async {
    var query = _client.from(table).select().eq(ownerColumn, userId);
    if (afterUpdatedAt != null) {
      // Keyset pagination; values are quoted because timestamps contain
      // characters PostgREST reserves in filter lists.
      final ts = '"$afterUpdatedAt"';
      query = afterId == null
          ? query.gt('updated_at', afterUpdatedAt)
          : query.or(
              'updated_at.gt.$ts,and(updated_at.eq.$ts,id.gt.$afterId)',
            );
    }
    return query
        .order('updated_at', ascending: true)
        .order('id', ascending: true)
        .limit(limit);
  });

  static Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call().timeout(const Duration(seconds: 20));
    } on PostgrestException catch (e) {
      throw SyncRemoteException(classifyPostgrest(e.code));
    } on AuthException {
      throw const SyncRemoteException(SyncErrorKind.auth);
    } on SocketException {
      throw const SyncRemoteException(SyncErrorKind.network);
    } on TimeoutException {
      throw const SyncRemoteException(SyncErrorKind.network);
    } on HttpException {
      throw const SyncRemoteException(SyncErrorKind.network);
    } on Exception catch (e) {
      // http's ClientException and similar transport failures.
      final name = e.runtimeType.toString();
      throw SyncRemoteException(
        name.contains('Client') || name.contains('Socket')
            ? SyncErrorKind.network
            : SyncErrorKind.unknown,
      );
    }
  }

  /// Maps Postgres / PostgREST error codes to [SyncErrorKind].
  static SyncErrorKind classifyPostgrest(String? code) => switch (code) {
    '23505' => SyncErrorKind.duplicate,
    '42501' || 'PGRST301' => SyncErrorKind.forbidden,
    '23503' ||
    '23514' ||
    '23502' ||
    '22P02' ||
    'P0001' => SyncErrorKind.invalid,
    'PGRST303' || '401' => SyncErrorKind.auth,
    final c? when c.startsWith('5') || c.startsWith('08') =>
      SyncErrorKind.network,
    _ => SyncErrorKind.unknown,
  };
}
