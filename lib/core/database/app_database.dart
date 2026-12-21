import 'package:daily_expenses_tracker/core/database/daos/budgets_dao.dart';
import 'package:daily_expenses_tracker/core/database/daos/categories_dao.dart';
import 'package:daily_expenses_tracker/core/database/daos/transactions_dao.dart';
import 'package:daily_expenses_tracker/core/database/daos/wallets_dao.dart';
import 'package:daily_expenses_tracker/core/database/seed_data.dart';
import 'package:daily_expenses_tracker/core/database/tables/tables.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

export 'package:daily_expenses_tracker/core/database/tables/tables.dart';

part 'app_database.g.dart';

/// Local cache and offline write store (spec section 5, T17-T18).
///
/// Screens read from here so the app stays fast and works offline. The sync
/// service (phase 10) pushes pending rows to Supabase and pulls changes back.
///
/// Migrations: bump [schemaVersion], run
/// `dart run drift_dev make-migrations`, add a step in [migration], and
/// commit the new schema snapshot in `drift_schemas/` plus the generated
/// migration test. See docs/CONVENTIONS.md.
@DriftDatabase(
  tables: [Profiles, Wallets, Categories, Transactions, Budgets, SyncCursors],
  daos: [TransactionsDao, CategoriesDao, WalletsDao, BudgetsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'daily_expenses'));

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await seedSystemCategories();
    },
    onUpgrade: (m, from, to) async {
      // One step per version; see class docs. Steps check [to] too so
      // migration tests can stop at an intermediate version.
      if (from < 2 && to >= 2) {
        // v2 (T25): default wallet flag. The oldest wallet becomes default.
        await m.addColumn(wallets, wallets.isDefault);
        await customStatement('''
          UPDATE wallets SET is_default = 1
          WHERE id IN (
            SELECT id FROM wallets w
            WHERE archived_at IS NULL AND created_at = (
              SELECT MIN(created_at) FROM wallets
              WHERE user_id = w.user_id AND archived_at IS NULL
            )
          )
        ''');
      }
      if (from < 3 && to >= 3) {
        // v3 (T52, T55): upload attempts and exact pull cursors.
        for (final table in <TableInfo<Table, dynamic>>[
          profiles,
          wallets,
          categories,
          transactions,
          budgets,
        ]) {
          await m.addColumn(table, table.columnsByName['sync_attempts']!);
        }
        await m.addColumn(syncCursors, syncCursors.cursorUpdatedAt);
        await m.addColumn(syncCursors, syncCursors.cursorId);
      }
      if (from < 4 && to >= 4) {
        // v4: hierarchical categories. Existing rows stay roots.
        await m.addColumn(categories, categories.parentId);
        await m.addColumn(categories, categories.deletedAt);
        await m.create(categoriesParentIdx);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      // Existing installs pick up new or changed built-in categories (sync
      // never pulls system rows). Cheap and idempotent. Skipped for
      // intermediate versions (migration tests), whose schema is older.
      if (!details.wasCreated && details.versionNow == schemaVersion) {
        await seedSystemCategories();
      }
    },
  );

  /// Inserts the shared system categories so the app works before the first
  /// sync, and brings existing system rows up to date with [systemCategories]
  /// (name, icon, colour, parent). Idempotent and id-stable: rows are matched
  /// by their fixed id, a row owned by a user is never touched, and system
  /// rows that are no longer listed are left alone.
  Future<void> seedSystemCategories() async {
    final epoch = DateTime.utc(2026, 12, 12);
    await transaction(() async {
      // Parents are listed before their children.
      for (final c in systemCategories) {
        await into(categories).insert(
          CategoriesCompanion.insert(
            id: c.id,
            name: c.name,
            type: c.type,
            icon: Value(c.icon),
            color: Value(c.color),
            parentId: Value(c.parentId),
            isDefault: const Value(true),
            createdAt: epoch,
            updatedAt: epoch,
          ),
          onConflict: DoUpdate(
            (old) => CategoriesCompanion(
              name: Value(c.name),
              icon: Value(c.icon),
              color: Value(c.color),
              parentId: Value(c.parentId),
              isDefault: const Value(true),
            ),
            where: (old) => old.userId.isNull(),
          ),
        );
      }
    });
  }

  /// Removes every cached row that belongs to [userId] (used on sign-out,
  /// T24). Shared system categories stay.
  Future<void> clearUserData(String userId) => transaction(() async {
    await (delete(transactions)..where((t) => t.userId.equals(userId))).go();
    await (delete(budgets)..where((t) => t.userId.equals(userId))).go();
    await (delete(categories)..where((t) => t.userId.equals(userId))).go();
    await (delete(wallets)..where((t) => t.userId.equals(userId))).go();
    await (delete(profiles)..where((t) => t.id.equals(userId))).go();
    await (delete(syncCursors)..where((t) => t.userId.equals(userId))).go();
  });
}
