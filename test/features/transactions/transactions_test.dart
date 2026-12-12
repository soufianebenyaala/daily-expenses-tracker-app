import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/features/categories/data/repositories/local_category_repository.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/watch_categories.dart';
import 'package:daily_expenses_tracker/features/transactions/data/repositories/local_transaction_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/transaction_rules.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/add_transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/delete_transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/get_transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/update_transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/watch_transactions.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/bloc/transaction_form_bloc.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/bloc/transactions_bloc.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/pages/transaction_form_page.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/pages/transactions_page.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/utils/amount_input.dart';
import 'package:daily_expenses_tracker/features/wallets/data/repositories/local_wallet_repository.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/usecases/watch_wallets.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_database.dart';

Money tnd(String s) => Money.tryParse(s, Currency.tnd)!;

String keys(String input, {int decimals = 3}) {
  var text = '';
  for (final ch in input.split('')) {
    final AmountKey key = switch (ch) {
      '.' => const DecimalKey(),
      '<' => const BackspaceKey(),
      _ => DigitKey(int.parse(ch)),
    };
    text = applyAmountKey(text, key, decimals: decimals);
  }
  return text;
}

class _ThrowingRepository implements TransactionRepository {
  @override
  Future<Transaction> add(NewTransaction t) => throw StateError('disk full');
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Everything a test needs, backed by an in-memory database.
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
  late final wallets = LocalWalletRepository(db, user);

  TransactionFormBloc formBloc() => TransactionFormBloc(
    add: AddTransaction(transactions),
    update: UpdateTransaction(transactions),
    delete: DeleteTransaction(transactions),
    get: GetTransaction(transactions),
    watchWallets: WatchWallets(wallets),
    watchCategories: WatchCategories(categories),
    clock: () => testNow,
  );

  TransactionsBloc historyBloc() => TransactionsBloc(
    watch: WatchTransactions(transactions),
    watchCategories: WatchCategories(categories),
    delete: DeleteTransaction(transactions),
    searchDebounce: Duration.zero,
  );

  Future<Transaction> add(
    String amount, {
    String? categoryId,
    TransactionType type = TransactionType.expense,
    String title = '',
    DateTime? at,
  }) => transactions.add(
    NewTransaction(
      walletId: 'wa',
      categoryId:
          categoryId ?? (type == TransactionType.income ? salaryId : foodId),
      amount: tnd(amount),
      type: type,
      title: title,
      occurredAt: at ?? testNow,
    ),
  );
}

Future<S> settle<S>(BlocBase<S> bloc, bool Function(S) test) async {
  if (test(bloc.state)) return bloc.state;
  return bloc.stream.firstWhere(test).timeout(const Duration(seconds: 5));
}

Widget wrap(Widget child) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('en'),
  home: child,
);

void main() {
  group('amount keypad input', () {
    test('builds amounts with the currency precision', () {
      expect(keys('12.5'), '12.5');
      expect(keys('12.3456'), '12.345');
      expect(keys('.5'), '0.5');
      expect(keys('007'), '7');
      expect(keys('1..2'), '1.2');
      expect(keys('12<<'), '');
      expect(keys('12.5', decimals: 0), '125');
      expect(keys('9' * 15), '9' * 12);
    });
  });

  group('TransactionRules', () {
    test('valid input has no errors', () {
      expect(
        TransactionRules.validate(
          amount: tnd('1.5'),
          walletId: 'w',
          categoryId: 'c',
        ),
        isEmpty,
      );
    });

    test('reports each invalid field', () {
      expect(
        TransactionRules.validate(
          amount: null,
          walletId: null,
          categoryId: '',
          title: 'x' * 101,
          notes: 'y' * 501,
        ),
        {
          TransactionError.amountRequired,
          TransactionError.walletRequired,
          TransactionError.categoryRequired,
          TransactionError.titleTooLong,
          TransactionError.notesTooLong,
        },
      );
      expect(
        TransactionRules.validate(
          amount: tnd('0'),
          walletId: 'w',
          categoryId: 'c',
        ),
        {TransactionError.amountNotPositive},
      );
      expect(
        TransactionRules.validate(
          amount: const Money(
            TransactionRules.maxAmountMinor + 1,
            Currency.tnd,
          ),
          walletId: 'w',
          categoryId: 'c',
        ),
        {TransactionError.amountTooLarge},
      );
    });

    test('local-day filter covers whole calendar days', () {
      final f = TransactionFilter.localDays(
        DateTime(2026, 12, 1, 15),
        DateTime(2026, 12, 31, 9),
      );
      expect(f.start, DateTime(2026, 12));
      expect(f.end, DateTime(2027));
      expect(f.copyWith(start: () => null).start, isNull);
      expect(const TransactionFilter().isEmpty, isTrue);
      expect(f.isEmpty, isFalse);
    });
  });

  group('use cases', () {
    late Harness h;
    setUp(() async => h = await Harness.create());
    tearDown(() => h.db.close());

    test('add validates before reaching the repository', () {
      final add = AddTransaction(_ThrowingRepository());
      expect(
        () => add(
          NewTransaction(
            walletId: 'wa',
            categoryId: '',
            amount: tnd('0'),
            type: TransactionType.expense,
            occurredAt: testNow,
          ),
        ),
        throwsA(isA<TransactionFailure>()),
      );
    });

    test('unexpected repository errors become StorageFailure', () {
      final add = AddTransaction(_ThrowingRepository());
      expect(
        add(
          NewTransaction(
            walletId: 'wa',
            categoryId: foodId,
            amount: tnd('1'),
            type: TransactionType.expense,
            occurredAt: testNow,
          ),
        ),
        throwsA(isA<StorageFailure>()),
      );
    });

    test('category of the wrong type is rejected with a typed error', () {
      expect(
        h.add('5', categoryId: salaryId),
        throwsA(
          isA<TransactionFailure>().having(
            (f) => f.errors,
            'errors',
            {TransactionError.categoryTypeMismatch},
          ),
        ),
      );
    });

    test('saved locally, pending sync, and survives reopening', () async {
      final t = await h.add('12.500', title: 'Lunch');
      final row = await (h.db.select(
        h.db.transactions,
      )..where((r) => r.id.equals(t.id))).getSingle();
      expect(row.syncStatus, SyncStatus.pendingCreate);
      expect(row.amountMinor, 12500);
      expect(
        await GetTransactions(h.transactions)(),
        [t],
      );
    });

    test('delete leaves a pending tombstone and hides the record', () async {
      final t = await h.add('3');
      await DeleteTransaction(h.transactions)(t.id);
      expect(await GetTransaction(h.transactions)(t.id), isNull);
      final row = await (h.db.select(
        h.db.transactions,
      )..where((r) => r.id.equals(t.id))).getSingle();
      expect(row.deletedAt, isNotNull);
      expect(row.syncStatus, SyncStatus.pendingDelete);
    });
  });

  group('TransactionFormBloc', () {
    late Harness h;
    late TransactionFormBloc bloc;
    setUp(() async {
      h = await Harness.create();
      bloc = h.formBloc();
    });
    tearDown(() async {
      await bloc.close();
      await h.db.close();
    });

    Future<TransactionFormState> started([String? id]) {
      bloc.add(TransactionFormStarted(transactionId: id));
      return settle(bloc, (s) => s.status != TransactionFormStatus.loading);
    }

    void type(String amount) {
      for (final ch in amount.split('')) {
        bloc.add(
          TransactionAmountKeyPressed(
            ch == '.' ? const DecimalKey() : DigitKey(int.parse(ch)),
          ),
        );
      }
    }

    test('defaults: expense, now, the wallet, save disabled', () async {
      final s = await started();
      expect(s.type, TransactionType.expense);
      expect(s.occurredAt, testNow.toLocal());
      expect(s.walletId, 'wa');
      expect(
        s.categories.every((c) => c.type == TransactionType.expense),
        true,
      );
      expect(s.canSubmit, isFalse);
    });

    test('switching type clears the category', () async {
      await started();
      bloc.add(TransactionCategorySelected(foodId));
      bloc.add(const TransactionTypeChanged(TransactionType.income));
      final s = await settle(bloc, (s) => s.type == TransactionType.income);
      expect(s.categoryId, isNull);
      expect(s.categories.every((c) => c.type == TransactionType.income), true);
    });

    test('valid input saves once even when tapped twice', () async {
      await started();
      type('8.75');
      bloc
        ..add(TransactionCategorySelected(foodId))
        ..add(const TransactionTitleChanged('Coffee'))
        ..add(const TransactionFormSubmitted())
        ..add(const TransactionFormSubmitted());
      await settle(bloc, (s) => s.status == TransactionFormStatus.saved);
      final all = await GetTransactions(h.transactions)();
      expect(all, hasLength(1));
      expect(all.single.amount, tnd('8.750'));
      expect(all.single.title, 'Coffee');
    });

    test('submit with missing data only reveals errors', () async {
      await started();
      bloc.add(const TransactionFormSubmitted());
      final s = await settle(bloc, (s) => s.showErrors);
      expect(s.errors, contains(TransactionError.amountRequired));
      expect(s.errors, contains(TransactionError.categoryRequired));
      expect(await GetTransactions(h.transactions)(), isEmpty);
    });

    test('edit loads values and saves changes', () async {
      final t = await h.add('20', title: 'Taxi', categoryId: transportId);
      final s = await started(t.id);
      expect(s.isEditing, isTrue);
      expect(s.amountText, '20.000');
      expect(s.categoryId, transportId);
      expect(s.title, 'Taxi');
      bloc
        ..add(const TransactionAmountKeyPressed(BackspaceKey()))
        ..add(const TransactionTitleChanged('Bus'))
        ..add(const TransactionFormSubmitted());
      await settle(bloc, (s) => s.status == TransactionFormStatus.saved);
      final updated = await GetTransaction(h.transactions)(t.id);
      expect(updated!.amount, tnd('20.00'));
      expect(updated.title, 'Bus');
    });

    test('edit can delete the record', () async {
      final t = await h.add('20');
      await started(t.id);
      bloc.add(const TransactionDeleteConfirmed());
      await settle(bloc, (s) => s.status == TransactionFormStatus.deleted);
      expect(await GetTransaction(h.transactions)(t.id), isNull);
    });

    test('unknown id shows not found', () async {
      final s = await started('missing');
      expect(s.status, TransactionFormStatus.notFound);
    });
  });

  group('TransactionsBloc', () {
    late Harness h;
    late TransactionsBloc bloc;
    setUp(() async {
      h = await Harness.create();
      bloc = h.historyBloc();
    });
    tearDown(() async {
      await bloc.close();
      await h.db.close();
    });

    test('newest first, combined filters, clear and delete', () async {
      final day1 = DateTime(2026, 12, 10, 23, 30);
      final day2 = DateTime(2026, 12, 11, 0, 15);
      final a = await h.add('5', title: 'Coffee', at: day1);
      final b = await h.add(
        '7',
        title: 'Bus ticket',
        at: day2,
        categoryId: transportId,
      );
      final c = await h.add(
        '900',
        type: TransactionType.income,
        title: 'Salary',
        at: day2.add(const Duration(hours: 9)),
      );

      bloc.add(const TransactionsStarted());
      var s = await settle(
        bloc,
        (s) =>
            s.status == TransactionsStatus.ready && s.transactions.length == 3,
      );
      expect(s.transactions.map((t) => t.id), [c.id, b.id, a.id]);

      // Local calendar day 11 Dec only, expenses only.
      bloc.add(
        TransactionsFilterChanged(
          TransactionFilter.localDays(
            day2,
            day2,
            type: TransactionType.expense,
          ),
        ),
      );
      s = await settle(bloc, (s) => s.transactions.length == 1);
      expect(s.transactions.single.id, b.id);

      bloc.add(const TransactionsFiltersCleared());
      s = await settle(bloc, (s) => s.transactions.length == 3);

      bloc.add(const TransactionsSearchChanged('coff'));
      s = await settle(bloc, (s) => s.transactions.length == 1);
      expect(s.transactions.single.id, a.id);
      expect(s.filter.search, 'coff');

      // Changing other filters keeps the search text.
      bloc.add(
        TransactionsFilterChanged(TransactionFilter(categoryId: foodId)),
      );
      s = await settle(bloc, (s) => s.filter.categoryId == foodId);
      expect(s.filter.search, 'coff');

      bloc
        ..add(const TransactionsFiltersCleared())
        ..add(TransactionsDeleteRequested(a.id));
      s = await settle(
        bloc,
        (s) => s.filter.isEmpty && s.transactions.length == 2,
      );
      expect(s.transactions.map((t) => t.id), isNot(contains(a.id)));
      expect(s.categories[foodId]?.name, 'Food');
    });
  });

  group('screens', () {
    testWidgets('form: save stays disabled until amount and category', (
      tester,
    ) async {
      // Build blocs in the real zone so database futures complete.
      final (h, bloc) = (await tester.runAsync(() async {
        final h = await Harness.create();
        final bloc = h.formBloc()..add(const TransactionFormStarted());
        await settle(bloc, (s) => s.status == TransactionFormStatus.ready);
        return (h, bloc);
      }))!;
      // Tall screen so the whole form, save button included, is built.
      tester.view
        ..physicalSize = const Size(800, 2400)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      TransactionFormResult? result;
      await tester.pumpWidget(
        wrap(
          BlocProvider.value(
            value: bloc,
            child: TransactionFormPage(onDone: (r) => result = r),
          ),
        ),
      );
      final save = find.byKey(const Key('transactionForm.save'));
      FilledButton button() => tester.widget<FilledButton>(
        find.descendant(of: save, matching: find.byType(FilledButton)),
      );
      expect(find.text('Expense'), findsOneWidget);
      expect(button().onPressed, isNull);

      await tester.tap(find.byKey(const Key('keypad.4')));
      await tester.tap(find.byKey(const Key('keypad.2')));
      await tester.runAsync(
        () => settle(bloc, (s) => s.amountText == '42'),
      );
      await tester.pump();
      expect(find.textContaining('42', findRichText: true), findsWidgets);
      await tester.tap(find.byKey(Key('category.$foodId')));
      await tester.runAsync(() => settle(bloc, (s) => s.canSubmit));
      await tester.pump();
      expect(button().onPressed, isNotNull);

      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.runAsync(
        () => settle(bloc, (s) => s.status == TransactionFormStatus.saved),
      );
      await tester.pump();
      expect(result, TransactionFormResult.saved);
      await tester.runAsync(bloc.close);
      await tester.runAsync(h.db.close);
    });

    testWidgets('history: grouped rows, signed amounts, confirm delete', (
      tester,
    ) async {
      final (h, bloc) = (await tester.runAsync(() async {
        final h = await Harness.create();
        await h.add('5', title: 'Coffee');
        await h.add('100', type: TransactionType.income, title: 'Gift');
        final bloc = h.historyBloc()..add(const TransactionsStarted());
        await settle(
          bloc,
          (s) => s.transactions.length == 2 && s.categories.isNotEmpty,
        );
        return (h, bloc);
      }))!;
      await tester.pumpWidget(
        wrap(
          BlocProvider.value(
            value: bloc,
            child: TransactionsPage(onOpen: (_) {}),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Coffee'), findsOneWidget);
      expect(find.text('+100.000 TND'), findsOneWidget);
      expect(find.text('−5.000 TND'), findsOneWidget);

      await tester.drag(find.text('Coffee'), const Offset(-600, 0));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Delete this transaction?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('deleteTransaction.confirm')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.runAsync(
        () => settle(bloc, (s) => s.transactions.length == 1),
      );
      await tester.pump();
      expect(find.text('Coffee'), findsNothing);
      await tester.runAsync(bloc.close);
      await tester.runAsync(h.db.close);
    });
  });
}
