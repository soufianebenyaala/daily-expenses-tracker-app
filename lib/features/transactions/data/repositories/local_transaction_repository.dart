import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/clock.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/transaction_rules.dart';
import 'package:drift/drift.dart';

/// Drift-backed [TransactionRepository] (T20). Writes are local-first and
/// marked pending for the sync service; checks mirror the server's
/// integrity triggers so invalid data is rejected before it is queued.
class LocalTransactionRepository implements TransactionRepository {
  LocalTransactionRepository(
    this._db,
    this._user, {
    this._clock = systemClock,
    this._newId = uuidV4,
  });

  final AppDatabase _db;
  final CurrentUser _user;
  final Clock _clock;
  final IdGenerator _newId;

  String get _userId => _user.id ?? (throw const NotSignedInFailure());

  @override
  Stream<List<Transaction>> watchTransactions([
    TransactionFilter filter = const TransactionFilter(),
  ]) {
    return _db.transactionsDao
        .watchTransactions(
          _userId,
          start: filter.start,
          end: filter.end,
          type: filter.type?.name,
          categoryId: filter.categoryId,
          search: filter.search,
          limit: filter.limit,
        )
        .map((rows) => rows.map(_toEntity).toList());
  }

  @override
  Future<Transaction?> getById(String id) async {
    final row = await _db.transactionsDao.getById(_userId, id);
    return row == null ? null : _toEntity(row);
  }

  @override
  Future<Transaction> add(NewTransaction input) async {
    final userId = _userId;
    final now = _clock();
    final id = _newId();
    await _db.transaction(() async {
      await _validate(
        userId,
        walletId: input.walletId,
        categoryId: input.categoryId,
        amount: input.amount,
        type: input.type,
        requireActiveCategory: true,
      );
      await _db.transactionsDao.insertTransaction(
        TransactionsCompanion.insert(
          id: id,
          userId: userId,
          walletId: input.walletId,
          categoryId: input.categoryId,
          amountMinor: input.amount.minor,
          currency: input.amount.currency.code,
          type: input.type.name,
          title: Value(input.title.trim()),
          notes: Value(_blankToNull(input.notes)),
          occurredAt: input.occurredAt.toUtc(),
          createdAt: now,
          updatedAt: now,
          localUpdatedAt: Value(now),
          syncStatus: const Value(SyncStatus.pendingCreate),
        ),
      );
    });
    return (await getById(id))!;
  }

  @override
  Future<Transaction> update(Transaction t) async {
    final userId = _userId;
    final now = _clock();
    await _db.transaction(() async {
      final existing = await _db.transactionsDao.getById(userId, t.id);
      if (existing == null) {
        throw NotFoundFailure('Transaction ${t.id} not found.');
      }
      // A category deactivated later may stay on old records, but switching
      // to a different category requires an active one.
      await _validate(
        userId,
        walletId: t.walletId,
        categoryId: t.categoryId,
        amount: t.amount,
        type: t.type,
        requireActiveCategory: t.categoryId != existing.categoryId,
      );
      await _db.transactionsDao.updateTransaction(
        userId,
        t.id,
        TransactionsCompanion(
          walletId: Value(t.walletId),
          categoryId: Value(t.categoryId),
          amountMinor: Value(t.amount.minor),
          currency: Value(t.amount.currency.code),
          type: Value(t.type.name),
          title: Value(t.title.trim()),
          notes: Value(_blankToNull(t.notes)),
          occurredAt: Value(t.occurredAt.toUtc()),
          updatedAt: Value(now),
          localUpdatedAt: Value(now),
          // A row never synced stays a pending create.
          syncStatus: Value(
            existing.syncStatus == SyncStatus.pendingCreate
                ? SyncStatus.pendingCreate
                : SyncStatus.pendingUpdate,
          ),
        ),
      );
    });
    return (await getById(t.id))!;
  }

  @override
  Future<void> delete(String id) async {
    final changed = await _db.transactionsDao.softDelete(_userId, id, _clock());
    if (changed == 0) throw NotFoundFailure('Transaction $id not found.');
  }

  Future<void> _validate(
    String userId, {
    required String walletId,
    required String categoryId,
    required Money amount,
    required TransactionType type,
    required bool requireActiveCategory,
  }) async {
    if (amount.minor <= 0) {
      throw TransactionFailure({TransactionError.amountNotPositive});
    }
    final wallet = await _db.walletsDao.getById(userId, walletId);
    if (wallet == null) throw NotFoundFailure('Wallet $walletId not found.');
    if (wallet.currency != amount.currency.code) {
      throw TransactionFailure({TransactionError.currencyMismatch});
    }
    final category = await _db.categoriesDao.getById(userId, categoryId);
    if (category == null) {
      throw NotFoundFailure('Category $categoryId not found.');
    }
    if (category.type != type.name) {
      throw TransactionFailure({TransactionError.categoryTypeMismatch});
    }
    if (requireActiveCategory && !category.isActive) {
      throw TransactionFailure({TransactionError.categoryInactive});
    }
  }

  static String? _blankToNull(String? s) =>
      (s == null || s.trim().isEmpty) ? null : s.trim();

  static Transaction _toEntity(TransactionRow r) => Transaction(
    id: r.id,
    walletId: r.walletId,
    categoryId: r.categoryId,
    amount: Money(r.amountMinor, Currency.of(r.currency)),
    type: TransactionType.fromName(r.type),
    title: r.title,
    notes: r.notes,
    occurredAt: r.occurredAt,
    createdAt: r.createdAt,
    updatedAt: r.updatedAt,
  );
}
