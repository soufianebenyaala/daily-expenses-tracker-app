// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'المصاريف اليومية';

  @override
  String get tabHome => 'الرئيسية';

  @override
  String get tabTransactions => 'المعاملات';

  @override
  String get tabStatistics => 'الإحصائيات';

  @override
  String get tabBudgets => 'الميزانيات';

  @override
  String get tabSettings => 'الإعدادات';

  @override
  String get addTransaction => 'إضافة معاملة';

  @override
  String get editTransaction => 'تعديل المعاملة';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get signUp => 'إنشاء حساب';

  @override
  String get resetPassword => 'إعادة تعيين كلمة المرور';

  @override
  String get loading => 'جارٍ التحميل…';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get comingSoonTitle => 'قريبًا';

  @override
  String get comingSoonMessage => 'هذه الشاشة غير جاهزة بعد.';

  @override
  String get startupErrorTitle => 'تعذّر تشغيل التطبيق';

  @override
  String get configErrorTitle => 'خطأ في إعدادات التطبيق';

  @override
  String get configErrorHint =>
      'شغّل التطبيق باستخدام ‎--dart-define-from-file=env/dev.json‎. راجع env/README.md.';

  @override
  String get unexpectedError => 'حدث خطأ ما. يرجى المحاولة مرة أخرى.';

  @override
  String get back => 'رجوع';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة المرور';

  @override
  String get confirmPassword => 'تأكيد كلمة المرور';

  @override
  String get newPassword => 'كلمة مرور جديدة';

  @override
  String get noAccountPrompt => 'ليس لديك حساب؟ أنشئ حسابًا';

  @override
  String get haveAccountPrompt => 'لديك حساب بالفعل؟ سجّل الدخول';

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get sendResetLink => 'إرسال رابط إعادة التعيين';

  @override
  String get resetPasswordIntro =>
      'أدخل بريدك الإلكتروني وسنرسل لك رابطًا لاختيار كلمة مرور جديدة.';

  @override
  String get resetLinkSent =>
      'إذا كان هناك حساب بهذا البريد، فقد أرسلنا رابط إعادة التعيين.';

  @override
  String get checkEmailTitle => 'تحقق من بريدك الإلكتروني';

  @override
  String get checkEmailMessage =>
      'أرسلنا لك رابطًا لتأكيد حسابك. افتحه على هذا الهاتف ثم سجّل الدخول.';

  @override
  String get backToSignIn => 'العودة إلى تسجيل الدخول';

  @override
  String get choosePasswordTitle => 'اختر كلمة مرور جديدة';

  @override
  String get savePassword => 'حفظ كلمة المرور';

  @override
  String get passwordUpdated => 'تم تحديث كلمة المرور.';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get signOutConfirmTitle => 'تسجيل الخروج وحذف البيانات غير المتزامنة؟';

  @override
  String get cancel => 'إلغاء';

  @override
  String get accountSection => 'الحساب';

  @override
  String get validationEmail => 'أدخل بريدًا إلكترونيًا صحيحًا.';

  @override
  String get validationPasswordRequired => 'أدخل كلمة المرور.';

  @override
  String get validationPasswordRules =>
      'استخدم 8 أحرف على الأقل تتضمن حرفًا ورقمًا.';

  @override
  String get validationPasswordsMatch => 'كلمتا المرور غير متطابقتين.';

  @override
  String get errorInvalidCredentials =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة.';

  @override
  String get errorEmailNotConfirmed =>
      'يرجى تأكيد بريدك الإلكتروني أولًا. تحقق من صندوق الوارد.';

  @override
  String get errorEmailInUse => 'يوجد حساب بهذا البريد الإلكتروني بالفعل.';

  @override
  String get errorWeakPassword =>
      'كلمة المرور ضعيفة جدًا. استخدم 8 أحرف على الأقل تتضمن حرفًا ورقمًا.';

  @override
  String get errorRateLimited =>
      'محاولات كثيرة جدًا. انتظر قليلًا ثم حاول مرة أخرى.';

  @override
  String get errorNetwork => 'لا يوجد اتصال. تحقق من الإنترنت وحاول مرة أخرى.';

  @override
  String get errorSessionExpired => 'انتهت جلستك. يرجى تسجيل الدخول مرة أخرى.';

  @override
  String signOutConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'هناك $count تغييرات لم تتم مزامنتها بعد. تسجيل الخروج سيحذفها من هذا الجهاز.',
      one: 'هناك تغيير واحد لم تتم مزامنته بعد. تسجيل الخروج سيحذفه من هذا الجهاز.',
    );
    return '$_temp0';
  }

  @override
  String signedInAs(String email) {
    return 'مسجّل الدخول باسم $email';
  }

  @override
  String get categories => 'الفئات';

  @override
  String get newCategory => 'فئة جديدة';

  @override
  String get editCategory => 'تعديل الفئة';

  @override
  String get categoryName => 'الاسم';

  @override
  String get categoryIcon => 'الأيقونة';

  @override
  String get categoryColor => 'اللون';

  @override
  String get expense => 'مصروف';

  @override
  String get income => 'دخل';

  @override
  String get save => 'حفظ';

  @override
  String get deactivate => 'تعطيل';

  @override
  String get reactivate => 'إعادة التفعيل';

  @override
  String get inactiveCategories => 'غير مفعّلة';

  @override
  String get defaultCategoryBadge => 'افتراضية';

  @override
  String get categoryDeactivated =>
      'تم تعطيل الفئة. تحتفظ بها المعاملات السابقة.';

  @override
  String get categoryTypeLocked => 'لا يمكن تغيير النوع بعد الإنشاء.';

  @override
  String get errorCategoryNameRequired => 'أدخل اسمًا.';

  @override
  String get errorCategoryNameTooLong => 'استخدم 30 حرفًا أو أقل.';

  @override
  String get errorCategoryDuplicate => 'لديك بالفعل فئة مفعّلة بهذا الاسم.';

  @override
  String get errorCategoryReadOnly => 'لا يمكن تعديل الفئات الافتراضية.';

  @override
  String get noCategories => 'لا توجد فئات بعد.';

  @override
  String get catFood => 'طعام';

  @override
  String get catTransport => 'مواصلات';

  @override
  String get catShopping => 'تسوق';

  @override
  String get catBills => 'فواتير';

  @override
  String get catHealth => 'صحة';

  @override
  String get catEntertainment => 'ترفيه';

  @override
  String get catEducation => 'تعليم';

  @override
  String get catOther => 'أخرى';

  @override
  String get catSalary => 'راتب';

  @override
  String get catFreelance => 'عمل حر';

  @override
  String get catGift => 'هدية';

  @override
  String get catOtherIncome => 'دخل آخر';

  @override
  String get transactionAmount => 'المبلغ';

  @override
  String get transactionCategory => 'الفئة';

  @override
  String get transactionWallet => 'المحفظة';

  @override
  String get transactionTitle => 'العنوان (اختياري)';

  @override
  String get transactionNotes => 'ملاحظات (اختياري)';

  @override
  String get transactionDate => 'التاريخ';

  @override
  String get transactionTime => 'الوقت';

  @override
  String get delete => 'حذف';

  @override
  String get deleteTransactionTitle => 'حذف هذه العملية؟';

  @override
  String get deleteTransactionMessage =>
      'ستُزال من السجل والمجاميع والميزانيات.';

  @override
  String get transactionDeleted => 'تم حذف العملية';

  @override
  String get transactionSaved => 'تم حفظ العملية';

  @override
  String get errorAmountRequired => 'أدخل مبلغًا.';

  @override
  String get errorAmountPositive => 'يجب أن يكون المبلغ أكبر من صفر.';

  @override
  String get errorAmountTooLarge => 'هذا المبلغ كبير جدًا.';

  @override
  String get errorCategoryRequired => 'اختر فئة.';

  @override
  String get errorCategoryTypeMismatch => 'هذه الفئة لا تطابق نوع العملية.';

  @override
  String get errorCategoryInactive => 'هذه الفئة غير نشطة. اختر فئة أخرى.';

  @override
  String get errorCurrencyMismatch => 'يجب أن تطابق العملة عملة المحفظة.';

  @override
  String get errorWalletRequired =>
      'لم يتم العثور على محفظة. سجّل الخروج ثم الدخول مجددًا لاستعادتها.';

  @override
  String get errorTitleTooLong => 'استخدم 100 حرف أو أقل.';

  @override
  String get errorNotesTooLong => 'استخدم 500 حرف أو أقل.';

  @override
  String get errorTransactionNotFound => 'هذه العملية لم تعد موجودة.';

  @override
  String get searchTransactions => 'ابحث في العنوان أو الملاحظات';

  @override
  String get filters => 'عوامل التصفية';

  @override
  String get clearFilters => 'مسح عوامل التصفية';

  @override
  String get allTypes => 'الكل';

  @override
  String get allCategories => 'كل الفئات';

  @override
  String get dateRange => 'الفترة';

  @override
  String get anyDate => 'أي تاريخ';

  @override
  String get apply => 'تطبيق';

  @override
  String get noTransactions => 'لا توجد عمليات بعد';

  @override
  String get noTransactionsHint => 'اضغط + لإضافة أول مصروف أو دخل.';

  @override
  String get noMatchingTransactions => 'لا توجد عمليات تطابق عوامل التصفية.';

  @override
  String get today => 'اليوم';

  @override
  String get yesterday => 'أمس';

  @override
  String get keypadBackspace => 'حذف آخر رقم';

  @override
  String get keypadDecimal => 'الفاصلة العشرية';

  @override
  String dateRangeValue(String start, String end) {
    return '$start – $end';
  }

  @override
  String get balance => 'الرصيد';

  @override
  String get monthIncome => 'الدخل';

  @override
  String get monthExpenses => 'المصاريف';

  @override
  String get netCashFlow => 'الصافي';

  @override
  String get monthlyBudget => 'الميزانية الشهرية';

  @override
  String get noBudget => 'لا توجد ميزانية لهذا الشهر.';

  @override
  String get setBudget => 'حدد ميزانية';

  @override
  String get spendingByCategory => 'المصاريف حسب الفئة';

  @override
  String get noSpending => 'لا توجد مصاريف هذا الشهر.';

  @override
  String get recentTransactions => 'آخر العمليات';

  @override
  String get seeAll => 'عرض الكل';

  @override
  String get noTransactionsThisMonth => 'لا توجد عمليات هذا الشهر.';

  @override
  String get previousMonth => 'الشهر السابق';

  @override
  String get nextMonth => 'الشهر التالي';

  @override
  String get noWalletTitle => 'لا توجد محفظة بعد';

  @override
  String get noWalletMessage =>
      'سجّل الخروج ثم الدخول مجددًا لاستعادة محفظة النقد.';

  @override
  String budgetRemaining(String amount, String limit) {
    return 'متبقٍ $amount من $limit';
  }

  @override
  String budgetOver(String amount) {
    return 'تجاوز الميزانية بمقدار $amount';
  }

  @override
  String budgetUsedPercent(String percent) {
    return 'تم استخدام $percent٪';
  }

  @override
  String get budgetSpent => 'المصروف';

  @override
  String get budgetRemainingLabel => 'المتبقي';

  @override
  String get budgetLimit => 'الحد';

  @override
  String get overBudgetBy => 'تجاوز بمقدار';

  @override
  String get editBudget => 'تعديل الميزانية';

  @override
  String get removeBudget => 'حذف الميزانية';

  @override
  String get remove => 'حذف';

  @override
  String get budgetAmountLabel => 'حد الإنفاق الشهري';

  @override
  String get noBudgetTitle => 'لا توجد ميزانية لهذا الشهر';

  @override
  String get noBudgetMessage =>
      'حدد سقفًا للإنفاق لترى ما تبقى. تُحتسب المصاريف فقط.';

  @override
  String get budgetSaved => 'تم حفظ الميزانية';

  @override
  String get budgetRemoved => 'تم حذف الميزانية';

  @override
  String get removeBudgetMessage => 'تبقى مصاريفك كما هي. يُحذف الحد فقط.';

  @override
  String budgetForMonth(String month) {
    return 'ميزانية $month';
  }

  @override
  String spentThisMonth(String amount) {
    return 'المصروف هذا الشهر: $amount';
  }

  @override
  String get statsCategoryDistribution => 'المصاريف حسب الفئة';

  @override
  String get statsIncomeVsExpenses => 'الدخل مقابل المصاريف';

  @override
  String get statsDaily => 'يومي';

  @override
  String get statsMonthly => 'شهري';

  @override
  String get statsNoTrend => 'لا يوجد دخل أو مصاريف في هذه الفترة.';

  @override
  String get statsVsLastMonth => 'مقارنةً بالشهر الماضي';

  @override
  String get comparisonUnchanged => 'المصاريف مماثلة للشهر الماضي.';

  @override
  String get comparisonNoPrevious =>
      'لم تكن هناك مصاريف في الشهر الماضي للمقارنة.';

  @override
  String comparisonIncreased(String percent, String amount) {
    return 'ارتفعت المصاريف بنسبة $percent٪ ($amount).';
  }

  @override
  String comparisonDecreased(String percent, String amount) {
    return 'انخفضت المصاريف بنسبة $percent٪ ($amount).';
  }

  @override
  String categoryShare(String category, String amount, String percent) {
    return '$category: $amount، $percent٪';
  }

  @override
  String trendSummary(String income, String expenses) {
    return 'إجمالي الدخل $income، إجمالي المصاريف $expenses.';
  }

  @override
  String get syncTitle => 'المزامنة';

  @override
  String get syncSyncing => 'جارٍ المزامنة…';

  @override
  String get syncAllSynced => 'تم حفظ جميع التغييرات في حسابك.';

  @override
  String get syncOffline =>
      'أنت غير متصل. التغييرات محفوظة على هذا الهاتف وستتم مزامنتها عند عودة الاتصال.';

  @override
  String get syncNotYet => 'لم تتم المزامنة بعد.';

  @override
  String get syncNow => 'زامن الآن';

  @override
  String get syncRetry => 'أعد المحاولة';

  @override
  String get syncFailedHint =>
      'تبقى تغييراتك على هذا الهاتف. أعد المحاولة لاحقًا.';

  @override
  String syncLastSynced(String time) {
    return 'آخر مزامنة $time';
  }

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تغييرات في انتظار المزامنة.',
      one: 'تغيير واحد في انتظار المزامنة.',
    );
    return '$_temp0';
  }

  @override
  String syncFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تعذّرت مزامنة $count تغييرات.',
      one: 'تعذّرت مزامنة تغيير واحد.',
    );
    return '$_temp0';
  }

  @override
  String get preferencesSection => 'التفضيلات';

  @override
  String get currencyLabel => 'العملة';

  @override
  String get languageLabel => 'اللغة';

  @override
  String get themeLabel => 'المظهر';

  @override
  String get themeSystem => 'مثل الجهاز';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get firstDayOfWeekLabel => 'أول يوم في الأسبوع';

  @override
  String get currencyKeepTitle => 'المبالغ الحالية تحتفظ بعملتها';

  @override
  String currencyKeepMessage(String walletCurrency, String newCurrency) {
    return 'محفظتك تحتوي بالفعل على مبالغ بعملة $walletCurrency. ستبقى بعملة $walletCurrency ولن يتم تحويلها. سيتم استخدام $newCurrency للمحافظ الجديدة.';
  }

  @override
  String currencyWalletChanged(String currency) {
    return 'محفظتك تستخدم الآن $currency.';
  }

  @override
  String get changeAction => 'تغيير';

  @override
  String get settingsSaveFailed => 'تعذّر حفظ هذا الإعداد. حاول مرة أخرى.';

  @override
  String get thisWeek => 'هذا الأسبوع';

  @override
  String get privacyTitle => 'الخصوصية والبيانات';

  @override
  String get privacyLocalTitle => 'على هذا الهاتف';

  @override
  String get privacyLocalBody =>
      'تُحفظ معاملاتك وفئاتك وميزانياتك وإعداداتك على هذا الهاتف أولًا، لذلك يعمل التطبيق دون اتصال.';

  @override
  String get privacyCloudTitle => 'في حسابك';

  @override
  String get privacyCloudBody =>
      'عند الاتصال بالإنترنت، تُنسخ البيانات نفسها إلى حسابك على السحابة (Supabase، في الاتحاد الأوروبي) لتكون محفوظة ومتاحة على أجهزتك الأخرى. أنت وحدك من يمكنه قراءتها: كل سجل مرتبط بحسابك.';

  @override
  String get privacySignOutTitle => 'عند تسجيل الخروج';

  @override
  String get privacySignOutBody =>
      'تُحذف النسخة الموجودة على هذا الهاتف، فلا يمكن للشخص التالي الذي يسجّل الدخول رؤية بياناتك. ستُفقد التغييرات التي لم تتم مزامنتها بعد، وسينبّهك التطبيق قبل ذلك.';

  @override
  String get privacyDeleteTitle => 'حذف حسابك';

  @override
  String get privacyDeleteBody =>
      'حذف حسابك يزيله نهائيًا مع جميع بياناته من السحابة ومن هذا الهاتف. لا يمكن التراجع عن ذلك.';

  @override
  String get deleteAccount => 'حذف الحساب';

  @override
  String get deleteAccountConfirmTitle => 'هل تريد حذف حسابك؟';

  @override
  String get deleteAccountConfirmCheck =>
      'أفهم أن جميع معاملاتي وفئاتي وميزانياتي ستُحذف نهائيًا.';

  @override
  String get deleteAccountFailed =>
      'تعذّر حذف حسابك. تحقّق من اتصالك وحاول مرة أخرى. لم يُحذف أي شيء.';

  @override
  String get addSubcategory => 'إضافة فئة فرعية';

  @override
  String get parentCategory => 'الفئة الأم';

  @override
  String get subcategory => 'فئة فرعية';

  @override
  String get selectParentCategory => 'اختر الفئة الأم';

  @override
  String get noParentCategory => 'لا شيء (فئة رئيسية)';

  @override
  String get noSubcategories => 'لا توجد فئات فرعية';

  @override
  String get moveCategory => 'نقل الفئة';

  @override
  String get categoryMoved => 'تم نقل الفئة.';

  @override
  String get deleteCategory => 'حذف الفئة';

  @override
  String deleteCategoryConfirm(String name) {
    return 'حذف \"$name\"؟ لا يمكن التراجع عن ذلك.';
  }

  @override
  String get categoryDeleted => 'تم حذف الفئة.';

  @override
  String get cannotDeleteCategoryTitle => 'لا يمكن حذف هذه الفئة';

  @override
  String deleteBlockedSubcategories(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تحتوي على $count فئات فرعية. انقلها أو احذفها أولاً.',
      one: 'تحتوي على فئة فرعية واحدة. انقلها أو احذفها أولاً.',
    );
    return '$_temp0';
  }

  @override
  String deleteBlockedTransactions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count معاملات تستخدمها.',
      one: 'معاملة واحدة تستخدمها.',
    );
    return '$_temp0';
  }

  @override
  String deleteBlockedBudgets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ميزانيات تستخدمها.',
      one: 'ميزانية واحدة تستخدمها.',
    );
    return '$_temp0';
  }

  @override
  String get deleteBlockedHint =>
      'لا تُحذف المعاملات والميزانيات أبداً مع الفئة. يمكنك تعطيلها بدلاً من ذلك: تختفي من المعاملات الجديدة وتحتفظ بسجلها.';

  @override
  String get categoryHierarchy => 'تسلسل الفئات';

  @override
  String get categoryPath => 'مسار الفئة';

  @override
  String expandCategory(String name) {
    return 'توسيع $name';
  }

  @override
  String collapseCategory(String name) {
    return 'طي $name';
  }

  @override
  String subcategoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فئات فرعية',
      one: 'فئة فرعية واحدة',
    );
    return '$_temp0';
  }

  @override
  String get moreActions => 'إجراءات أخرى';

  @override
  String get edit => 'تعديل';

  @override
  String get errorCategoryParentNotFound => 'الفئة الأم لم تعد موجودة.';

  @override
  String get errorCategoryParentType =>
      'يجب أن تكون الفئة الفرعية من نفس نوع الفئة الأم.';

  @override
  String get errorCategoryCircular =>
      'لا يمكن وضع الفئة تحت نفسها أو تحت إحدى فئاتها الفرعية.';

  @override
  String categoryDirectAmount(String name) {
    return '$name (بدون فئة فرعية)';
  }

  @override
  String get statsDrillDownHint => 'اضغط على فئة لعرض فئاتها الفرعية.';

  @override
  String get categoryBudgets => 'ميزانيات الفئات';

  @override
  String get categoryBudgetsHint => 'ميزانية الفئة تشمل فئاتها الفرعية أيضاً.';

  @override
  String get addCategoryBudget => 'إضافة ميزانية لفئة';

  @override
  String get noCategoryBudgets => 'لا توجد ميزانيات للفئات هذا الشهر.';

  @override
  String categoryBudgetTitle(String category, String month) {
    return 'ميزانية $category لشهر $month';
  }

  @override
  String get selectCategory => 'اختر فئة';

  @override
  String spentOfLimit(String spent, String limit) {
    return '$spent من $limit';
  }

  @override
  String get errorBudgetCategory => 'اختر فئة مصروفات نشطة.';

  @override
  String get gotIt => 'حسناً';

  @override
  String get catFoodGroceries => 'الطعام والبقالة';

  @override
  String get catVegetables => 'الخضروات';

  @override
  String get catTomato => 'طماطم';

  @override
  String get catPotato => 'بطاطا';

  @override
  String get catOnion => 'بصل';

  @override
  String get catPepper => 'فلفل';

  @override
  String get catFruits => 'الفواكه';

  @override
  String get catApple => 'تفاح';

  @override
  String get catBanana => 'موز';

  @override
  String get catOrange => 'برتقال';

  @override
  String get catDates => 'تمر';

  @override
  String get catDryFruits => 'الفواكه المجففة';

  @override
  String get catAlmonds => 'لوز';

  @override
  String get catWalnuts => 'جوز';

  @override
  String get catPistachios => 'فستق';

  @override
  String get catPeanuts => 'فول سوداني';

  @override
  String get catRaisins => 'زبيب';

  @override
  String get catMeatPoultry => 'اللحوم والدواجن';

  @override
  String get catEscalope => 'إسكالوب';

  @override
  String get catChicken => 'دجاج';

  @override
  String get catBakery => 'المخبوزات';

  @override
  String get catBread => 'خبز';

  @override
  String get catOtherGroceries => 'مواد غذائية أخرى';

  @override
  String get catEggs => 'بيض';

  @override
  String get catFastFoodSnacks => 'الوجبات السريعة';

  @override
  String get catSweetSnacks => 'حلويات خفيفة';

  @override
  String get catGaufre => 'وافل';

  @override
  String get catCrepes => 'كريب';

  @override
  String get catCookies => 'كوكيز';

  @override
  String get catSandwiches => 'السندويتشات';

  @override
  String get catTunaSandwich => 'سندويتش تن';

  @override
  String get catSandwichAyari => 'سندويتش عياري';

  @override
  String get catLocalSnacks => 'مأكولات محلية';

  @override
  String get catJwajim => 'جواجم';

  @override
  String get catDrinks => 'المشروبات';

  @override
  String get catCoffee => 'القهوة';

  @override
  String get catDirectCoffee => 'قهوة ديراكت';

  @override
  String get catEspresso => 'إسبريسو';

  @override
  String get catTea => 'الشاي';

  @override
  String get catThe => 'شاي';

  @override
  String get catWater => 'الماء';

  @override
  String get catBottledWater => 'مياه معدنية';

  @override
  String get catRestaurantsTraditional => 'المطاعم والأكلات التقليدية';

  @override
  String get catGrilledChicken => 'دجاج مشوي';

  @override
  String get catQuarterChicken => 'ربع دجاجة';

  @override
  String get catTunisianDishes => 'أطباق تونسية';

  @override
  String get catOjjaEscalope => 'عجة إسكالوب';

  @override
  String get catPlatTunisien => 'طبق تونسي';

  @override
  String get catHouseholdBills => 'فواتير المنزل';

  @override
  String get catHouseRent => 'إيجار المنزل';

  @override
  String get catElectricityBill => 'فاتورة الكهرباء';

  @override
  String get catWaterBill => 'فاتورة الماء';

  @override
  String get catInternetBill => 'فاتورة الإنترنت';
}
