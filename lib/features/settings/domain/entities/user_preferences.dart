import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:equatable/equatable.dart';

/// App languages (spec: English, French, Arabic with RTL).
enum AppLanguage { en, fr, ar }

enum ThemePreference { system, light, dark }

/// The user's preferences (T60). Stored in the profile, which is the one
/// source of truth: local `profiles` row, synced with `public.profiles`.
class UserPreferences extends Equatable {
  const UserPreferences({
    this.currency = Currency.tnd,
    this.language = AppLanguage.en,
    this.theme = ThemePreference.system,
    this.firstDayOfWeek = DateTime.monday,
  }) : assert(firstDayOfWeek >= 1 && firstDayOfWeek <= 7, 'ISO weekday');

  /// Currency for new wallets and amounts. Changing it never converts
  /// amounts that are already stored (T61).
  final Currency currency;
  final AppLanguage language;
  final ThemePreference theme;

  /// ISO weekday: 1 = Monday ... 7 = Sunday.
  final int firstDayOfWeek;

  UserPreferences copyWith({
    Currency? currency,
    AppLanguage? language,
    ThemePreference? theme,
    int? firstDayOfWeek,
  }) => UserPreferences(
    currency: currency ?? this.currency,
    language: language ?? this.language,
    theme: theme ?? this.theme,
    firstDayOfWeek: firstDayOfWeek ?? this.firstDayOfWeek,
  );

  @override
  List<Object?> get props => [currency, language, theme, firstDayOfWeek];
}

/// Currencies offered in Settings. TND first (spec default).
const supportedCurrencies = <String>[
  'TND',
  'EUR',
  'USD',
  'GBP',
  'MAD',
  'DZD',
  'LYD',
];

/// Start of the week containing [day] (local date, time dropped).
DateTime startOfWeek(DateTime day, int firstDayOfWeek) {
  final date = DateTime(day.year, day.month, day.day);
  final back = (date.weekday - firstDayOfWeek) % 7;
  return DateTime(date.year, date.month, date.day - back);
}
