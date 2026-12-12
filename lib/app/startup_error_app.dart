import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:daily_expenses_tracker/app/theme/app_theme.dart';
import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

enum StartupErrorKind { configuration, unexpected }

/// Shown instead of the app when startup fails, so a broken build fails
/// clearly rather than at first use. [details] must be safe to display.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({
    required this.kind,
    this.details = const [],
    super.key,
  });

  final StartupErrorKind kind;
  final List<String> details;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) {
          final l10n = AppLocalizations.of(context);
          final theme = Theme.of(context);
          final isConfig = kind == StartupErrorKind.configuration;
          return Scaffold(
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  Icon(
                    isConfig
                        ? Icons.settings_suggest_outlined
                        : Icons.error_outline,
                    size: 48,
                    color: theme.colorScheme.error,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    isConfig ? l10n.configErrorTitle : l10n.startupErrorTitle,
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  for (final d in details)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Text('• $d'),
                    ),
                  const SizedBox(height: AppSpacing.md),
                  Text(isConfig ? l10n.configErrorHint : l10n.unexpectedError),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
