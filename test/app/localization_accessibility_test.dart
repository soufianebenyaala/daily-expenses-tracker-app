import 'package:daily_expenses_tracker/app/app.dart';
import 'package:daily_expenses_tracker/app/router/app_routes.dart';
import 'package:daily_expenses_tracker/core/auth/auth_status.dart';
import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/di/injection.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/auth_repository.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/user_data_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/data/repositories/local_transaction_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/test_database.dart';

/// T62-T63: every main screen works in Arabic (RTL), French and English,
/// on a small phone with very large text, without layout errors, and the
/// main actions have screen-reader labels.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await configureDependencies(
      testConfig(),
      supabaseClient: offlineSupabaseClient(),
      overrides: (g) => g
        ..registerSingleton<AuthRepository>(FakeAuthRepository())
        ..registerSingleton<UserDataRepository>(MockUserDataRepository())
        ..registerSingleton<AppDatabase>(db),
    );
    getIt<SessionUser>().id = userA;
  });
  tearDown(resetDependencies);

  Future<void> seed(WidgetTester tester) => tester.runAsync(() async {
    await db.seedSystemCategories();
    await db
        .into(db.wallets)
        .insert(
          WalletsCompanion.insert(
            id: 'wa',
            userId: userA,
            name: 'Cash',
            isDefault: const Value(true),
            createdAt: testNow,
            updatedAt: testNow,
          ),
        );
    final repo = LocalTransactionRepository(db, SessionUser(userA));
    final now = DateTime.now();
    for (final (amount, type, cat) in [
      ('1250.750', TransactionType.income, salaryId),
      ('35.400', TransactionType.expense, foodId),
      ('12.000', TransactionType.expense, transportId),
    ]) {
      await repo.add(
        NewTransaction(
          walletId: 'wa',
          categoryId: cat,
          amount: Money.tryParse(amount, Currency.tnd)!,
          type: type,
          title: 'A very long transaction title that must wrap nicely',
          occurredAt: now,
        ),
      );
    }
  });

  /// Lets drift streams deliver, then renders a few frames.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  /// Drift closes its streams on a short timer; let it run.
  Future<void> unmount(WidgetTester tester) async {
    // Signing out stops the sync status query of the app-wide coordinator.
    getIt<AuthStatusNotifier>().value = AuthStatus.unauthenticated;
    await tester.pumpWidget(const SizedBox());
    // Blocs close asynchronously and each closed query schedules a timer.
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  for (final (locale, scale) in [
    (const Locale('ar'), 2.0),
    (const Locale('fr'), 2.0),
    (const Locale('en'), 1.0),
  ]) {
    testWidgets('main screens in ${locale.languageCode} at ${scale}x text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 720);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await seed(tester);
      getIt<AuthStatusNotifier>().value = AuthStatus.authenticated;

      await tester.pumpWidget(ExpensesApp(locale: locale));
      await settle(tester);
      final nav = find.byType(NavigationBar);
      expect(
        Directionality.of(tester.element(nav)),
        locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      );

      final tabs = find.descendant(
        of: nav,
        matching: find.byType(NavigationDestination),
      );
      for (var i = 0; i < 5; i++) {
        await tester.tap(tabs.at(i));
        await settle(tester);
        expect(tester.takeException(), isNull, reason: 'tab $i');
      }

      // The add form: amount first, keypad usable.
      await tester.tap(find.byType(FloatingActionButton));
      await settle(tester);
      expect(tester.takeException(), isNull, reason: 'transaction form');
      await unmount(tester);
    });
  }

  testWidgets('sign-in and sign-up forms in Arabic at 2x text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    getIt<AuthStatusNotifier>().value = AuthStatus.unauthenticated;
    await tester.pumpWidget(const ExpensesApp(locale: Locale('ar')));
    await settle(tester);
    // Validation messages appear under the fields without breaking layout.
    await tester.ensureVisible(find.byKey(const Key('signIn.submit')));
    await tester.tap(find.byKey(const Key('signIn.submit')));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'sign in');

    getIt<GoRouter>().goNamed(AppRouteNames.signUp);
    await settle(tester);
    expect(tester.takeException(), isNull, reason: 'sign up');
    await unmount(tester);
  });

  testWidgets('main actions are labelled and touch targets are large', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await seed(tester);
    getIt<AuthStatusNotifier>().value = AuthStatus.authenticated;
    await tester.pumpWidget(const ExpensesApp(locale: Locale('en')));
    await settle(tester);

    expect(find.byTooltip('Add transaction'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));

    final tabs = find.descendant(
      of: find.byType(NavigationBar),
      matching: find.byType(NavigationDestination),
    );
    for (var i = 1; i < 5; i++) {
      await tester.tap(tabs.at(i));
      await settle(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }

    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
    await unmount(tester);
  });
}
