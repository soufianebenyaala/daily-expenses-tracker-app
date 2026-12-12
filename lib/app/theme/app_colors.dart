import 'package:material_ui/material_ui.dart';

/// Brand and semantic colours. Feature code reads colours from the theme
/// (`Theme.of(context).colorScheme` or [AppSemanticColors]), never from here.
abstract final class AppColors {
  static const Color seed = Color(0xFF00897B);
  static const Color incomeLight = Color(0xFF2E7D32);
  static const Color incomeDark = Color(0xFF81C784);
  static const Color expenseLight = Color(0xFFC62828);
  static const Color expenseDark = Color(0xFFEF9A9A);
}

/// Income/expense colours that adapt to light and dark themes.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({required this.income, required this.expense});

  static const light = AppSemanticColors(
    income: AppColors.incomeLight,
    expense: AppColors.expenseLight,
  );
  static const dark = AppSemanticColors(
    income: AppColors.incomeDark,
    expense: AppColors.expenseDark,
  );

  final Color income;
  final Color expense;

  static AppSemanticColors of(BuildContext context) =>
      Theme.of(context).extension<AppSemanticColors>() ?? light;

  @override
  AppSemanticColors copyWith({Color? income, Color? expense}) =>
      AppSemanticColors(
        income: income ?? this.income,
        expense: expense ?? this.expense,
      );

  @override
  AppSemanticColors lerp(AppSemanticColors? other, double t) {
    if (other == null) return this;
    return AppSemanticColors(
      income: Color.lerp(income, other.income, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
    );
  }
}
