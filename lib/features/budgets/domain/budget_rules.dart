import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';

enum BudgetError {
  amountRequired,
  amountNotPositive,
  amountTooLarge,
  invalidMonth,
  currencyMismatch,
}

class BudgetFailure extends ValidationFailure {
  BudgetFailure(this.errors) : super('Invalid budget: ${errors.join(', ')}');

  final Set<BudgetError> errors;
}

/// Overall monthly budget rules (T44).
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
