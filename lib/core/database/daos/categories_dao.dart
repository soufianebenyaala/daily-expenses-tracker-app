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
  Stream<List<CategoryRow>> watchCategories(
    String userId, {
    String? type,
    bool includeInactive = false,
  }) {
    return (select(categories)
          ..where((c) {
            var e = _visibleTo(userId);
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

  Future<CategoryRow?> getById(String userId, String id) => (select(
    categories,
  )..where((c) => c.id.equals(id) & _visibleTo(userId))).getSingleOrNull();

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
