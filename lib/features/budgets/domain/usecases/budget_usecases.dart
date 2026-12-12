import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/month.dart';
import 'package:daily_expenses_tracker/core/utils/streams.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/budget_progress.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/budget_rules.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/entities/budget.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/repositories/budget_repository.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/repositories/dashboard_repository.dart';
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
