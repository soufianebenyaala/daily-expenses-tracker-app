import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/month.dart';
import 'package:daily_expenses_tracker/core/utils/streams.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/budget_progress.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/budget_rules.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/entities/budget.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/repositories/budget_repository.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_tree.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/repositories/category_repository.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/category_rollup.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/entities/period_totals.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:equatable/equatable.dart';

/// A month's expenses and its overall budget, if any (T46).
class BudgetOverview extends Equatable {
  const BudgetOverview({required this.month, required this.spent, this.budget});

  final Month month;

  /// Expenses only; income never counts against the budget.
  final Money spent;
  final Budget? budget;

  BudgetProgress? get progress =>
      budget == null ? null : BudgetProgress(budget: budget!, spent: spent);

  @override
  List<Object?> get props => [month, spent, budget];
}

class WatchBudgetOverview {
  const WatchBudgetOverview(this._budgets, this._dashboard);

  final BudgetRepository _budgets;
  final DashboardRepository _dashboard;

  Stream<BudgetOverview> call(Month month, Currency currency) => guardStream(
    () => combineLatest2(
      _budgets.watchMonthlyBudget(year: month.year, month: month.month),
      _dashboard.watchTotals(
        currency: currency,
        start: month.start,
        end: month.end,
      ),
      (budget, totals) => BudgetOverview(
        month: month,
        spent: totals.expenses,
        budget: budget,
      ),
    ),
  );
}

/// Creates or updates the month's overall budget (T45). There is never
/// more than one: saving again updates the existing one.
class SaveMonthlyBudget {
  const SaveMonthlyBudget(this._repository);

  final BudgetRepository _repository;

  Future<Budget> call(Month month, Money? amount) {
    final errors = BudgetRules.validate(
      amount: amount,
      year: month.year,
      month: month.month,
    );
    if (errors.isNotEmpty) throw BudgetFailure(errors);
    return guardFailures(
      () => _repository.saveMonthlyBudget(
        year: month.year,
        month: month.month,
        amount: amount!,
      ),
    );
  }
}

/// Removes the month's overall budget (soft delete, synced later).
class DeleteMonthlyBudget {
  const DeleteMonthlyBudget(this._repository);

  final BudgetRepository _repository;

  Future<void> call(Month month) => guardFailures(
    () => _repository.deleteMonthlyBudget(year: month.year, month: month.month),
  );
}

/// Category budgets of a month with their progress (any hierarchy level).
/// A budget on a parent counts the parent's own expenses plus those of all
/// its subcategories; each expense has one category, so it is never
/// counted twice within a budget.
class WatchCategoryBudgets {
  const WatchCategoryBudgets(this._budgets, this._dashboard, this._categories);

  final BudgetRepository _budgets;
  final DashboardRepository _dashboard;
  final CategoryRepository _categories;

  Stream<List<CategoryBudgetProgress>> call(Month month, Currency currency) =>
      guardStream(
        () => combineLatest2(
          combineLatest2(
            _budgets.watchCategoryBudgets(
              year: month.year,
              month: month.month,
            ),
            _dashboard.watchTotalsByCategory(
              type: TransactionType.expense,
              currency: currency,
              start: month.start,
              end: month.end,
            ),
            (List<Budget> b, List<CategoryAmount> t) => (b, t),
          ),
          _categories.watchCategories(includeInactive: true),
          (data, List<Category> categories) {
            final (budgets, totals) = data;
            final tree = CategoryTree(categories);
            return [
              for (final b in budgets)
                CategoryBudgetProgress(
                  budget: b,
                  category: tree[b.categoryId!],
                  spent: Money(
                    CategoryRollup.subtreeTotal(totals, tree, b.categoryId!),
                    b.amount.currency,
                  ),
                ),
            ];
          },
        ),
      );
}

/// Creates or updates a category budget for a month.
class SaveCategoryBudget {
  const SaveCategoryBudget(this._repository);

  final BudgetRepository _repository;

  Future<Budget> call(CategoryBudgetParams params) {
    final errors = BudgetRules.validate(
      amount: params.amount,
      year: params.year,
      month: params.month,
    );
    if (errors.isNotEmpty) throw BudgetFailure(errors);
    return guardFailures(() => _repository.saveCategoryBudget(params));
  }
}

/// Removes a category budget (soft delete, synced later).
class DeleteCategoryBudget {
  const DeleteCategoryBudget(this._repository);

  final BudgetRepository _repository;

  Future<void> call(CategoryBudgetParams params) =>
      guardFailures(() => _repository.deleteCategoryBudget(params));
}
