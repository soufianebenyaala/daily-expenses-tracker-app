import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:drift/drift.dart';

part 'categories_dao.g.dart';

/// Local data source for system and custom categories (T19).
@DriftAccessor(tables: [Categories])
class CategoriesDao extends DatabaseAccessor<AppDatabase>
    with _$CategoriesDaoMixin {
  CategoriesDao(super.attachedDatabase);

  Expression<bool> _visibleTo(String userId) =>
      categories.userId.isNull() | categories.userId.equals(userId);

  /// System categories plus the user's own, system first then by name.
  /// Deleted (tombstoned) categories are never listed.
  Stream<List<CategoryRow>> watchCategories(
    String userId, {
    String? type,
    bool includeInactive = false,
  }) {
    return (select(categories)
          ..where((c) {
            var e = _visibleTo(userId) & c.deletedAt.isNull();
            if (type != null) e = e & c.type.equals(type);
            if (!includeInactive) e = e & c.isActive.equals(true);
            return e;
          })
          ..orderBy([
            (c) => OrderingTerm.desc(c.isDefault),
            (c) => OrderingTerm.asc(c.name),
          ]))
        .watch();
  }

  /// Includes inactive and deleted rows, so history keeps its labels.
  Future<CategoryRow?> getById(String userId, String id) => (select(
    categories,
  )..where((c) => c.id.equals(id) & _visibleTo(userId))).getSingleOrNull();

  /// Every live (not deleted) category visible to the user, active or not,
  /// in display order. Used to validate hierarchy changes.
  Future<List<CategoryRow>> liveCategories(String userId) =>
      watchCategories(userId, includeInactive: true).first;

  /// Live direct subcategories of [id], any owner visible to the user.
  Future<int> countLiveChildren(String userId, String id) => _count(
    categories,
    categories.parentId.equals(id) &
        categories.deletedAt.isNull() &
        _visibleTo(userId),
  );

  /// Non-deleted transactions of the user assigned directly to [id].
  Future<int> countLiveTransactions(String userId, String id) {
    final t = attachedDatabase.transactions;
    return _count(
      t,
      t.categoryId.equals(id) & t.userId.equals(userId) & t.deletedAt.isNull(),
    );
  }

  /// Non-deleted budgets of the user on [id].
  Future<int> countLiveBudgets(String userId, String id) {
    final b = attachedDatabase.budgets;
    return _count(
      b,
      b.categoryId.equals(id) & b.userId.equals(userId) & b.deletedAt.isNull(),
    );
  }

  Future<int> _count(TableInfo<Table, Object?> table, Expression<bool> where) {
    final count = countAll();
    final query = selectOnly(table)
      ..addColumns([count])
      ..where(where);
    return query.map((r) => r.read(count)!).getSingle();
  }

  Future<void> insertCategory(CategoriesCompanion row) =>
      into(categories).insert(row);

  /// Only the user's own categories can change; system rows never match.
  Future<int> updateOwnCategory(
    String userId,
    String id,
    CategoriesCompanion changes,
  ) => (update(
    categories,
  )..where((c) => c.id.equals(id) & c.userId.equals(userId))).write(changes);
}
