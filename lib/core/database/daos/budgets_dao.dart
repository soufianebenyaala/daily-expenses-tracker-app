import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:drift/drift.dart';

part 'budgets_dao.g.dart';

/// Local data source for budgets (T19).
@DriftAccessor(tables: [Budgets])
class BudgetsDao extends DatabaseAccessor<AppDatabase> with _$BudgetsDaoMixin {
  BudgetsDao(super.attachedDatabase);

  Expression<bool> _scope(
    String userId,
    int year,
    int month,
    String? categoryId,
  ) {
    final category = categoryId == null
        ? budgets.categoryId.isNull()
        : budgets.categoryId.equals(categoryId);
    return budgets.userId.equals(userId) &
        budgets.year.equals(year) &
        budgets.month.equals(month) &
        budgets.deletedAt.isNull() &
        category;
  }

  /// The budget for one month; null [categoryId] = overall budget.
  Stream<BudgetRow?> watchBudget(
    String userId, {
    required int year,
    required int month,
    String? categoryId,
  }) => (select(
    budgets,
  )..where((_) => _scope(userId, year, month, categoryId))).watchSingleOrNull();

  Future<BudgetRow?> getBudget(
    String userId, {
    required int year,
    required int month,
    String? categoryId,
  }) => (select(
    budgets,
  )..where((_) => _scope(userId, year, month, categoryId))).getSingleOrNull();

  /// Live category budgets of one month, oldest first.
  Stream<List<BudgetRow>> watchCategoryBudgets(
    String userId, {
    required int year,
    required int month,
  }) =>
      (select(budgets)
            ..where(
              (b) =>
                  b.userId.equals(userId) &
                  b.year.equals(year) &
                  b.month.equals(month) &
                  b.deletedAt.isNull() &
                  b.categoryId.isNotNull(),
            )
            ..orderBy([(b) => OrderingTerm.asc(b.createdAt)]))
          .watch();

  Future<void> insertBudget(BudgetsCompanion row) => into(budgets).insert(row);

  Future<int> updateBudget(
    String userId,
    String id,
    BudgetsCompanion changes,
  ) => (update(
    budgets,
  )..where((b) => b.id.equals(id) & b.userId.equals(userId))).write(changes);

  /// Hard delete, only for rows that were never synced.
  Future<int> deleteBudgetRow(String userId, String id) => (delete(
    budgets,
  )..where((b) => b.id.equals(id) & b.userId.equals(userId))).go();
}
