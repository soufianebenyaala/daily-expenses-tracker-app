import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/repositories/transaction_repository.dart';

/// Soft-deletes a transaction; the tombstone syncs later (T38).
class DeleteTransaction {
  const DeleteTransaction(this._repository);

  final TransactionRepository _repository;

  Future<void> call(String id) {
    if (id.isEmpty) throw const ValidationFailure('Missing transaction id.');
    return guardFailures(() => _repository.delete(id));
  }
}
