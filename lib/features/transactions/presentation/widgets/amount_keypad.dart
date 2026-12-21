import 'package:daily_expenses_tracker/app/theme/app_theme.dart';
import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/utils/amount_input.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

/// Big amount text above a numeric keypad (T32: amount is prominent).
class AmountDisplay extends StatelessWidget {
  const AmountDisplay({
    required this.text,
    required this.currencyCode,
    required this.color,
    this.errorText,
    super.key,
  });

  /// Keypad text with `.` as the decimal separator.
  final String text;
  final String currencyCode;
  final Color color;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final sep = NumberFormat.decimalPattern(locale).symbols.DECIMAL_SEP;
    final shown = text.isEmpty ? '0' : text.replaceAll('.', sep);
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      label:
          '${AppLocalizations.of(context).transactionAmount}: '
          '$shown $currencyCode',
      excludeSemantics: true,
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text.rich(
              key: const Key('transactionForm.amount'),
              TextSpan(
                children: [
                  TextSpan(
                    text: shown,
                    style: AppFonts.amount(
                      theme.textTheme.displayMedium,
                    ).copyWith(color: color, fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text: ' $currencyCode',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (errorText != null)
            Text(
              errorText!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
        ],
      ),
    );
  }
}

class AmountKeypad extends StatelessWidget {
  const AmountKeypad({
    required this.onKey,
    this.allowDecimal = true,
    super.key,
  });

  final ValueChanged<AmountKey> onKey;
  final bool allowDecimal;

  static TextStyle _digitStyle(BuildContext context) => AppFonts.amount(
    Theme.of(context).textTheme.headlineSmall,
  ).copyWith(fontWeight: FontWeight.w500);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final sep = NumberFormat.decimalPattern(locale).symbols.DECIMAL_SEP;
    Widget key(String id, Widget child, AmountKey k, {String? label}) =>
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs / 2),
            child: Semantics(
              label: label,
              button: true,
              excludeSemantics: label != null,
              child: SizedBox(
                height: 52,
                child: TextButton(
                  key: Key('keypad.$id'),
                  onPressed: () => onKey(k),
                  style: TextButton.styleFrom(
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerLowest,
                    foregroundColor: Theme.of(context).colorScheme.onSurface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        );
    Widget digit(int d) => key(
      '$d',
      Text('$d', style: _digitStyle(context)),
      DigitKey(d),
    );
    return Directionality(
      // Keypads keep the 1-2-3 layout in right-to-left languages too.
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          for (final row in const [
            [1, 2, 3],
            [4, 5, 6],
            [7, 8, 9],
          ])
            Row(children: [for (final d in row) digit(d)]),
          Row(
            children: [
              if (allowDecimal)
                key(
                  'decimal',
                  Text(sep, style: _digitStyle(context)),
                  const DecimalKey(),
                  label: l10n.keypadDecimal,
                )
              else
                const Spacer(),
              digit(0),
              key(
                'backspace',
                const Icon(Icons.backspace_outlined),
                const BackspaceKey(),
                label: l10n.keypadBackspace,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
