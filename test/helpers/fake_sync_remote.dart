import 'package:daily_expenses_tracker/core/database/seed_data.dart';
import 'package:daily_expenses_tracker/features/sync/data/datasources/sync_remote_data_source.dart';

/// In-memory stand-in for the Supabase tables used by sync. It mimics the
/// parts that matter: server-assigned `updated_at`, RLS by user, foreign
/// keys, unique indexes, soft deletes and keyset ordering.
class FakeServer {
  FakeServer() {
    for (final c in systemCategories) {
      tables['categories']![c.id] = {
        'id': c.id,
        'user_id': null,
        'name': c.name,
        'type': c.type,
        'is_active': true,
        'parent_id': c.parentId,
        'deleted_at': null,
        // Seeded before any client write; does not advance the clock, so
        // the clock-sensitive tests do not depend on how many exist.
        'updated_at': DateTime.utc(2026, 12, 12).toIso8601String(),
      };
    }
  }

  final Map<String, Map<String, Map<String, dynamic>>> tables = {
    'profiles': {},
    'wallets': {},
    'categories': {},
    'transactions': {},
    'budgets': {},
  };

  DateTime clock = DateTime.utc(2026, 12, 12, 10);

  /// Server clock: one second per write, so ordering is unambiguous.
  String _stamp() {
    clock = clock.add(const Duration(seconds: 1));
    return clock.toIso8601String();
  }

  void addWallet(String id, String userId, {String currency = 'TND'}) {
    tables['wallets']![id] = {
      'id': id,
      'user_id': userId,
      'name': 'Cash',
      'currency': currency,
      'opening_balance_minor': 0,
      'is_default': true,
      'created_at': clock.toIso8601String(),
      'archived_at': null,
      'updated_at': _stamp(),
    };
  }

  void addProfile(String userId, {String language = 'en'}) {
    tables['profiles']![userId] = {
      'id': userId,
      'display_name': null,
      'preferred_currency': 'TND',
      'language': language,
      'theme': 'system',
      'first_day_of_week': 1,
      'created_at': clock.toIso8601String(),
      'updated_at': _stamp(),
    };
  }

  Map<String, dynamic>? row(String table, String id) => tables[table]![id];

  /// A client acting as [userId] (the JWT subject).
  FakeSyncRemote clientFor(String userId) => FakeSyncRemote(this, userId);
}

class FakeSyncRemote implements SyncRemoteDataSource {
  FakeSyncRemote(this.server, this.userId);

  final FakeServer server;
  final String userId;
  bool offline = false;
  int upserts = 0;
  int fetches = 0;

  void _checkOnline() {
    if (offline) throw const SyncRemoteException(SyncErrorKind.network);
  }

  @override
  Future<String> upsert(String table, Map<String, Object?> row) async {
    _checkOnline();
    upserts++;
    final rows = server.tables[table]!;
    final id = row['id']! as String;
    final existing = rows[id];
    // RLS: only own rows, and system rows are read-only.
    if (row['user_id'] != userId ||
        (existing != null && existing['user_id'] != userId)) {
      throw const SyncRemoteException(SyncErrorKind.forbidden);
    }
    if (table == 'transactions') {
      final category = server.row('categories', row['category_id']! as String);
      final wallet = server.row('wallets', row['wallet_id']! as String);
      if (category == null || wallet == null) {
        throw const SyncRemoteException(SyncErrorKind.invalid);
      }
      if (category['type'] != row['type']) {
        throw const SyncRemoteException(SyncErrorKind.invalid);
      }
      final categoryChanged =
          existing == null || existing['category_id'] != row['category_id'];
      if (categoryChanged &&
          row['deleted_at'] == null &&
          category['deleted_at'] != null) {
        throw const SyncRemoteException(SyncErrorKind.invalid);
      }
    }
    if (table == 'categories') _checkHierarchy(rows, id, row, existing);
    if (table == 'budgets' && row['deleted_at'] == null) {
      final clash = rows.values.any(
        (b) =>
            b['id'] != id &&
            b['user_id'] == userId &&
            b['year'] == row['year'] &&
            b['month'] == row['month'] &&
            b['category_id'] == row['category_id'] &&
            b['deleted_at'] == null,
      );
      if (clash) throw const SyncRemoteException(SyncErrorKind.duplicate);
    }
    if (table == 'categories' &&
        row['is_active'] == true &&
        row['deleted_at'] == null) {
      final key = (row['name']! as String).toLowerCase();
      final clash = rows.values.any(
        (c) =>
            c['id'] != id &&
            c['user_id'] == userId &&
            c['type'] == row['type'] &&
            c['parent_id'] == row['parent_id'] &&
            c['is_active'] == true &&
            c['deleted_at'] == null &&
            (c['name'] as String).toLowerCase() == key,
      );
      if (clash) throw const SyncRemoteException(SyncErrorKind.duplicate);
    }
    final stamp = server._stamp();
    rows[id] = {...?existing, ...row, 'updated_at': stamp};
    return stamp;
  }

  /// Mirrors the `check_category_hierarchy` trigger.
  void _checkHierarchy(
    Map<String, Map<String, dynamic>> rows,
    String id,
    Map<String, Object?> row,
    Map<String, dynamic>? existing,
  ) {
    const invalid = SyncRemoteException(SyncErrorKind.invalid);
    final tombstoning =
        row['deleted_at'] != null &&
        (existing == null || existing['deleted_at'] == null);
    if (tombstoning) {
      final hasChild = rows.values.any(
        (c) => c['parent_id'] == id && c['deleted_at'] == null,
      );
      final used =
          server.tables['transactions']!.values.any(
            (t) => t['category_id'] == id && t['deleted_at'] == null,
          ) ||
          server.tables['budgets']!.values.any(
            (b) => b['category_id'] == id && b['deleted_at'] == null,
          );
      if (hasChild || used) throw invalid;
    }
    final parentId = row['parent_id'] as String?;
    if (parentId == null) return;
    if (parentId == id) throw invalid;
    final parent = rows[parentId];
    if (parent == null) throw invalid; // foreign key
    if (parent['user_id'] != null && parent['user_id'] != row['user_id']) {
      throw const SyncRemoteException(SyncErrorKind.forbidden);
    }
    if (parent['type'] != row['type']) throw invalid;
    if (parent['deleted_at'] != null && row['deleted_at'] == null) {
      throw invalid;
    }
    final seen = <String>{};
    String? p = parentId;
    while (p != null && seen.add(p)) {
      if (p == id) throw invalid; // cycle
      p = rows[p]?['parent_id'] as String?;
    }
  }

  @override
  Future<String> update(String table, Map<String, Object?> row) async {
    _checkOnline();
    upserts++;
    final rows = server.tables[table]!;
    final id = row['id']! as String;
    final existing = rows[id];
    final owner = table == 'profiles' ? id : row['user_id'];
    if (existing == null || owner != userId) {
      // RLS hides the row: PostgREST reports no row for .single().
      throw const SyncRemoteException(SyncErrorKind.unknown);
    }
    final stamp = server._stamp();
    rows[id] = {...existing, ...row, 'updated_at': stamp};
    return stamp;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchChanges(
    String table, {
    required String userId,
    required int limit,
    String ownerColumn = 'user_id',
    String? afterUpdatedAt,
    String? afterId,
  }) async {
    _checkOnline();
    fetches++;
    final after = afterUpdatedAt == null
        ? null
        : DateTime.parse(afterUpdatedAt);
    final rows =
        server.tables[table]!.values
            .where(
              (r) => r[ownerColumn] == this.userId && r[ownerColumn] == userId,
            )
            .where((r) {
              if (after == null) return true;
              final t = DateTime.parse(r['updated_at'] as String);
              if (t.isAfter(after)) return true;
              return afterId != null &&
                  t.isAtSameMomentAs(after) &&
                  (r['id'] as String).compareTo(afterId) > 0;
            })
            .map(Map<String, dynamic>.of)
            .toList()
          ..sort((a, b) {
            final c = DateTime.parse(
              a['updated_at'] as String,
            ).compareTo(DateTime.parse(b['updated_at'] as String));
            return c != 0
                ? c
                : (a['id'] as String).compareTo(b['id'] as String);
          });
    return rows.take(limit).toList();
  }
}
