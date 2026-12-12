import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/month.dart';
import 'package:daily_expenses_tracker/features/statistics/domain/entities/statistics.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';

/// Builds chart series (T49). Every bucket in the range is present, even
/// with no transactions, so charts show gaps as zero rather than skipping.
abstract final class StatisticsCalculator {
  /// One point per local calendar day of [month].
  static List<TrendPoint> daily(
    Iterable<Transaction> transactions,
    Month month,
    Currency currency,
  ) {
    final days = DateTime(month.year, month.month + 1, 0).day;
    final income = List<int>.filled(days, 0);
    final expenses = List<int>.filled(days, 0);
    for (final t in transactions) {
      if (t.amount.currency != currency || !month.contains(t.occurredAt)) {
        continue;
      }
      final i = t.occurredAt.toLocal().day - 1;
      if (t.type == TransactionType.income) {
        income[i] += t.amount.minor;
      } else {
        expenses[i] += t.amount.minor;
      }
    }
    return [
      for (var i = 0; i < days; i++)
        TrendPoint(
          start: DateTime(month.year, month.month, i + 1),
          income: Money(income[i], currency),
          expenses: Money(expenses[i], currency),
        ),
    ];
  }

  /// One point per month, the [count] months ending with [last].
  static List<TrendPoint> monthly(
    Iterable<Transaction> transactions,
    Month last,
    int count,
    Currency currency,
  ) {
    final months = <Month>[];
    var m = last;
    for (var i = 0; i < count; i++) {
      months.insert(0, m);
      m = m.previous;
    }
    final income = {for (final m in months) m: 0};
    final expenses = {for (final m in months) m: 0};
    for (final t in transactions) {
      if (t.amount.currency != currency) continue;
      final key = Month.of(t.occurredAt);
      if (!income.containsKey(key)) continue;
      if (t.type == TransactionType.income) {
        income[key] = income[key]! + t.amount.minor;
      } else {
        expenses[key] = expenses[key]! + t.amount.minor;
      }
    }
    return [
      for (final m in months)
        TrendPoint(
          start: m.start,
          income: Money(income[m]!, currency),
          expenses: Money(expenses[m]!, currency),
        ),
    ];
  }
}
