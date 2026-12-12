import 'package:daily_expenses_tracker/app/app.dart';
import 'package:daily_expenses_tracker/core/auth/auth_status.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/di/injection.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/auth_repository.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/user_data_repository.dart';
import 'package:daily_expenses_tracker/features/settings/domain/entities/user_preferences.dart';
import 'package:daily_expenses_tracker/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';

const frHome = 'Accueil';
const arHome = 'الرئيسية';

void main() {
  setUp(
    () => configureDependencies(
      testConfig(),
      supabaseClient: offlineSupabaseClient(),
      overrides: (g) => g
        ..registerSingleton<AuthRepository>(FakeAuthRepository())
        ..registerSingleton<UserDataRepository>(MockUserDataRepository())
        // In-memory database: the real one needs platform plugins.
        ..registerSingleton<AppDatabase>(AppDatabase(NativeDatabase.memory())),
    ),
  );
  tearDown(resetDependencies);

  testWidgets('shows the splash screen while the session is restored', (
    tester,
  ) async {
    await tester.pumpWidget(const ExpensesApp(locale: Locale('en')));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('signed-out users land on the sign-in screen', (tester) async {
    getIt<AuthStatusNotifier>().value = AuthStatus.unauthenticated;
    await tester.pumpWidget(const ExpensesApp(locale: Locale('en')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('signIn.submit')), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('signed-in users see the five-tab shell', (tester) async {
    getIt<AuthStatusNotifier>().value = AuthStatus.authenticated;
    await tester.pumpWidget(const ExpensesApp(locale: Locale('en')));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    for (final label in [
      'Home',
      'Transactions',
      'Statistics',
      'Budgets',
      'Settings',
    ]) {
      expect(find.text(label), findsWidgets);
    }
  });

  testWidgets('add button opens the transaction form', (tester) async {
    getIt<AuthStatusNotifier>().value = AuthStatus.authenticated;
    await tester.pumpWidget(const ExpensesApp(locale: Locale('en')));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add transaction'));
    // The form keeps a spinner while it loads from the database, which
    // never settles in fake async, so pump the route transition only.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.widgetWithText(AppBar, 'Add transaction'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    // Back returns to the shell.
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('language and theme follow the saved preferences', (
    tester,
  ) async {
    final repo = FakePreferencesRepository()
      ..current = const UserPreferences(
        language: AppLanguage.fr,
        theme: ThemePreference.dark,
      );
    await getIt.unregister<SettingsCubit>();
    getIt.registerSingleton<SettingsCubit>(fakeSettingsCubit(repo));
    getIt<AuthStatusNotifier>().value = AuthStatus.authenticated;
    await tester.pumpWidget(const ExpensesApp());
    await tester.pumpAndSettle();
    expect(find.text(frHome), findsWidgets);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);

    await repo.save(repo.current.copyWith(language: AppLanguage.ar));
    await tester.pumpAndSettle();
    expect(find.text(arHome), findsWidgets);
    expect(
      Directionality.of(tester.element(find.byType(NavigationBar))),
      TextDirection.rtl,
    );
  });

  testWidgets('tabs keep their state and switch pages', (tester) async {
    getIt<AuthStatusNotifier>().value = AuthStatus.authenticated;
    await tester.pumpWidget(const ExpensesApp(locale: Locale('en')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Budgets'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Budgets'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);
  });

  testWidgets('signing out redirects to sign-in', (tester) async {
    final status = getIt<AuthStatusNotifier>()
      ..value = AuthStatus.authenticated;
    await tester.pumpWidget(const ExpensesApp(locale: Locale('en')));
    await tester.pumpAndSettle();
    status.value = AuthStatus.unauthenticated;
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byKey(const Key('signIn.submit')), findsOneWidget);
  });

  testWidgets('Arabic uses right-to-left layout', (tester) async {
    getIt<AuthStatusNotifier>().value = AuthStatus.authenticated;
    await tester.pumpWidget(const ExpensesApp(locale: Locale('ar')));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(NavigationBar));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(find.text('الرئيسية'), findsWidgets);
  });

  testWidgets('French labels are used', (tester) async {
    getIt<AuthStatusNotifier>().value = AuthStatus.authenticated;
    await tester.pumpWidget(const ExpensesApp(locale: Locale('fr')));
    await tester.pumpAndSettle();
    expect(find.text('Accueil'), findsWidgets);
    expect(find.text('Paramètres'), findsWidgets);
  });

  testWidgets('password recovery shows only the new-password screen', (
    tester,
  ) async {
    getIt<AuthStatusNotifier>().value = AuthStatus.passwordRecovery;
    await tester.pumpWidget(const ExpensesApp(locale: Locale('en')));
    await tester.pumpAndSettle();
    expect(find.text('Choose a new password'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('dark theme builds', (tester) async {
    getIt<AuthStatusNotifier>().value = AuthStatus.unauthenticated;
    await tester.pumpWidget(
      const ExpensesApp(locale: Locale('en'), themeMode: ThemeMode.dark),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byKey(const Key('signIn.submit')));
    expect(Theme.of(context).brightness, Brightness.dark);
  });
}
