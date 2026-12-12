import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';

/// Reasons a transaction cannot be saved.
enum TransactionError {
  amountRequired,
  amountNotPositive,
  amountTooLarge,
  walletRequired,
  categoryRequired,
  categoryTypeMismatch,
  categoryInactive,
  currencyMismatch,
  titleTooLong,
  notesTooLong,
}

class TransactionFailure extends ValidationFailure {
  TransactionFailure(this.errors)
    : super('Invalid transaction: ${errors.join(', ')}');

  final Set<TransactionError> errors;
}

/// Transaction business rules (T30). Checks that need stored data (wallet
/// currency, category type and state) live in the repository and report
/// the same [TransactionError] values.
abstract final class TransactionRules {
  static const maxTitleLength = 100;
  static const maxNotesLength = 500;

  /// Upper bound for one amount in minor units (one trillion), far above
  /// any realistic personal expense; guards against keypad accidents.
  static const maxAmountMinor = 1000000000000;

  static Set<TransactionError> validate({
    required Money? amount,
    required String? walletId,
    required String? categoryId,
    String title = '',
    String? notes,
  }) {
    final errors = <TransactionError>{};
    if (amount == null) {
      errors.add(TransactionError.amountRequired);
    } else if (amount.minor <= 0) {
      errors.add(TransactionError.amountNotPositive);
    } else if (amount.minor > maxAmountMinor) {
      errors.add(TransactionError.amountTooLarge);
    }
    if (walletId == null || walletId.isEmpty) {
      errors.add(TransactionError.walletRequired);
    }
    if (categoryId == null || categoryId.isEmpty) {
      errors.add(TransactionError.categoryRequired);
    }
    if (title.trim().length > maxTitleLength) {
      errors.add(TransactionError.titleTooLong);
    }
    if ((notes?.trim().length ?? 0) > maxNotesLength) {
      errors.add(TransactionError.notesTooLong);
    }
    return errors;
  }
}
