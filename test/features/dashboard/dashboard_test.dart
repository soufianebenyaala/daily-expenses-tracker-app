import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/month.dart';
import 'package:daily_expenses_tracker/features/budgets/data/repositories/local_budget_repository.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/budget_progress.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/entities/budget.dart';
import 'package:daily_expenses_tracker/features/categories/data/repositories/local_category_repository.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/watch_categories.dart';
import 'package:daily_expenses_tracker/features/dashboard/data/repositories/local_dashboard_repository.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/financial_calculator.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/usecases/dashboard_usecases.dart';
import 'package:daily_expenses_tracker/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:daily_expenses_tracker/features/dashboard/presentation/pages/home_page.dart';
import 'package:daily_expenses_tracker/features/sync/presentation/cubit/sync_cubit.dart';
import 'package:daily_expenses_tracker/features/transactions/data/repositories/local_transaction_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:daily_expenses_tracker/features/wallets/data/repositories/local_wallet_repository.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/usecases/watch_wallets.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/test_database.dart';

Money tnd(String s) => Money.tryParse(s, Currency.tnd)!;

Transaction tx(
  String amount,
  TransactionType type,
  DateTime at, {
  Currency currency = Currency.tnd,
}) => Transaction(
  id: '$amount-$at',
  walletId: 'wa',
  categoryId: foodId,
  amount: Money.tryParse(amount, currency)!,
  type: type,
  occurredAt: at,
  createdAt: at,
  updatedAt: at,
);

class Harness {
  Harness._(this.db, this.user);

  static Future<Harness> create({int openingMinor = 0}) async {
    final db = openTestDatabase();
    await db.seedSystemCategories();
    await insertWallet(
      db,
      id: 'wa',
      userId: userA,
      openingBalanceMinor: openingMinor,
    );
    return Harness._(db, SessionUser(userA));
  }

  final AppDatabase db;
  final SessionUser user;
  late final transactions = LocalTransactionRepository(db, user);
  late final dashboard = LocalDashboardRepository(db, user);
  late final budgets = LocalBudgetRepository(db, user);

  DashboardBloc bloc(DateTime now) => DashboardBloc(
    watchWallets: WatchWallets(LocalWalletRepository(db, user)),
    watchCategories: WatchCategories(LocalCategoryRepository(db, user)),
    watchBalance: WatchWalletBalance(dashboard),
    watchTotals: WatchMonthTotals(dashboard),
    watchSpending: WatchSpendingByCategory(dashboard),
    watchRecent: WatchRecentTransactions(transactions),
    watchBudget: WatchMonthBudget(budgets),
    clock: () => now,
  );

  Future<Transaction> add(
    String amount, {
    TransactionType type = TransactionType.expense,
    String? categoryId,
    required DateTime at,
  }) => transactions.add(
    NewTransaction(
      walletId: 'wa',
      categoryId:
          categoryId ?? (type == TransactionType.income ? salaryId : foodId),
      amount: tnd(amount),
      type: type,
      occurredAt: at,
    ),
  );
}

Future<S> settle<S>(BlocBase<S> bloc, bool Function(S) test) async {
  if (test(bloc.state)) return bloc.state;
  return bloc.stream.firstWhere(test).timeout(const Duration(seconds: 5));
}

void main() {
  group('Month', () {
    test('local boundaries and navigation', () {
      const m = Month(2026, 12);
      expect(m.start, DateTime(2026, 12));
      expect(m.end, DateTime(2027));
      expect(m.next, const Month(2027, 1));
      expect(const Month(2027, 1).previous, m);
      expect(m.contains(DateTime(2026, 12, 31, 23, 59)), isTrue);
      expect(m.contains(DateTime(2027)), isFalse);
      expect(Month.of(DateTime(2026, 3, 15)), const Month(2026, 3));
      expect(m.next.isAfter(m), isTrue);
    });
  });

  group('FinancialCalculator', () {
    final dec = DateTime(2026, 12, 5);
    final nov = DateTime(2026, 11, 20);
    final list = [
      tx('1000', TransactionType.income, dec),
      tx('0.001', TransactionType.expense, dec),
      tx('250.5', TransactionType.expense, nov),
      tx('9', TransactionType.expense, dec, currency: Currency.of('EUR')),
    ];

    test('lifetime balance includes every month, exact to the millime', () {
      expect(
        FinancialCalculator.balance(tnd('10'), list),
        tnd('759.499'),
      );
    });

    test('monthly cash flow only counts that month', () {
      final dTotals = FinancialCalculator.monthTotals(
        list,
        const Month(2026, 12),
        Currency.tnd,
      );
      expect(dTotals.income, tnd('1000'));
      expect(dTotals.expenses, tnd('0.001'));
      expect(dTotals.net, tnd('999.999'));
      final empty = FinancialCalculator.monthTotals(
        list,
        const Month(2026, 1),
        Currency.tnd,
      );
      expect(empty.income.isZero && empty.expenses.isZero, isTrue);
    });

    test('budget progress: remaining, over budget, percentage', () {
      final budget = Budget(id: 'b', amount: tnd('500'), year: 2026, month: 12);
      final under = BudgetProgress(budget: budget, spent: tnd('125'));
      expect(under.remaining, tnd('375'));
      expect(under.basisPoints, 2500);
      expect(under.isOver, isFalse);
      final over = BudgetProgress(budget: budget, spent: tnd('600'));
      expect(over.remaining, tnd('-100'));
      expect(over.isOver, isTrue);
      expect(over.fraction, 1);
      expect(FinancialCalculator.basisPoints(tnd('1'), tnd('0')), 0);
    });
  });

  group('dashboard queries', () {
    late Harness h;
    setUp(() async => h = await Harness.create(openingMinor: 10000));
    tearDown(() => h.db.close());

    test('match the reference calculator for past and empty months', () async {
      await h.add(
        '1000',
        type: TransactionType.income,
        at: DateTime(2026, 12, 1),
      );
      await h.add('12.345', at: DateTime(2026, 12, 31, 23, 59));
      await h.add('40', at: DateTime(2026, 11, 30, 23, 59));
      final all = await h.transactions.watchTransactions().first;

      for (final month in const [
        Month(2026, 12),
        Month(2026, 11),
        Month(2026, 10),
      ]) {
        final totals = await WatchMonthTotals(
          h.dashboard,
        )(month, Currency.tnd).first;
        expect(
          totals,
          FinancialCalculator.monthTotals(all, month, Currency.tnd),
          reason: '$month',
        );
      }
      final balance = await WatchWalletBalance(h.dashboard)('wa').first;
      expect(balance, FinancialCalculator.balance(tnd('10'), all));
    });
  });

  group('DashboardBloc', () {
    late Harness h;
    late DashboardBloc bloc;
    setUp(() async {
      h = await Harness.create();
      bloc = h.bloc(DateTime(2026, 12, 12));
    });
    tearDown(() async {
      await bloc.close();
      await h.db.close();
    });

    test('updates live and follows the selected month', () async {
      await h.add('30', at: DateTime(2026, 11, 3));
      bloc.add(const DashboardStarted());
      var s = await settle(
        bloc,
        (s) =>
            s.status == DashboardStatus.ready &&
            s.totals != null &&
            s.budgetLoaded,
      );
      expect(s.month, const Month(2026, 12));
      expect(s.totals!.expenses, tnd('0'));
      expect(s.balance, tnd('-30'));
      expect(s.budgetProgress, isNull);

      // A new expense updates every figure without a refresh.
      await h.add('12', at: DateTime(2026, 12, 10));
      await h.budgets.saveMonthlyBudget(
        year: 2026,
        month: 12,
        amount: tnd('100'),
      );
      s = await settle(
        bloc,
        (s) =>
            s.totals?.expenses == tnd('12') &&
            s.balance == tnd('-42') &&
            s.recent.length == 1 &&
            s.spending.length == 1 &&
            s.budgetProgress != null,
      );
      expect(s.budgetProgress!.remaining, tnd('88'));

      bloc.add(const DashboardMonthChanged(Month(2026, 11)));
      s = await settle(
        bloc,
        (s) =>
            s.month == const Month(2026, 11) &&
            s.totals != null &&
            s.recent.isNotEmpty,
      );
      expect(s.totals!.expenses, tnd('30'));
      expect(s.recent.single.amount, tnd('30'));
      // Lifetime balance does not depend on the month.
      expect(s.balance, tnd('-42'));
      s = await settle(bloc, (s) => s.budgetLoaded);
      expect(s.budget, isNull);
    });
  });

  testWidgets('home shows formatted figures and reacts to month changes', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(800, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final (h, bloc) = (await tester.runAsync(() async {
      final h = await Harness.create(openingMinor: 100000);
      await h.add('25.5', at: DateTime(2026, 12, 2));
      await h.add(
        '200',
        type: TransactionType.income,
        at: DateTime(2026, 12, 3),
      );
      final bloc = h.bloc(DateTime(2026, 12, 12))
        ..add(const DashboardStarted());
      await settle(
        bloc,
        (s) =>
            s.status == DashboardStatus.ready &&
            s.recent.length == 2 &&
            s.budgetLoaded &&
            s.categories.isNotEmpty,
      );
      return (h, bloc);
    }))!;
    var seeAll = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: bloc),
            BlocProvider(create: (_) => SyncCubit(FakeSyncController())),
          ],
          child: HomePage(
            onSeeAll: () => seeAll++,
            onOpenBudgets: () {},
            onOpenTransaction: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('December 2026'), findsOneWidget);
    // Opening 100 + 200 income - 25.5 expense.
    expect(find.text('274.500 TND'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('dashboard.income'))).data,
      '200.000 TND',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('dashboard.expenses'))).data,
      '25.500 TND',
    );
    expect(find.text('No budget set for this month.'), findsOneWidget);
    expect(find.text('Food'), findsWidgets);
    await tester.tap(find.byKey(const Key('dashboard.seeAll')));
    expect(seeAll, 1);

    await tester.tap(find.byKey(const Key('month.previous')));
    await tester.runAsync(
      () => settle(
        bloc,
        (s) => s.month == const Month(2026, 11) && s.totals != null,
      ),
    );
    await tester.pump();
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('No transactions this month.'), findsOneWidget);
    await tester.runAsync(bloc.close);
    await tester.runAsync(h.db.close);
  });
}
