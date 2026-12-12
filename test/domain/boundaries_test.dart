import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/month.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/budget_progress.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/budget_rules.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/entities/budget.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/financial_calculator.dart';
import 'package:daily_expenses_tracker/features/settings/domain/entities/user_preferences.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/transaction_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// T66: boundary and zero cases for the critical business rules, all
/// deterministic (no clock, no locale, no I/O).
void main() {
  const tnd = Currency.tnd;
  Money m(int minor) => Money(minor, tnd);

  group('money parsing boundaries', () {
    test('zero in every spelling is zero', () {
      for (final s in ['0', '0.', '0.0', '0.000', '000', ' 0 ']) {
        expect(Money.tryParse(s, tnd)!.isZero, isTrue, reason: s);
      }
    });

    test('precision per currency is enforced', () {
      expect(Money.tryParse('0.001', tnd)!.minor, 1);
      expect(Money.tryParse('0.01', Currency.of('EUR'))!.minor, 1);
      expect(Money.tryParse('0.1', Currency.of('JPY')), isNull);
      expect(Money.tryParse('5', Currency.of('JPY'))!.minor, 5);
      expect(Money.tryParse('1.234', Currency.of('KWD'))!.minor, 1234);
    });

    test('rejects values that do not fit and stray characters', () {
      expect(Money.tryParse('99999999999999999999', tnd), isNull);
      expect(Money.tryParse('1e3', tnd), isNull);
      expect(Money.tryParse('--1', tnd), isNull);
      expect(Money.tryParse('.5', tnd), isNull);
      expect(Money.tryParse('1 000', tnd)!.minor, 1000000);
    });

    test('unknown currencies default to two decimals', () {
      expect(Currency.of('xyz'), const Currency('XYZ', 2));
    });
  });

  group('transaction and budget amount limits', () {
    Set<TransactionError> tx(int minor) => TransactionRules.validate(
      amount: m(minor),
      walletId: 'w',
      categoryId: 'c',
    );

    test('zero and negative amounts are refused', () {
      expect(tx(0), {TransactionError.amountNotPositive});
      expect(tx(-1), {TransactionError.amountNotPositive});
      expect(tx(1), isEmpty);
    });

    test('the maximum is inclusive', () {
      expect(tx(TransactionRules.maxAmountMinor), isEmpty);
      expect(tx(TransactionRules.maxAmountMinor + 1), {
        TransactionError.amountTooLarge,
      });
    });

    test('title and notes limits are inclusive and ignore spaces', () {
      final ok = TransactionRules.validate(
        amount: m(1),
        walletId: 'w',
        categoryId: 'c',
        title: '  ${'a' * TransactionRules.maxTitleLength}  ',
        notes: 'n' * TransactionRules.maxNotesLength,
      );
      expect(ok, isEmpty);
      final tooLong = TransactionRules.validate(
        amount: m(1),
        walletId: 'w',
        categoryId: 'c',
        title: 'a' * (TransactionRules.maxTitleLength + 1),
        notes: 'n' * (TransactionRules.maxNotesLength + 1),
      );
      expect(tooLong, {
        TransactionError.titleTooLong,
        TransactionError.notesTooLong,
      });
    });

    test('budget limits and month range', () {
      Set<BudgetError> b(int minor, {int year = 2026, int month = 12}) =>
          BudgetRules.validate(amount: m(minor), year: year, month: month);
      expect(b(0), {BudgetError.amountNotPositive});
      expect(b(BudgetRules.maxAmountMinor), isEmpty);
      expect(b(BudgetRules.maxAmountMinor + 1), {BudgetError.amountTooLarge});
      expect(b(1, month: 0), {BudgetError.invalidMonth});
      expect(b(1, month: 13), {BudgetError.invalidMonth});
      expect(b(1, year: 1999), {BudgetError.invalidMonth});
    });
  });

  group('budget progress', () {
    BudgetProgress p(int limit, int spent) => BudgetProgress(
      budget: Budget(id: 'b', amount: m(limit), year: 2026, month: 12),
      spent: m(spent),
    );

    test('nothing spent', () {
      final x = p(100000, 0);
      expect(x.remaining, m(100000));
      expect(x.basisPoints, 0);
      expect(x.fraction, 0);
      expect(x.isOver, isFalse);
    });

    test('exactly at the limit is not over', () {
      final x = p(100000, 100000);
      expect(x.remaining.isZero, isTrue);
      expect(x.basisPoints, 10000);
      expect(x.fraction, 1);
      expect(x.isOver, isFalse);
    });

    test('one millime over is over; the bar is capped', () {
      final x = p(100000, 100001);
      expect(x.isOver, isTrue);
      expect(x.remaining, m(-1));
      expect(x.basisPoints, 10000);
      expect(p(100000, 250000).basisPoints, 25000);
      expect(p(100000, 250000).fraction, 1);
    });

    test('percentages never divide by zero', () {
      expect(FinancialCalculator.basisPoints(m(5), m(0)), 0);
      expect(FinancialCalculator.basisPoints(m(5), m(-5)), 0);
    });
  });

  group('dates', () {
    test('month navigation crosses years', () {
      expect(const Month(2026, 12).next, const Month(2027, 1));
      expect(const Month(2026, 1).previous, const Month(2025, 12));
      expect(const Month(2028, 2).end, DateTime(2028, 3));
    });

    test('day filters end at the next local midnight', () {
      final f = TransactionFilter.localDays(
        DateTime(2026, 12, 31, 18),
        DateTime(2026, 12, 31, 9),
      );
      expect(f.start, DateTime(2026, 12, 31));
      expect(f.end, DateTime(2027));
    });

    test('week start crosses month and year', () {
      expect(
        startOfWeek(DateTime(2027, 1, 2), DateTime.monday),
        DateTime(2026, 12, 28),
      );
      expect(
        startOfWeek(DateTime(2026, 3, 1), DateTime.saturday),
        DateTime(2026, 2, 28),
      );
    });
  });
}
