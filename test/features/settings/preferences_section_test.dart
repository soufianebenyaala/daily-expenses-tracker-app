import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/features/settings/domain/entities/user_preferences.dart';
import 'package:daily_expenses_tracker/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:daily_expenses_tracker/features/settings/presentation/widgets/preferences_section.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';

void main() {
  Future<SettingsCubit> pump(
    WidgetTester tester,
    FakePreferencesRepository repo,
  ) async {
    final cubit = fakeSettingsCubit(repo);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: BlocProvider.value(
          value: cubit,
          child: const Scaffold(body: PreferencesSection()),
        ),
      ),
    );
    await tester.pump();
    return cubit;
  }

  testWidgets('language, theme and first day of week are saved', (
    tester,
  ) async {
    final repo = FakePreferencesRepository();
    final cubit = await pump(tester, repo);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Monday'), findsOneWidget);

    await tester.tap(find.byKey(const Key('settings.language')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('language.AppLanguage.fr')));
    await tester.pumpAndSettle();
    expect(repo.current.language, AppLanguage.fr);
    expect(find.text('Français'), findsOneWidget);

    await tester.tap(find.byKey(const Key('settings.theme')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('theme.ThemePreference.dark')));
    await tester.pumpAndSettle();
    expect(repo.current.theme, ThemePreference.dark);

    await tester.tap(find.byKey(const Key('settings.firstDay')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('firstDay.7')));
    await tester.pumpAndSettle();
    expect(repo.current.firstDayOfWeek, DateTime.sunday);
    expect(find.text('Sunday'), findsOneWidget);
    await tester.runAsync(cubit.close);
  });

  testWidgets('currency change explains that amounts are not converted', (
    tester,
  ) async {
    final repo = FakePreferencesRepository(hasEntries: true);
    final cubit = await pump(tester, repo);

    await tester.tap(find.byKey(const Key('settings.currency')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('currency.EUR')));
    await tester.pumpAndSettle();
    expect(find.textContaining('are not converted'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repo.current.currency, Currency.tnd);

    await tester.tap(find.byKey(const Key('settings.currency')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('currency.EUR')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('currency.confirm')));
    await tester.pumpAndSettle();
    expect(repo.current.currency.code, 'EUR');
    expect(repo.walletCurrency, isNull);

    // Empty wallet: it follows the new currency.
    repo.hasEntries = false;
    await tester.tap(find.byKey(const Key('settings.currency')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('currency.USD')));
    await tester.pumpAndSettle();
    expect(repo.walletCurrency, 'USD');
    expect(find.text('Your wallet now uses USD.'), findsOneWidget);
    await tester.runAsync(cubit.close);
  });
}
