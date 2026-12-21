import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/month.dart';
import 'package:daily_expenses_tracker/features/budgets/data/repositories/local_budget_repository.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/budget_rules.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/usecases/budget_usecases.dart';
import 'package:daily_expenses_tracker/features/categories/data/repositories/local_category_repository.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_rules.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_tree.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/move_category.dart';
import 'package:daily_expenses_tracker/features/dashboard/data/repositories/local_dashboard_repository.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/category_rollup.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/entities/period_totals.dart';
import 'package:daily_expenses_tracker/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:daily_expenses_tracker/features/statistics/presentation/bloc/statistics_bloc.dart';
import 'package:daily_expenses_tracker/features/transactions/data/repositories/local_transaction_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_database.dart';

Category cat(
  String id, {
  String? parent,
  TransactionType type = TransactionType.expense,
  bool active = true,
}) => Category(
  id: id,
  name: id,
  type: type,
  icon: 'circle',
  color: '#90A4AE',
  isSystem: false,
  isActive: active,
  parentId: parent,
);

/// Food > Fruit > (Apple, Banana); Food > Vegetables > (Potato, Tomato);
/// Salary (income).
List<Category> sample() => [
  cat('Food'),
  cat('Fruit', parent: 'Food'),
  cat('Apple', parent: 'Fruit'),
  cat('Banana', parent: 'Fruit'),
  cat('Vegetables', parent: 'Food'),
  cat('Potato', parent: 'Vegetables'),
  cat('Tomato', parent: 'Vegetables'),
  cat('Salary', type: TransactionType.income),
];

CategoryDraft draft(String name, {String? parent, TransactionType? type}) =>
    CategoryDraft(
      name: name,
      type: type ?? TransactionType.expense,
      icon: 'circle',
      color: '#90A4AE',
      parentId: parent,
    );

Money tnd(int minor) => Money(minor, Currency.tnd);

void main() {
  group('CategoryTree', () {
    final tree = CategoryTree(sample());

    test('builds roots and children in input order', () {
      expect(tree.roots.map((c) => c.id), ['Food', 'Salary']);
      expect(tree.childrenOf('Food').map((c) => c.id), ['Fruit', 'Vegetables']);
      expect(tree.childrenOf('Apple'), isEmpty);
      expect(tree.rootsOf(TransactionType.income).single.id, 'Salary');
    });

    test('ancestors, path, root and depth', () {
      expect(tree.ancestorsOf('Apple').map((c) => c.id), ['Food', 'Fruit']);
      expect(tree.pathOf('Apple').map((c) => c.id), ['Food', 'Fruit', 'Apple']);
      expect(tree.ancestorsOf('Food'), isEmpty);
      expect(tree.rootOf('Tomato')!.id, 'Food');
      expect(tree.depthOf('Potato'), 2);
      expect(tree.pathOf('missing'), isEmpty);
    });

    test('descendants at every depth', () {
      expect(tree.descendantsOf('Food').map((c) => c.id), [
        'Fruit',
        'Apple',
        'Banana',
        'Vegetables',
        'Potato',
        'Tomato',
      ]);
      expect(tree.subtreeIdsOf('Fruit'), {'Fruit', 'Apple', 'Banana'});
      expect(tree.subtreeIdsOf('unknown'), {'unknown'});
      expect(tree.isInSubtree('Banana', 'Food'), isTrue);
      expect(tree.isInSubtree('Food', 'Banana'), isFalse);
    });

    test('a missing parent makes a category a root', () {
      final t = CategoryTree([cat('Orphan', parent: 'gone'), cat('Food')]);
      expect(t.roots.map((c) => c.id), ['Orphan', 'Food']);
      expect(t.parentOf('Orphan'), isNull);
    });

    test('a cycle is broken instead of looping forever', () {
      final t = CategoryTree([
        cat('A', parent: 'B'),
        cat('B', parent: 'A'),
        cat('C', parent: 'C'),
      ]);
      expect(t.roots.map((c) => c.id), ['A', 'C']);
      expect(t.pathOf('B').map((c) => c.id), ['A', 'B']);
      expect(t.descendantsOf('A').map((c) => c.id), ['B']);
    });

    test('flatten gives depth-first rows with depth', () {
      final rows = tree.flatten(type: TransactionType.expense);
      expect(rows.map((r) => '${r.category.id}:${r.depth}'), [
        'Food:0',
        'Fruit:1',
        'Apple:2',
        'Banana:2',
        'Vegetables:1',
        'Potato:2',
        'Tomato:2',
      ]);
      expect(rows.first.hasChildren, isTrue);
      expect(rows[2].hasChildren, isFalse);
    });

    test('valid parents exclude the category and its subtree', () {
      final options = tree
          .validParentsFor(tree['Fruit']!)
          .map((e) => e.category.id);
      expect(options, ['Food', 'Vegetables', 'Potato', 'Tomato']);
    });

    test('subtree totals count every transaction once per ancestor', () {
      final totals = tree.subtreeTotals({
        'Food': 0,
        'Apple': 80,
        'Banana': 70,
        'Potato': 200,
        'Tomato': 150,
      });
      expect(totals['Food'], 500);
      expect(totals['Fruit'], 150);
      expect(totals['Vegetables'], 350);
      expect(totals['Apple'], 80);
      expect(tree.rootTotals({'Apple': 80, 'Tomato': 150, 'Salary': 9}), {
        'Food': 230,
        'Salary': 9,
      });
    });
  });

  group('CategoryRules.validateParent', () {
    final tree = CategoryTree(sample());
    Set<CategoryError> check(
      String? parent, {
      String? id,
      TransactionType? t,
    }) => CategoryRules.validateParent(
      tree: tree,
      type: t ?? TransactionType.expense,
      parentId: parent,
      categoryId: id,
    );

    test('accepts root and nested placements', () {
      expect(check(null), isEmpty);
      expect(check('Apple'), isEmpty);
      expect(check('Vegetables', id: 'Fruit'), isEmpty);
    });

    test('refuses self, descendants, mismatched type and unknown parent', () {
      expect(check('Fruit', id: 'Fruit'), {CategoryError.circularParent});
      expect(check('Apple', id: 'Food'), {CategoryError.circularParent});
      expect(check('Salary'), {CategoryError.parentTypeMismatch});
      expect(check('nope'), {CategoryError.parentNotFound});
    });
  });

  test('CategoryRollup: parents include descendants, levels add up', () {
    final tree = CategoryTree(sample());
    final direct = [
      CategoryAmount(categoryId: 'Food', amount: tnd(20)),
      CategoryAmount(categoryId: 'Apple', amount: tnd(80)),
      CategoryAmount(categoryId: 'Banana', amount: tnd(70)),
      CategoryAmount(categoryId: 'Potato', amount: tnd(200)),
      CategoryAmount(categoryId: 'Tomato', amount: tnd(130)),
    ];
    final top = CategoryRollup.level(direct, tree);
    expect(top.single.categoryId, 'Food');
    expect(top.single.amount, tnd(500));
    expect(top.single.canDrillDown, isTrue);

    final food = CategoryRollup.level(direct, tree, parentId: 'Food');
    expect(food.map((s) => (s.categoryId, s.amount.minor, s.isDirect)), [
      ('Vegetables', 330, false),
      ('Fruit', 150, false),
      ('Food', 20, true),
    ]);
    expect(food.fold<int>(0, (s, e) => s + e.amount.minor), 500);
    final fruit = CategoryRollup.level(direct, tree, parentId: 'Fruit');
    expect(fruit.map((s) => s.amount.minor), [80, 70]);
    expect(fruit.every((s) => !s.canDrillDown), isTrue);
    expect(CategoryRollup.subtreeTotal(direct, tree, 'Vegetables'), 330);
  });

  test('statistics drill down and the dashboard rolls up to parents', () {
    final categories = {for (final c in sample()) c.id: c};
    final direct = [
      CategoryAmount(categoryId: 'Apple', amount: tnd(80)),
      CategoryAmount(categoryId: 'Potato', amount: tnd(200)),
    ];
    final top = StatisticsState(
      month: const Month(2026, 12),
      breakdown: direct,
      categories: categories,
    );
    expect(top.levelBreakdown!.single.amount, tnd(280));
    final food = top.copyWith(focusedCategoryId: () => 'Food');
    expect(food.focusedPath.map((c) => c.id), ['Food']);
    expect(food.levelBreakdown!.map((s) => s.categoryId), [
      'Vegetables',
      'Fruit',
    ]);
    final fruit = food.copyWith(focusedCategoryId: () => 'Fruit');
    expect(fruit.levelBreakdown!.single.categoryId, 'Apple');
    expect(fruit.focusedPath.map((c) => c.id), ['Food', 'Fruit']);

    final dashboard = DashboardState(
      month: const Month(2026, 12),
      spending: direct,
      categories: categories,
    );
    expect(dashboard.spendingByTopCategory.single.categoryId, 'Food');
    expect(dashboard.spendingByTopCategory.single.amount, tnd(280));
  });

  group('LocalCategoryRepository hierarchy', () {
    late AppDatabase db;
    late LocalCategoryRepository repo;
    late LocalTransactionRepository transactions;

    setUp(() async {
      db = openTestDatabase();
      await db.seedSystemCategories();
      await insertWallet(db, id: 'wa', userId: userA);
      final user = SessionUser(userA);
      repo = LocalCategoryRepository(db, user, clock: () => testNow);
      transactions = LocalTransactionRepository(db, user, clock: () => testNow);
    });
    tearDown(() => db.close());

    Future<void> expectErrors(Future<Object?> f, Set<CategoryError> errors) =>
        expectLater(
          f,
          throwsA(
            isA<CategoryFailure>().having((e) => e.errors, 'errors', errors),
          ),
        );

    test('creates root and nested categories, under system and own', () async {
      final root = await repo.create(draft('Home'));
      expect(root.parentId, isNull);
      final fruit = await repo.create(draft('Fruit', parent: foodId));
      final apple = await repo.create(draft('Apple', parent: fruit.id));
      final granny = await repo.create(draft('Granny', parent: apple.id));
      expect(granny.parentId, apple.id);
      final row = await (db.select(
        db.categories,
      )..where((c) => c.id.equals(granny.id))).getSingle();
      expect(row.parentId, apple.id);
      expect(row.syncStatus, SyncStatus.pendingCreate);
      final all = await repo.watchCategories().first;
      final tree = CategoryTree(all);
      expect(tree.pathOf(granny.id).map((c) => c.name), [
        'Food',
        'Fruit',
        'Apple',
        'Granny',
      ]);
    });

    test('income categories support subcategories too', () async {
      final bonus = await repo.create(
        draft('Bonus', parent: salaryId, type: TransactionType.income),
      );
      expect(bonus.parentId, salaryId);
    });

    test('refuses type mismatch, unknown and cross-user parents', () async {
      await expectErrors(
        repo.create(draft('Tips', parent: salaryId)),
        {CategoryError.parentTypeMismatch},
      );
      await expectErrors(
        repo.create(draft('Ghost', parent: 'missing')),
        {CategoryError.parentNotFound},
      );
      final other = LocalCategoryRepository(db, SessionUser(userB));
      final theirs = await other.create(draft('Theirs'));
      await expectErrors(
        repo.create(draft('Mine', parent: theirs.id)),
        {CategoryError.parentNotFound},
      );
    });

    test('names are unique among siblings only', () async {
      final fruit = await repo.create(draft('Fruit', parent: foodId));
      final veg = await repo.create(draft('Vegetables', parent: foodId));
      await repo.create(draft('Other', parent: fruit.id));
      await repo.create(draft('Other', parent: veg.id));
      await expectErrors(
        repo.create(draft(' other ', parent: veg.id)),
        {CategoryError.duplicateName},
      );
      await expectErrors(repo.create(draft('Other')), {
        CategoryError.duplicateName,
      });
    });

    test(
      'moves a category with its subtree; refuses self and cycles',
      () async {
        final fruit = await repo.create(draft('Fruit', parent: foodId));
        final apple = await repo.create(draft('Apple', parent: fruit.id));
        final veg = await repo.create(draft('Vegetables', parent: foodId));
        final move = MoveCategory(repo);

        await expectErrors(
          move(MoveCategoryParams(categoryId: fruit.id, newParentId: fruit.id)),
          {CategoryError.circularParent},
        );
        await expectErrors(
          move(MoveCategoryParams(categoryId: fruit.id, newParentId: apple.id)),
          {CategoryError.circularParent},
        );
        final moved = await move(
          MoveCategoryParams(categoryId: fruit.id, newParentId: veg.id),
        );
        expect(moved.parentId, veg.id);
        expect((await repo.getById(apple.id))!.parentId, fruit.id);
        final top = await move(MoveCategoryParams(categoryId: fruit.id));
        expect(top.parentId, isNull);
        await expectErrors(
          repo.move(
            MoveCategoryParams(categoryId: foodId, newParentId: veg.id),
          ),
          {CategoryError.systemCategoryReadOnly},
        );
      },
    );

    test('deletion is refused while anything depends on it', () async {
      final fruit = await repo.create(draft('Fruit', parent: foodId));
      final apple = await repo.create(draft('Apple', parent: fruit.id));
      var impact = await repo.deletionImpact(fruit.id);
      expect(impact.subcategories, 1);
      await expectErrors(repo.delete(fruit.id), {
        CategoryError.hasSubcategories,
      });

      final t = await transactions.add(
        NewTransaction(
          walletId: 'wa',
          categoryId: apple.id,
          amount: tnd(800),
          type: TransactionType.expense,
          occurredAt: testNow,
        ),
      );
      await expectErrors(repo.delete(apple.id), {
        CategoryError.hasTransactions,
      });

      final budgets = LocalBudgetRepository(db, SessionUser(userA));
      await budgets.saveCategoryBudget(
        CategoryBudgetParams(
          year: 2026,
          month: 12,
          categoryId: apple.id,
          amount: tnd(5000),
        ),
      );
      impact = await repo.deletionImpact(apple.id);
      expect(impact.blockers, {
        CategoryError.hasTransactions,
        CategoryError.hasBudgets,
      });

      // Once nothing depends on it, it can go; history is untouched.
      await transactions.delete(t.id);
      await budgets.deleteCategoryBudget(
        CategoryBudgetParams(year: 2026, month: 12, categoryId: apple.id),
      );
      await repo.delete(apple.id);
      expect(
        (await repo.watchCategories(includeInactive: true).first).map(
          (c) => c.id,
        ),
        isNot(contains(apple.id)),
      );
      expect((await repo.getById(apple.id))!.name, 'Apple');
      final row = await (db.select(
        db.categories,
      )..where((c) => c.id.equals(apple.id))).getSingle();
      expect(row.deletedAt, isNotNull);
      expect(row.syncStatus, SyncStatus.pendingDelete);
      // The soft-deleted transaction still exists and keeps its category.
      final txRow = await (db.select(
        db.transactions,
      )..where((r) => r.id.equals(t.id))).getSingle();
      expect(txRow.categoryId, apple.id);
      // The parent is free now.
      expect((await repo.deletionImpact(fruit.id)).canDelete, isTrue);
    });

    test('filtering by a parent includes all descendants once', () async {
      final fruit = await repo.create(draft('Fruit', parent: foodId));
      final apple = await repo.create(draft('Apple', parent: fruit.id));
      Future<void> spend(String categoryId, int minor) => transactions.add(
        NewTransaction(
          walletId: 'wa',
          categoryId: categoryId,
          amount: tnd(minor),
          type: TransactionType.expense,
          occurredAt: testNow,
        ),
      );
      await spend(foodId, 100);
      await spend(fruit.id, 200);
      await spend(apple.id, 300);
      await spend(transportId, 400);
      Future<List<int>> amounts(String id) async =>
          (await transactions
                  .watchTransactions(TransactionFilter(categoryId: id))
                  .first)
              .map((t) => t.amount.minor)
              .toList()
            ..sort();
      expect(await amounts(foodId), [100, 200, 300]);
      expect(await amounts(fruit.id), [200, 300]);
      expect(await amounts(apple.id), [300]);
    });

    test(
      'category budgets include subcategories without double counting',
      () async {
        final user = SessionUser(userA);
        final budgets = LocalBudgetRepository(db, user, clock: () => testNow);
        final fruit = await repo.create(draft('Fruit', parent: foodId));
        final apple = await repo.create(draft('Apple', parent: fruit.id));
        final veg = await repo.create(draft('Vegetables', parent: foodId));
        Future<void> spend(String categoryId, int minor) => transactions.add(
          NewTransaction(
            walletId: 'wa',
            categoryId: categoryId,
            amount: tnd(minor),
            type: TransactionType.expense,
            occurredAt: DateTime(2026, 12, 5),
          ),
        );
        await spend(foodId, 50);
        await spend(apple.id, 80);
        await spend(fruit.id, 70);
        await spend(veg.id, 350);
        await spend(transportId, 999);
        final save = SaveCategoryBudget(budgets);
        for (final id in [foodId, fruit.id]) {
          await save(
            CategoryBudgetParams(
              year: 2026,
              month: 12,
              categoryId: id,
              amount: tnd(500),
            ),
          );
        }
        await expectLater(
          save(
            CategoryBudgetParams(
              year: 2026,
              month: 12,
              categoryId: salaryId,
              amount: tnd(500),
            ),
          ),
          throwsA(
            isA<BudgetFailure>().having((f) => f.errors, 'errors', {
              BudgetError.categoryInvalid,
            }),
          ),
        );
        final progress = await WatchCategoryBudgets(
          budgets,
          LocalDashboardRepository(db, user),
          repo,
        )(const Month(2026, 12), Currency.tnd).first;
        final byId = {for (final p in progress) p.budget.categoryId: p};
        expect(byId[foodId]!.spent, tnd(550));
        expect(byId[foodId]!.isOver, isTrue);
        expect(byId[fruit.id]!.spent, tnd(150));
        expect(byId[fruit.id]!.category!.name, 'Fruit');
        // The overall monthly budget is unaffected.
        expect(
          await budgets.watchMonthlyBudget(year: 2026, month: 12).first,
          isNull,
        );
      },
    );
  });
}
