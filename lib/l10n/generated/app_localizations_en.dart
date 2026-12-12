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

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get newPassword => 'New password';

  @override
  String get noAccountPrompt => 'No account yet? Create one';

  @override
  String get haveAccountPrompt => 'Already have an account? Sign in';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get sendResetLink => 'Send reset link';

  @override
  String get resetPasswordIntro =>
      'Enter your email and we\'ll send you a link to choose a new password.';

  @override
  String get resetLinkSent =>
      'If an account exists for this email, a reset link is on its way.';

  @override
  String get checkEmailTitle => 'Check your email';

  @override
  String get checkEmailMessage =>
      'We sent you a link to confirm your account. Open it on this phone, then sign in.';

  @override
  String get backToSignIn => 'Back to sign in';

  @override
  String get choosePasswordTitle => 'Choose a new password';

  @override
  String get savePassword => 'Save password';

  @override
  String get passwordUpdated => 'Your password was updated.';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutConfirmTitle => 'Sign out and delete unsynced data?';

  @override
  String get cancel => 'Cancel';

  @override
  String get accountSection => 'Account';

  @override
  String get validationEmail => 'Enter a valid email address.';

  @override
  String get validationPasswordRequired => 'Enter your password.';

  @override
  String get validationPasswordRules =>
      'Use at least 8 characters with a letter and a number.';

  @override
  String get validationPasswordsMatch => 'Passwords do not match.';

  @override
  String get errorInvalidCredentials => 'Email or password is incorrect.';

  @override
  String get errorEmailNotConfirmed =>
      'Please confirm your email first. Check your inbox.';

  @override
  String get errorEmailInUse => 'An account with this email already exists.';

  @override
  String get errorWeakPassword =>
      'This password is too weak. Use at least 8 characters with a letter and a number.';

  @override
  String get errorRateLimited =>
      'Too many attempts. Please wait a moment and try again.';

  @override
  String get errorNetwork =>
      'No connection. Check your internet and try again.';

  @override
  String get errorSessionExpired =>
      'Your session expired. Please sign in again.';

  @override
  String signOutConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count changes have not been synced yet. Signing out deletes them from this device.',
      one: '1 change has not been synced yet. Signing out deletes it from this device.',
    );
    return '$_temp0';
  }

  @override
  String signedInAs(String email) {
    return 'Signed in as $email';
  }

  @override
  String get categories => 'Categories';

  @override
  String get newCategory => 'New category';

  @override
  String get editCategory => 'Edit category';

  @override
  String get categoryName => 'Name';

  @override
  String get categoryIcon => 'Icon';

  @override
  String get categoryColor => 'Colour';

  @override
  String get expense => 'Expense';

  @override
  String get income => 'Income';

  @override
  String get save => 'Save';

  @override
  String get deactivate => 'Deactivate';

  @override
  String get reactivate => 'Reactivate';

  @override
  String get inactiveCategories => 'Inactive';

  @override
  String get defaultCategoryBadge => 'Default';

  @override
  String get categoryDeactivated =>
      'Category deactivated. Past transactions keep it.';

  @override
  String get categoryTypeLocked => 'The type can\'t be changed after creation.';

  @override
  String get errorCategoryNameRequired => 'Enter a name.';

  @override
  String get errorCategoryNameTooLong => 'Use 30 characters or fewer.';

  @override
  String get errorCategoryDuplicate =>
      'You already have an active category with this name.';

  @override
  String get errorCategoryReadOnly => 'Default categories can\'t be changed.';

  @override
  String get noCategories => 'No categories yet.';

  @override
  String get catFood => 'Food';

  @override
  String get catTransport => 'Transport';

  @override
  String get catShopping => 'Shopping';

  @override
  String get catBills => 'Bills';

  @override
  String get catHealth => 'Health';

  @override
  String get catEntertainment => 'Entertainment';

  @override
  String get catEducation => 'Education';

  @override
  String get catOther => 'Other';

  @override
  String get catSalary => 'Salary';

  @override
  String get catFreelance => 'Freelance';

  @override
  String get catGift => 'Gift';

  @override
  String get catOtherIncome => 'Other income';
}
