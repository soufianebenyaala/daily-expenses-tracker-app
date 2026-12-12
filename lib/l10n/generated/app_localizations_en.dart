// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Daily Expenses';

  @override
  String get tabHome => 'Home';

  @override
  String get tabTransactions => 'Transactions';

  @override
  String get tabStatistics => 'Statistics';

  @override
  String get tabBudgets => 'Budgets';

  @override
  String get tabSettings => 'Settings';

  @override
  String get addTransaction => 'Add transaction';

  @override
  String get editTransaction => 'Edit transaction';

  @override
  String get signIn => 'Sign in';

  @override
  String get signUp => 'Create account';

  @override
  String get resetPassword => 'Reset password';

  @override
  String get loading => 'Loading…';

  @override
  String get retry => 'Try again';

  @override
  String get comingSoonTitle => 'Coming soon';

  @override
  String get comingSoonMessage => 'This screen is not built yet.';

  @override
  String get startupErrorTitle => 'The app could not start';

  @override
  String get configErrorTitle => 'App configuration error';

  @override
  String get configErrorHint =>
      'Run the app with --dart-define-from-file=env/dev.json. See env/README.md.';

  @override
  String get unexpectedError => 'Something went wrong. Please try again.';

  @override
  String get back => 'Back';
}
