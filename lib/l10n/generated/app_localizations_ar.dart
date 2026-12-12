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
}
