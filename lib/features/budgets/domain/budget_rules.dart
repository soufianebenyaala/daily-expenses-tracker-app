import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:equatable/equatable.dart';

enum BudgetError {
  amountRequired,
  amountNotPositive,
  amountTooLarge,
  invalidMonth,
  currencyMismatch,

  /// A category budget needs a live expense category.
  categoryInvalid,
}

class BudgetFailure extends ValidationFailure {
  BudgetFailure(this.errors) : super('Invalid budget: ${errors.join(', ')}');

  final Set<BudgetError> errors;
}

/// Input of `SaveCategoryBudget`: the month, the category (any level of
/// the hierarchy) and the limit.
class CategoryBudgetParams extends Equatable {
  const CategoryBudgetParams({
    required this.year,
    required this.month,
    required this.categoryId,
    this.amount,
  });

  final int year;
  final int month;
  final String categoryId;

  /// Null when removing, or when the user left the field empty.
  final Money? amount;

  @override
  List<Object?> get props => [year, month, categoryId, amount];
}

/// Overall and category monthly budget rules (T44).
abstract final class BudgetRules {
  static const maxAmountMinor = 1000000000000;

  static Set<BudgetError> validate({
    required Money? amount,
    required int year,
    required int month,
  }) => {
    if (amount == null) BudgetError.amountRequired,
    if (amount != null && amount.minor <= 0) BudgetError.amountNotPositive,
    if (amount != null && amount.minor > maxAmountMinor)
      BudgetError.amountTooLarge,
    if (month < 1 || month > 12 || year < 2000 || year > 2100)
      BudgetError.invalidMonth,
  };
}
