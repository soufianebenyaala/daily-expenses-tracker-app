import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/clock.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/budget_rules.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/entities/budget.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/repositories/budget_repository.dart';
import 'package:drift/drift.dart';

/// Drift-backed [BudgetRepository] (T20).
class LocalBudgetRepository implements BudgetRepository {
  LocalBudgetRepository(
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
  Stream<Budget?> watchMonthlyBudget({required int year, required int month}) =>
      _db.budgetsDao
          .watchBudget(_userId, year: year, month: month)
          .map((r) => r == null ? null : _toEntity(r));

  @override
  Future<Budget> saveMonthlyBudget({
    required int year,
    required int month,
    required Money amount,
  }) => _save(year: year, month: month, amount: amount);

  @override
  Future<void> deleteMonthlyBudget({required int year, required int month}) =>
      _delete(year: year, month: month);

  @override
  Stream<List<Budget>> watchCategoryBudgets({
    required int year,
    required int month,
  }) => _db.budgetsDao
      .watchCategoryBudgets(_userId, year: year, month: month)
      .map((rows) => rows.map(_toEntity).toList());

  @override
  Future<Budget> saveCategoryBudget(CategoryBudgetParams params) {
    final amount = params.amount;
    if (amount == null) throw BudgetFailure({BudgetError.amountRequired});
    return _save(
      year: params.year,
      month: params.month,
      amount: amount,
      categoryId: params.categoryId,
    );
  }

  @override
  Future<void> deleteCategoryBudget(CategoryBudgetParams params) => _delete(
    year: params.year,
    month: params.month,
    categoryId: params.categoryId,
  );

  /// Creates or updates the budget of one scope: the overall budget when
  /// [categoryId] is null, otherwise that category's budget.
  Future<Budget> _save({
    required int year,
    required int month,
    required Money amount,
    String? categoryId,
  }) async {
    final errors = BudgetRules.validate(
      amount: amount,
      year: year,
      month: month,
    );
    if (errors.isNotEmpty) throw BudgetFailure(errors);
    final userId = _userId;
    final now = _clock();
    return _db.transaction(() async {
      if (categoryId != null) {
        // Mirrors the server: own or system, live, expense only.
        final category = await _db.categoriesDao.getById(userId, categoryId);
        if (category == null ||
            category.deletedAt != null ||
            category.type != 'expense') {
          throw BudgetFailure({BudgetError.categoryInvalid});
        }
      }
      final wallets = await _db.walletsDao.watchWallets(userId).first;
      final wallet =
          wallets.where((w) => w.isDefault).firstOrNull ?? wallets.firstOrNull;
      if (wallet != null && wallet.currency != amount.currency.code) {
        throw BudgetFailure({BudgetError.currencyMismatch});
      }
      final existing = await _db.budgetsDao.getBudget(
        userId,
        year: year,
        month: month,
        categoryId: categoryId,
      );
      if (existing == null) {
        final id = _newId();
        await _db.budgetsDao.insertBudget(
          BudgetsCompanion.insert(
            id: id,
            userId: userId,
            categoryId: Value(categoryId),
            amountMinor: amount.minor,
            currency: amount.currency.code,
            month: month,
            year: year,
            createdAt: now,
            updatedAt: now,
            localUpdatedAt: Value(now),
            syncStatus: const Value(SyncStatus.pendingCreate),
          ),
        );
      } else {
        await _db.budgetsDao.updateBudget(
          userId,
          existing.id,
          BudgetsCompanion(
            amountMinor: Value(amount.minor),
            currency: Value(amount.currency.code),
            updatedAt: Value(now),
            localUpdatedAt: Value(now),
            syncStatus: Value(
              existing.syncStatus == SyncStatus.pendingCreate
                  ? SyncStatus.pendingCreate
                  : SyncStatus.pendingUpdate,
            ),
          ),
        );
      }
      final saved = await _db.budgetsDao.getBudget(
        userId,
        year: year,
        month: month,
        categoryId: categoryId,
      );
      return _toEntity(saved!);
    });
  }

  Future<void> _delete({
    required int year,
    required int month,
    String? categoryId,
  }) async {
    final userId = _userId;
    final now = _clock();
    await _db.transaction(() async {
      final existing = await _db.budgetsDao.getBudget(
        userId,
        year: year,
        month: month,
        categoryId: categoryId,
      );
      if (existing == null) return;
      if (existing.syncStatus == SyncStatus.pendingCreate) {
        // Never reached the server: nothing to propagate.
        await _db.budgetsDao.deleteBudgetRow(userId, existing.id);
        return;
      }
      await _db.budgetsDao.updateBudget(
        userId,
        existing.id,
        BudgetsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          localUpdatedAt: Value(now),
          syncStatus: const Value(SyncStatus.pendingDelete),
        ),
      );
    });
  }

  static Budget _toEntity(BudgetRow r) => Budget(
    id: r.id,
    amount: Money(r.amountMinor, Currency.of(r.currency)),
    year: r.year,
    month: r.month,
    categoryId: r.categoryId,
  );
}
