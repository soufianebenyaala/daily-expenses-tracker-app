import 'package:daily_expenses_tracker/core/money/currency.dart';

/// An exact amount of money in integer minor units.
///
/// Never uses floating point for stored values (spec section 8). Arithmetic
/// is only allowed between amounts of the same currency.
class Money implements Comparable<Money> {
  const Money(this.minor, this.currency);

  Money.zero(this.currency) : minor = 0;

  /// Amount in minor units (millimes for TND).
  final int minor;
  final Currency currency;

  bool get isZero => minor == 0;
  bool get isNegative => minor < 0;

  Money operator +(Money other) {
    _checkSameCurrency(other);
    return Money(minor + other.minor, currency);
  }

  Money operator -(Money other) {
    _checkSameCurrency(other);
    return Money(minor - other.minor, currency);
  }

  Money operator -() => Money(-minor, currency);

  void _checkSameCurrency(Money other) {
    if (other.currency.code != currency.code) {
      throw ArgumentError(
        'Cannot combine ${currency.code} with ${other.currency.code} '
        'without an exchange rate.',
      );
    }
  }

  /// Parses user input such as `12`, `12.5`, `12,500` or `-3.250` into an
  /// exact amount. Returns null when the text is not a valid amount or has
  /// more decimals than the currency allows.
  static Money? tryParse(String input, Currency currency) {
    var text = input.trim().replaceAll(' ', '').replaceAll(' ', '');
    if (text.isEmpty) return null;
    // Accept either "," or "." as the decimal separator, but not both.
    if (text.contains(',') && text.contains('.')) return null;
    text = text.replaceAll(',', '.');

    final match = RegExp(r'^(-)?(\d+)(?:\.(\d*))?$').firstMatch(text);
    if (match == null) return null;
    final negative = match.group(1) != null;
    final whole = match.group(2)!;
    final fraction = match.group(3) ?? '';
    if (fraction.length > currency.decimals) return null;

    final padded = fraction.padRight(currency.decimals, '0');
    final digits = '$whole$padded';
    final value = int.tryParse(digits);
    if (value == null) return null;
    return Money(negative ? -value : value, currency);
  }

  /// Plain decimal string with the currency's precision, for example
  /// `12.500` for 12500 millimes. Locale-aware formatting belongs in the UI.
  String toDecimalString() {
    final d = currency.decimals;
    final abs = minor.abs().toString();
    final sign = minor < 0 ? '-' : '';
    if (d == 0) return '$sign$abs';
    final padded = abs.padLeft(d + 1, '0');
    final cut = padded.length - d;
    return '$sign${padded.substring(0, cut)}.${padded.substring(cut)}';
  }

  @override
  int compareTo(Money other) {
    _checkSameCurrency(other);
    return minor.compareTo(other.minor);
  }

  @override
  bool operator ==(Object other) =>
      other is Money && other.minor == minor && other.currency == currency;

  @override
  int get hashCode => Object.hash(minor, currency);

  @override
  String toString() => '${toDecimalString()} ${currency.code}';
}
