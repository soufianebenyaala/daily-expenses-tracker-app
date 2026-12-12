import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/month.dart';
import 'package:daily_expenses_tracker/features/categories/data/repositories/local_category_repository.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_rules.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/watch_categories.dart';
import 'package:daily_expenses_tracker/features/dashboard/data/repositories/local_dashboard_repository.dart';
import 'package:daily_expenses_tracker/features/statistics/domain/entities/statistics.dart';
import 'package:daily_expenses_tracker/features/statistics/domain/statistics_calculator.dart';
import 'package:daily_expenses_tracker/features/statistics/domain/usecases/statistics_usecases.dart';
import 'package:daily_expenses_tracker/features/statistics/presentation/bloc/statistics_bloc.dart';
import 'package:daily_expenses_tracker/features/statistics/presentation/pages/statistics_page.dart';
import 'package:daily_expenses_tracker/features/transactions/data/repositories/local_transaction_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:daily_expenses_tracker/features/wallets/data/repositories/local_wallet_repository.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/usecases/watch_wallets.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_database.dart';

Money tnd(String s) => Money.tryParse(s, Currency.tnd)!;
const dec = Month(2026, 12);

class Harness {
  Harness._(this.db, this.user);

  static Future<Harness> create() async {
    final db = openTestDatabase();
    await db.seedSystemCategories();
    await insertWallet(db, id: 'wa', userId: userA);
    return Harness._(db, SessionUser(userA));
  }

  final AppDatabase db;
  final SessionUser user;
  late final transactions = LocalTransactionRepository(db, user);
  late final categories = LocalCategoryRepository(db, user);
  late final dashboard = LocalDashboardRepository(db, user);

  StatisticsBloc bloc() => StatisticsBloc(
    watchWallets: WatchWallets(LocalWalletRepository(db, user)),
    watchCategories: WatchCategories(categories),
    watchBreakdown: WatchCategoryBreakdown(dashboard),
    watchTrend: WatchTrend(transactions),
    watchComparison: WatchMonthComparison(dashboard),
    clock: () => DateTime(2026, 12, 12),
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

Finder semanticsLabel(String label) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == label,
);

void main() {
  group('MonthComparison', () {
    MonthComparison c(String now, String before) =>
        MonthComparison(current: tnd(now), previous: tnd(before));

    test('percentage and direction', () {
      expect(c('150', '100').direction, ChangeDirection.increased);
      expect(c('150', '100').changeBasisPoints, 5000);
      expect(c('75', '100').direction, ChangeDirection.decreased);
      expect(c('75', '100').changeBasisPoints, 2500);
      expect(c('100', '100').direction, ChangeDirection.unchanged);
    });

    test('previous month zero has no percentage', () {
      expect(c('20', '0').direction, ChangeDirection.noPrevious);
      expect(c('20', '0').changeBasisPoints, isNull);
      expect(c('0', '0').direction, ChangeDirection.unchanged);
    });
  });

  group('StatisticsCalculator', () {
    Transaction t(String amount, TransactionType type, DateTime at) =>
        Transaction(
          id: '$at$amount',
          walletId: 'wa',
          categoryId: foodId,
          amount: tnd(amount),
          type: type,
          occurredAt: at,
          createdAt: at,
          updatedAt: at,
        );

    test('daily series has every day, income and expenses apart', () {
      final points = StatisticsCalculator.daily(
        [
          t('10', TransactionType.expense, DateTime(2026, 12, 1, 8)),
          t('5', TransactionType.expense, DateTime(2026, 12, 1, 22)),
          t('100', TransactionType.income, DateTime(2026, 12, 31, 23, 59)),
          t('7', TransactionType.expense, DateTime(2027, 1, 1)),
        ],
        dec,
        Currency.tnd,
      );
      expect(points, hasLength(31));
      expect(points.first.expenses, tnd('15'));
      expect(points.first.income, tnd('0'));
      expect(points.last.income, tnd('100'));
      expect(points[10].expenses.isZero, isTrue);
      expect(
        StatisticsCalculator.daily(
          const [],
          const Month(2028, 2),
          Currency.tnd,
        ),
        hasLength(29),
      );
    });

    test('monthly series covers the months in order, empty ones too', () {
      final points = StatisticsCalculator.monthly(
        [
          t('40', TransactionType.expense, DateTime(2026, 10, 3)),
          t('900', TransactionType.income, DateTime(2026, 12, 1)),
          t('1', TransactionType.expense, DateTime(2026, 5, 1)),
        ],
        dec,
        6,
        Currency.tnd,
      );
      expect(points.map((p) => p.start.month), [7, 8, 9, 10, 11, 12]);
      expect(points[3].expenses, tnd('40'));
      expect(points[4].expenses.isZero, isTrue);
      expect(points[5].income, tnd('900'));
    });
  });

  group('use cases', () {
    late Harness h;
    setUp(() async => h = await Harness.create());
    tearDown(() => h.db.close());

    test('breakdown reconciles with transactions and keeps inactive '
        'categories', () async {
      final pets = await h.categories.create(
        const CategoryDraft(
          name: 'Pets',
          type: TransactionType.expense,
          icon: 'pets',
          color: '#81C784',
        ),
      );
      await h.add('30', categoryId: pets.id, at: DateTime(2026, 12, 2));
      await h.add('12.5', at: DateTime(2026, 12, 3));
      await h.add(
        '1000',
        type: TransactionType.income,
        at: DateTime(2026, 12, 3),
      );
      await h.categories.setActive(pets.id, active: false);

      final breakdown = await WatchCategoryBreakdown(
        h.dashboard,
      )(dec, Currency.tnd).first;
      expect(breakdown.map((b) => b.categoryId), [pets.id, foodId]);
      final listed = await h.transactions
          .watchTransactions(
            TransactionFilter(
              start: dec.start,
              end: dec.end,
              type: TransactionType.expense,
            ),
          )
          .first;
      expect(
        breakdown.fold<int>(0, (s, b) => s + b.amount.minor),
        listed.fold<int>(0, (s, t) => s + t.amount.minor),
      );
    });

    test('trend and comparison', () async {
      await h.add('100', at: DateTime(2026, 11, 15));
      await h.add('130', at: DateTime(2026, 12, 15));
      final monthly = await WatchTrend(
        h.transactions,
      )(dec, Currency.tnd, TrendGranularity.monthly).first;
      expect(monthly, hasLength(6));
      expect(monthly[4].expenses, tnd('100'));
      final c = await WatchMonthComparison(h.dashboard)(
        dec,
        Currency.tnd,
      ).first;
      expect(c.direction, ChangeDirection.increased);
      expect(c.changeBasisPoints, 3000);
    });
  });

  group('StatisticsBloc', () {
    test('loads month data and switches granularity and month', () async {
      final h = await Harness.create();
      final bloc = h.bloc();
      addTearDown(() async {
        await bloc.close();
        await h.db.close();
      });
      await h.add('20', at: DateTime(2026, 12, 4));
      bloc.add(const StatisticsStarted());
      var s = await settle(
        bloc,
        (s) => s.trend != null && s.breakdown != null && s.comparison != null,
      );
      expect(s.trend, hasLength(31));
      expect(s.comparison!.direction, ChangeDirection.noPrevious);

      bloc.add(const StatisticsGranularityChanged(TrendGranularity.monthly));
      s = await settle(bloc, (s) => s.trend?.length == 6);

      bloc.add(StatisticsMonthChanged(dec.previous));
      s = await settle(
        bloc,
        (s) => s.month == dec.previous && s.breakdown != null,
      );
      expect(s.breakdown, isEmpty);
    });
  });

  testWidgets('statistics screen: comparison text, legend and chart labels', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(800, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final (h, bloc) = (await tester.runAsync(() async {
      final h = await Harness.create();
      await h.add('100', at: DateTime(2026, 11, 10));
      await h.add('80', at: DateTime(2026, 12, 10));
      await h.add('40', categoryId: transportId, at: DateTime(2026, 12, 11));
      final bloc = h.bloc()..add(const StatisticsStarted());
      await settle(
        bloc,
        (s) =>
            s.trend != null &&
            (s.breakdown?.length ?? 0) == 2 &&
            s.comparison != null &&
            s.categories.isNotEmpty,
      );
      return (h, bloc);
    }))!;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: BlocProvider.value(value: bloc, child: const StatisticsPage()),
      ),
    );
    await tester.pump();
    expect(
      find.text('Expenses went up by 20% (20.000 TND).'),
      findsOneWidget,
    );
    expect(find.text('Food'), findsOneWidget);
    expect(find.textContaining('66%'), findsOneWidget);
    expect(semanticsLabel('Food: 80.000 TND, 66%'), findsOneWidget);
    expect(
      semanticsLabel(
        'Total income 0.000 TND, total expenses 120.000 TND.',
      ),
      findsOneWidget,
    );
    await tester.runAsync(bloc.close);
    await tester.runAsync(h.db.close);
  });
}
