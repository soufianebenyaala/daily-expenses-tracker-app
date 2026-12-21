import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/entities/budget.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/financial_calculator.dart';
import 'package:equatable/equatable.dart';

/// Spending against the month's overall budget (T46). Only expenses count.
class BudgetProgress extends Equatable {
  const BudgetProgress({required this.budget, required this.spent});

  final Budget budget;

  /// Expense total for the budget's month.
  final Money spent;

  Money get limit => budget.amount;

  /// Negative when over budget.
  Money get remaining => limit - spent;

  bool get isOver => spent.minor > limit.minor;

  /// Spent share of the limit in basis points (can exceed 10000).
  int get basisPoints => FinancialCalculator.basisPoints(spent, limit);

  /// 0.0-1.0 for progress bars; display only, never used for money.
  double get fraction => (basisPoints / 10000).clamp(0, 1).toDouble();

  @override
  List<Object?> get props => [budget, spent];
}

/// Spending against a category budget. [spent] covers the category and
/// all of its subcategories, each expense counted once.
class CategoryBudgetProgress extends BudgetProgress {
  const CategoryBudgetProgress({
    required super.budget,
    required super.spent,
    this.category,
  });

  /// Null when the category is not known on this device yet.
  final Category? category;

  @override
  List<Object?> get props => [budget, spent, category];
}
