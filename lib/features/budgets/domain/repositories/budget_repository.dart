import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/budget_rules.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/entities/budget.dart';

abstract interface class BudgetRepository {
  /// Overall budget for a month, or null when none is set.
  Stream<Budget?> watchMonthlyBudget({required int year, required int month});

  /// Creates or updates the overall budget for a month. The currency must
  /// match the user's default wallet (MVP currency policy).
  Future<Budget> saveMonthlyBudget({
    required int year,
    required int month,
    required Money amount,
  });

  /// Soft-deletes the overall budget for a month; no-op when none exists.
  Future<void> deleteMonthlyBudget({required int year, required int month});

  /// Category budgets of a month (any hierarchy level), oldest first.
  Stream<List<Budget>> watchCategoryBudgets({
    required int year,
    required int month,
  });

  /// Creates or updates the budget of one category for a month. The
  /// category must be a live expense category visible to the user; the
  /// currency follows the same rule as the overall budget.
  Future<Budget> saveCategoryBudget(CategoryBudgetParams params);

  /// Soft-deletes one category budget; no-op when none exists.
  Future<void> deleteCategoryBudget(CategoryBudgetParams params);
}
