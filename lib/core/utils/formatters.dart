import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:flutter/widgets.dart' show BuildContext, Localizations;
import 'package:intl/intl.dart';

/// Locale-aware money formatting that respects each currency's precision
/// (TND shows 3 decimals). Formats from exact minor units; the conversion to
/// a decimal string never goes through floating point.
///
/// This is the only place that turns money into text (T61): widgets never
/// add currency symbols themselves. The ISO code is shown rather than a
/// symbol, so TND, EUR and USD are never confused.
class MoneyFormatter {
  MoneyFormatter(this.locale);

  /// Formatter for the current app locale.
  factory MoneyFormatter.of(BuildContext context) =>
      MoneyFormatter(Localizations.localeOf(context).toString());

  final String locale;

  String format(Money money) {
    final symbols = NumberFormat.decimalPattern(locale).symbols;
    final decimal = money.toDecimalString();
    final negative = decimal.startsWith('-');
    final unsigned = negative ? decimal.substring(1) : decimal;
    final parts = unsigned.split('.');

    final whole = _groupThousands(parts[0], symbols.GROUP_SEP);
    final number = parts.length == 2
        ? '$whole${symbols.DECIMAL_SEP}${parts[1]}'
        : whole;
    final sign = negative ? symbols.MINUS_SIGN : '';
    return '$sign$number ${money.currency.code}';
  }

  static String _groupThousands(String digits, String separator) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(separator);
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}

/// Locale-aware date formatting.
class DateFormatter {
  DateFormatter(this.locale);

  final String locale;

  /// For example "12 Dec 2026" (en), "12 déc. 2026" (fr).
  String mediumDate(DateTime date) => DateFormat.yMMMd(locale).format(date);

  /// For example "14:05" or "2:05 PM" depending on locale.
  String time(DateTime date) => DateFormat.jm(locale).format(date);

  /// For example "December 2026".
  String monthYear(DateTime date) => DateFormat.yMMMM(locale).format(date);
}
