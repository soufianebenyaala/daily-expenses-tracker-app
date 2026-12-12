import 'package:daily_expenses_tracker/app/app.dart';
import 'package:daily_expenses_tracker/core/auth/auth_status.dart';
import 'package:daily_expenses_tracker/core/config/app_config.dart';
import 'package:daily_expenses_tracker/core/di/injection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

AppConfig testConfig() => AppConfig.fromValues(
  environment: 'development',
  supabaseUrl: 'https://abc.supabase.co',
  supabasePublishableKey: 'sb_publishable_abc',
);

void main() {
  setUp(() => configureDependencies(testConfig()));
  tearDown(resetDependencies);

  testWidgets('signed-out users land on the sign-in screen', (tester) async {
    await tester.pumpWidget(const ExpensesApp(locale: Locale('en')));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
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
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Add transaction'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    // Back returns to the shell.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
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
    expect(find.text('Sign in'), findsOneWidget);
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

  testWidgets('dark theme builds', (tester) async {
    await tester.pumpWidget(
      const ExpensesApp(locale: Locale('en'), themeMode: ThemeMode.dark),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.text('Sign in').first);
    expect(Theme.of(context).brightness, Brightness.dark);
  });
}
