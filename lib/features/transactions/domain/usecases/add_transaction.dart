import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/transaction_rules.dart';

/// Validates and saves a new transaction locally (T31, T34).
class AddTransaction {
  const AddTransaction(this._repository);

  final TransactionRepository _repository;

  Future<Transaction> call(NewTransaction t) {
    final errors = TransactionRules.validate(
      amount: t.amount,
      walletId: t.walletId,
      categoryId: t.categoryId,
      title: t.title,
      notes: t.notes,
    );
    if (errors.isNotEmpty) throw TransactionFailure(errors);
    return guardFailures(() => _repository.add(t));
  }
}
