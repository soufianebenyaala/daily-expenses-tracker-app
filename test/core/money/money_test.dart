import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const tnd = Currency.tnd;
  final eur = Currency.of('EUR');

  group('Money.tryParse', () {
    test('handles TND millimes exactly', () {
      expect(Money.tryParse('12.5', tnd)!.minor, 12500);
      expect(Money.tryParse('12,500', tnd)!.minor, 12500);
      expect(Money.tryParse('0.001', tnd)!.minor, 1);
      expect(Money.tryParse('7', tnd)!.minor, 7000);
    });

    test('rejects too many decimals and bad input', () {
      expect(Money.tryParse('1.0001', tnd), isNull);
      expect(Money.tryParse('1.001', eur), isNull);
      expect(Money.tryParse('abc', tnd), isNull);
      expect(Money.tryParse('', tnd), isNull);
      expect(Money.tryParse('1,2.3', tnd), isNull);
    });

    test('parses negatives', () {
      expect(Money.tryParse('-3.25', tnd)!.minor, -3250);
    });
  });

  group('Money.toDecimalString', () {
    test('uses currency precision', () {
      expect(const Money(12500, tnd).toDecimalString(), '12.500');
      expect(const Money(1, tnd).toDecimalString(), '0.001');
      expect(Money(-1999, eur).toDecimalString(), '-19.99');
      expect(Money(42, Currency.of('JPY')).toDecimalString(), '42');
    });
  });

  group('arithmetic', () {
    test('adds without floating point drift', () {
      // 0.1 + 0.2 in floats is 0.30000000000000004.
      final a = Money.tryParse('0.1', tnd)!;
      final b = Money.tryParse('0.2', tnd)!;
      expect((a + b).toDecimalString(), '0.300');
    });

    test('refuses to mix currencies', () {
      expect(() => const Money(1, tnd) + Money(1, eur), throwsArgumentError);
    });
  });
}
