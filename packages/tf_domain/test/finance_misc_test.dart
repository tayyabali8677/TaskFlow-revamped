// ignore_for_file: prefer_const_constructors
import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);
const pkr = Currency.pkr;
Money rs(int rupees) => Money.of(rupees, 0, pkr);

LedgerEntry entry(
  String id,
  int rupees, {
  EntryType type = EntryType.expense,
}) => LedgerEntry(
  id: id,
  amount: rs(rupees),
  type: type,
  accountId: 'a',
  date: d('2026-03-10'),
);

void main() {
  group('AccountReconciliation', () {
    test('matching balances reconcile with nothing to suggest', () {
      final r = AccountReconciliation.compare(rs(500), rs(500));
      expect(r.isReconciled, isTrue);
      expect(r.difference, rs(0));
      expect(r.suggestedAdjustment, isNull);
    });

    test('the real balance is higher: a missing income', () {
      final r = AccountReconciliation.compare(rs(500), rs(560));
      expect(r.isReconciled, isFalse);
      expect(r.difference, rs(60));
      expect(r.suggestedAdjustment!.type, EntryType.income);
      expect(r.suggestedAdjustment!.amount, rs(60));
    });

    test('the real balance is lower: a missing expense', () {
      final r = AccountReconciliation.compare(rs(500), rs(480));
      expect(r.difference, rs(-20));
      expect(r.suggestedAdjustment!.type, EntryType.expense);
      expect(r.suggestedAdjustment!.amount, rs(20));
    });

    test('works down to the minor unit and with negative balances', () {
      final r = AccountReconciliation.compare(
        const Money(-1001, pkr),
        const Money(-1000, pkr),
      );
      expect(r.difference.minorUnits, 1);
      expect(r.computed.minorUnits, -1001);
      expect(r.stated.minorUnits, -1000);
    });

    test('applying the suggestion reconciles the ledger', () {
      final ledger = Ledger(
        accounts: [AccountOpening(accountId: 'a', openingBalance: rs(500))],
      );
      final result = AccountReconciliation.compare(
        ledger.balanceOf('a'),
        rs(437),
      );
      final fix = result.suggestedAdjustment!;
      final adjusted = ledger.apply(
        entries: [entry('fix', fix.amount.minorUnits ~/ 100, type: fix.type)],
      );
      expect(
        AccountReconciliation.compare(
          adjusted.balanceOf('a'),
          rs(437),
        ).isReconciled,
        isTrue,
      );
    });

    test('refuses to compare across currencies', () {
      expect(
        () =>
            AccountReconciliation.compare(rs(1), Money.of(1, 0, Currency.usd)),
        throwsArgumentError,
      );
    });
  });

  group('CategoryFlow', () {
    test('expense is spending, income is income', () {
      final x = entry('x', 100);
      final i = entry('i', 100, type: EntryType.income);
      expect(CategoryFlow.spending(x), rs(100));
      expect(CategoryFlow.income(x), rs(0));
      expect(CategoryFlow.income(i), rs(100));
      expect(CategoryFlow.spending(i), rs(0));
    });

    test('reversals net against what they reverse', () {
      final x = entry('x', 100);
      final refund = x.reverse(newId: 'r', on: d('2026-03-11'));
      expect(CategoryFlow.spending(x) + CategoryFlow.spending(refund), rs(0));
      expect(CategoryFlow.income(refund), rs(0));

      final i = entry('i', 100, type: EntryType.income);
      final undo = i.reverse(newId: 'u', on: d('2026-03-11'));
      expect(CategoryFlow.income(i) + CategoryFlow.income(undo), rs(0));
      expect(CategoryFlow.spending(undo), rs(0));
    });

    test('voided and superseded count for nothing, unless asked to ignore', () {
      final x = entry('x', 100);
      final voided = x.voidRecord(at: 1);
      final (old, _) = x.correct(newId: 'y', amount: rs(5));
      for (final dead in [voided, old]) {
        expect(CategoryFlow.spending(dead), rs(0));
        expect(CategoryFlow.spendingIgnoringLifecycle(dead), rs(100));
        expect(CategoryFlow.incomeIgnoringLifecycle(dead), rs(0));
      }
    });
  });

  group('corrections keep a reversal a reversal', () {
    test('a corrected reversal still points at the original', () {
      final x = entry('x', 100);
      final back = x.reverse(newId: 'r', on: d('2026-03-11'));
      final (old, fresh) = back.correct(newId: 'r2', amount: rs(60));
      expect(fresh.reversesId, 'x');
      expect(fresh.isReversal, isTrue);
      expect(old.reversesId, 'x');
    });

    test('reversalOf returns the live reversal, not the superseded one', () {
      final x = entry('x', 100);
      final back = x.reverse(newId: 'r', on: d('2026-03-11'));
      final (old, fresh) = back.correct(newId: 'r2', amount: rs(60));
      final ledger = Ledger(
        accounts: [AccountOpening(accountId: 'a', openingBalance: rs(0))],
        entries: [x, old, fresh],
      );
      expect(ledger.reversalOf('x')!.id, 'r2');
      expect(ledger.isReversed('x'), isTrue);
    });

    test('a voided reversal means the original is no longer reversed', () {
      final x = entry('x', 100);
      final back = x.reverse(newId: 'r', on: d('2026-03-11')).voidRecord(at: 1);
      final ledger = Ledger(
        accounts: [AccountOpening(accountId: 'a', openingBalance: rs(0))],
        entries: [x, back],
      );
      expect(ledger.isReversed('x'), isFalse);
    });

    test('contributions, repayments and transfers keep the link too', () {
      final c = SavingsContribution(
        id: 'c',
        goalId: 'g',
        amount: rs(10),
        kind: ContributionKind.contribution,
        date: d('2026-03-10'),
      );
      final cr = c.reverse(newId: 'cr', on: d('2026-03-11'));
      expect(cr.correct(newId: 'cr2', amount: rs(5)).$2.reversesId, 'c');

      final r = DebtRepayment(
        id: 'r',
        debtId: 'd',
        amount: rs(10),
        date: d('2026-03-10'),
      );
      final rr = r.reverse(newId: 'rr', on: d('2026-03-11'));
      expect(rr.correct(newId: 'rr2', amount: rs(5)).$2.reversesId, 'r');

      final t = Transfer(
        id: 't',
        amount: rs(10),
        fromAccountId: 'a',
        toAccountId: 'b',
        date: d('2026-03-10'),
      );
      final tr = t.reverse(newId: 'tr', on: d('2026-03-11'));
      expect(tr.correct(newId: 'tr2', amount: rs(5)).$2.reversesId, 't');
    });
  });

  group('Transfer.unvoid', () {
    test('restores a voided transfer exactly', () {
      final t = Transfer(
        id: 't',
        amount: rs(10),
        fromAccountId: 'a',
        toAccountId: 'b',
        date: d('2026-03-10'),
        charges: rs(1),
        chargesAccountId: 'a',
      );
      final voided = t.voidRecord(at: 5, reason: 'oops');
      expect(voided.countsTowardBalance, isFalse);
      final back = voided.unvoid();
      expect(back, t);
      expect(back.countsTowardBalance, isTrue);
      expect(back.voidReason, isNull);
    });
  });

  group('Ledger helpers', () {
    final ledger = Ledger(
      accounts: [
        AccountOpening(accountId: 'a', openingBalance: rs(100)),
        AccountOpening(accountId: 'b', openingBalance: rs(50)),
        AccountOpening(
          accountId: 'u',
          openingBalance: Money.of(7, 0, Currency.usd),
        ),
      ],
    );

    test('account ids keep the given order', () {
      expect(ledger.accountIds, ['a', 'b', 'u']);
      expect(ledger.openingOf('a')!.openingBalance, rs(100));
      expect(ledger.openingOf('zzz'), isNull);
    });

    test('net worth is grouped by currency', () {
      final totals = ledger.netWorthByCurrency();
      expect(totals[pkr], rs(150));
      expect(totals[Currency.usd], Money.of(7, 0, Currency.usd));
      expect(totals, hasLength(2));
      expect(
        () => ledger.netWorth(pkr),
        throwsArgumentError,
        reason: 'the single-currency total still refuses to mix',
      );
    });

    test('movementsOf rejects an unknown account', () {
      expect(() => ledger.movementsOf('nope'), throwsArgumentError);
    });

    test('movementsOf can include excluded rows, flagged', () {
      final x = entry('x', 10);
      final l = ledger.apply(entries: [x.voidRecord(at: 1)]);
      expect(l.movementsOf('a'), isEmpty);
      final all = l.movementsOf('a', includeExcluded: true);
      expect(all.single.isLive, isFalse);
      expect(all.single.change, rs(-10));
      expect(all.single.kind, LedgerRecordKind.entry);
    });
  });
}
