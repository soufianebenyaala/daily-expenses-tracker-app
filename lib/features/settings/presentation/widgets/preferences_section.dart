import 'dart:async';

import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/widgets/app_card.dart';
import 'package:daily_expenses_tracker/features/settings/domain/entities/user_preferences.dart';
import 'package:daily_expenses_tracker/features/settings/domain/usecases/preferences_usecases.dart';
import 'package:daily_expenses_tracker/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

/// Language names are shown in their own language so anyone can find
/// theirs, whatever the current app language.
String languageName(AppLanguage l) => switch (l) {
  AppLanguage.en => 'English',
  AppLanguage.fr => 'Français',
  AppLanguage.ar => 'العربية',
};

String themeName(AppLocalizations l10n, ThemePreference t) => switch (t) {
  ThemePreference.system => l10n.themeSystem,
  ThemePreference.light => l10n.themeLight,
  ThemePreference.dark => l10n.themeDark,
};

/// Localized weekday name for an ISO weekday (1 = Monday).
String weekdayName(BuildContext context, int isoDay) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  // 2024-01-01 was a Monday.
  return DateFormat.EEEE(locale).format(DateTime(2024, 1, isoDay));
}

/// First day of the week from settings; Monday when settings are not
/// available (for example in isolated widget tests).
int firstDayOfWeekOf(BuildContext context) {
  try {
    return context.read<SettingsCubit>().state.preferences.firstDayOfWeek;
  } on Object {
    return DateTime.monday;
  }
}

/// Currency, language, theme and first day of week (T60).
class PreferencesSection extends StatelessWidget {
  const PreferencesSection({super.key});

  Future<T?> _choose<T>(
    BuildContext context, {
    required String title,
    required List<T> options,
    required T selected,
    required String Function(T) label,
    required String keyPrefix,
  }) => showDialog<T>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(title),
      children: [
        for (final o in options)
          ListTile(
            key: Key('$keyPrefix.$o'),
            title: Text(label(o)),
            trailing: o == selected
                ? Icon(
                    Icons.check,
                    semanticLabel: MaterialLocalizations.of(
                      context,
                    ).selectedRowCountTitle(1),
                  )
                : null,
            selected: o == selected,
            onTap: () => Navigator.of(context).pop(o),
          ),
      ],
    ),
  );

  Future<void> _changeCurrency(BuildContext context, Currency current) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<SettingsCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final code = await _choose<String>(
      context,
      title: l10n.currencyLabel,
      options: supportedCurrencies,
      selected: current.code,
      label: (c) => c,
      keyPrefix: 'currency',
    );
    if (code == null || code == current.code || !context.mounted) return;
    final effect = await cubit.previewCurrencyChange();
    if (effect == null || !context.mounted) return;
    if (effect == CurrencyChangeEffect.walletKeepsCurrency) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.currencyKeepTitle),
          content: Text(l10n.currencyKeepMessage(current.code, code)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const Key('currency.confirm'),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.changeAction),
            ),
          ],
        ),
      );
      if (!(ok ?? false)) return;
    }
    await cubit.setCurrency(Currency.of(code));
    if (effect == CurrencyChangeEffect.walletFollows &&
        !cubit.state.saveFailed) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.currencyWalletChanged(code))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<SettingsCubit, SettingsState>(
      listenWhen: (a, b) => b.saveFailed && !a.saveFailed,
      listener: (context, _) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.settingsSaveFailed))),
      builder: (context, state) {
        final p = state.preferences;
        final cubit = context.read<SettingsCubit>();
        return AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                key: const Key('settings.currency'),
                leading: const Icon(Icons.payments_outlined),
                title: Text(l10n.currencyLabel),
                subtitle: Text(p.currency.code),
                onTap: () => unawaited(_changeCurrency(context, p.currency)),
              ),
              ListTile(
                key: const Key('settings.language'),
                leading: const Icon(Icons.translate),
                title: Text(l10n.languageLabel),
                subtitle: Text(languageName(p.language)),
                onTap: () async {
                  final l = await _choose<AppLanguage>(
                    context,
                    title: l10n.languageLabel,
                    options: AppLanguage.values,
                    selected: p.language,
                    label: languageName,
                    keyPrefix: 'language',
                  );
                  if (l != null) await cubit.setLanguage(l);
                },
              ),
              ListTile(
                key: const Key('settings.theme'),
                leading: const Icon(Icons.brightness_6_outlined),
                title: Text(l10n.themeLabel),
                subtitle: Text(themeName(l10n, p.theme)),
                onTap: () async {
                  final t = await _choose<ThemePreference>(
                    context,
                    title: l10n.themeLabel,
                    options: ThemePreference.values,
                    selected: p.theme,
                    label: (t) => themeName(l10n, t),
                    keyPrefix: 'theme',
                  );
                  if (t != null) await cubit.setTheme(t);
                },
              ),
              ListTile(
                key: const Key('settings.firstDay'),
                leading: const Icon(Icons.calendar_view_week_outlined),
                title: Text(l10n.firstDayOfWeekLabel),
                subtitle: Text(weekdayName(context, p.firstDayOfWeek)),
                onTap: () async {
                  final d = await _choose<int>(
                    context,
                    title: l10n.firstDayOfWeekLabel,
                    options: const [
                      DateTime.monday,
                      DateTime.saturday,
                      DateTime.sunday,
                    ],
                    selected: p.firstDayOfWeek,
                    label: (d) => weekdayName(context, d),
                    keyPrefix: 'firstDay',
                  );
                  if (d != null) await cubit.setFirstDayOfWeek(d);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
