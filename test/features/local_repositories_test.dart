import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/features/budgets/data/repositories/local_budget_repository.dart';
import 'package:daily_expenses_tracker/features/categories/data/repositories/local_category_repository.dart';
import 'package:daily_expenses_tracker/features/dashboard/data/repositories/local_dashboard_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/data/repositories/local_transaction_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_database.dart';

Money tnd(String s) => Money.tryParse(s, Currency.tnd)!;

void main() {
  late AppDatabase db;
  late SessionUser user;
  late LocalTransactionRepository transactions;
  var ids = 0;

  NewTransaction expense(String amount, {DateTime? at, String? title}) =>
      NewTransaction(
        walletId: 'wa',
        categoryId: foodId,
        amount: tnd(amount),
        type: TransactionType.expense,
        occurredAt: at ?? testNow,
        title: title ?? '',
      );

  setUp(() async {
    db = openTestDatabase();
    user = SessionUser(userA);
    transactions = LocalTransactionRepository(
      db,
      user,
      clock: () => testNow,
      newId: () => 'id-${ids++}',
    );
    await insertWallet(
      db,
      id: 'wa',
      userId: userA,
      openingBalanceMinor: 100000,
    );
    await insertWallet(db, id: 'wb', userId: userB);
  });
  tearDown(() => db.close());

  group('LocalTransactionRepository', () {
    test('add saves locally as pending create with exact millimes', () async {
      final t = await transactions.add(expense('12.345', title: ' Lunch '));
      expect(t.amount.minor, 12345);
      expect(t.title, 'Lunch');
      final row = await db.select(db.transactions).getSingle();
      expect(row.syncStatus, SyncStatus.pendingCreate);
      expect(row.userId, userA);
    });

    test('rejects zero amounts, type mismatch and foreign wallets', () async {
      expect(
        () => transactions.add(expense('0')),
        throwsA(isA<ValidationFailure>()),
      );
      expect(
        () => transactions.add(
          NewTransaction(
            walletId: 'wa',
            categoryId: salaryId,
            amount: tnd('5'),
            type: TransactionType.expense,
            occurredAt: testNow,
          ),
        ),
        throwsA(isA<ValidationFailure>()),
      );
      expect(
        () => transactions.add(
          NewTransaction(
            walletId: 'wb',
            categoryId: foodId,
            amount: tnd('5'),
            type: TransactionType.expense,
            occurredAt: testNow,
          ),
        ),
        throwsA(isA<NotFoundFailure>()),
      );
      expect(await db.select(db.transactions).get(), isEmpty);
    });

    test('rejects inactive categories for new transactions', () async {
      await (db.update(db.categories)..where((c) => c.id.equals(foodId))).write(
        const CategoriesCompanion(isActive: Value(false)),
      );
      expect(
        () => transactions.add(expense('1')),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('watch lists newest first and applies filters', () async {
      await transactions.add(expense('1', at: DateTime.utc(2026, 12, 1)));
      await transactions.add(
        expense('2', at: DateTime.utc(2026, 12, 10), title: 'Coffee beans'),
      );
      await transactions.add(expense('3', at: DateTime.utc(2026, 11, 30)));

      final all = await transactions.watchTransactions().first;
      expect(all.map((t) => t.amount.minor), [2000, 1000, 3000]);

      final december = await transactions
          .watchTransactions(
            TransactionFilter(
              start: DateTime.utc(2026, 12),
              end: DateTime.utc(2027),
            ),
          )
          .first;
      expect(december, hasLength(2));

      final search = await transactions
          .watchTransactions(const TransactionFilter(search: 'coffee'))
          .first;
      expect(search.single.title, 'Coffee beans');

      final income = await transactions
          .watchTransactions(
            const TransactionFilter(type: TransactionType.income),
          )
          .first;
      expect(income, isEmpty);
    });

    test('search treats % and _ literally', () async {
      await transactions.add(expense('1', title: '100% juice'));
      await transactions.add(expense('2', title: '1000 juice'));
      final r = await transactions
          .watchTransactions(const TransactionFilter(search: '100%'))
          .first;
      expect(r.single.title, '100% juice');
    });

    test('update keeps pending create until first sync', () async {
      final t = await transactions.add(expense('1'));
      final updated = await transactions.update(t.copyWith(amount: tnd('2')));
      expect(updated.amount.minor, 2000);
      final row = await db.select(db.transactions).getSingle();
      expect(row.syncStatus, SyncStatus.pendingCreate);

      await db
          .update(db.transactions)
          .write(
            const TransactionsCompanion(syncStatus: Value(SyncStatus.synced)),
          );
      await transactions.update(updated.copyWith(title: 'x'));
      expect(
        (await db.select(db.transactions).getSingle()).syncStatus,
        SyncStatus.pendingUpdate,
      );
    });

    test('delete is a soft delete hidden from queries', () async {
      final t = await transactions.add(expense('1'));
      await transactions.delete(t.id);
      expect(await transactions.watchTransactions().first, isEmpty);
      final row = await db.select(db.transactions).getSingle();
      expect(row.deletedAt, isNotNull);
      expect(row.syncStatus, SyncStatus.pendingDelete);
      expect(() => transactions.delete(t.id), throwsA(isA<NotFoundFailure>()));
    });

    test('data is scoped to the signed-in user', () async {
      await transactions.add(expense('1'));
      user.id = userB;
      expect(await transactions.watchTransactions().first, isEmpty);
      user.id = null;
      expect(
        () => transactions.watchTransactions(),
        throwsA(isA<NotSignedInFailure>()),
      );
    });

    test('stream emits again after a write', () async {
      final emissions = <int>[];
      final sub = transactions.watchTransactions().listen(
        (l) => emissions.add(l.length),
      );
      await pumpEventQueue();
      await transactions.add(expense('1'));
      await pumpEventQueue();
      await sub.cancel();
      expect(emissions, [0, 1]);
    });
  });

  group('LocalCategoryRepository', () {
    test(
      'lists active system categories by type; getById sees inactive',
      () async {
        final repo = LocalCategoryRepository(db, user);
        final expenses = await repo
            .watchCategories(type: TransactionType.expense)
            .first;
        expect(expenses, hasLength(systemExpenseCount));
        expect(expenses.every((c) => c.isSystem), isTrue);

        await (db.update(db.categories)..where((c) => c.id.equals(foodId)))
            .write(const CategoriesCompanion(isActive: Value(false)));
        final active = await repo
            .watchCategories(type: TransactionType.expense)
            .first;
        expect(active, hasLength(systemExpenseCount - 1));
        expect((await repo.getById(foodId))!.isActive, isFalse);
      },
    );
  });

  group('LocalBudgetRepository', () {
    test('creates then updates one overall budget per month', () async {
      final repo = LocalBudgetRepository(
        db,
        user,
        clock: () => testNow,
        newId: () => 'b-${ids++}',
      );
      final first = await repo.saveMonthlyBudget(
        year: 2026,
        month: 12,
        amount: tnd('500'),
      );
      final second = await repo.saveMonthlyBudget(
        year: 2026,
        month: 12,
        amount: tnd('650.5'),
      );
      expect(second.id, first.id);
      expect(second.amount.minor, 650500);
      expect(await db.select(db.budgets).get(), hasLength(1));
      expect(
        (await repo.watchMonthlyBudget(year: 2026, month: 12).first)!.amount,
        tnd('650.5'),
      );
      expect(
        await repo.watchMonthlyBudget(year: 2026, month: 11).first,
        isNull,
      );
      expect(
        () => repo.saveMonthlyBudget(year: 2026, month: 12, amount: tnd('0')),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });

  group('LocalDashboardRepository', () {
    test('totals per period, per category and wallet balance', () async {
      final dashboard = LocalDashboardRepository(db, user);
      await transactions.add(expense('10.250'));
      await transactions.add(
        NewTransaction(
          walletId: 'wa',
          categoryId: transportId,
          amount: tnd('4.750'),
          type: TransactionType.expense,
          occurredAt: testNow,
        ),
      );
      await transactions.add(
        NewTransaction(
          walletId: 'wa',
          categoryId: salaryId,
          amount: tnd('1000'),
          type: TransactionType.income,
          occurredAt: testNow,
        ),
      );
      // Outside the period.
      await transactions.add(expense('99', at: DateTime.utc(2026, 11, 30)));

      final totals = await dashboard
          .watchTotals(
            currency: Currency.tnd,
            start: DateTime.utc(2026, 12),
            end: DateTime.utc(2027),
          )
          .first;
      expect(totals.income, tnd('1000'));
      expect(totals.expenses, tnd('15'));
      expect(totals.net, tnd('985'));

      final byCategory = await dashboard
          .watchTotalsByCategory(
            type: TransactionType.expense,
            currency: Currency.tnd,
            start: DateTime.utc(2026, 12),
            end: DateTime.utc(2027),
          )
          .first;
      expect(byCategory.map((c) => c.categoryId), [foodId, transportId]);

      // Opening 100 + 1000 income - (10.25 + 4.75 + 99) expenses = 986.
      final balance = await dashboard.watchWalletBalance('wa').first;
      expect(balance, tnd('986'));
    });

    test('ignores other currencies and deleted rows', () async {
      final dashboard = LocalDashboardRepository(db, user);
      final t = await transactions.add(expense('5'));
      await transactions.delete(t.id);
      final totals = await dashboard
          .watchTotals(
            currency: Currency.of('EUR'),
            start: DateTime.utc(2026),
            end: DateTime.utc(2027),
          )
          .first;
      expect(totals.expenses.minor, 0);
      expect(totals.expenses.currency.code, 'EUR');
    });
  });
}
