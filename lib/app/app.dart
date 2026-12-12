import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:daily_expenses_tracker/app/theme/app_theme.dart';
import 'package:daily_expenses_tracker/core/config/app_config.dart';
import 'package:daily_expenses_tracker/core/di/injection.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:daily_expenses_tracker/features/settings/domain/entities/user_preferences.dart';
import 'package:daily_expenses_tracker/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:daily_expenses_tracker/features/sync/domain/repositories/sync_controller.dart';
import 'package:daily_expenses_tracker/features/sync/presentation/cubit/sync_cubit.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Root widget: theme, localization and router.
///
/// Language and theme come from the user's profile once signed in (T60);
/// before that they follow the device (English, French or Arabic, with RTL
/// for Arabic).
class ExpensesApp extends StatefulWidget {
  const ExpensesApp({
    this.locale,
    this.themeMode,
    super.key,
  });

  /// Forces a locale or theme (tests). Null = from settings.
  final Locale? locale;
  final ThemeMode? themeMode;

  @override
  State<ExpensesApp> createState() => _ExpensesAppState();
}

class _ExpensesAppState extends State<ExpensesApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Sync when the app returns to the foreground (T57).
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(getIt<SyncController>().syncNow()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: getIt<AuthBloc>()),
        BlocProvider<SettingsCubit>.value(value: getIt<SettingsCubit>()),
        BlocProvider<SyncCubit>(create: (_) => SyncCubit(getIt())),
      ],
      child: BlocBuilder<SettingsCubit, SettingsState>(
        buildWhen: (a, b) =>
            a.fromProfile != b.fromProfile ||
            a.preferences.language != b.preferences.language ||
            a.preferences.theme != b.preferences.theme,
        builder: (context, settings) => _app(settings),
      ),
    );
  }

  Widget _app(SettingsState settings) {
    final p = settings.preferences;
    final locale =
        widget.locale ??
        (settings.fromProfile ? Locale(p.language.name) : null);
    final themeMode =
        widget.themeMode ??
        (settings.fromProfile
            ? switch (p.theme) {
                ThemePreference.light => ThemeMode.light,
                ThemePreference.dark => ThemeMode.dark,
                ThemePreference.system => ThemeMode.system,
              }
            : ThemeMode.system);
    return MaterialApp.router(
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
    );
  }
}
