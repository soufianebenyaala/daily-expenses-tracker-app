import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('fr');
  });

  test('formats TND with three decimals and locale separators', () {
    const amount = Money(1234500, Currency.tnd);
    expect(MoneyFormatter('en').format(amount), '1,234.500 TND');
    final fr = MoneyFormatter('fr').format(amount);
    expect(fr, endsWith(',500 TND'));
    expect(fr, startsWith('1'));
  });

  test('formats negatives and two-decimal currencies', () {
    expect(
      MoneyFormatter('en').format(Money(-1999, Currency.of('EUR'))),
      '-19.99 EUR',
    );
  });

  test('formats dates by locale', () {
    final d = DateTime(2026, 12, 12, 14, 5);
    expect(DateFormatter('en').mediumDate(d), 'Dec 12, 2026');
    expect(DateFormatter('fr').monthYear(d), 'décembre 2026');
  });
}
