import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/repositories/transaction_repository.dart';

class GetTransaction {
  const GetTransaction(this._repository);

  final TransactionRepository _repository;

  Future<Transaction?> call(String id) =>
      guardFailures(() => _repository.getById(id));
}
