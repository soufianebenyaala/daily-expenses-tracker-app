import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/repositories/transaction_repository.dart';

/// Live, newest-first history for a filter (T35-T36).
class WatchTransactions {
  const WatchTransactions(this._repository);

  final TransactionRepository _repository;

  Stream<List<Transaction>> call([
    TransactionFilter filter = const TransactionFilter(),
  ]) => guardStream(() => _repository.watchTransactions(filter));
}

/// One-off list for a filter.
class GetTransactions {
  const GetTransactions(this._repository);

  final TransactionRepository _repository;

  Future<List<Transaction>> call([
    TransactionFilter filter = const TransactionFilter(),
  ]) => guardFailures(() => _repository.watchTransactions(filter).first);
}
