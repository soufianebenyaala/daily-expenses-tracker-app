import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:drift/drift.dart';

/// One local table taking part in sync (T52-T56). Holds the mapping to the
/// Supabase columns and the conflict policy for incoming rows.
///
/// Conflict policy (MVP, documented in docs/SYNC.md): last write wins.
/// - A local row without pending changes always takes the server version.
/// - A row with pending local changes keeps them when the server row has
///   not changed since this device last synced it (no conflict), or when
///   its `local_updated_at` is later than the server `updated_at`. On a
///   tie or an older local edit the server version wins. The pending
///   upload then overwrites the server, so both devices converge.
abstract class SyncTable<T extends Table, R extends DataClass> {
  SyncTable(this.db, this.table);

  final AppDatabase db;
  final TableInfo<T, R> table;

  String get remoteTable => table.actualTableName;

  /// Column holding the owner's user id, locally and on the server.
  String get ownerColumn => 'user_id';

  /// False for tables clients may only update (profiles: the server
  /// creates the row at sign-up and RLS has no insert policy).
  bool get insertable => true;

  GeneratedColumn<String> get _id =>
      table.columnsByName['id']! as GeneratedColumn<String>;
  GeneratedColumn<String> get _userId =>
      table.columnsByName[ownerColumn]! as GeneratedColumn<String>;
  GeneratedColumn<int> get _status =>
      table.columnsByName['sync_status']! as GeneratedColumn<int>;
  GeneratedColumn<int> get _attempts =>
      table.columnsByName['sync_attempts']! as GeneratedColumn<int>;
  GeneratedColumn<DateTime> get _localUpdatedAt =>
      table.columnsByName['local_updated_at']! as GeneratedColumn<DateTime>;

  // Row accessors, implemented per table.
  String idOf(R row);
  SyncStatus statusOf(R row);
  DateTime localUpdatedAtOf(R row);
  DateTime? serverUpdatedAtOf(R row);

  /// Columns sent to Supabase. Never includes local sync metadata or
  /// `updated_at` (the server sets it).
  Map<String, Object?> toRemote(R row);

  /// Local row for a server row, marked synced.
  Insertable<R> fromRemote(Map<String, dynamic> json);

  /// Hook for table-specific clean-up before a server row is applied.
  Future<void> beforeApply(Map<String, dynamic> json) async {}

  /// Rows uploaded after every table's regular rows (for example category
  /// tombstones, which the server only accepts once the transactions and
  /// budgets that used the category are gone).
  bool isLateUpload(R row) => false;

  /// Rows with local changes, oldest change first. Rows that failed
  /// [maxAttempts] times wait for a manual retry unless [includeFailed].
  Future<List<R>> pending(
    String userId, {
    required int maxAttempts,
    bool includeFailed = false,
  }) {
    final query = db.select(table)
      ..where((_) {
        var e =
            _userId.equals(userId) &
            _status.equals(SyncStatus.synced.index).not();
        if (!includeFailed) e = e & _attempts.isSmallerThanValue(maxAttempts);
        return e;
      })
      ..orderBy([(_) => OrderingTerm.asc(_localUpdatedAt)]);
    return query.get();
  }

  /// Marks an uploaded row synced, unless it changed again during the
  /// upload: then it stays pending (as an update) for the next run.
  Future<void> markSynced(R row, DateTime serverUpdatedAt) async {
    final id = idOf(row);
    final changed =
        await (db.update(table)..where(
              (_) =>
                  _id.equals(id) &
                  _localUpdatedAt.equals(localUpdatedAtOf(row)),
            ))
            .write(
              RawValuesInsertable({
                'sync_status': Variable.withInt(SyncStatus.synced.index),
                'server_updated_at': Variable.withDateTime(serverUpdatedAt),
                'last_sync_error': const Variable<String>(null),
                'sync_attempts': Variable.withInt(0),
              }),
            );
    if (changed == 0) {
      await (db.update(table)..where((_) => _id.equals(id))).write(
        RawValuesInsertable({
          'sync_status': Variable.withInt(SyncStatus.pendingUpdate.index),
          'server_updated_at': Variable.withDateTime(serverUpdatedAt),
        }),
      );
    }
  }

  Future<void> markFailed(R row, String errorCode) =>
      (db.update(table)..where((_) => _id.equals(idOf(row)))).write(
        RawValuesInsertable({
          'last_sync_error': Variable.withString(errorCode),
          'sync_attempts': _attempts + const Constant(1),
        }),
      );

  /// Resets attempt counters so failed rows are tried again.
  Future<void> resetAttempts(String userId) =>
      (db.update(table)..where((_) => _userId.equals(userId))).write(
        RawValuesInsertable({'sync_attempts': Variable.withInt(0)}),
      );

  /// Applies one server row using the conflict policy. Returns true when
  /// the local row now matches the server.
  Future<bool> applyRemote(Map<String, dynamic> json) async {
    await beforeApply(json);
    final id = json['id'] as String;
    final local = await (db.select(
      table,
    )..where((_) => _id.equals(id))).getSingleOrNull();
    if (local != null && statusOf(local) != SyncStatus.synced) {
      final remoteUpdatedAt = parseServerTime(json['updated_at']);
      // The server row has not changed since our last sync (often the echo
      // of our own upload): no conflict, the local edit simply goes up.
      // Local timestamps have second precision, so compare whole seconds.
      final known = serverUpdatedAtOf(local);
      if (known != null && _sameSecond(known, remoteUpdatedAt)) return false;
      if (localUpdatedAtOf(local).isAfter(remoteUpdatedAt)) {
        return false; // Local edit is newer: it will be uploaded.
      }
    }
    await db.into(table).insertOnConflictUpdate(fromRemote(json));
    return true;
  }
}

bool _sameSecond(DateTime a, DateTime b) =>
    a.millisecondsSinceEpoch ~/ 1000 == b.millisecondsSinceEpoch ~/ 1000;

DateTime parseServerTime(Object? v) => DateTime.parse(v! as String).toUtc();
DateTime? parseServerTimeOrNull(Object? v) =>
    v == null ? null : parseServerTime(v);
String toServerTime(DateTime t) => t.toUtc().toIso8601String();

class ProfileSyncTable extends SyncTable<$ProfilesTable, ProfileRow> {
  ProfileSyncTable(AppDatabase db) : super(db, db.profiles);

  @override
  String get ownerColumn => 'id';
  @override
  bool get insertable => false;

  @override
  String idOf(ProfileRow row) => row.id;
  @override
  SyncStatus statusOf(ProfileRow row) => row.syncStatus;
  @override
  DateTime localUpdatedAtOf(ProfileRow row) => row.localUpdatedAt;
  @override
  DateTime? serverUpdatedAtOf(ProfileRow row) => row.serverUpdatedAt;

  @override
  Map<String, Object?> toRemote(ProfileRow r) => {
    'id': r.id,
    'display_name': r.displayName,
    'preferred_currency': r.preferredCurrency,
    'language': r.language,
    'theme': r.theme,
    'first_day_of_week': r.firstDayOfWeek,
  };

  @override
  Insertable<ProfileRow> fromRemote(Map<String, dynamic> j) =>
      profileFromRemote(j);
}

/// Local profile row for a server profile, marked synced.
ProfilesCompanion profileFromRemote(Map<String, dynamic> j) {
  final updatedAt = parseServerTime(j['updated_at']);
  return ProfilesCompanion.insert(
    id: j['id'] as String,
    displayName: Value(j['display_name'] as String?),
    preferredCurrency: Value(j['preferred_currency'] as String),
    language: Value(j['language'] as String),
    theme: Value(j['theme'] as String),
    firstDayOfWeek: Value((j['first_day_of_week'] as num).toInt()),
    createdAt: parseServerTime(j['created_at']),
    updatedAt: updatedAt,
    serverUpdatedAt: Value(updatedAt),
    localUpdatedAt: Value(updatedAt),
    syncStatus: const Value(SyncStatus.synced),
    syncAttempts: const Value(0),
    lastSyncError: const Value(null),
  );
}

class WalletSyncTable extends SyncTable<$WalletsTable, WalletRow> {
  WalletSyncTable(AppDatabase db) : super(db, db.wallets);

  @override
  String idOf(WalletRow row) => row.id;
  @override
  SyncStatus statusOf(WalletRow row) => row.syncStatus;
  @override
  DateTime localUpdatedAtOf(WalletRow row) => row.localUpdatedAt;
  @override
  DateTime? serverUpdatedAtOf(WalletRow row) => row.serverUpdatedAt;

  @override
  Map<String, Object?> toRemote(WalletRow r) => {
    'id': r.id,
    'user_id': r.userId,
    'name': r.name,
    'currency': r.currency,
    'opening_balance_minor': r.openingBalanceMinor,
    'is_default': r.isDefault,
    'created_at': toServerTime(r.createdAt),
    'archived_at': r.archivedAt == null ? null : toServerTime(r.archivedAt!),
  };

  @override
  Insertable<WalletRow> fromRemote(Map<String, dynamic> j) {
    final updatedAt = parseServerTime(j['updated_at']);
    return WalletsCompanion.insert(
      id: j['id'] as String,
      userId: j['user_id'] as String,
      name: j['name'] as String,
      currency: Value(j['currency'] as String),
      openingBalanceMinor: Value((j['opening_balance_minor'] as num).toInt()),
      isDefault: Value(j['is_default'] as bool? ?? false),
      createdAt: parseServerTime(j['created_at']),
      updatedAt: updatedAt,
      archivedAt: Value(parseServerTimeOrNull(j['archived_at'])),
      serverUpdatedAt: Value(updatedAt),
      localUpdatedAt: Value(updatedAt),
      syncStatus: const Value(SyncStatus.synced),
      syncAttempts: const Value(0),
      lastSyncError: const Value(null),
    );
  }
}

class CategorySyncTable extends SyncTable<$CategoriesTable, CategoryRow> {
  CategorySyncTable(AppDatabase db) : super(db, db.categories);

  @override
  String idOf(CategoryRow row) => row.id;
  @override
  SyncStatus statusOf(CategoryRow row) => row.syncStatus;
  @override
  DateTime localUpdatedAtOf(CategoryRow row) => row.localUpdatedAt;
  @override
  DateTime? serverUpdatedAtOf(CategoryRow row) => row.serverUpdatedAt;

  @override
  Map<String, Object?> toRemote(CategoryRow r) => {
    'id': r.id,
    'user_id': r.userId,
    'parent_id': r.parentId,
    'name': r.name,
    'type': r.type,
    'icon': r.icon,
    'color': r.color,
    'is_default': false,
    'is_active': r.isActive,
    'created_at': toServerTime(r.createdAt),
    'deleted_at': r.deletedAt == null ? null : toServerTime(r.deletedAt!),
  };

  @override
  Insertable<CategoryRow> fromRemote(Map<String, dynamic> j) {
    final updatedAt = parseServerTime(j['updated_at']);
    return CategoriesCompanion.insert(
      id: j['id'] as String,
      userId: Value(j['user_id'] as String?),
      parentId: Value(j['parent_id'] as String?),
      name: j['name'] as String,
      type: j['type'] as String,
      icon: Value(j['icon'] as String),
      color: Value(j['color'] as String),
      isDefault: Value(j['is_default'] as bool? ?? false),
      isActive: Value(j['is_active'] as bool? ?? true),
      createdAt: parseServerTime(j['created_at']),
      updatedAt: updatedAt,
      deletedAt: Value(parseServerTimeOrNull(j['deleted_at'])),
      serverUpdatedAt: Value(updatedAt),
      localUpdatedAt: Value(updatedAt),
      syncStatus: const Value(SyncStatus.synced),
      syncAttempts: const Value(0),
      lastSyncError: const Value(null),
    );
  }

  /// Uploads parents before children, so the server never sees a child
  /// whose parent it does not know yet: live rows go up in order of their
  /// depth in the local hierarchy (roots first). Tombstones go up last
  /// (see [isLateUpload]), children before parents.
  @override
  Future<List<CategoryRow>> pending(
    String userId, {
    required int maxAttempts,
    bool includeFailed = false,
  }) async {
    final rows = await super.pending(
      userId,
      maxAttempts: maxAttempts,
      includeFailed: includeFailed,
    );
    if (rows.length < 2) return rows;
    final parents = <String, String?>{
      for (final c in await db.select(db.categories).get()) c.id: c.parentId,
    };
    int depth(String id) {
      final seen = <String>{id};
      var d = 0;
      var p = parents[id];
      while (p != null && seen.add(p)) {
        d++;
        p = parents[p];
      }
      return d;
    }

    final depths = {for (final r in rows) r.id: depth(r.id)};
    final live = rows.where((r) => r.deletedAt == null).toList();
    final dead = rows.where((r) => r.deletedAt != null).toList();
    // List.sort is not stable; keep the oldest change first among equals.
    final order = {for (final (i, r) in rows.indexed) r.id: i};
    int byDepth(CategoryRow a, CategoryRow b, {required bool reverse}) {
      final c = reverse
          ? depths[b.id]!.compareTo(depths[a.id]!)
          : depths[a.id]!.compareTo(depths[b.id]!);
      return c != 0 ? c : order[a.id]!.compareTo(order[b.id]!);
    }

    live.sort((a, b) => byDepth(a, b, reverse: false));
    dead.sort((a, b) => byDepth(a, b, reverse: true));
    return [...live, ...dead];
  }

  @override
  bool isLateUpload(CategoryRow row) => row.deletedAt != null;

  /// Applies a server category, then repairs what concurrent edits on
  /// several devices can leave behind:
  /// - A tombstone for a category that still has live subcategories,
  ///   transactions or budgets on this device (created here while another
  ///   device deleted it) is not applied: the category is restored and the
  ///   restore is uploaded, so no unsynchronized data loses its category.
  /// - A move that closes a loop with a pending local move (two devices
  ///   moved categories under each other) is resolved in favour of the
  ///   server: the pending local category on the loop moves to the top
  ///   level and that change is uploaded.
  @override
  Future<bool> applyRemote(Map<String, dynamic> json) async {
    if (json['deleted_at'] != null) {
      final id = json['id'] as String;
      if (await _hasLiveDependents(id)) {
        await _restore(json);
        return false;
      }
    }
    final applied = await super.applyRemote(json);
    await _breakLocalCycle(json['id'] as String);
    return applied;
  }

  Future<bool> _hasLiveDependents(String id) async {
    final child =
        await (db.select(db.categories)
              ..where((c) => c.parentId.equals(id) & c.deletedAt.isNull())
              ..limit(1))
            .getSingleOrNull();
    if (child != null) return true;
    final t =
        await (db.select(db.transactions)
              ..where((t) => t.categoryId.equals(id) & t.deletedAt.isNull())
              ..limit(1))
            .getSingleOrNull();
    if (t != null) return true;
    final b =
        await (db.select(db.budgets)
              ..where((b) => b.categoryId.equals(id) & b.deletedAt.isNull())
              ..limit(1))
            .getSingleOrNull();
    return b != null;
  }

  Future<void> _restore(Map<String, dynamic> json) async {
    final remoteUpdatedAt = parseServerTime(json['updated_at']);
    final local = await (db.select(
      db.categories,
    )..where((c) => c.id.equals(json['id'] as String))).getSingleOrNull();
    // Keep a newer local edit; otherwise take the server values, minus the
    // tombstone. Either way the row is pending so the restore goes up.
    final base = local != null && local.deletedAt == null
        ? local.toCompanion(true)
        : (fromRemote(json) as CategoriesCompanion);
    final localTime =
        local != null && local.localUpdatedAt.isAfter(remoteUpdatedAt)
        ? local.localUpdatedAt
        : remoteUpdatedAt.add(const Duration(seconds: 1));
    await db
        .into(db.categories)
        .insertOnConflictUpdate(
          base.copyWith(
            deletedAt: const Value(null),
            serverUpdatedAt: Value(remoteUpdatedAt),
            localUpdatedAt: Value(localTime),
            syncStatus: Value(
              local == null
                  ? SyncStatus.pendingCreate
                  : SyncStatus.pendingUpdate,
            ),
          ),
        );
  }

  Future<void> _breakLocalCycle(String startId) async {
    final rows = await db.select(db.categories).get();
    final byId = {for (final r in rows) r.id: r};
    final path = <String>[];
    String? id = startId;
    while (id != null && byId.containsKey(id)) {
      if (path.contains(id)) {
        final loop = path.sublist(path.indexOf(id));
        // The server hierarchy has no cycles, so a pending local row is
        // part of the loop: that local move gives way.
        final local = loop
            .map((i) => byId[i]!)
            .where((r) => r.syncStatus != SyncStatus.synced)
            .firstOrNull;
        if (local == null) return;
        await (db.update(
          db.categories,
        )..where((c) => c.id.equals(local.id))).write(
          CategoriesCompanion(
            parentId: const Value(null),
            localUpdatedAt: Value(
              local.localUpdatedAt.add(const Duration(seconds: 1)),
            ),
          ),
        );
        return;
      }
      path.add(id);
      id = byId[id]!.parentId;
    }
  }

  /// Two devices may create the same custom category offline. When the
  /// server already has an active category with the same name, type and
  /// parent under another id, local transactions, budgets and
  /// subcategories move to the server's id and the local duplicate is
  /// dropped.
  @override
  Future<void> beforeApply(Map<String, dynamic> j) async {
    final remoteId = j['id'] as String;
    final userId = j['user_id'] as String?;
    if (userId == null || j['is_active'] != true || j['deleted_at'] != null) {
      return;
    }
    final parentId = j['parent_id'] as String?;
    final key = (j['name'] as String).trim().toLowerCase();
    final duplicates =
        await (db.select(db.categories)..where(
              (c) =>
                  c.userId.equals(userId) &
                  c.type.equals(j['type'] as String) &
                  c.isActive.equals(true) &
                  c.deletedAt.isNull() &
                  (parentId == null
                      ? c.parentId.isNull()
                      : c.parentId.equals(parentId)) &
                  c.id.equals(remoteId).not(),
            ))
            .get();
    for (final d in duplicates.where(
      (d) => d.name.trim().toLowerCase() == key,
    )) {
      await db.into(db.categories).insertOnConflictUpdate(fromRemote(j));
      await db.customStatement(
        'UPDATE transactions SET category_id = ?, sync_status = CASE '
        'WHEN sync_status = ? THEN ? ELSE sync_status END '
        'WHERE category_id = ?',
        [
          remoteId,
          SyncStatus.synced.index,
          SyncStatus.pendingUpdate.index,
          d.id,
        ],
      );
      await db.customStatement(
        'UPDATE budgets SET category_id = ? WHERE category_id = ?',
        [remoteId, d.id],
      );
      await db.customStatement(
        'UPDATE categories SET parent_id = ?, sync_status = CASE '
        'WHEN sync_status = ? THEN ? ELSE sync_status END '
        'WHERE parent_id = ?',
        [
          remoteId,
          SyncStatus.synced.index,
          SyncStatus.pendingUpdate.index,
          d.id,
        ],
      );
      await (db.delete(db.categories)..where((c) => c.id.equals(d.id))).go();
    }
  }
}

class TransactionSyncTable
    extends SyncTable<$TransactionsTable, TransactionRow> {
  TransactionSyncTable(AppDatabase db) : super(db, db.transactions);

  @override
  String idOf(TransactionRow row) => row.id;
  @override
  SyncStatus statusOf(TransactionRow row) => row.syncStatus;
  @override
  DateTime localUpdatedAtOf(TransactionRow row) => row.localUpdatedAt;
  @override
  DateTime? serverUpdatedAtOf(TransactionRow row) => row.serverUpdatedAt;

  @override
  Map<String, Object?> toRemote(TransactionRow r) => {
    'id': r.id,
    'user_id': r.userId,
    'wallet_id': r.walletId,
    'category_id': r.categoryId,
    'amount_minor': r.amountMinor,
    'currency': r.currency,
    'type': r.type,
    'title': r.title,
    'notes': r.notes,
    'occurred_at': toServerTime(r.occurredAt),
    'created_at': toServerTime(r.createdAt),
    'deleted_at': r.deletedAt == null ? null : toServerTime(r.deletedAt!),
  };

  @override
  Insertable<TransactionRow> fromRemote(Map<String, dynamic> j) {
    final updatedAt = parseServerTime(j['updated_at']);
    return TransactionsCompanion.insert(
      id: j['id'] as String,
      userId: j['user_id'] as String,
      walletId: j['wallet_id'] as String,
      categoryId: j['category_id'] as String,
      amountMinor: (j['amount_minor'] as num).toInt(),
      currency: j['currency'] as String,
      type: j['type'] as String,
      title: Value(j['title'] as String? ?? ''),
      notes: Value(j['notes'] as String?),
      occurredAt: parseServerTime(j['occurred_at']),
      createdAt: parseServerTime(j['created_at']),
      updatedAt: updatedAt,
      deletedAt: Value(parseServerTimeOrNull(j['deleted_at'])),
      serverUpdatedAt: Value(updatedAt),
      localUpdatedAt: Value(updatedAt),
      syncStatus: const Value(SyncStatus.synced),
      syncAttempts: const Value(0),
      lastSyncError: const Value(null),
    );
  }
}

class BudgetSyncTable extends SyncTable<$BudgetsTable, BudgetRow> {
  BudgetSyncTable(AppDatabase db) : super(db, db.budgets);

  @override
  String idOf(BudgetRow row) => row.id;
  @override
  SyncStatus statusOf(BudgetRow row) => row.syncStatus;
  @override
  DateTime localUpdatedAtOf(BudgetRow row) => row.localUpdatedAt;
  @override
  DateTime? serverUpdatedAtOf(BudgetRow row) => row.serverUpdatedAt;

  @override
  Map<String, Object?> toRemote(BudgetRow r) => {
    'id': r.id,
    'user_id': r.userId,
    'category_id': r.categoryId,
    'amount_minor': r.amountMinor,
    'currency': r.currency,
    'month': r.month,
    'year': r.year,
    'created_at': toServerTime(r.createdAt),
    'deleted_at': r.deletedAt == null ? null : toServerTime(r.deletedAt!),
  };

  @override
  Insertable<BudgetRow> fromRemote(Map<String, dynamic> j) {
    final updatedAt = parseServerTime(j['updated_at']);
    return BudgetsCompanion.insert(
      id: j['id'] as String,
      userId: j['user_id'] as String,
      categoryId: Value(j['category_id'] as String?),
      amountMinor: (j['amount_minor'] as num).toInt(),
      currency: j['currency'] as String,
      month: (j['month'] as num).toInt(),
      year: (j['year'] as num).toInt(),
      createdAt: parseServerTime(j['created_at']),
      updatedAt: updatedAt,
      deletedAt: Value(parseServerTimeOrNull(j['deleted_at'])),
      serverUpdatedAt: Value(updatedAt),
      localUpdatedAt: Value(updatedAt),
      syncStatus: const Value(SyncStatus.synced),
      syncAttempts: const Value(0),
      lastSyncError: const Value(null),
    );
  }

  /// One overall budget per month: when another device created the same
  /// month's budget under a different id, keep a single row. A newer local
  /// amount moves onto the server's id and stays pending; otherwise the
  /// server's row replaces the local one.
  @override
  Future<void> beforeApply(Map<String, dynamic> j) async {
    if (j['deleted_at'] != null) return;
    final remoteId = j['id'] as String;
    final categoryId = j['category_id'] as String?;
    final others =
        await (db.select(db.budgets)..where(
              (b) =>
                  b.userId.equals(j['user_id'] as String) &
                  b.year.equals((j['year'] as num).toInt()) &
                  b.month.equals((j['month'] as num).toInt()) &
                  (categoryId == null
                      ? b.categoryId.isNull()
                      : b.categoryId.equals(categoryId)) &
                  b.deletedAt.isNull() &
                  b.id.equals(remoteId).not(),
            ))
            .get();
    final remoteUpdatedAt = parseServerTime(j['updated_at']);
    for (final local in others) {
      await (db.delete(db.budgets)..where((b) => b.id.equals(local.id))).go();
      final localWins =
          local.syncStatus != SyncStatus.synced &&
          local.localUpdatedAt.isAfter(remoteUpdatedAt);
      if (localWins) {
        await db
            .into(db.budgets)
            .insertOnConflictUpdate(
              (fromRemote(j) as BudgetsCompanion).copyWith(
                amountMinor: Value(local.amountMinor),
                currency: Value(local.currency),
                localUpdatedAt: Value(local.localUpdatedAt),
                syncStatus: const Value(SyncStatus.pendingUpdate),
              ),
            );
      }
    }
  }
}
