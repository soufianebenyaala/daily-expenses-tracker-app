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

  @override
  String get transactionAmount => 'Amount';

  @override
  String get transactionCategory => 'Category';

  @override
  String get transactionWallet => 'Wallet';

  @override
  String get transactionTitle => 'Title (optional)';

  @override
  String get transactionNotes => 'Notes (optional)';

  @override
  String get transactionDate => 'Date';

  @override
  String get transactionTime => 'Time';

  @override
  String get delete => 'Delete';

  @override
  String get deleteTransactionTitle => 'Delete this transaction?';

  @override
  String get deleteTransactionMessage =>
      'It will be removed from your history, totals and budgets.';

  @override
  String get transactionDeleted => 'Transaction deleted';

  @override
  String get transactionSaved => 'Transaction saved';

  @override
  String get errorAmountRequired => 'Enter an amount.';

  @override
  String get errorAmountPositive => 'The amount must be greater than zero.';

  @override
  String get errorAmountTooLarge => 'This amount is too large.';

  @override
  String get errorCategoryRequired => 'Choose a category.';

  @override
  String get errorCategoryTypeMismatch =>
      'This category doesn\'t match the transaction type.';

  @override
  String get errorCategoryInactive =>
      'This category is inactive. Choose another one.';

  @override
  String get errorCurrencyMismatch =>
      'The currency must match the wallet\'s currency.';

  @override
  String get errorWalletRequired =>
      'No wallet found. Sign out and sign in again to restore it.';

  @override
  String get errorTitleTooLong => 'Use 100 characters or fewer.';

  @override
  String get errorNotesTooLong => 'Use 500 characters or fewer.';

  @override
  String get errorTransactionNotFound => 'This transaction no longer exists.';

  @override
  String get searchTransactions => 'Search title or notes';

  @override
  String get filters => 'Filters';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get allTypes => 'All';

  @override
  String get allCategories => 'All categories';

  @override
  String get dateRange => 'Date range';

  @override
  String get anyDate => 'Any date';

  @override
  String get apply => 'Apply';

  @override
  String get noTransactions => 'No transactions yet';

  @override
  String get noTransactionsHint => 'Tap + to add your first expense or income.';

  @override
  String get noMatchingTransactions => 'No transactions match these filters.';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get keypadBackspace => 'Delete last digit';

  @override
  String get keypadDecimal => 'Decimal separator';

  @override
  String dateRangeValue(String start, String end) {
    return '$start – $end';
  }

  @override
  String get balance => 'Balance';

  @override
  String get monthIncome => 'Income';

  @override
  String get monthExpenses => 'Expenses';

  @override
  String get netCashFlow => 'Net';

  @override
  String get monthlyBudget => 'Monthly budget';

  @override
  String get noBudget => 'No budget set for this month.';

  @override
  String get setBudget => 'Set a budget';

  @override
  String get spendingByCategory => 'Spending by category';

  @override
  String get noSpending => 'No expenses this month.';

  @override
  String get recentTransactions => 'Recent transactions';

  @override
  String get seeAll => 'See all';

  @override
  String get noTransactionsThisMonth => 'No transactions this month.';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get noWalletTitle => 'No wallet yet';

  @override
  String get noWalletMessage =>
      'Sign out and sign in again to restore your Cash wallet.';

  @override
  String budgetRemaining(String amount, String limit) {
    return '$amount left of $limit';
  }

  @override
  String budgetOver(String amount) {
    return '$amount over budget';
  }

  @override
  String budgetUsedPercent(String percent) {
    return '$percent% used';
  }

  @override
  String get budgetSpent => 'Spent';

  @override
  String get budgetRemainingLabel => 'Remaining';

  @override
  String get budgetLimit => 'Limit';

  @override
  String get overBudgetBy => 'Over budget by';

  @override
  String get editBudget => 'Edit budget';

  @override
  String get removeBudget => 'Remove budget';

  @override
  String get remove => 'Remove';

  @override
  String get budgetAmountLabel => 'Monthly spending limit';

  @override
  String get noBudgetTitle => 'No budget for this month';

  @override
  String get noBudgetMessage =>
      'Set a spending limit to see how much is left. Only expenses count.';

  @override
  String get budgetSaved => 'Budget saved';

  @override
  String get budgetRemoved => 'Budget removed';

  @override
  String get removeBudgetMessage =>
      'Your expenses are kept. Only the limit is removed.';

  @override
  String budgetForMonth(String month) {
    return 'Budget for $month';
  }

  @override
  String spentThisMonth(String amount) {
    return 'Spent this month: $amount';
  }

  @override
  String get statsCategoryDistribution => 'Spending by category';

  @override
  String get statsIncomeVsExpenses => 'Income vs expenses';

  @override
  String get statsDaily => 'Daily';

  @override
  String get statsMonthly => 'Monthly';

  @override
  String get statsNoTrend => 'No income or expenses in this period.';

  @override
  String get statsVsLastMonth => 'Compared with last month';

  @override
  String get comparisonUnchanged => 'Expenses are the same as last month.';

  @override
  String get comparisonNoPrevious =>
      'There were no expenses last month to compare with.';

  @override
  String comparisonIncreased(String percent, String amount) {
    return 'Expenses went up by $percent% ($amount).';
  }

  @override
  String comparisonDecreased(String percent, String amount) {
    return 'Expenses went down by $percent% ($amount).';
  }

  @override
  String categoryShare(String category, String amount, String percent) {
    return '$category: $amount, $percent%';
  }

  @override
  String trendSummary(String income, String expenses) {
    return 'Total income $income, total expenses $expenses.';
  }

  @override
  String get syncTitle => 'Sync';

  @override
  String get syncSyncing => 'Syncing…';

  @override
  String get syncAllSynced => 'All changes are saved to your account.';

  @override
  String get syncOffline =>
      'You\'re offline. Changes are kept on this phone and will sync when you\'re back online.';

  @override
  String get syncNotYet => 'Not synced yet.';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncRetry => 'Try again';

  @override
  String get syncFailedHint =>
      'Your changes are kept on this phone. Try again later.';

  @override
  String syncLastSynced(String time) {
    return 'Last synced $time';
  }

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes are waiting to sync.',
      one: '1 change is waiting to sync.',
    );
    return '$_temp0';
  }

  @override
  String syncFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes couldn\'t be synced.',
      one: '1 change couldn\'t be synced.',
    );
    return '$_temp0';
  }

  @override
  String get preferencesSection => 'Preferences';

  @override
  String get currencyLabel => 'Currency';

  @override
  String get languageLabel => 'Language';

  @override
  String get themeLabel => 'Theme';

  @override
  String get themeSystem => 'Same as device';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get firstDayOfWeekLabel => 'First day of week';

  @override
  String get currencyKeepTitle => 'Existing amounts keep their currency';

  @override
  String currencyKeepMessage(String walletCurrency, String newCurrency) {
    return 'Your wallet already has amounts in $walletCurrency. They stay in $walletCurrency and are not converted. $newCurrency will be used for new wallets.';
  }

  @override
  String currencyWalletChanged(String currency) {
    return 'Your wallet now uses $currency.';
  }

  @override
  String get changeAction => 'Change';

  @override
  String get settingsSaveFailed => 'Couldn\'t save this setting. Try again.';

  @override
  String get thisWeek => 'This week';

  @override
  String get privacyTitle => 'Privacy and data';

  @override
  String get privacyLocalTitle => 'On this phone';

  @override
  String get privacyLocalBody =>
      'Your transactions, categories, budgets and settings are saved on this phone first, so the app works without a connection.';

  @override
  String get privacyCloudTitle => 'In your account';

  @override
  String get privacyCloudBody =>
      'When you\'re online, the same data is copied to your account in the cloud (Supabase, in the EU) so it is backed up and available on your other devices. Only you can read it: every record is locked to your account.';

  @override
  String get privacySignOutTitle => 'When you sign out';

  @override
  String get privacySignOutBody =>
      'The copy on this phone is removed, so the next person to sign in can\'t see your data. Changes that haven\'t synced yet would be lost, and the app warns you first.';

  @override
  String get privacyDeleteTitle => 'Delete your account';

  @override
  String get privacyDeleteBody =>
      'Deleting your account permanently removes it and all its data from the cloud and from this phone. This can\'t be undone.';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountConfirmTitle => 'Delete your account?';

  @override
  String get deleteAccountConfirmCheck =>
      'I understand that all my transactions, categories and budgets will be deleted for good.';

  @override
  String get deleteAccountFailed =>
      'Couldn\'t delete your account. Check your connection and try again. Nothing was deleted.';

  @override
  String get addSubcategory => 'Add subcategory';

  @override
  String get parentCategory => 'Parent category';

  @override
  String get subcategory => 'Subcategory';

  @override
  String get selectParentCategory => 'Select parent category';

  @override
  String get noParentCategory => 'None (top-level category)';

  @override
  String get noSubcategories => 'No subcategories';

  @override
  String get moveCategory => 'Move category';

  @override
  String get categoryMoved => 'Category moved.';

  @override
  String get deleteCategory => 'Delete category';

  @override
  String deleteCategoryConfirm(String name) {
    return 'Delete \"$name\"? This can\'t be undone.';
  }

  @override
  String get categoryDeleted => 'Category deleted.';

  @override
  String get cannotDeleteCategoryTitle => 'Can\'t delete this category';

  @override
  String deleteBlockedSubcategories(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'It has $count subcategories. Move or delete them first.',
      one: 'It has 1 subcategory. Move or delete it first.',
    );
    return '$_temp0';
  }

  @override
  String deleteBlockedTransactions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions use it.',
      one: '1 transaction uses it.',
    );
    return '$_temp0';
  }

  @override
  String deleteBlockedBudgets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count budgets use it.',
      one: '1 budget uses it.',
    );
    return '$_temp0';
  }

  @override
  String get deleteBlockedHint =>
      'Transactions and budgets are never deleted with a category. You can deactivate it instead: it disappears from new transactions and keeps its history.';

  @override
  String get categoryHierarchy => 'Category hierarchy';

  @override
  String get categoryPath => 'Category path';

  @override
  String expandCategory(String name) {
    return 'Expand $name';
  }

  @override
  String collapseCategory(String name) {
    return 'Collapse $name';
  }

  @override
  String subcategoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count subcategories',
      one: '1 subcategory',
    );
    return '$_temp0';
  }

  @override
  String get moreActions => 'More actions';

  @override
  String get edit => 'Edit';

  @override
  String get errorCategoryParentNotFound =>
      'The parent category no longer exists.';

  @override
  String get errorCategoryParentType =>
      'A subcategory must have the same type as its parent.';

  @override
  String get errorCategoryCircular =>
      'A category can\'t be placed under itself or one of its subcategories.';

  @override
  String categoryDirectAmount(String name) {
    return '$name (no subcategory)';
  }

  @override
  String get statsDrillDownHint => 'Tap a category to see its subcategories.';

  @override
  String get categoryBudgets => 'Category budgets';

  @override
  String get categoryBudgetsHint =>
      'A category budget also counts its subcategories.';

  @override
  String get addCategoryBudget => 'Add category budget';

  @override
  String get noCategoryBudgets => 'No category budgets for this month.';

  @override
  String categoryBudgetTitle(String category, String month) {
    return '$category budget for $month';
  }

  @override
  String get selectCategory => 'Select a category';

  @override
  String spentOfLimit(String spent, String limit) {
    return '$spent of $limit';
  }

  @override
  String get errorBudgetCategory => 'Choose an active expense category.';

  @override
  String get gotIt => 'OK';

  @override
  String get catFoodGroceries => 'Food & Groceries';

  @override
  String get catVegetables => 'Vegetables';

  @override
  String get catTomato => 'Tomato';

  @override
  String get catPotato => 'Potato';

  @override
  String get catOnion => 'Onion';

  @override
  String get catPepper => 'Pepper';

  @override
  String get catFruits => 'Fruits';

  @override
  String get catApple => 'Apple';

  @override
  String get catBanana => 'Banana';

  @override
  String get catOrange => 'Orange';

  @override
  String get catDates => 'Dates';

  @override
  String get catDryFruits => 'Dry Fruits';

  @override
  String get catAlmonds => 'Almonds';

  @override
  String get catWalnuts => 'Walnuts';

  @override
  String get catPistachios => 'Pistachios';

  @override
  String get catPeanuts => 'Peanuts';

  @override
  String get catRaisins => 'Raisins';

  @override
  String get catMeatPoultry => 'Meat & Poultry';

  @override
  String get catEscalope => 'Escalope';

  @override
  String get catChicken => 'Chicken';

  @override
  String get catBakery => 'Bakery';

  @override
  String get catBread => 'Bread';

  @override
  String get catOtherGroceries => 'Other Groceries';

  @override
  String get catEggs => 'Eggs';

  @override
  String get catFastFoodSnacks => 'Fast Food & Snacks';

  @override
  String get catSweetSnacks => 'Sweet Snacks';

  @override
  String get catGaufre => 'Waffle';

  @override
  String get catCrepes => 'Crêpes';

  @override
  String get catCookies => 'Cookies';

  @override
  String get catSandwiches => 'Sandwiches';

  @override
  String get catTunaSandwich => 'Tuna Sandwich';

  @override
  String get catSandwichAyari => 'Ayari Sandwich';

  @override
  String get catLocalSnacks => 'Local Snacks';

  @override
  String get catJwajim => 'Jwajim';

  @override
  String get catDrinks => 'Drinks';

  @override
  String get catCoffee => 'Coffee';

  @override
  String get catDirectCoffee => 'Direct Coffee';

  @override
  String get catEspresso => 'Espresso';

  @override
  String get catTea => 'Tea';

  @override
  String get catThe => 'Tea (Thé)';

  @override
  String get catWater => 'Water';

  @override
  String get catBottledWater => 'Bottled Water';

  @override
  String get catRestaurantsTraditional => 'Restaurants & Traditional Food';

  @override
  String get catGrilledChicken => 'Grilled Chicken';

  @override
  String get catQuarterChicken => 'Quarter Chicken';

  @override
  String get catTunisianDishes => 'Tunisian Dishes';

  @override
  String get catOjjaEscalope => 'Ojja Escalope';

  @override
  String get catPlatTunisien => 'Tunisian Dish';

  @override
  String get catHouseholdBills => 'Household Bills';

  @override
  String get catHouseRent => 'House Rent';

  @override
  String get catElectricityBill => 'Electricity Bill';

  @override
  String get catWaterBill => 'Water Bill';

  @override
  String get catInternetBill => 'Internet Bill';
}
