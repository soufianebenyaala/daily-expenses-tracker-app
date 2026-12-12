import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/entities/period_totals.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';

/// Reactive aggregates for the dashboard. Amounts are never summed across
/// currencies. Periods use explicit boundaries: [start] inclusive, [end]
/// exclusive (callers compute local calendar boundaries).
abstract interface class DashboardRepository {
  Stream<PeriodTotals> watchTotals({
    required Currency currency,
    required DateTime start,
    required DateTime end,
  });

  /// Largest first.
  Stream<List<CategoryAmount>> watchTotalsByCategory({
    required TransactionType type,
    required Currency currency,
    required DateTime start,
    required DateTime end,
  });

  /// Opening balance + all income - all expenses for the wallet.
  Stream<Money> watchWalletBalance(String walletId);
}
