import 'package:daily_expenses_tracker/app/theme/app_colors.dart';
import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Font families bundled in `assets/fonts` (SIL Open Font License).
abstract final class AppFonts {
  /// Body and UI text.
  static const String body = 'Inter';

  /// Headings, the wordmark and money amounts.
  static const String display = 'SpaceGrotesk';

  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  /// Style for money amounts: display face with aligned digits.
  static TextStyle amount(TextStyle? base) =>
      (base ?? const TextStyle()).copyWith(
        fontFamily: display,
        fontFeatures: tabular,
      );
}

/// Light and dark Material 3 themes in the "Ink & Saffron" scheme. The system
/// theme is selected by passing both to `MaterialApp` with `ThemeMode.system`.
abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ColorScheme _scheme(Brightness brightness) {
    final base = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: brightness,
    );
    if (brightness == Brightness.light) {
      return base.copyWith(
        primary: AppColors.ink,
        onPrimary: Colors.white,
        primaryContainer: AppColors.inkTintStrong,
        onPrimaryContainer: AppColors.inkDeep,
        secondary: AppColors.saffron,
        onSecondary: AppColors.text,
        secondaryContainer: AppColors.inkTintStrong,
        onSecondaryContainer: AppColors.inkDeep,
        tertiary: AppColors.saffronDeep,
        onTertiary: Colors.white,
        error: AppColors.expenseLight,
        surface: AppColors.paper,
        onSurface: AppColors.text,
        onSurfaceVariant: AppColors.textMuted,
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: Colors.white,
        surfaceContainer: Colors.white,
        surfaceContainerHigh: AppColors.inkTint,
        surfaceContainerHighest: AppColors.inkTint,
        outline: AppColors.mist,
        outlineVariant: AppColors.line,
      );
    }
    return base.copyWith(
      primary: AppColors.inkLight,
      onPrimary: AppColors.night,
      primaryContainer: AppColors.ink,
      onPrimaryContainer: Colors.white,
      secondary: AppColors.saffron,
      onSecondary: AppColors.text,
      secondaryContainer: const Color(0xFF2A3070),
      onSecondaryContainer: Colors.white,
      tertiary: AppColors.saffron,
      onTertiary: AppColors.text,
      error: AppColors.expenseDark,
      surface: AppColors.night,
      onSurface: Colors.white,
      onSurfaceVariant: AppColors.textMutedDark,
      surfaceContainerLowest: AppColors.night,
      surfaceContainerLow: AppColors.nightCard,
      surfaceContainer: AppColors.nightCard,
      surfaceContainerHigh: const Color(0xFF23274A),
      surfaceContainerHighest: const Color(0xFF23274A),
      outline: AppColors.nightLine,
      outlineVariant: AppColors.nightLine,
    );
  }

  static TextTheme _textTheme(TextTheme base) {
    TextStyle? display(TextStyle? s, FontWeight w) => s?.copyWith(
      fontFamily: AppFonts.display,
      fontWeight: w,
      letterSpacing: -0.4,
    );
    final body = base.apply(fontFamily: AppFonts.body);
    return body.copyWith(
      displayLarge: display(body.displayLarge, FontWeight.w700),
      displayMedium: display(body.displayMedium, FontWeight.w700),
      displaySmall: display(body.displaySmall, FontWeight.w700),
      headlineLarge: display(body.headlineLarge, FontWeight.w700),
      headlineMedium: display(body.headlineMedium, FontWeight.w700),
      headlineSmall: display(body.headlineSmall, FontWeight.w700),
      titleLarge: display(body.titleLarge, FontWeight.w700),
      titleMedium: body.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: body.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      labelLarge: body.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    );
  }

  static ThemeData _build(Brightness brightness) {
    final scheme = _scheme(brightness);
    final isLight = brightness == Brightness.light;
    final semantic = isLight ? AppSemanticColors.light : AppSemanticColors.dark;
    final baseText = ThemeData(brightness: brightness).textTheme;
    final textTheme = _textTheme(
      baseText,
    ).apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.md),
      borderSide: BorderSide(color: scheme.outlineVariant),
    );
    const buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadii.lg - 4)),
    );
    const buttonSize = Size(64, kMinTouchTarget);
    final cardColor = isLight ? Colors.white : AppColors.nightCard;

    return ThemeData(
      colorScheme: scheme,
      brightness: brightness,
      fontFamily: AppFonts.body,
      textTheme: textTheme,
      scaffoldBackgroundColor: scheme.surface,
      visualDensity: VisualDensity.standard,
      extensions: [semantic],
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineSmall?.copyWith(
          fontSize: 26,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        filled: true,
        fillColor: cardColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
      ),
      searchBarTheme: SearchBarThemeData(
        elevation: const WidgetStatePropertyAll(0),
        backgroundColor: WidgetStatePropertyAll(cardColor),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.md + 2),
            side: BorderSide(color: scheme.outlineVariant),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardColor,
        selectedColor: scheme.primary,
        secondarySelectedColor: scheme.primary,
        checkmarkColor: scheme.onPrimary,
        side: BorderSide(color: scheme.outlineVariant),
        shape: const StadiumBorder(),
        labelStyle: textTheme.labelLarge,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: const WidgetStatePropertyAll(buttonShape),
          side: WidgetStatePropertyAll(
            BorderSide(color: scheme.outlineVariant),
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? cardColor
                : scheme.surfaceContainerHighest,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: buttonShape,
          textStyle: textTheme.titleMedium,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          shape: buttonShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: buttonSize,
          textStyle: textTheme.labelLarge,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: semantic.accent,
        foregroundColor: semantic.onAccent,
        elevation: 4,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.lg)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        indicatorColor: isLight
            ? AppColors.inkTintStrong
            : const Color(0xFF2A3070),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            color: s.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => textTheme.labelMedium?.copyWith(
            fontSize: 11.5,
            letterSpacing: 0,
            color: s.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: semantic.accent,
        linearTrackColor: scheme.surfaceContainerHighest,
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: textTheme.titleMedium,
        subtitleTextStyle: textTheme.bodySmall?.copyWith(
          color: scheme.onSurfaceVariant,
          fontSize: 13,
        ),
      ),
    );
  }
}
