import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/transaction_rules.dart';

/// Validates and saves changes to an existing transaction (T31, T37).
class UpdateTransaction {
  const UpdateTransaction(this._repository);

  final TransactionRepository _repository;

  Future<Transaction> call(Transaction t) {
    final errors = TransactionRules.validate(
      amount: t.amount,
      walletId: t.walletId,
      categoryId: t.categoryId,
      title: t.title,
      notes: t.notes,
    );
    if (errors.isNotEmpty) throw TransactionFailure(errors);
    return guardFailures(() => _repository.update(t));
  }
}
