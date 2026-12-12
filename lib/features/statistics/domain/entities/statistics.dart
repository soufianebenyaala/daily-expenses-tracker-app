import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:equatable/equatable.dart';

/// Income and expenses of one bucket (a day or a month), for charts.
class TrendPoint extends Equatable {
  const TrendPoint({
    required this.start,
    required this.income,
    required this.expenses,
  });

  /// Local start of the bucket.
  final DateTime start;
  final Money income;
  final Money expenses;

  @override
  List<Object?> get props => [start, income, expenses];
}

enum TrendGranularity { daily, monthly }

enum ChangeDirection { increased, decreased, unchanged, noPrevious }

/// Expenses of a month compared with the previous month (T51).
class MonthComparison extends Equatable {
  const MonthComparison({required this.current, required this.previous});

  final Money current;
  final Money previous;

  ChangeDirection get direction {
    if (previous.isZero) {
      return current.isZero
          ? ChangeDirection.unchanged
          : ChangeDirection.noPrevious;
    }
    final c = current.compareTo(previous);
    return c > 0
        ? ChangeDirection.increased
        : c < 0
        ? ChangeDirection.decreased
        : ChangeDirection.unchanged;
  }

  /// Absolute change in basis points of the previous month, or null when
  /// the previous month had no expenses (a percentage is undefined).
  int? get changeBasisPoints {
    if (previous.isZero) return null;
    return ((current.minor - previous.minor).abs() * 10000) ~/ previous.minor;
  }

  Money get difference => current - previous;

  @override
  List<Object?> get props => [current, previous];
}
