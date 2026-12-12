import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/features/auth/data/datasources/user_remote_data_source.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/user_data_repository.dart';
import 'package:drift/drift.dart';

/// Default implementation of [UserDataRepository].
class UserDataRepositoryImpl implements UserDataRepository {
  UserDataRepositoryImpl(this._db, this._remote);

  final AppDatabase _db;
  final UserRemoteDataSource _remote;

  @override
  Future<void> initialize(String userId) async {
    await _remote.ensureDefaults();
    final profile = await _remote.fetchProfile(userId);
    final wallets = await _remote.fetchWallets(userId);

    await _db.transaction(() async {
      if (profile != null) {
        await _db
            .into(_db.profiles)
            .insertOnConflictUpdate(_profileFromJson(profile));
      }
      for (final w in wallets) {
        await _upsertWalletIfNotPending(_walletFromJson(w));
      }
    });
  }

  /// Server rows replace cached ones, except rows with local changes that
  /// have not been pushed yet (the sync service resolves those, phase 10).
  Future<void> _upsertWalletIfNotPending(WalletsCompanion row) async {
    final existing = await (_db.select(
      _db.wallets,
    )..where((w) => w.id.equals(row.id.value))).getSingleOrNull();
    if (existing != null && existing.syncStatus != SyncStatus.synced) return;
    await _db.into(_db.wallets).insertOnConflictUpdate(row);
  }

  @override
  Future<int> pendingChangeCount(String userId) async {
    Future<int> count(TableInfo<Table, dynamic> table) async {
      final rows = await _db
          .customSelect(
            'SELECT COUNT(*) AS c FROM ${table.actualTableName} '
            'WHERE user_id = ? AND sync_status != ?',
            variables: [
              Variable.withString(userId),
              Variable.withInt(SyncStatus.synced.index),
            ],
            readsFrom: {table},
          )
          .getSingle();
      return rows.read<int>('c');
    }

    var total = 0;
    for (final table in <TableInfo<Table, dynamic>>[
      _db.transactions,
      _db.budgets,
      _db.categories,
      _db.wallets,
    ]) {
      total += await count(table);
    }
    return total;
  }

  @override
  Future<void> clearLocalData(String userId) => _db.clearUserData(userId);

  static DateTime _time(Object? v) => DateTime.parse(v! as String).toUtc();

  static ProfilesCompanion _profileFromJson(Map<String, dynamic> j) {
    final updatedAt = _time(j['updated_at']);
    return ProfilesCompanion.insert(
      id: j['id'] as String,
      displayName: Value(j['display_name'] as String?),
      preferredCurrency: Value(j['preferred_currency'] as String),
      language: Value(j['language'] as String),
      theme: Value(j['theme'] as String),
      firstDayOfWeek: Value((j['first_day_of_week'] as num).toInt()),
      createdAt: _time(j['created_at']),
      updatedAt: updatedAt,
      serverUpdatedAt: Value(updatedAt),
      syncStatus: const Value(SyncStatus.synced),
    );
  }

  static WalletsCompanion _walletFromJson(Map<String, dynamic> j) {
    final updatedAt = _time(j['updated_at']);
    final archived = j['archived_at'];
    return WalletsCompanion.insert(
      id: j['id'] as String,
      userId: j['user_id'] as String,
      name: j['name'] as String,
      currency: Value(j['currency'] as String),
      openingBalanceMinor: Value((j['opening_balance_minor'] as num).toInt()),
      isDefault: Value(j['is_default'] as bool? ?? false),
      createdAt: _time(j['created_at']),
      updatedAt: updatedAt,
      archivedAt: Value(archived == null ? null : _time(archived)),
      serverUpdatedAt: Value(updatedAt),
      syncStatus: const Value(SyncStatus.synced),
    );
  }
}
