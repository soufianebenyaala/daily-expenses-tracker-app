import 'package:bloc_test/bloc_test.dart';
import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/errors/failures.dart';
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
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_database.dart';

CategoryDraft draft(
  String name, {
  TransactionType type = TransactionType.expense,
  String icon = 'pets',
  String color = '#81c784',
}) => CategoryDraft(name: name, type: type, icon: icon, color: color);

final listScrollable = find
    .descendant(of: find.byType(ListView), matching: find.byType(Scrollable))
    .first;

Widget wrap(Widget child) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('en'),
  home: child,
);

void main() {
  group('CategoryRules', () {
    test('accepts a valid draft', () {
      expect(CategoryRules.validate(draft('Pets')), isEmpty);
    });

    test('rejects empty, too long, unknown icon and bad colour', () {
      expect(CategoryRules.validate(draft('   ')), {
        CategoryError.nameRequired,
      });
      expect(CategoryRules.validate(draft('x' * 31)), {
        CategoryError.nameTooLong,
      });
      expect(CategoryRules.validate(draft('A', icon: 'nope')), {
        CategoryError.invalidIcon,
      });
      expect(CategoryRules.validate(draft('A', color: 'red')), {
        CategoryError.invalidColor,
      });
    });

    test('name key ignores case and extra spaces', () {
      expect(CategoryRules.normalizeName('  My   Pets '), 'My Pets');
      expect(
        CategoryRules.nameKey('My  PETS'),
        CategoryRules.nameKey('my pets'),
      );
    });

    test('create use case validates before touching the repository', () {
      final db = openTestDatabase();
      addTearDown(db.close);
      final create = CreateCategory(
        LocalCategoryRepository(db, SessionUser(userA)),
      );
      expect(() => create(draft('')), throwsA(isA<CategoryFailure>()));
    });
  });

  group('LocalCategoryRepository', () {
    late AppDatabase db;
    late SessionUser user;
    late LocalCategoryRepository repo;

    setUp(() async {
      db = openTestDatabase();
      await db.seedSystemCategories();
      user = SessionUser(userA);
      repo = LocalCategoryRepository(db, user, clock: () => testNow);
    });
    tearDown(() => db.close());

    Future<CategoryRow> row(String id) =>
        (db.select(db.categories)..where((c) => c.id.equals(id))).getSingle();

    test('creates a normalized custom category pending sync', () async {
      final c = await repo.create(draft('  My   Pets '));
      expect(c.name, 'My Pets');
      expect(c.isSystem, isFalse);
      expect(c.color, '#81C784');
      final r = await row(c.id);
      expect(r.userId, userA);
      expect(r.syncStatus, SyncStatus.pendingCreate);
    });

    test('rejects duplicates of system and own active names', () async {
      expect(
        () => repo.create(draft('food')),
        throwsA(
          isA<CategoryFailure>().having(
            (f) => f.errors,
            'errors',
            {CategoryError.duplicateName},
          ),
        ),
      );
      await repo.create(draft('Pets'));
      expect(() => repo.create(draft('PETS')), throwsA(isA<CategoryFailure>()));
    });

    test('same name is allowed for the other type', () async {
      final c = await repo.create(draft('Food', type: TransactionType.income));
      expect(c.type, TransactionType.income);
    });

    test('updates name, icon and colour but never the type', () async {
      final c = await repo.create(draft('Pets'));
      final updated = await repo.update(
        c.id,
        draft('Animals', icon: 'savings', color: '#ffd54f'),
      );
      expect(updated.name, 'Animals');
      expect(updated.icon, 'savings');
      expect(
        () => repo.update(c.id, draft('Animals', type: TransactionType.income)),
        throwsA(
          isA<CategoryFailure>().having(
            (f) => f.errors,
            'errors',
            {CategoryError.typeChangeNotAllowed},
          ),
        ),
      );
    });

    test('system categories are read-only', () async {
      expect(
        () => repo.update(foodId, draft('Meals')),
        throwsA(isA<CategoryFailure>()),
      );
      expect(
        () => repo.setActive(foodId, active: false),
        throwsA(isA<CategoryFailure>()),
      );
    });

    test('deactivate hides it from pickers, keeps the row', () async {
      final c = await repo.create(draft('Pets'));
      await repo.setActive(c.id, active: false);
      final active = await repo.watchCategories().first;
      expect(active.map((e) => e.id), isNot(contains(c.id)));
      final all = await repo.watchCategories(includeInactive: true).first;
      expect(all.firstWhere((e) => e.id == c.id).isActive, isFalse);
      // The name is free again while the old one is inactive.
      final replacement = await repo.create(draft('Pets'));
      // Reactivating the old one would clash now.
      expect(
        () => repo.setActive(c.id, active: true),
        throwsA(isA<CategoryFailure>()),
      );
      await repo.setActive(replacement.id, active: false);
      final back = await repo.setActive(c.id, active: true);
      expect(back.isActive, isTrue);
    });

    test("another user's category is invisible and not editable", () async {
      final c = await repo.create(draft('Pets'));
      user.id = userB;
      expect(await repo.getById(c.id), isNull);
      expect(
        () => repo.setActive(c.id, active: false),
        throwsA(isA<NotFoundFailure>()),
      );
      expect(await repo.create(draft('Pets')), isA<Category>());
    });
  });

  group('cubits', () {
    late AppDatabase db;
    late LocalCategoryRepository repo;

    setUp(() async {
      db = openTestDatabase();
      await db.seedSystemCategories();
      repo = LocalCategoryRepository(db, SessionUser(userA));
    });
    tearDown(() => db.close());

    CategoryFormCubit form({Category? existing}) => CategoryFormCubit(
      create: CreateCategory(repo),
      update: UpdateCategory(repo),
      existing: existing,
    );

    blocTest<CategoryFormCubit, CategoryFormState>(
      'submit with an empty name only reveals errors',
      build: form,
      act: (c) => c.submit(),
      expect: () => [
        isA<CategoryFormState>()
            .having((s) => s.showErrors, 'showErrors', isTrue)
            .having((s) => s.errors, 'errors', {CategoryError.nameRequired}),
      ],
    );

    blocTest<CategoryFormCubit, CategoryFormState>(
      'duplicate name from the repository is shown on the form',
      build: form,
      act: (c) async {
        c.nameChanged('Transport');
        await c.submit();
      },
      skip: 1,
      expect: () => [
        isA<CategoryFormState>().having(
          (s) => s.status,
          'status',
          CategoryFormStatus.submitting,
        ),
        isA<CategoryFormState>()
            .having((s) => s.status, 'status', CategoryFormStatus.editing)
            .having((s) => s.errors, 'errors', {CategoryError.duplicateName}),
      ],
    );

    test('editing keeps the type fixed', () async {
      final c = await repo.create(draft('Pets'));
      final cubit = form(existing: c)..typeChanged(TransactionType.income);
      expect(cubit.state.draft.type, TransactionType.expense);
      await cubit.close();
    });

    test('categories cubit lists active and inactive per type', () async {
      final c = await repo.create(draft('Pets'));
      await repo.setActive(c.id, active: false);
      final cubit = CategoriesCubit(
        WatchCategories(repo),
        SetCategoryActive(repo),
        move: MoveCategory(repo),
        impact: GetCategoryDeletionImpact(repo),
        delete: DeleteCategory(repo),
      );
      await cubit.stream.firstWhere((s) => s.status == CategoriesStatus.ready);
      expect(
        cubit.state.active(TransactionType.expense),
        hasLength(systemExpenseCount),
      );
      expect(cubit.state.active(TransactionType.income), hasLength(4));
      expect(cubit.state.inactive(TransactionType.expense).single.id, c.id);
      await cubit.setActive(
        cubit.state.active(TransactionType.expense).first,
        active: false,
      );
      expect(cubit.state.actionError, CategoryError.systemCategoryReadOnly);
      await cubit.close();
    });
  });

  group('screens', () {
    testWidgets('form shows validation and saves a new category', (
      tester,
    ) async {
      final db = openTestDatabase();
      final repo = LocalCategoryRepository(db, SessionUser(userA));
      await tester.runAsync(db.seedSystemCategories);
      var done = false;
      final cubit = CategoryFormCubit(
        create: CreateCategory(repo),
        update: UpdateCategory(repo),
      );
      await tester.pumpWidget(
        wrap(
          BlocProvider.value(
            value: cubit,
            child: CategoryFormPage(onDone: () => done = true),
          ),
        ),
      );
      final save = find.byKey(const Key('categoryForm.save'));
      await tester.scrollUntilVisible(save, 300, scrollable: listScrollable);
      await tester.tap(save);
      await tester.pump();
      final error = find.text('Enter a name.');
      await tester.scrollUntilVisible(error, -300, scrollable: listScrollable);
      expect(error, findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('categoryForm.name')),
        'Pets',
      );
      await tester.runAsync(cubit.submit);
      await tester.pump();
      expect(done, isTrue);
      final all = await tester.runAsync(
        () => repo.watchCategories(includeInactive: true).first,
      );
      expect(all!.map((c) => c.name), contains('Pets'));
      await tester.runAsync(cubit.close);
      await tester.runAsync(db.close);
    });

    testWidgets('list shows default badge and inactive section', (
      tester,
    ) async {
      final db = openTestDatabase();
      final repo = LocalCategoryRepository(db, SessionUser(userA));
      await tester.runAsync(() async {
        await db.seedSystemCategories();
        final c = await repo.create(draft('Pets'));
        await repo.setActive(c.id, active: false);
      });
      final cubit = CategoriesCubit(
        WatchCategories(repo),
        SetCategoryActive(repo),
        move: MoveCategory(repo),
        impact: GetCategoryDeletionImpact(repo),
        delete: DeleteCategory(repo),
      );
      await tester.runAsync(
        () => cubit.stream.firstWhere(
          (s) => s.status == CategoriesStatus.ready,
        ),
      );
      TransactionType? created;
      await tester.pumpWidget(
        wrap(
          BlocProvider.value(
            value: cubit,
            child: CategoriesPage(
              onCreate: (t) => created = t,
              onEdit: (_) {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Food'), findsOneWidget);
      expect(find.text('Default'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('Pets'),
        200,
        scrollable: listScrollable,
      );
      expect(find.text('Inactive'), findsOneWidget);
      expect(find.text('Reactivate'), findsOneWidget);
      await tester.tap(find.byKey(const Key('categories.add')));
      expect(created, TransactionType.expense);
      await tester.runAsync(cubit.close);
      await tester.runAsync(db.close);
    });
  });
}
