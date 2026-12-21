import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/features/categories/data/repositories/local_category_repository.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_rules.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/create_category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/delete_category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/move_category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/set_category_active.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/update_category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/watch_categories.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/cubit/categories_cubit.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/cubit/category_form_cubit.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/pages/categories_page.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/pages/category_form_page.dart';
import 'package:daily_expenses_tracker/features/transactions/data/repositories/local_transaction_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/add_transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/delete_transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/get_transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/update_transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/bloc/transaction_form_bloc.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/pages/transaction_form_page.dart';
import 'package:daily_expenses_tracker/features/wallets/data/repositories/local_wallet_repository.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/usecases/watch_wallets.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_database.dart';

Widget wrap(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: locale,
  home: child,
);

CategoryDraft draft(String name, {String? parent}) => CategoryDraft(
  name: name,
  type: TransactionType.expense,
  icon: 'circle',
  color: '#90A4AE',
  parentId: parent,
);

Future<S> settle<S>(BlocBase<S> bloc, bool Function(S) test) async {
  if (test(bloc.state)) return bloc.state;
  return bloc.stream.firstWhere(test).timeout(const Duration(seconds: 5));
}

/// Food > Fruit > Apple, Food > Vegetables, in a fresh database.
class World {
  World._(this.db, this.repo);

  static Future<World> create() async {
    final db = openTestDatabase();
    await db.seedSystemCategories();
    await insertWallet(db, id: 'wa', userId: userA);
    final w = World._(db, LocalCategoryRepository(db, SessionUser(userA)));
    w.fruit = await w.repo.create(draft('Fruit', parent: foodId));
    w.apple = await w.repo.create(draft('Apple', parent: w.fruit.id));
    w.veg = await w.repo.create(draft('Vegetables', parent: foodId));
    return w;
  }

  final AppDatabase db;
  final LocalCategoryRepository repo;
  late final Category fruit;
  late final Category apple;
  late final Category veg;
  late final transactions = LocalTransactionRepository(db, SessionUser(userA));

  CategoriesCubit cubit() => CategoriesCubit(
    WatchCategories(repo),
    SetCategoryActive(repo),
    move: MoveCategory(repo),
    impact: GetCategoryDeletionImpact(repo),
    delete: DeleteCategory(repo),
  );

  TransactionFormBloc formBloc() => TransactionFormBloc(
    add: AddTransaction(transactions),
    update: UpdateTransaction(transactions),
    delete: DeleteTransaction(transactions),
    get: GetTransaction(transactions),
    watchWallets: WatchWallets(LocalWalletRepository(db, SessionUser(userA))),
    watchCategories: WatchCategories(repo),
    clock: () => testNow,
  );
}

/// Lets database work started from a tap finish: alternates real-time
/// waits with frames until [done].
Future<void> pumpUntil(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 100 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(done(), isTrue);
}

void main() {
  Future<(World, CategoriesCubit)> pumpCategories(
    WidgetTester tester, {
    ValueChanged<Category>? onAddSubcategory,
    ValueChanged<Category>? onEdit,
  }) async {
    final (w, cubit) = (await tester.runAsync(() async {
      final w = await World.create();
      final cubit = w.cubit();
      await settle(cubit, (s) => s.status == CategoriesStatus.ready);
      return (w, cubit);
    }))!;
    tester.view
      ..physicalSize = const Size(800, 2000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      wrap(
        BlocProvider.value(
          value: cubit,
          child: CategoriesPage(
            onCreate: (_) {},
            onEdit: onEdit ?? (_) {},
            onAddSubcategory: onAddSubcategory ?? (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    return (w, cubit);
  }

  Future<void> dispose(WidgetTester tester, World w, CategoriesCubit c) async {
    await tester.runAsync(c.close);
    await tester.runAsync(w.db.close);
  }

  testWidgets('category tree expands and collapses', (tester) async {
    final (w, cubit) = await pumpCategories(tester);
    expect(find.text('Food'), findsOneWidget);
    // Scoped to Food: built-in roots have subcategories too.
    expect(
      find.descendant(
        of: find.byKey(Key('categoryTile.$foodId')),
        matching: find.textContaining('2 subcategories'),
      ),
      findsOneWidget,
    );
    expect(find.text('Fruit'), findsNothing);

    await tester.tap(find.byKey(Key('categoryTile.$foodId.expand')));
    await tester.pump();
    expect(find.text('Fruit'), findsOneWidget);
    expect(find.text('Vegetables'), findsOneWidget);
    expect(find.text('Apple'), findsNothing);

    await tester.tap(find.byKey(Key('categoryTile.${w.fruit.id}.expand')));
    await tester.pump();
    expect(find.text('Apple'), findsOneWidget);

    await tester.tap(find.byKey(Key('categoryTile.$foodId.expand')));
    await tester.pump();
    expect(find.text('Fruit'), findsNothing);
    expect(find.text('Apple'), findsNothing);
    await dispose(tester, w, cubit);
  });

  testWidgets('menu adds a subcategory under the row and edits', (
    tester,
  ) async {
    Category? parent;
    Category? edited;
    final (w, cubit) = await pumpCategories(
      tester,
      onAddSubcategory: (c) => parent = c,
      onEdit: (c) => edited = c,
    );
    await tester.tap(find.byKey(Key('categoryTile.$foodId.menu')));
    await tester.pumpAndSettle();
    // Default categories only offer "Add subcategory".
    expect(find.byKey(const Key('categoryMenu.edit')), findsNothing);
    await tester.tap(find.byKey(const Key('categoryMenu.addSubcategory')));
    await tester.pumpAndSettle();
    expect(parent?.id, foodId);

    await tester.tap(find.byKey(Key('categoryTile.$foodId.expand')));
    await tester.pump();
    await tester.tap(find.byKey(Key('categoryTile.${w.veg.id}.menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('categoryMenu.edit')));
    await tester.pumpAndSettle();
    expect(edited?.id, w.veg.id);
    await dispose(tester, w, cubit);
  });

  testWidgets('delete explains blockers, then deletes a free leaf', (
    tester,
  ) async {
    final (w, cubit) = await pumpCategories(tester);
    await tester.tap(find.byKey(Key('categoryTile.$foodId.expand')));
    await tester.pump();

    // Fruit still has Apple: deletion is explained and refused.
    await tester.tap(find.byKey(Key('categoryTile.${w.fruit.id}.menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('categoryMenu.delete')));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('categoryDelete.blocked')), findsOneWidget);
    expect(
      find.text('It has 1 subcategory. Move or delete it first.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('categoryDelete.dismiss')));
    await tester.pumpAndSettle();

    // Vegetables is free: confirm, then it disappears.
    await tester.tap(find.byKey(Key('categoryTile.${w.veg.id}.menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('categoryMenu.delete')));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.text('Delete "Vegetables"? This can\'t be undone.'), findsOne);
    await tester.tap(find.byKey(const Key('categoryDelete.confirm')));
    await tester.runAsync(
      () => settle(
        cubit,
        (s) => s.categories.every((c) => c.id != w.veg.id),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Vegetables'), findsNothing);
    expect(find.text('Category deleted.'), findsOneWidget);
    expect(find.text('Fruit'), findsOneWidget);
    await dispose(tester, w, cubit);
  });

  testWidgets('move sheet places a category under another parent', (
    tester,
  ) async {
    final (w, cubit) = await pumpCategories(tester);
    await tester.tap(find.byKey(Key('categoryTile.$foodId.expand')));
    await tester.pump();
    await tester.tap(find.byKey(Key('categoryTile.${w.fruit.id}.menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('categoryMenu.move')));
    await tester.pumpAndSettle();
    // Fruit itself and its subtree are not offered.
    expect(find.byKey(Key('categoryTree.${w.apple.id}')), findsNothing);
    expect(find.byKey(Key('categoryTree.${w.fruit.id}')), findsNothing);
    // The sheet lists the built-in hierarchy too: scroll to Vegetables.
    final veg = find.byKey(Key('categoryTree.${w.veg.id}'));
    await tester.scrollUntilVisible(
      veg,
      200,
      scrollable: find
          .ancestor(
            of: find.byKey(const Key('categoryTree.none')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(veg);
    await pumpUntil(
      tester,
      () => cubit.state.categories.any(
        (c) => c.id == w.fruit.id && c.parentId == w.veg.id,
      ),
    );
    await pumpUntil(
      tester,
      () => find.text('Category moved.').evaluate().isNotEmpty,
    );
    // Fruit now shows under the expanded Vegetables.
    expect(find.text('Fruit'), findsOneWidget);
    await dispose(tester, w, cubit);
  });

  testWidgets('category form picks a parent from the hierarchy', (
    tester,
  ) async {
    final (w, cubit) = (await tester.runAsync(() async {
      final w = await World.create();
      final cubit = CategoryFormCubit(
        create: CreateCategory(w.repo),
        update: UpdateCategory(w.repo),
        watchCategories: WatchCategories(w.repo),
        initialParentId: w.fruit.id,
      );
      await settle(cubit, (s) => s.categories != null);
      return (w, cubit);
    }))!;
    tester.view
      ..physicalSize = const Size(800, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var done = false;
    await tester.pumpWidget(
      wrap(
        BlocProvider.value(
          value: cubit,
          child: CategoryFormPage(onDone: () => done = true),
        ),
      ),
    );
    expect(find.text('Food / Fruit'), findsOneWidget);
    await tester.tap(find.byKey(const Key('categoryForm.parent')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('categoryTree.${w.apple.id}')));
    await tester.pumpAndSettle();
    expect(find.text('Food / Fruit / Apple'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('categoryForm.name')),
      'Granny Smith',
    );
    await tester.runAsync(cubit.submit);
    await tester.pump();
    expect(done, isTrue);
    final created = (await tester.runAsync(
      () => w.repo.watchCategories().first,
    ))!.firstWhere((c) => c.name == 'Granny Smith');
    expect(created.parentId, w.apple.id);
    await tester.runAsync(cubit.close);
    await tester.runAsync(w.db.close);
  });

  group('transaction form category picker', () {
    Future<(World, TransactionFormBloc)> pumpForm(
      WidgetTester tester, {
      String? transactionId,
      World? world,
      Locale locale = const Locale('en'),
    }) async {
      final (w, bloc) = (await tester.runAsync(() async {
        final w = world ?? await World.create();
        final bloc = w.formBloc()
          ..add(TransactionFormStarted(transactionId: transactionId));
        await settle(bloc, (s) => s.status == TransactionFormStatus.ready);
        return (w, bloc);
      }))!;
      tester.view
        ..physicalSize = const Size(800, 2400)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        wrap(
          BlocProvider.value(
            value: bloc,
            child: TransactionFormPage(onDone: (_) {}),
          ),
          locale: locale,
        ),
      );
      return (w, bloc);
    }

    Future<void> tapCategory(
      WidgetTester tester,
      TransactionFormBloc bloc,
      String id,
    ) async {
      await tester.tap(find.byKey(Key('category.$id')));
      await tester.runAsync(() => settle(bloc, (s) => s.categoryId == id));
      await tester.pump();
    }

    testWidgets('selects nested categories level by level, with back', (
      tester,
    ) async {
      final (w, bloc) = await pumpForm(tester);
      expect(find.byKey(Key('category.$foodId')), findsOneWidget);
      expect(find.byKey(Key('category.${w.fruit.id}')), findsNothing);

      // Food can be chosen directly, and opens its subcategories.
      await tapCategory(tester, bloc, foodId);
      expect(find.byKey(const Key('categoryPicker.path')), findsOneWidget);
      expect(find.byKey(Key('category.${w.fruit.id}')), findsOneWidget);
      expect(find.byKey(Key('category.$transportId')), findsNothing);

      await tapCategory(tester, bloc, w.fruit.id);
      await tapCategory(tester, bloc, w.apple.id);
      expect(find.text('Food / Fruit / Apple'), findsOneWidget);
      // A leaf keeps the current level.
      expect(find.byKey(Key('category.${w.apple.id}')), findsOneWidget);

      await tester.tap(find.byKey(const Key('categoryPicker.back')));
      await tester.runAsync(
        () => settle(bloc, (s) => s.browseCategoryId == foodId),
      );
      await tester.pump();
      expect(find.byKey(Key('category.${w.veg.id}')), findsOneWidget);
      expect(bloc.state.categoryId, w.apple.id, reason: 'back keeps it');

      await tester.tap(find.byKey(const Key('categoryPicker.back')));
      await tester.runAsync(
        () => settle(bloc, (s) => s.browseCategoryId == null),
      );
      await tester.pump();
      expect(find.byKey(Key('category.$transportId')), findsOneWidget);
      await tester.runAsync(bloc.close);
      await tester.runAsync(w.db.close);
    });

    testWidgets('editing keeps the nested category and opens its level', (
      tester,
    ) async {
      final w = (await tester.runAsync(World.create))!;
      final t = (await tester.runAsync(
        () => w.transactions.add(
          NewTransaction(
            walletId: 'wa',
            categoryId: w.apple.id,
            amount: const Money(2500, Currency.tnd),
            type: TransactionType.expense,
            occurredAt: testNow,
          ),
        ),
      ))!;
      final (_, bloc) = await pumpForm(tester, transactionId: t.id, world: w);
      expect(bloc.state.categoryId, w.apple.id);
      expect(bloc.state.browseCategoryId, w.fruit.id);
      expect(find.text('Food / Fruit / Apple'), findsOneWidget);
      expect(find.byKey(Key('category.${w.apple.id}')), findsOneWidget);
      await tester.runAsync(bloc.close);
      await tester.runAsync(w.db.close);
    });

    testWidgets('Arabic layout renders the picker right to left', (
      tester,
    ) async {
      final (w, bloc) = await pumpForm(tester, locale: const Locale('ar'));
      await tapCategory(tester, bloc, foodId);
      final context = tester.element(
        find.byKey(const Key('categoryPicker.back')),
      );
      expect(Directionality.of(context), TextDirection.rtl);
      expect(tester.takeException(), isNull);
      await tester.runAsync(bloc.close);
      await tester.runAsync(w.db.close);
    });
  });
}
