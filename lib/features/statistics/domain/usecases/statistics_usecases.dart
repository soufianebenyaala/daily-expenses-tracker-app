import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/utils/month.dart';
import 'package:daily_expenses_tracker/core/utils/streams.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/entities/period_totals.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:daily_expenses_tracker/features/statistics/domain/entities/statistics.dart';
import 'package:daily_expenses_tracker/features/statistics/domain/statistics_calculator.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/repositories/transaction_repository.dart';

/// Expense totals by category for a month, largest first (T48). Inactive
/// categories keep their history.
class WatchCategoryBreakdown {
  const WatchCategoryBreakdown(this._repository);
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

/// Income vs expense series (T49): daily for [month], or monthly for the
/// six months ending with it.
class WatchTrend {
  const WatchTrend(this._repository);
  final TransactionRepository _repository;

  static const monthsShown = 6;

  Stream<List<TrendPoint>> call(
    Month month,
    Currency currency,
    TrendGranularity granularity,
  ) {
    final first = granularity == TrendGranularity.daily
        ? month
        : _back(month, monthsShown - 1);
    return guardStream(
      () => _repository
          .watchTransactions(
            TransactionFilter(start: first.start, end: month.end),
          )
          .map(
            (list) => granularity == TrendGranularity.daily
                ? StatisticsCalculator.daily(list, month, currency)
                : StatisticsCalculator.monthly(
                    list,
                    month,
                    monthsShown,
                    currency,
                  ),
          ),
    );
  }

  static Month _back(Month m, int n) {
    var r = m;
    for (var i = 0; i < n; i++) {
      r = r.previous;
    }
    return r;
  }
}

/// This month's expenses against the previous month's (T51).
class WatchMonthComparison {
  const WatchMonthComparison(this._repository);
  final DashboardRepository _repository;

  Stream<MonthComparison> call(Month month, Currency currency) {
    Stream<PeriodTotals> totals(Month m) => _repository.watchTotals(
      currency: currency,
      start: m.start,
      end: m.end,
    );
    return guardStream(
      () => combineLatest2(
        totals(month),
        totals(month.previous),
        (PeriodTotals a, PeriodTotals b) =>
            MonthComparison(current: a.expenses, previous: b.expenses),
      ),
    );
  }
}
