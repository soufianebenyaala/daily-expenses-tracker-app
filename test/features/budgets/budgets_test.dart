import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/month.dart';
import 'package:daily_expenses_tracker/core/utils/streams.dart';
import 'package:daily_expenses_tracker/features/budgets/data/repositories/local_budget_repository.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/budget_rules.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/usecases/budget_usecases.dart';
import 'package:daily_expenses_tracker/features/budgets/presentation/cubit/budgets_cubit.dart';
import 'package:daily_expenses_tracker/features/budgets/presentation/pages/budgets_page.dart';
import 'package:daily_expenses_tracker/features/dashboard/data/repositories/local_dashboard_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/data/repositories/local_transaction_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:daily_expenses_tracker/features/wallets/data/repositories/local_wallet_repository.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/usecases/watch_wallets.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:drift/drift.dart' show Value;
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
  late final budgets = LocalBudgetRepository(db, user);
  late final transactions = LocalTransactionRepository(db, user);
  late final overview = WatchBudgetOverview(
    budgets,
    LocalDashboardRepository(db, user),
  );

  BudgetsCubit cubit() => BudgetsCubit(
    watchWallets: WatchWallets(LocalWalletRepository(db, user)),
    watchOverview: overview,
    save: SaveMonthlyBudget(budgets),
    delete: DeleteMonthlyBudget(budgets),
    clock: () => DateTime(2026, 12, 12),
  );

  Future<Transaction> add(
    String amount, {
    TransactionType type = TransactionType.expense,
    DateTime? at,
  }) => transactions.add(
    NewTransaction(
      walletId: 'wa',
      categoryId: type == TransactionType.income ? salaryId : foodId,
      amount: tnd(amount),
      type: type,
      occurredAt: at ?? DateTime(2026, 12, 5),
    ),
  );

  Future<List<BudgetRow>> rows() => db.select(db.budgets).get();
}

Future<S> settle<S>(BlocBase<S> bloc, bool Function(S) test) async {
  if (test(bloc.state)) return bloc.state;
  return bloc.stream.firstWhere(test).timeout(const Duration(seconds: 5));
}

void main() {
  test('combineLatest2 waits for both and re-emits on change', () async {
    final out = await combineLatest2(
      Stream.fromIterable([1, 2]),
      Stream.value('a'),
      (int a, String b) => '$a$b',
    ).toList();
    expect(out.last, '2a');
  });

  group('BudgetRules', () {
    test('validates amount and month', () {
      expect(
        BudgetRules.validate(amount: tnd('1'), year: 2026, month: 12),
        isEmpty,
      );
      expect(BudgetRules.validate(amount: null, year: 2026, month: 12), {
        BudgetError.amountRequired,
      });
      expect(BudgetRules.validate(amount: tnd('0'), year: 2026, month: 13), {
        BudgetError.amountNotPositive,
        BudgetError.invalidMonth,
      });
    });
  });

  group('budget repository and use cases', () {
    late Harness h;
    setUp(() async => h = await Harness.create());
    tearDown(() => h.db.close());

    test('one overall budget per month: saving again updates it', () async {
      final save = SaveMonthlyBudget(h.budgets);
      await save(dec, tnd('500'));
      final updated = await save(dec, tnd('650.250'));
      expect(updated.amount, tnd('650.250'));
      final rows = await h.rows();
      expect(rows, hasLength(1));
      expect(rows.single.syncStatus, SyncStatus.pendingCreate);
      await save(dec.next, tnd('100'));
      expect(await h.rows(), hasLength(2));
    });

    test('rejects invalid amounts and another currency', () async {
      final save = SaveMonthlyBudget(h.budgets);
      expect(() => save(dec, null), throwsA(isA<BudgetFailure>()));
      expect(
        () => save(dec, Money(1000, Currency.of('EUR'))),
        throwsA(
          isA<BudgetFailure>().having(
            (f) => f.errors,
            'errors',
            {BudgetError.currencyMismatch},
          ),
        ),
      );
    });

    test('progress counts expenses only and can go over', () async {
      await h.add('120');
      await h.add('5000', type: TransactionType.income);
      await h.add('999', at: DateTime(2026, 11, 30));
      final stream = h.overview(dec, Currency.tnd);
      var o = await stream.first;
      expect(o.spent, tnd('120'));
      expect(o.progress, isNull);

      await SaveMonthlyBudget(h.budgets)(dec, tnd('100'));
      o = await h.overview(dec, Currency.tnd).first;
      expect(o.progress!.remaining, tnd('-20'));
      expect(o.progress!.isOver, isTrue);
      expect(o.progress!.basisPoints, 12000);
    });

    test(
      'remove: unsynced rows vanish, synced ones become tombstones',
      () async {
        final save = SaveMonthlyBudget(h.budgets);
        final delete = DeleteMonthlyBudget(h.budgets);
        await save(dec, tnd('100'));
        await delete(dec);
        expect(await h.rows(), isEmpty);

        final b = await save(dec, tnd('100'));
        await (h.db.update(
          h.db.budgets,
        )..where((r) => r.id.equals(b.id))).write(
          const BudgetsCompanion(syncStatus: Value(SyncStatus.synced)),
        );
        await delete(dec);
        final row = (await h.rows()).single;
        expect(row.deletedAt, isNotNull);
        expect(row.syncStatus, SyncStatus.pendingDelete);
        expect((await h.overview(dec, Currency.tnd).first).budget, isNull);

        // A new budget for the same month is allowed after removal.
        await save(dec, tnd('80'));
        expect(
          (await h.overview(dec, Currency.tnd).first).budget!.amount,
          tnd('80'),
        );
      },
    );
  });

  group('BudgetsCubit', () {
    late Harness h;
    late BudgetsCubit cubit;
    setUp(() async {
      h = await Harness.create();
      cubit = h.cubit();
    });
    tearDown(() async {
      await cubit.close();
      await h.db.close();
    });

    test('updates after expense changes and follows the month', () async {
      await cubit.start();
      var s = await settle(cubit, (s) => s.overview != null);
      expect(s.overview!.progress, isNull);
      expect(await cubit.save(tnd('300')), isEmpty);
      final t = await h.add('45');
      s = await settle(cubit, (s) => s.overview?.progress?.spent == tnd('45'));
      expect(s.overview!.progress!.remaining, tnd('255'));
      await h.transactions.delete(t.id);
      s = await settle(cubit, (s) => s.overview?.spent == tnd('0'));

      await cubit.monthChanged(dec.previous);
      s = await settle(
        cubit,
        (s) => s.month == dec.previous && s.overview != null,
      );
      expect(s.overview!.budget, isNull);
      expect(await cubit.save(null), {BudgetError.amountRequired});
    });
  });

  testWidgets('budgets screen: empty state, set, over budget', (tester) async {
    final (h, cubit) = (await tester.runAsync(() async {
      final h = await Harness.create();
      await h.add('150');
      final cubit = h.cubit();
      await cubit.start();
      await settle(cubit, (s) => s.overview != null);
      return (h, cubit);
    }))!;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: BlocProvider.value(value: cubit, child: const BudgetsPage()),
      ),
    );
    await tester.pump();
    expect(find.text('No budget for this month'), findsOneWidget);
    expect(find.textContaining('150.000 TND'), findsOneWidget);

    await tester.tap(find.byKey(const Key('budget.set')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('budget.amount')), '100');
    await tester.tap(find.byKey(const Key('budget.save')));
    // The save runs on the real database: let it finish between frames.
    for (var i = 0; i < 40 && cubit.state.overview?.budget == null; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('150% used'), findsOneWidget);
    expect(find.text('Over budget by'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('budget.remaining'))).data,
      '50.000 TND',
    );
    await tester.runAsync(cubit.close);
    await tester.runAsync(h.db.close);
  });
}
