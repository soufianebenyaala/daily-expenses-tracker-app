import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/month.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/entities/period_totals.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';

/// Pure money calculations (T39). Integer minor units only; amounts in
/// another currency are ignored rather than converted.
///
/// The repository runs the same sums in SQLite for speed; these functions
/// are the reference the tests compare it against.
abstract final class FinancialCalculator {
  /// Lifetime wallet balance: opening balance plus every income minus every
  /// expense, regardless of month.
  static Money balance(Money opening, Iterable<Transaction> transactions) {
    var minor = opening.minor;
    for (final t in transactions) {
      if (t.amount.currency != opening.currency) continue;
      minor += t.type == TransactionType.income
          ? t.amount.minor
          : -t.amount.minor;
    }
    return Money(minor, opening.currency);
  }

  /// Income and expenses of one month (monthly cash flow).
  static PeriodTotals monthTotals(
    Iterable<Transaction> transactions,
    Month month,
    Currency currency,
  ) {
    var income = 0;
    var expenses = 0;
    for (final t in transactions) {
      if (t.amount.currency != currency || !month.contains(t.occurredAt)) {
        continue;
      }
      if (t.type == TransactionType.income) {
        income += t.amount.minor;
      } else {
        expenses += t.amount.minor;
      }
    }
    return PeriodTotals(
      income: Money(income, currency),
      expenses: Money(expenses, currency),
    );
  }

  /// Share of [part] in [whole] in basis points (0-10000+), integer only.
  static int basisPoints(Money part, Money whole) {
    if (whole.minor <= 0) return 0;
    return (part.minor * 10000) ~/ whole.minor;
  }
}
