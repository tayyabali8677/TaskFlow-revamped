import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  const pkr = Currency.pkr;
  const usd = Currency.usd;

  group('construction', () {
    test('counts minor units', () {
      expect(const Money(125000, pkr).minorUnits, 125000);
      expect(const Money.zero(pkr).isZero, isTrue);
    });

    test('builds from major and minor parts', () {
      expect(Money.of(1250, 0, pkr).minorUnits, 125000);
      expect(Money.of(12, 50, pkr).minorUnits, 1250);
      expect(Money.of(0, 5, pkr).minorUnits, 5);
    });

    test('negative major keeps the minor part on the same side of zero', () {
      // -12.50 is -1250 paisa, not -1200 + 50.
      expect(Money.of(-12, 50, pkr).minorUnits, -1250);
      expect(Money.of(-12, 50, pkr).format(), '-₨ 12.50');
    });

    test('rejects a minor part that overflows into the major unit', () {
      expect(() => Money.of(1, 100, pkr), throwsArgumentError);
      expect(() => Money.of(1, -1, pkr), throwsArgumentError);
      expect(Money.of(1, 99, pkr).minorUnits, 199);
    });
  });

  group('currency decimals', () {
    test('respects each currency instead of assuming two', () {
      expect(pkr.minorPerMajor, 100);
      expect(Currency.jpy.minorPerMajor, 1, reason: 'no sub-unit');
      expect(Currency.kwd.minorPerMajor, 1000, reason: 'three decimals');
    });

    test('formats each with the right number of places', () {
      expect(const Money(125000, pkr).format(), '₨ 1,250.00');
      expect(const Money(1250, Currency.jpy).format(), '¥ 1,250');
      expect(const Money(1250, Currency.kwd).format(), 'د.ك 1.250');
    });
  });

  group('arithmetic', () {
    test('adds and subtracts exactly', () {
      expect((const Money(1000, pkr) + const Money(250, pkr)).minorUnits, 1250);
      expect((const Money(1000, pkr) - const Money(250, pkr)).minorUnits, 750);
      expect((const Money(250, pkr) - const Money(1000, pkr)).minorUnits, -750);
    });

    test('has no floating point error', () {
      // 0.1 + 0.2 != 0.3 in binary floating point. This is the whole reason
      // money is an integer here.
      expect(0.1 + 0.2 == 0.3, isFalse, reason: 'the bug being avoided');

      var total = const Money.zero(pkr);
      for (var i = 0; i < 10; i++) {
        total += Money.of(0, 10, pkr); // ten lots of 0.10
      }
      expect(total.minorUnits, 100);
      expect(total, Money.of(1, 0, pkr));
      expect(total.format(), '₨ 1.00');
    });

    test('survives many operations without drift', () {
      // The old app recomputed balances by repeated float addition and
      // slowly stopped matching its own transactions.
      var balance = const Money.zero(pkr);
      for (var i = 1; i <= 1000; i++) {
        balance += Money(i, pkr);
      }
      for (var i = 1; i <= 1000; i++) {
        balance -= Money(i, pkr);
      }
      expect(balance.isZero, isTrue, reason: 'must return to exactly zero');
    });

    test('multiplies by a whole number', () {
      expect((const Money(150, pkr) * 3).minorUnits, 450);
      expect((const Money(150, pkr) * 0).isZero, isTrue);
      expect((const Money(150, pkr) * -2).minorUnits, -300);
    });

    test('negates and takes absolute value', () {
      expect((-const Money(500, pkr)).minorUnits, -500);
      expect(const Money(-500, pkr).abs.minorUnits, 500);
    });

    test('refuses to mix currencies', () {
      // There is no implicit exchange rate. Silently treating 100 USD as
      // 100 PKR would be a catastrophic, invisible bug.
      expect(
        () => const Money(100, pkr) + const Money(100, usd),
        throwsArgumentError,
      );
      expect(
        () => const Money(100, pkr) - const Money(100, usd),
        throwsArgumentError,
      );
      expect(
        () => const Money(100, pkr).compareTo(const Money(100, usd)),
        throwsArgumentError,
      );
    });
  });

  group('split', () {
    test('never loses or invents a unit', () {
      // A naive divide gives 33+33+33 and drops a paisa. Over a ledger that
      // is how the books stop balancing.
      final parts = const Money(100, pkr).split(3);
      expect(parts.map((p) => p.minorUnits).toList(), [34, 33, 33]);
      expect(parts.sum(pkr), const Money(100, pkr));
    });

    test('sums back exactly for many amounts and divisors', () {
      for (var amount = -200; amount <= 200; amount++) {
        for (var parts = 1; parts <= 7; parts++) {
          final split = Money(amount, pkr).split(parts);
          expect(split.length, parts);
          expect(
            split.sum(pkr).minorUnits,
            amount,
            reason: 'splitting $amount into $parts must sum back',
          );
        }
      }
    });

    test('splits a negative amount toward zero', () {
      final parts = const Money(-100, pkr).split(3);
      expect(parts.map((p) => p.minorUnits).toList(), [-34, -33, -33]);
      expect(parts.sum(pkr).minorUnits, -100);
    });

    test('rejects a non-positive divisor', () {
      expect(() => const Money(100, pkr).split(0), throwsArgumentError);
      expect(() => const Money(100, pkr).split(-1), throwsArgumentError);
    });
  });

  group('allocate', () {
    test('distributes proportionally and sums back exactly', () {
      final parts = const Money(1000, pkr).allocate([1, 1, 2]);
      expect(parts.map((p) => p.minorUnits).toList(), [250, 250, 500]);
      expect(parts.sum(pkr).minorUnits, 1000);
    });

    test('hands out the truncation remainder rather than dropping it', () {
      final parts = const Money(100, pkr).allocate([1, 1, 1]);
      expect(parts.sum(pkr).minorUnits, 100);
      expect(parts.map((p) => p.minorUnits).toList(), [34, 33, 33]);
    });

    test('sums back exactly across many weightings', () {
      const weightings = [
        [1, 1],
        [1, 2, 3],
        [7, 11, 13, 17],
        [1, 0, 1],
        [5],
      ];
      for (final weights in weightings) {
        for (var amount = -97; amount <= 97; amount += 7) {
          final parts = Money(amount, pkr).allocate(weights);
          expect(
            parts.sum(pkr).minorUnits,
            amount,
            reason: 'amount $amount over $weights',
          );
        }
      }
    });

    test('rejects unusable weights', () {
      expect(() => const Money(100, pkr).allocate([]), throwsArgumentError);
      expect(() => const Money(100, pkr).allocate([0, 0]), throwsArgumentError);
      expect(
        () => const Money(100, pkr).allocate([1, -1]),
        throwsArgumentError,
      );
    });
  });

  group('formatting', () {
    test('groups thousands', () {
      expect(const Money(100, pkr).format(), '₨ 1.00');
      expect(const Money(100000, pkr).format(), '₨ 1,000.00');
      expect(const Money(123456789, pkr).format(), '₨ 1,234,567.89');
    });

    test('shows negatives with the sign before the symbol', () {
      expect(const Money(-55000, pkr).format(), '-₨ 550.00');
    });

    test('can drop the symbol or the grouping', () {
      expect(const Money(123456, pkr).format(withSymbol: false), '1,234.56');
      expect(const Money(123456, pkr).format(withGrouping: false), '₨ 1234.56');
    });

    test('pads the minor part', () {
      expect(const Money(105, pkr).format(), '₨ 1.05');
      expect(const Money(100, pkr).format(), '₨ 1.00');
      expect(const Money(5, pkr).format(), '₨ 0.05');
    });
  });

  group('comparison', () {
    test('orders by amount', () {
      expect(const Money(100, pkr) < const Money(200, pkr), isTrue);
      expect(const Money(200, pkr) > const Money(100, pkr), isTrue);
      expect(const Money(100, pkr) <= const Money(100, pkr), isTrue);
      expect(const Money(-100, pkr) < const Money.zero(pkr), isTrue);
    });

    test('equality accounts for currency', () {
      expect(const Money(100, pkr), const Money(100, pkr));
      expect(const Money(100, pkr) == const Money(100, usd), isFalse);
      expect(const Money(100, pkr).hashCode, const Money(100, pkr).hashCode);
    });

    test('sorts a list', () {
      final amounts = [
        const Money(500, pkr),
        const Money(-100, pkr),
        const Money.zero(pkr),
        const Money(250, pkr),
      ]..sort();
      expect(amounts.map((m) => m.minorUnits).toList(), [-100, 0, 250, 500]);
    });
  });

  group('sum', () {
    test('needs a currency so an empty list still has one', () {
      expect(<Money>[].sum(pkr), const Money.zero(pkr));
      expect(<Money>[].sum(pkr).currency, pkr);
    });

    test('adds a ledger', () {
      final ledger = [
        Money.of(1200, 0, pkr),
        Money.of(-350, 50, pkr),
        Money.of(-99, 99, pkr),
      ];
      expect(ledger.sum(pkr).minorUnits, 120000 - 35050 - 9999);
    });
  });
}
