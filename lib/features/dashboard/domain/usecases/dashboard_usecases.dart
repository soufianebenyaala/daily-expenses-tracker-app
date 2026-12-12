import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/month.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/entities/budget.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/repositories/budget_repository.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/entities/period_totals.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/repositories/transaction_repository.dart';

/// Lifetime balance of a wallet (spec: GetWalletBalance).
class WatchWalletBalance {
  const WatchWalletBalance(this._repository);
  final DashboardRepository _repository;

  Stream<Money> call(String walletId) =>
      guardStream(() => _repository.watchWalletBalance(walletId));
}

/// Monthly income and expenses (spec: GetMonthlyIncome/GetMonthlyExpenses).
class WatchMonthTotals {
  const WatchMonthTotals(this._repository);
  final DashboardRepository _repository;

  Stream<PeriodTotals> call(Month month, Currency currency) => guardStream(
    () => _repository.watchTotals(
      currency: currency,
      start: month.start,
      end: month.end,
    ),
  );
}

/// Expense totals by category for a month, largest first
/// (spec: GetSpendingByCategory).
class WatchSpendingByCategory {
  const WatchSpendingByCategory(this._repository);
  final DashboardRepository _repository;

  Stream<List<CategoryAmount>> call(Month month, Currency currency) =>
      guardStream(
        () => _repository.watchTotalsByCategory(
          type: TransactionType.expense,
          currency: currency,
          start: month.start,
          end: month.end,
        ),
      );
}

/// Latest transactions of a month (spec: GetRecentTransactions).
class WatchRecentTransactions {
  const WatchRecentTransactions(this._repository);
  final TransactionRepository _repository;

  Stream<List<Transaction>> call(Month month, {int limit = 5}) => guardStream(
    () => _repository.watchTransactions(
      TransactionFilter(start: month.start, end: month.end, limit: limit),
    ),
  );
}

/// Overall budget of a month, or null.
class WatchMonthBudget {
  const WatchMonthBudget(this._repository);
  final BudgetRepository _repository;

  Stream<Budget?> call(Month month) => guardStream(
    () => _repository.watchMonthlyBudget(year: month.year, month: month.month),
  );
}
