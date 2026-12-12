import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:equatable/equatable.dart';

/// Income and expenses in one currency for a period.
class PeriodTotals extends Equatable {
  const PeriodTotals({required this.income, required this.expenses});

  final Money income;
  final Money expenses;

  /// Net cash flow: income minus expenses.
  Money get net => income - expenses;

  @override
  List<Object?> get props => [income, expenses];
}

/// Total for one category.
class CategoryAmount extends Equatable {
  const CategoryAmount({required this.categoryId, required this.amount});

  final String categoryId;
  final Money amount;

  @override
  List<Object?> get props => [categoryId, amount];
}
