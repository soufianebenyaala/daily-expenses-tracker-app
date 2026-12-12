import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:daily_expenses_tracker/app/theme/app_theme.dart';
import 'package:daily_expenses_tracker/core/config/app_config.dart';
import 'package:daily_expenses_tracker/core/di/injection.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Root widget: theme, localization and router.
///
/// Locale follows the device (English, French or Arabic, with RTL for
/// Arabic); theme follows the system. User overrides arrive with Settings
/// (T60).
class ExpensesApp extends StatelessWidget {
  const ExpensesApp({
    this.locale,
    this.themeMode = ThemeMode.system,
    super.key,
  });

  /// Forces a locale (tests, later the language setting). Null = device.
  final Locale? locale;
  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthBloc>.value(
      value: getIt<AuthBloc>(),
      child: MaterialApp.router(
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        debugShowCheckedModeBanner: !getIt<AppConfig>().isProduction,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        locale: locale,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: getIt<GoRouter>(),
      ),
    );
  }
}
