/// The month figures of the dashboard and the helpers the planning screens
/// share, on ledgers built by hand with hand-computed expectations.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/finance/dashboard/dashboard_model.dart';
import 'package:taskflow/src/features/finance/planning_providers.dart';
import 'package:tf_domain/tf_domain.dart';

const _pkr = Currency.pkr;
Money _m(int minor) => Money(minor, _pkr);

int _n = 0;
LedgerEntry _e(
  EntryType type,
  int minor,
  LocalDate date, {
  String? category,
  String? reverses,
  int? voidedAt,
}) =>
    LedgerEntry(
      id: 'e${_n++}',
      amount: _m(minor),
      type: type,
      accountId: 'a',
      date: date,
      categoryId: category,
      reversesId: reverses,
      voidedAt: voidedAt,
    );

Ledger _ledger(List<LedgerEntry> entries) => Ledger(
      accounts: [AccountOpening(accountId: 'a', openingBalance: _m(0))],
      entries: entries,
    );

void main() {
  final month = LocalMonth(2026, 11);
  final nov = LocalDate(2026, 11, 5);
  final oct = LocalDate(2026, 10, 5);

  group('buildMonthStats', () {
    test('income, spending and net are the sums of live records', () {
      final stats = buildMonthStats(
        _ledger([
          _e(EntryType.income, 500000, nov),
          _e(EntryType.expense, 120000, nov, category: 'food'),
          _e(EntryType.expense, 80000, nov, category: 'rent'),
          // Voided: counts nowhere.
          _e(EntryType.expense, 999999, nov, voidedAt: 1),
        ]),
        _pkr,
        month,
      );
      expect(stats.income, _m(500000));
      expect(stats.expense, _m(200000));
      expect(stats.net, _m(300000));
      expect(stats.entryCount, 3);
      expect(stats.savingsRatePercent, 60);
    });

    test('a refund lowers the spending of the month it is dated in', () {
      final spend = _e(EntryType.expense, 100000, nov, category: 'food');
      final refund = _e(
        EntryType.income,
        30000,
        nov,
        category: 'food',
        reverses: spend.id,
      );
      final stats = buildMonthStats(_ledger([spend, refund]), _pkr, month);
      expect(stats.expense, _m(70000));
      expect(stats.slices.single.total, _m(70000));
    });

    test('change against last month is a whole percent, null without a base',
        () {
      final more = buildMonthStats(
        _ledger([
          _e(EntryType.expense, 100000, oct, category: 'food'),
          _e(EntryType.expense, 150000, nov, category: 'food'),
        ]),
        _pkr,
        month,
      );
      expect(more.spendChangePercent, 50);
      final less = buildMonthStats(
        _ledger([
          _e(EntryType.expense, 200000, oct),
          _e(EntryType.expense, 50000, nov),
        ]),
        _pkr,
        month,
      );
      expect(less.spendChangePercent, -75);
      final none = buildMonthStats(
        _ledger([_e(EntryType.expense, 50000, nov)]),
        _pkr,
        month,
      );
      expect(none.spendChangePercent, isNull);
    });

    test('no income means no savings rate, not zero', () {
      final stats = buildMonthStats(
        _ledger([_e(EntryType.expense, 50000, nov)]),
        _pkr,
        month,
      );
      expect(stats.savingsRatePercent, isNull);
    });

    test('the breakdown names five categories and groups the rest', () {
      final entries = [
        for (var i = 0; i < 7; i++)
          _e(EntryType.expense, 100000 - i * 10000, nov, category: 'c$i'),
        _e(EntryType.expense, 5000, nov),
      ];
      final stats = buildMonthStats(_ledger(entries), _pkr, month);
      expect(stats.slices, hasLength(6));
      expect(stats.slices.first.categoryId, 'c0');
      final other = stats.slices.last;
      expect(other.isOther, isTrue);
      // c5 (50000) + c6 (40000) + uncategorised (5000).
      expect(other.total, _m(95000));
      var shares = 0;
      for (final s in stats.slices) {
        shares += s.shareBasisPoints;
      }
      // Rounded down per slice: never above 100 percent.
      expect(shares, lessThanOrEqualTo(10000));
      expect(shares, greaterThan(9990));
    });

    test('another currency is not mixed in', () {
      final usd = LedgerEntry(
        id: 'u',
        amount: const Money(999, Currency.usd),
        type: EntryType.expense,
        accountId: 'b',
        date: nov,
      );
      final ledger = Ledger(
        accounts: [
          AccountOpening(accountId: 'a', openingBalance: _m(0)),
          const AccountOpening(
            accountId: 'b',
            openingBalance: Money(0, Currency.usd),
          ),
        ],
        entries: [_e(EntryType.expense, 1000, nov), usd],
      );
      expect(buildMonthStats(ledger, _pkr, month).expense, _m(1000));
      expect(
        buildMonthStats(ledger, Currency.usd, month).expense,
        const Money(999, Currency.usd),
      );
    });

    test('an empty month is zero because it has no records', () {
      final stats = buildMonthStats(_ledger(const []), _pkr, month);
      expect(stats.entryCount, 0);
      expect(stats.hasSpending, isFalse);
      expect(stats.expense, _m(0));
    });
  });

  group('flowBarPercents', () {
    test('the longer bar is 100 and the other is its share', () {
      final p = flowBarPercents(_m(400000), _m(100000));
      expect(p.income, 100);
      expect(p.expense, 25);
    });

    test('nothing to compare draws no bars', () {
      final p = flowBarPercents(_m(0), _m(0));
      expect((p.income, p.expense), (0, 0));
    });
  });

  group('combineAsync', () {
    test('an error in either wins, loading waits, two values join', () {
      const err = AsyncError<int>('x', StackTrace.empty);
      const ok = AsyncData<int>(2);
      const wait = AsyncLoading<int>();
      expect(combineAsync<int, int, int>(err, ok, (a, b) => a + b).hasError,
          isTrue);
      expect(combineAsync<int, int, int>(ok, err, (a, b) => a + b).hasError,
          isTrue);
      expect(combineAsync<int, int, int>(wait, ok, (a, b) => a + b).isLoading,
          isTrue);
      expect(combineAsync<int, int, int>(ok, ok, (a, b) => a + b).value, 4);
    });

    test('a join that throws is an error, never a value', () {
      const ok = AsyncData<int>(1);
      final AsyncValue<int> r =
          combineAsync<int, int, int>(ok, ok, (a, b) => throw StateError('no'));
      expect(r.hasError, isTrue);
    });
  });
}
