import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('fr'),
  ];

  /// appTitle
  ///
  /// In en, this message translates to:
  /// **'Daily Expenses'**
  String get appTitle;

  /// tabHome
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// tabTransactions
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get tabTransactions;

  /// tabStatistics
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get tabStatistics;

  /// tabBudgets
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get tabBudgets;

  /// tabSettings
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tabSettings;

  /// addTransaction
  ///
  /// In en, this message translates to:
  /// **'Add transaction'**
  String get addTransaction;

  /// editTransaction
  ///
  /// In en, this message translates to:
  /// **'Edit transaction'**
  String get editTransaction;

  /// signIn
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// signUp
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get signUp;

  /// resetPassword
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPassword;

  /// loading
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// retry
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// comingSoonTitle
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoonTitle;

  /// comingSoonMessage
  ///
  /// In en, this message translates to:
  /// **'This screen is not built yet.'**
  String get comingSoonMessage;

  /// startupErrorTitle
  ///
  /// In en, this message translates to:
  /// **'The app could not start'**
  String get startupErrorTitle;

  /// configErrorTitle
  ///
  /// In en, this message translates to:
  /// **'App configuration error'**
  String get configErrorTitle;

  /// configErrorHint
  ///
  /// In en, this message translates to:
  /// **'Run the app with --dart-define-from-file=env/dev.json. See env/README.md.'**
  String get configErrorHint;

  /// unexpectedError
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get unexpectedError;

  /// back
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// email
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// password
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// confirmPassword
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// newPassword
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// noAccountPrompt
  ///
  /// In en, this message translates to:
  /// **'No account yet? Create one'**
  String get noAccountPrompt;

  /// haveAccountPrompt
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get haveAccountPrompt;

  /// forgotPassword
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// sendResetLink
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get sendResetLink;

  /// resetPasswordIntro
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we\'ll send you a link to choose a new password.'**
  String get resetPasswordIntro;

  /// resetLinkSent
  ///
  /// In en, this message translates to:
  /// **'If an account exists for this email, a reset link is on its way.'**
  String get resetLinkSent;

  /// checkEmailTitle
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get checkEmailTitle;

  /// checkEmailMessage
  ///
  /// In en, this message translates to:
  /// **'We sent you a link to confirm your account. Open it on this phone, then sign in.'**
  String get checkEmailMessage;

  /// backToSignIn
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get backToSignIn;

  /// choosePasswordTitle
  ///
  /// In en, this message translates to:
  /// **'Choose a new password'**
  String get choosePasswordTitle;

  /// savePassword
  ///
  /// In en, this message translates to:
  /// **'Save password'**
  String get savePassword;

  /// passwordUpdated
  ///
  /// In en, this message translates to:
  /// **'Your password was updated.'**
  String get passwordUpdated;

  /// signOut
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// signOutConfirmTitle
  ///
  /// In en, this message translates to:
  /// **'Sign out and delete unsynced data?'**
  String get signOutConfirmTitle;

  /// cancel
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// accountSection
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountSection;

  /// validationEmail
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get validationEmail;

  /// validationPasswordRequired
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get validationPasswordRequired;

  /// validationPasswordRules
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters with a letter and a number.'**
  String get validationPasswordRules;

  /// validationPasswordsMatch
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get validationPasswordsMatch;

  /// errorInvalidCredentials
  ///
  /// In en, this message translates to:
  /// **'Email or password is incorrect.'**
  String get errorInvalidCredentials;

  /// errorEmailNotConfirmed
  ///
  /// In en, this message translates to:
  /// **'Please confirm your email first. Check your inbox.'**
  String get errorEmailNotConfirmed;

  /// errorEmailInUse
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists.'**
  String get errorEmailInUse;

  /// errorWeakPassword
  ///
  /// In en, this message translates to:
  /// **'This password is too weak. Use at least 8 characters with a letter and a number.'**
  String get errorWeakPassword;

  /// errorRateLimited
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a moment and try again.'**
  String get errorRateLimited;

  /// errorNetwork
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again.'**
  String get errorNetwork;

  /// errorSessionExpired
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Please sign in again.'**
  String get errorSessionExpired;

  /// Warning before sign-out
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change has not been synced yet. Signing out deletes it from this device.} other{{count} changes have not been synced yet. Signing out deletes them from this device.}}'**
  String signOutConfirmMessage(int count);

  /// Account email
  ///
  /// In en, this message translates to:
  /// **'Signed in as {email}'**
  String signedInAs(String email);

  /// categories
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// newCategory
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get newCategory;

  /// editCategory
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get editCategory;

  /// categoryName
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get categoryName;

  /// categoryIcon
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get categoryIcon;

  /// categoryColor
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get categoryColor;

  /// expense
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get expense;

  /// income
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get income;

  /// save
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// deactivate
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get deactivate;

  /// reactivate
  ///
  /// In en, this message translates to:
  /// **'Reactivate'**
  String get reactivate;

  /// inactiveCategories
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get inactiveCategories;

  /// defaultCategoryBadge
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get defaultCategoryBadge;

  /// categoryDeactivated
  ///
  /// In en, this message translates to:
  /// **'Category deactivated. Past transactions keep it.'**
  String get categoryDeactivated;

  /// categoryTypeLocked
  ///
  /// In en, this message translates to:
  /// **'The type can\'t be changed after creation.'**
  String get categoryTypeLocked;

  /// errorCategoryNameRequired
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get errorCategoryNameRequired;

  /// errorCategoryNameTooLong
  ///
  /// In en, this message translates to:
  /// **'Use 30 characters or fewer.'**
  String get errorCategoryNameTooLong;

  /// errorCategoryDuplicate
  ///
  /// In en, this message translates to:
  /// **'You already have an active category with this name.'**
  String get errorCategoryDuplicate;

  /// errorCategoryReadOnly
  ///
  /// In en, this message translates to:
  /// **'Default categories can\'t be changed.'**
  String get errorCategoryReadOnly;

  /// noCategories
  ///
  /// In en, this message translates to:
  /// **'No categories yet.'**
  String get noCategories;

  /// catFood
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get catFood;

  /// catTransport
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get catTransport;

  /// catShopping
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get catShopping;

  /// catBills
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get catBills;

  /// catHealth
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get catHealth;

  /// catEntertainment
  ///
  /// In en, this message translates to:
  /// **'Entertainment'**
  String get catEntertainment;

  /// catEducation
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get catEducation;

  /// catOther
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get catOther;

  /// catSalary
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get catSalary;

  /// catFreelance
  ///
  /// In en, this message translates to:
  /// **'Freelance'**
  String get catFreelance;

  /// catGift
  ///
  /// In en, this message translates to:
  /// **'Gift'**
  String get catGift;

  /// catOtherIncome
  ///
  /// In en, this message translates to:
  /// **'Other income'**
  String get catOtherIncome;

  /// transactionAmount
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get transactionAmount;

  /// transactionCategory
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get transactionCategory;

  /// transactionWallet
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get transactionWallet;

  /// transactionTitle
  ///
  /// In en, this message translates to:
  /// **'Title (optional)'**
  String get transactionTitle;

  /// transactionNotes
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get transactionNotes;

  /// transactionDate
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get transactionDate;

  /// transactionTime
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get transactionTime;

  /// delete
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// deleteTransactionTitle
  ///
  /// In en, this message translates to:
  /// **'Delete this transaction?'**
  String get deleteTransactionTitle;

  /// deleteTransactionMessage
  ///
  /// In en, this message translates to:
  /// **'It will be removed from your history, totals and budgets.'**
  String get deleteTransactionMessage;

  /// transactionDeleted
  ///
  /// In en, this message translates to:
  /// **'Transaction deleted'**
  String get transactionDeleted;

  /// transactionSaved
  ///
  /// In en, this message translates to:
  /// **'Transaction saved'**
  String get transactionSaved;

  /// errorAmountRequired
  ///
  /// In en, this message translates to:
  /// **'Enter an amount.'**
  String get errorAmountRequired;

  /// errorAmountPositive
  ///
  /// In en, this message translates to:
  /// **'The amount must be greater than zero.'**
  String get errorAmountPositive;

  /// errorAmountTooLarge
  ///
  /// In en, this message translates to:
  /// **'This amount is too large.'**
  String get errorAmountTooLarge;

  /// errorCategoryRequired
  ///
  /// In en, this message translates to:
  /// **'Choose a category.'**
  String get errorCategoryRequired;

  /// errorCategoryTypeMismatch
  ///
  /// In en, this message translates to:
  /// **'This category doesn\'t match the transaction type.'**
  String get errorCategoryTypeMismatch;

  /// errorCategoryInactive
  ///
  /// In en, this message translates to:
  /// **'This category is inactive. Choose another one.'**
  String get errorCategoryInactive;

  /// errorCurrencyMismatch
  ///
  /// In en, this message translates to:
  /// **'The currency must match the wallet\'s currency.'**
  String get errorCurrencyMismatch;

  /// errorWalletRequired
  ///
  /// In en, this message translates to:
  /// **'No wallet found. Sign out and sign in again to restore it.'**
  String get errorWalletRequired;

  /// errorTitleTooLong
  ///
  /// In en, this message translates to:
  /// **'Use 100 characters or fewer.'**
  String get errorTitleTooLong;

  /// errorNotesTooLong
  ///
  /// In en, this message translates to:
  /// **'Use 500 characters or fewer.'**
  String get errorNotesTooLong;

  /// errorTransactionNotFound
  ///
  /// In en, this message translates to:
  /// **'This transaction no longer exists.'**
  String get errorTransactionNotFound;

  /// searchTransactions
  ///
  /// In en, this message translates to:
  /// **'Search title or notes'**
  String get searchTransactions;

  /// filters
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// clearFilters
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// allTypes
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allTypes;

  /// allCategories
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get allCategories;

  /// dateRange
  ///
  /// In en, this message translates to:
  /// **'Date range'**
  String get dateRange;

  /// anyDate
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get anyDate;

  /// apply
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// noTransactions
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get noTransactions;

  /// noTransactionsHint
  ///
  /// In en, this message translates to:
  /// **'Tap + to add your first expense or income.'**
  String get noTransactionsHint;

  /// noMatchingTransactions
  ///
  /// In en, this message translates to:
  /// **'No transactions match these filters.'**
  String get noMatchingTransactions;

  /// today
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// yesterday
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// keypadBackspace
  ///
  /// In en, this message translates to:
  /// **'Delete last digit'**
  String get keypadBackspace;

  /// keypadDecimal
  ///
  /// In en, this message translates to:
  /// **'Decimal separator'**
  String get keypadDecimal;

  /// dateRangeValue
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String dateRangeValue(String start, String end);

  /// balance
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balance;

  /// monthIncome
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get monthIncome;

  /// monthExpenses
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get monthExpenses;

  /// netCashFlow
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get netCashFlow;

  /// monthlyBudget
  ///
  /// In en, this message translates to:
  /// **'Monthly budget'**
  String get monthlyBudget;

  /// noBudget
  ///
  /// In en, this message translates to:
  /// **'No budget set for this month.'**
  String get noBudget;

  /// setBudget
  ///
  /// In en, this message translates to:
  /// **'Set a budget'**
  String get setBudget;

  /// spendingByCategory
  ///
  /// In en, this message translates to:
  /// **'Spending by category'**
  String get spendingByCategory;

  /// noSpending
  ///
  /// In en, this message translates to:
  /// **'No expenses this month.'**
  String get noSpending;

  /// recentTransactions
  ///
  /// In en, this message translates to:
  /// **'Recent transactions'**
  String get recentTransactions;

  /// seeAll
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// noTransactionsThisMonth
  ///
  /// In en, this message translates to:
  /// **'No transactions this month.'**
  String get noTransactionsThisMonth;

  /// previousMonth
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previousMonth;

  /// nextMonth
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// noWalletTitle
  ///
  /// In en, this message translates to:
  /// **'No wallet yet'**
  String get noWalletTitle;

  /// noWalletMessage
  ///
  /// In en, this message translates to:
  /// **'Sign out and sign in again to restore your Cash wallet.'**
  String get noWalletMessage;

  /// budgetRemaining
  ///
  /// In en, this message translates to:
  /// **'{amount} left of {limit}'**
  String budgetRemaining(String amount, String limit);

  /// budgetOver
  ///
  /// In en, this message translates to:
  /// **'{amount} over budget'**
  String budgetOver(String amount);

  /// budgetUsedPercent
  ///
  /// In en, this message translates to:
  /// **'{percent}% used'**
  String budgetUsedPercent(String percent);

  /// budgetSpent
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get budgetSpent;

  /// budgetRemainingLabel
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get budgetRemainingLabel;

  /// budgetLimit
  ///
  /// In en, this message translates to:
  /// **'Limit'**
  String get budgetLimit;

  /// overBudgetBy
  ///
  /// In en, this message translates to:
  /// **'Over budget by'**
  String get overBudgetBy;

  /// editBudget
  ///
  /// In en, this message translates to:
  /// **'Edit budget'**
  String get editBudget;

  /// removeBudget
  ///
  /// In en, this message translates to:
  /// **'Remove budget'**
  String get removeBudget;

  /// remove
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// budgetAmountLabel
  ///
  /// In en, this message translates to:
  /// **'Monthly spending limit'**
  String get budgetAmountLabel;

  /// noBudgetTitle
  ///
  /// In en, this message translates to:
  /// **'No budget for this month'**
  String get noBudgetTitle;

  /// noBudgetMessage
  ///
  /// In en, this message translates to:
  /// **'Set a spending limit to see how much is left. Only expenses count.'**
  String get noBudgetMessage;

  /// budgetSaved
  ///
  /// In en, this message translates to:
  /// **'Budget saved'**
  String get budgetSaved;

  /// budgetRemoved
  ///
  /// In en, this message translates to:
  /// **'Budget removed'**
  String get budgetRemoved;

  /// removeBudgetMessage
  ///
  /// In en, this message translates to:
  /// **'Your expenses are kept. Only the limit is removed.'**
  String get removeBudgetMessage;

  /// budgetForMonth
  ///
  /// In en, this message translates to:
  /// **'Budget for {month}'**
  String budgetForMonth(String month);

  /// spentThisMonth
  ///
  /// In en, this message translates to:
  /// **'Spent this month: {amount}'**
  String spentThisMonth(String amount);

  /// statsCategoryDistribution
  ///
  /// In en, this message translates to:
  /// **'Spending by category'**
  String get statsCategoryDistribution;

  /// statsIncomeVsExpenses
  ///
  /// In en, this message translates to:
  /// **'Income vs expenses'**
  String get statsIncomeVsExpenses;

  /// statsDaily
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get statsDaily;

  /// statsMonthly
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get statsMonthly;

  /// statsNoTrend
  ///
  /// In en, this message translates to:
  /// **'No income or expenses in this period.'**
  String get statsNoTrend;

  /// statsVsLastMonth
  ///
  /// In en, this message translates to:
  /// **'Compared with last month'**
  String get statsVsLastMonth;

  /// comparisonUnchanged
  ///
  /// In en, this message translates to:
  /// **'Expenses are the same as last month.'**
  String get comparisonUnchanged;

  /// comparisonNoPrevious
  ///
  /// In en, this message translates to:
  /// **'There were no expenses last month to compare with.'**
  String get comparisonNoPrevious;

  /// comparisonIncreased
  ///
  /// In en, this message translates to:
  /// **'Expenses went up by {percent}% ({amount}).'**
  String comparisonIncreased(String percent, String amount);

  /// comparisonDecreased
  ///
  /// In en, this message translates to:
  /// **'Expenses went down by {percent}% ({amount}).'**
  String comparisonDecreased(String percent, String amount);

  /// categoryShare
  ///
  /// In en, this message translates to:
  /// **'{category}: {amount}, {percent}%'**
  String categoryShare(String category, String amount, String percent);

  /// trendSummary
  ///
  /// In en, this message translates to:
  /// **'Total income {income}, total expenses {expenses}.'**
  String trendSummary(String income, String expenses);

  /// syncTitle
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get syncTitle;

  /// syncSyncing
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncSyncing;

  /// syncAllSynced
  ///
  /// In en, this message translates to:
  /// **'All changes are saved to your account.'**
  String get syncAllSynced;

  /// syncOffline
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Changes are kept on this phone and will sync when you\'re back online.'**
  String get syncOffline;

  /// syncNotYet
  ///
  /// In en, this message translates to:
  /// **'Not synced yet.'**
  String get syncNotYet;

  /// syncNow
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// syncRetry
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get syncRetry;

  /// syncFailedHint
  ///
  /// In en, this message translates to:
  /// **'Your changes are kept on this phone. Try again later.'**
  String get syncFailedHint;

  /// syncLastSynced
  ///
  /// In en, this message translates to:
  /// **'Last synced {time}'**
  String syncLastSynced(String time);

  /// syncPending
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change is waiting to sync.} other{{count} changes are waiting to sync.}}'**
  String syncPending(int count);

  /// syncFailed
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change couldn\'t be synced.} other{{count} changes couldn\'t be synced.}}'**
  String syncFailed(int count);

  /// preferencesSection
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferencesSection;

  /// currencyLabel
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currencyLabel;

  /// languageLabel
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// themeLabel
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeLabel;

  /// themeSystem
  ///
  /// In en, this message translates to:
  /// **'Same as device'**
  String get themeSystem;

  /// themeLight
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// themeDark
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// firstDayOfWeekLabel
  ///
  /// In en, this message translates to:
  /// **'First day of week'**
  String get firstDayOfWeekLabel;

  /// currencyKeepTitle
  ///
  /// In en, this message translates to:
  /// **'Existing amounts keep their currency'**
  String get currencyKeepTitle;

  /// currencyKeepMessage
  ///
  /// In en, this message translates to:
  /// **'Your wallet already has amounts in {walletCurrency}. They stay in {walletCurrency} and are not converted. {newCurrency} will be used for new wallets.'**
  String currencyKeepMessage(String walletCurrency, String newCurrency);

  /// currencyWalletChanged
  ///
  /// In en, this message translates to:
  /// **'Your wallet now uses {currency}.'**
  String currencyWalletChanged(String currency);

  /// changeAction
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get changeAction;

  /// settingsSaveFailed
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save this setting. Try again.'**
  String get settingsSaveFailed;

  /// thisWeek
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get thisWeek;

  /// privacyTitle
  ///
  /// In en, this message translates to:
  /// **'Privacy and data'**
  String get privacyTitle;

  /// privacyLocalTitle
  ///
  /// In en, this message translates to:
  /// **'On this phone'**
  String get privacyLocalTitle;

  /// privacyLocalBody
  ///
  /// In en, this message translates to:
  /// **'Your transactions, categories, budgets and settings are saved on this phone first, so the app works without a connection.'**
  String get privacyLocalBody;

  /// privacyCloudTitle
  ///
  /// In en, this message translates to:
  /// **'In your account'**
  String get privacyCloudTitle;

  /// privacyCloudBody
  ///
  /// In en, this message translates to:
  /// **'When you\'re online, the same data is copied to your account in the cloud (Supabase, in the EU) so it is backed up and available on your other devices. Only you can read it: every record is locked to your account.'**
  String get privacyCloudBody;

  /// privacySignOutTitle
  ///
  /// In en, this message translates to:
  /// **'When you sign out'**
  String get privacySignOutTitle;

  /// privacySignOutBody
  ///
  /// In en, this message translates to:
  /// **'The copy on this phone is removed, so the next person to sign in can\'t see your data. Changes that haven\'t synced yet would be lost, and the app warns you first.'**
  String get privacySignOutBody;

  /// privacyDeleteTitle
  ///
  /// In en, this message translates to:
  /// **'Delete your account'**
  String get privacyDeleteTitle;

  /// privacyDeleteBody
  ///
  /// In en, this message translates to:
  /// **'Deleting your account permanently removes it and all its data from the cloud and from this phone. This can\'t be undone.'**
  String get privacyDeleteBody;

  /// deleteAccount
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// deleteAccountConfirmTitle
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountConfirmTitle;

  /// deleteAccountConfirmCheck
  ///
  /// In en, this message translates to:
  /// **'I understand that all my transactions, categories and budgets will be deleted for good.'**
  String get deleteAccountConfirmCheck;

  /// deleteAccountFailed
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete your account. Check your connection and try again. Nothing was deleted.'**
  String get deleteAccountFailed;

  /// addSubcategory
  ///
  /// In en, this message translates to:
  /// **'Add subcategory'**
  String get addSubcategory;

  /// parentCategory
  ///
  /// In en, this message translates to:
  /// **'Parent category'**
  String get parentCategory;

  /// subcategory
  ///
  /// In en, this message translates to:
  /// **'Subcategory'**
  String get subcategory;

  /// selectParentCategory
  ///
  /// In en, this message translates to:
  /// **'Select parent category'**
  String get selectParentCategory;

  /// noParentCategory
  ///
  /// In en, this message translates to:
  /// **'None (top-level category)'**
  String get noParentCategory;

  /// noSubcategories
  ///
  /// In en, this message translates to:
  /// **'No subcategories'**
  String get noSubcategories;

  /// moveCategory
  ///
  /// In en, this message translates to:
  /// **'Move category'**
  String get moveCategory;

  /// categoryMoved
  ///
  /// In en, this message translates to:
  /// **'Category moved.'**
  String get categoryMoved;

  /// deleteCategory
  ///
  /// In en, this message translates to:
  /// **'Delete category'**
  String get deleteCategory;

  /// deleteCategoryConfirm
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? This can\'t be undone.'**
  String deleteCategoryConfirm(String name);

  /// categoryDeleted
  ///
  /// In en, this message translates to:
  /// **'Category deleted.'**
  String get categoryDeleted;

  /// cannotDeleteCategoryTitle
  ///
  /// In en, this message translates to:
  /// **'Can\'t delete this category'**
  String get cannotDeleteCategoryTitle;

  /// deleteBlockedSubcategories
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{It has 1 subcategory. Move or delete it first.} other{It has {count} subcategories. Move or delete them first.}}'**
  String deleteBlockedSubcategories(int count);

  /// deleteBlockedTransactions
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 transaction uses it.} other{{count} transactions use it.}}'**
  String deleteBlockedTransactions(int count);

  /// deleteBlockedBudgets
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 budget uses it.} other{{count} budgets use it.}}'**
  String deleteBlockedBudgets(int count);

  /// deleteBlockedHint
  ///
  /// In en, this message translates to:
  /// **'Transactions and budgets are never deleted with a category. You can deactivate it instead: it disappears from new transactions and keeps its history.'**
  String get deleteBlockedHint;

  /// categoryHierarchy
  ///
  /// In en, this message translates to:
  /// **'Category hierarchy'**
  String get categoryHierarchy;

  /// categoryPath
  ///
  /// In en, this message translates to:
  /// **'Category path'**
  String get categoryPath;

  /// expandCategory
  ///
  /// In en, this message translates to:
  /// **'Expand {name}'**
  String expandCategory(String name);

  /// collapseCategory
  ///
  /// In en, this message translates to:
  /// **'Collapse {name}'**
  String collapseCategory(String name);

  /// subcategoryCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 subcategory} other{{count} subcategories}}'**
  String subcategoryCount(int count);

  /// moreActions
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get moreActions;

  /// edit
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// errorCategoryParentNotFound
  ///
  /// In en, this message translates to:
  /// **'The parent category no longer exists.'**
  String get errorCategoryParentNotFound;

  /// errorCategoryParentType
  ///
  /// In en, this message translates to:
  /// **'A subcategory must have the same type as its parent.'**
  String get errorCategoryParentType;

  /// errorCategoryCircular
  ///
  /// In en, this message translates to:
  /// **'A category can\'t be placed under itself or one of its subcategories.'**
  String get errorCategoryCircular;

  /// categoryDirectAmount
  ///
  /// In en, this message translates to:
  /// **'{name} (no subcategory)'**
  String categoryDirectAmount(String name);

  /// statsDrillDownHint
  ///
  /// In en, this message translates to:
  /// **'Tap a category to see its subcategories.'**
  String get statsDrillDownHint;

  /// categoryBudgets
  ///
  /// In en, this message translates to:
  /// **'Category budgets'**
  String get categoryBudgets;

  /// categoryBudgetsHint
  ///
  /// In en, this message translates to:
  /// **'A category budget also counts its subcategories.'**
  String get categoryBudgetsHint;

  /// addCategoryBudget
  ///
  /// In en, this message translates to:
  /// **'Add category budget'**
  String get addCategoryBudget;

  /// noCategoryBudgets
  ///
  /// In en, this message translates to:
  /// **'No category budgets for this month.'**
  String get noCategoryBudgets;

  /// categoryBudgetTitle
  ///
  /// In en, this message translates to:
  /// **'{category} budget for {month}'**
  String categoryBudgetTitle(String category, String month);

  /// selectCategory
  ///
  /// In en, this message translates to:
  /// **'Select a category'**
  String get selectCategory;

  /// spentOfLimit
  ///
  /// In en, this message translates to:
  /// **'{spent} of {limit}'**
  String spentOfLimit(String spent, String limit);

  /// errorBudgetCategory
  ///
  /// In en, this message translates to:
  /// **'Choose an active expense category.'**
  String get errorBudgetCategory;

  /// gotIt
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get gotIt;

  /// Built-in category: Food & Groceries
  ///
  /// In en, this message translates to:
  /// **'Food & Groceries'**
  String get catFoodGroceries;

  /// Built-in category: Vegetables
  ///
  /// In en, this message translates to:
  /// **'Vegetables'**
  String get catVegetables;

  /// Built-in category: Tomato
  ///
  /// In en, this message translates to:
  /// **'Tomato'**
  String get catTomato;

  /// Built-in category: Potato
  ///
  /// In en, this message translates to:
  /// **'Potato'**
  String get catPotato;

  /// Built-in category: Onion
  ///
  /// In en, this message translates to:
  /// **'Onion'**
  String get catOnion;

  /// Built-in category: Pepper
  ///
  /// In en, this message translates to:
  /// **'Pepper'**
  String get catPepper;

  /// Built-in category: Fruits
  ///
  /// In en, this message translates to:
  /// **'Fruits'**
  String get catFruits;

  /// Built-in category: Apple
  ///
  /// In en, this message translates to:
  /// **'Apple'**
  String get catApple;

  /// Built-in category: Banana
  ///
  /// In en, this message translates to:
  /// **'Banana'**
  String get catBanana;

  /// Built-in category: Orange
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get catOrange;

  /// Built-in category: Dates
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get catDates;

  /// Built-in category: Dry Fruits
  ///
  /// In en, this message translates to:
  /// **'Dry Fruits'**
  String get catDryFruits;

  /// Built-in category: Almonds
  ///
  /// In en, this message translates to:
  /// **'Almonds'**
  String get catAlmonds;

  /// Built-in category: Walnuts
  ///
  /// In en, this message translates to:
  /// **'Walnuts'**
  String get catWalnuts;

  /// Built-in category: Pistachios
  ///
  /// In en, this message translates to:
  /// **'Pistachios'**
  String get catPistachios;

  /// Built-in category: Peanuts
  ///
  /// In en, this message translates to:
  /// **'Peanuts'**
  String get catPeanuts;

  /// Built-in category: Raisins
  ///
  /// In en, this message translates to:
  /// **'Raisins'**
  String get catRaisins;

  /// Built-in category: Meat & Poultry
  ///
  /// In en, this message translates to:
  /// **'Meat & Poultry'**
  String get catMeatPoultry;

  /// Built-in category: Escalope
  ///
  /// In en, this message translates to:
  /// **'Escalope'**
  String get catEscalope;

  /// Built-in category: Chicken
  ///
  /// In en, this message translates to:
  /// **'Chicken'**
  String get catChicken;

  /// Built-in category: Bakery
  ///
  /// In en, this message translates to:
  /// **'Bakery'**
  String get catBakery;

  /// Built-in category: Bread
  ///
  /// In en, this message translates to:
  /// **'Bread'**
  String get catBread;

  /// Built-in category: Other Groceries
  ///
  /// In en, this message translates to:
  /// **'Other Groceries'**
  String get catOtherGroceries;

  /// Built-in category: Eggs
  ///
  /// In en, this message translates to:
  /// **'Eggs'**
  String get catEggs;

  /// Built-in category: Fast Food & Snacks
  ///
  /// In en, this message translates to:
  /// **'Fast Food & Snacks'**
  String get catFastFoodSnacks;

  /// Built-in category: Sweet Snacks
  ///
  /// In en, this message translates to:
  /// **'Sweet Snacks'**
  String get catSweetSnacks;

  /// Built-in category: Gaufre
  ///
  /// In en, this message translates to:
  /// **'Waffle'**
  String get catGaufre;

  /// Built-in category: Crêpes
  ///
  /// In en, this message translates to:
  /// **'Crêpes'**
  String get catCrepes;

  /// Built-in category: Cookies
  ///
  /// In en, this message translates to:
  /// **'Cookies'**
  String get catCookies;

  /// Built-in category: Sandwiches
  ///
  /// In en, this message translates to:
  /// **'Sandwiches'**
  String get catSandwiches;

  /// Built-in category: Tuna Sandwich
  ///
  /// In en, this message translates to:
  /// **'Tuna Sandwich'**
  String get catTunaSandwich;

  /// Built-in category: Sandwich Ayari
  ///
  /// In en, this message translates to:
  /// **'Ayari Sandwich'**
  String get catSandwichAyari;

  /// Built-in category: Local Snacks
  ///
  /// In en, this message translates to:
  /// **'Local Snacks'**
  String get catLocalSnacks;

  /// Built-in category: Jwajim
  ///
  /// In en, this message translates to:
  /// **'Jwajim'**
  String get catJwajim;

  /// Built-in category: Drinks
  ///
  /// In en, this message translates to:
  /// **'Drinks'**
  String get catDrinks;

  /// Built-in category: Coffee
  ///
  /// In en, this message translates to:
  /// **'Coffee'**
  String get catCoffee;

  /// Built-in category: Direct Coffee
  ///
  /// In en, this message translates to:
  /// **'Direct Coffee'**
  String get catDirectCoffee;

  /// Built-in category: Espresso
  ///
  /// In en, this message translates to:
  /// **'Espresso'**
  String get catEspresso;

  /// Built-in category: Tea
  ///
  /// In en, this message translates to:
  /// **'Tea'**
  String get catTea;

  /// Built-in category: Thé
  ///
  /// In en, this message translates to:
  /// **'Tea (Thé)'**
  String get catThe;

  /// Built-in category: Water
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get catWater;

  /// Built-in category: Bottled Water
  ///
  /// In en, this message translates to:
  /// **'Bottled Water'**
  String get catBottledWater;

  /// Built-in category: Restaurants & Traditional Food
  ///
  /// In en, this message translates to:
  /// **'Restaurants & Traditional Food'**
  String get catRestaurantsTraditional;

  /// Built-in category: Grilled Chicken
  ///
  /// In en, this message translates to:
  /// **'Grilled Chicken'**
  String get catGrilledChicken;

  /// Built-in category: Quarter Chicken
  ///
  /// In en, this message translates to:
  /// **'Quarter Chicken'**
  String get catQuarterChicken;

  /// Built-in category: Tunisian Dishes
  ///
  /// In en, this message translates to:
  /// **'Tunisian Dishes'**
  String get catTunisianDishes;

  /// Built-in category: Ojja Escalope
  ///
  /// In en, this message translates to:
  /// **'Ojja Escalope'**
  String get catOjjaEscalope;

  /// Built-in category: Plat Tunisien
  ///
  /// In en, this message translates to:
  /// **'Tunisian Dish'**
  String get catPlatTunisien;

  /// Built-in category: Household Bills
  ///
  /// In en, this message translates to:
  /// **'Household Bills'**
  String get catHouseholdBills;

  /// Built-in category: House Rent
  ///
  /// In en, this message translates to:
  /// **'House Rent'**
  String get catHouseRent;

  /// Built-in category: Electricity Bill
  ///
  /// In en, this message translates to:
  /// **'Electricity Bill'**
  String get catElectricityBill;

  /// Built-in category: Water Bill
  ///
  /// In en, this message translates to:
  /// **'Water Bill'**
  String get catWaterBill;

  /// Built-in category: Internet Bill
  ///
  /// In en, this message translates to:
  /// **'Internet Bill'**
  String get catInternetBill;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
