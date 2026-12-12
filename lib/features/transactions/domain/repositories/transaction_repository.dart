import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';

/// Transactions of the signed-in user. Implementations read and write the
/// local database first (ADR 0001); sync happens in the background.
///
/// Methods throw `Failure` subclasses from `core/errors/failures.dart`.
abstract interface class TransactionRepository {
  /// Newest first; emits again whenever matching data changes.
  Stream<List<Transaction>> watchTransactions([
    TransactionFilter filter = const TransactionFilter(),
  ]);

  Future<Transaction?> getById(String id);

  /// Validates and saves locally, marked for sync. Returns the saved record.
  Future<Transaction> add(NewTransaction transaction);

  Future<Transaction> update(Transaction transaction);

  /// Soft delete; the deletion is synced later.
  Future<void> delete(String id);
}
