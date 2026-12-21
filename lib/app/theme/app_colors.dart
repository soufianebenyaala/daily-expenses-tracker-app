import 'package:material_ui/material_ui.dart';

/// Brand palette "Ink & Saffron". Feature code reads colours from the theme
/// (`Theme.of(context).colorScheme` or [AppSemanticColors]), never from here.
abstract final class AppColors {
  /// Ink: primary brand colour.
  static const Color seed = ink;
  static const Color ink = Color(0xFF2F3A8F);
  static const Color inkDeep = Color(0xFF1F2766);

  /// Ink Light: primary in dark mode.
  static const Color inkLight = Color(0xFF9AA4F0);

  /// Saffron: accent (coin, highlights, add button, budget progress).
  static const Color saffron = Color(0xFFF2A93B);
  static const Color saffronDeep = Color(0xFFC9821F);

  static const Color incomeLight = Color(0xFF0B7A53);
  static const Color incomeDark = Color(0xFF5FD3A5);
  static const Color expenseLight = Color(0xFFC2362D);
  static const Color expenseDark = Color(0xFFFF8A80);

  /// Paper: light background.
  static const Color paper = Color(0xFFF7F6F2);

  /// Night: dark background.
  static const Color night = Color(0xFF12142B);
  static const Color nightCard = Color(0xFF1B1E3D);
  static const Color nightLine = Color(0xFF2A2E52);

  /// Mist: dividers and receipt lines.
  static const Color mist = Color(0xFFCBD0E6);

  static const Color text = Color(0xFF161A33);
  static const Color textMuted = Color(0xFF4A5072);
  static const Color textMutedDark = Color(0xFFB4B9D6);
  static const Color line = Color(0xFFE3E5EF);
  static const Color inkTint = Color(0xFFECEEFA);
  static const Color inkTintStrong = Color(0xFFE4E7FA);
  static const Color incomeTint = Color(0xFFE3F3EC);
  static const Color expenseTint = Color(0xFFFBE7E5);

  /// Text on the ink balance card.
  static const Color onInkMuted = Color(0xFFC9CEF5);
}

/// Brand colours that adapt to light and dark themes.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.income,
    required this.expense,
    required this.incomeContainer,
    required this.expenseContainer,
    required this.accent,
    required this.onAccent,
    required this.accentDeep,
    required this.brandCard,
    required this.onBrandCard,
    required this.onBrandCardMuted,
    required this.brandIncome,
    required this.brandExpense,
    required this.receiptLine,
  });

  static const light = AppSemanticColors(
    income: AppColors.incomeLight,
    expense: AppColors.expenseLight,
    incomeContainer: AppColors.incomeTint,
    expenseContainer: AppColors.expenseTint,
    accent: AppColors.saffron,
    onAccent: AppColors.text,
    accentDeep: AppColors.saffronDeep,
    brandCard: AppColors.ink,
    onBrandCard: Colors.white,
    onBrandCardMuted: AppColors.onInkMuted,
    brandIncome: AppColors.incomeDark,
    brandExpense: AppColors.expenseDark,
    receiptLine: AppColors.mist,
  );

  static const dark = AppSemanticColors(
    income: AppColors.incomeDark,
    expense: AppColors.expenseDark,
    incomeContainer: Color(0xFF173B32),
    expenseContainer: Color(0xFF3F2230),
    accent: AppColors.saffron,
    onAccent: AppColors.text,
    accentDeep: AppColors.saffronDeep,
    brandCard: AppColors.ink,
    onBrandCard: Colors.white,
    onBrandCardMuted: AppColors.onInkMuted,
    brandIncome: AppColors.incomeDark,
    brandExpense: AppColors.expenseDark,
    receiptLine: AppColors.nightLine,
  );

  final Color income;
  final Color expense;
  final Color incomeContainer;
  final Color expenseContainer;

  /// Saffron accent and the colour of content on it.
  final Color accent;
  final Color onAccent;
  final Color accentDeep;

  /// The ink balance card and the colours of content on it.
  final Color brandCard;
  final Color onBrandCard;
  final Color onBrandCardMuted;
  final Color brandIncome;
  final Color brandExpense;

  /// Dashed separators between receipt rows.
  final Color receiptLine;

  static AppSemanticColors of(BuildContext context) =>
      Theme.of(context).extension<AppSemanticColors>() ?? light;

  @override
  AppSemanticColors copyWith({
    Color? income,
    Color? expense,
    Color? incomeContainer,
    Color? expenseContainer,
    Color? accent,
    Color? onAccent,
    Color? accentDeep,
    Color? brandCard,
    Color? onBrandCard,
    Color? onBrandCardMuted,
    Color? brandIncome,
    Color? brandExpense,
    Color? receiptLine,
  }) => AppSemanticColors(
    income: income ?? this.income,
    expense: expense ?? this.expense,
    incomeContainer: incomeContainer ?? this.incomeContainer,
    expenseContainer: expenseContainer ?? this.expenseContainer,
    accent: accent ?? this.accent,
    onAccent: onAccent ?? this.onAccent,
    accentDeep: accentDeep ?? this.accentDeep,
    brandCard: brandCard ?? this.brandCard,
    onBrandCard: onBrandCard ?? this.onBrandCard,
    onBrandCardMuted: onBrandCardMuted ?? this.onBrandCardMuted,
    brandIncome: brandIncome ?? this.brandIncome,
    brandExpense: brandExpense ?? this.brandExpense,
    receiptLine: receiptLine ?? this.receiptLine,
  );

  @override
  AppSemanticColors lerp(AppSemanticColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppSemanticColors(
      income: l(income, other.income),
      expense: l(expense, other.expense),
      incomeContainer: l(incomeContainer, other.incomeContainer),
      expenseContainer: l(expenseContainer, other.expenseContainer),
      accent: l(accent, other.accent),
      onAccent: l(onAccent, other.onAccent),
      accentDeep: l(accentDeep, other.accentDeep),
      brandCard: l(brandCard, other.brandCard),
      onBrandCard: l(onBrandCard, other.onBrandCard),
      onBrandCardMuted: l(onBrandCardMuted, other.onBrandCardMuted),
      brandIncome: l(brandIncome, other.brandIncome),
      brandExpense: l(brandExpense, other.brandExpense),
      receiptLine: l(receiptLine, other.receiptLine),
    );
  }
}
