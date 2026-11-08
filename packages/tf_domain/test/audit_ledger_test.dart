// ignore_for_file: prefer_const_constructors
/// Adversarial audit of the ledger lifecycle (correct, reverse, void), the
/// shared CategoryFlow rule and order independence. Deterministic seeds only.
library;

import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

const pkr = Currency.pkr;

LocalDate d(String s) => LocalDate.parse(s);
Money rs(int major) => Money(major * 100, pkr);

LedgerEntry entry(
  String id,
  int major,
  EntryType type, {
  String account = 'a',
  String date = '2026-03-10',
  String? category,
}) => LedgerEntry(
  id: id,
  amount: rs(major),
  type: type,
  accountId: account,
  date: d(date),
  categoryId: category,
);

Ledger ledgerOf({
  List<LedgerEntry> entries = const [],
  List<Transfer> transfers = const [],
  List<SavingsContribution> contributions = const [],
  List<DebtRepayment> repayments = const [],
  List<Debt> debts = const [],
  List<String> accounts = const ['a', 'b'],
}) => Ledger(
  accounts: [
    for (final a in accounts)
      AccountOpening(accountId: a, openingBalance: rs(1000)),
  ],
  entries: entries,
  transfers: transfers,
  contributions: contributions,
  repayments: repayments,
  debts: debts,
);

void main() {
  group('reversing a record that no longer counts', () {
    // A reversal of a superseded record adds a live opposite effect with
    // nothing left to cancel: the balance is off by the full amount.
    test('entry', () {
      final e = entry('e1', 100, EntryType.expense);
      final (orig, _) = e.correct(newId: 'e2', amount: rs(120));
      expect(
        () => orig.reverse(newId: 'x', on: d('2026-03-12')),
        throwsStateError,
      );
    });

    test('transfer', () {
      final t = Transfer(
        id: 't1',
        amount: rs(100),
        fromAccountId: 'a',
        toAccountId: 'b',
        date: d('2026-03-10'),
      );
      final (orig, _) = t.correct(newId: 't2', amount: rs(120));
      expect(
        () => orig.reverse(newId: 'x', on: d('2026-03-12')),
        throwsStateError,
      );
    });

    test('contribution', () {
      final c = SavingsContribution(
        id: 'c1',
        goalId: 'g',
        amount: rs(100),
        kind: ContributionKind.contribution,
        date: d('2026-03-10'),
        accountId: 'a',
      );
      final (orig, _) = c.correct(newId: 'c2', amount: rs(120));
      expect(
        () => orig.reverse(newId: 'x', on: d('2026-03-12')),
        throwsStateError,
      );
    });

    test('repayment', () {
      final r = DebtRepayment(
        id: 'r1',
        debtId: 'd',
        amount: rs(100),
        date: d('2026-03-10'),
        accountId: 'a',
      );
      final (orig, _) = r.correct(newId: 'r2', amount: rs(120));
      expect(
        () => orig.reverse(newId: 'x', on: d('2026-03-12')),
        throwsStateError,
      );
    });
  });

  group('CategoryFlow stays consistent with the balance', () {
    // For entries on one account the balance movement must equal
    // income - spending as CategoryFlow reads them, whatever lifecycle the
    // records went through. A reversal of a reversal breaks that: the
    // re-instated expense is read as negative income.
    test('random lifecycles incl. reversing reversals', () {
      for (final seed in List.generate(60, (i) => i)) {
        final rng = Random(seed);
        var entries = <LedgerEntry>[
          for (var i = 0; i < 4; i++)
            entry(
              'e$i',
              rng.nextInt(500) + 1,
              rng.nextBool() ? EntryType.expense : EntryType.income,
              category: 'c${rng.nextInt(2)}',
            ),
        ];
        var n = 0;
        for (var step = 0; step < 8; step++) {
          final live = entries.where((e) => e.countsTowardBalance).toList();
          if (live.isEmpty) break;
          final e = live[rng.nextInt(live.length)];
          try {
            switch (rng.nextInt(3)) {
              case 0:
                final (o, r) = e.correct(
                  newId: 'n${n++}',
                  amount: rs(rng.nextInt(500) + 1),
                );
                entries = [for (final x in entries) x.id == e.id ? o : x, r];
              case 1:
                entries = [
                  ...entries,
                  e.reverse(newId: 'n${n++}', on: d('2026-03-15')),
                ];
              case 2:
                entries = [
                  for (final x in entries)
                    x.id == e.id ? e.voidRecord(at: 1) : x,
                ];
            }
          } on StateError {
            // Refusing the operation is an acceptable way to stay consistent.
          }
        }
        final ledger = ledgerOf(entries: entries);
        final moved = ledger.balanceOf('a') - rs(1000);
        var flow = Money.zero(pkr);
        for (final e in entries) {
          flow += CategoryFlow.income(e) - CategoryFlow.spending(e);
        }
        expect(flow, moved, reason: 'seed $seed');
      }
    });

    test('reverse a refund: the expense stands again', () {
      final spend = entry('e1', 100, EntryType.expense, category: 'food');
      final refund = spend.reverse(newId: 'r1', on: d('2026-03-12'));
      final again = refund.isReversal
          ? (() {
              try {
                return refund.reverse(newId: 'r2', on: d('2026-03-13'));
              } on StateError {
                return null;
              }
            })()
          : null;
      if (again == null) return; // refused: fine
      final month = LocalMonth(2026, 3);
      final net = SpendCalculator.forCategory(
        [spend, refund, again],
        categoryId: 'food',
        currency: pkr,
        month: month,
      );
      expect(net, rs(100));
    });
  });

  group('Ledger.totals / spendByCategory net refunds like everything else', () {
    test('a refund lowers spending instead of inflating income', () {
      final spend = entry('e1', 500, EntryType.expense, category: 'food');
      final refund = spend.reverse(newId: 'r1', on: d('2026-03-20'));
      final ledger = ledgerOf(entries: [spend, refund]);
      final from = d('2026-03-01'), to = d('2026-03-31');
      final byCat = ledger.spendByCategory(from, to, pkr);
      expect(byCat['food'] ?? Money.zero(pkr), Money.zero(pkr));
      final totals = ledger.totals(from, to, pkr);
      expect(totals.income, Money.zero(pkr));
      expect(totals.expense, Money.zero(pkr));
      // Same answer as the analytics and budget code.
      final flow = FinanceAnalytics.incomeVsExpense(
        [spend, refund],
        currency: pkr,
        months: [LocalMonth(2026, 3)],
      ).single;
      expect(totals.expense, flow.expense);
      expect(totals.income, flow.income);
    });

    test('a refund dated in the next month nets there, not in the old one', () {
      final spend = entry('e1', 500, EntryType.expense, category: 'food');
      final refund = spend.reverse(newId: 'r1', on: d('2026-04-02'));
      final ledger = ledgerOf(entries: [spend, refund]);
      expect(
        ledger.spendByCategory(d('2026-03-01'), d('2026-03-31'), pkr)['food'],
        rs(500),
      );
      expect(
        ledger.spendByCategory(d('2026-04-01'), d('2026-04-30'), pkr)['food'],
        -rs(500),
      );
    });
  });

  group('order independence', () {
    test('shuffling every list changes no balance, statement or position', () {
      for (final seed in List.generate(25, (i) => i)) {
        final rng = Random(seed);
        final entries = <LedgerEntry>[];
        for (var i = 0; i < 12; i++) {
          entries.add(
            entry(
              'e$i',
              rng.nextInt(300) + 1,
              rng.nextBool() ? EntryType.expense : EntryType.income,
              account: rng.nextBool() ? 'a' : 'b',
              date:
                  '2026-03-${(rng.nextInt(5) + 1).toString().padLeft(2, '0')}',
              category: 'c${rng.nextInt(3)}',
            ),
          );
        }
        final transfers = [
          for (var i = 0; i < 4; i++)
            Transfer(
              id: 't$i',
              amount: rs(rng.nextInt(100) + 1),
              fromAccountId: 'a',
              toAccountId: 'b',
              date: d('2026-03-0${rng.nextInt(5) + 1}'),
              charges: rs(rng.nextInt(5)),
              chargesAccountId: rng.nextBool() ? 'b' : null,
            ),
        ];
        final debt = Debt(
          id: 'd',
          direction: DebtDirection.borrowed,
          originalAmount: rs(5000),
          date: d('2026-01-01'),
        );
        final repayments = [
          for (var i = 0; i < 4; i++)
            DebtRepayment(
              id: 'r$i',
              debtId: 'd',
              amount: rs(rng.nextInt(900) + 1),
              date: d('2026-03-0${rng.nextInt(5) + 1}'),
              accountId: 'a',
            ),
        ];
        Ledger build(Random r) => ledgerOf(
          entries: [...entries]..shuffle(r),
          transfers: [...transfers]..shuffle(r),
          repayments: [...repayments]..shuffle(r),
          debts: [debt],
        );
        final x = build(Random(1)), y = build(Random(2));
        for (final a in ['a', 'b']) {
          expect(x.balanceOf(a), y.balanceOf(a), reason: 'seed $seed');
          final sx = x.statement(a, from: d('2026-03-01'), to: d('2026-03-31'));
          final sy = y.statement(a, from: d('2026-03-01'), to: d('2026-03-31'));
          expect(sx.closing, sy.closing);
          expect(
            [for (final l in sx.lines) '${l.recordId}:${l.balance}'],
            [for (final l in sy.lines) '${l.recordId}:${l.balance}'],
            reason: 'seed $seed statement lines',
          );
          final bx = StatementBuilder.build(
            x,
            accountId: a,
            month: LocalMonth(2026, 3),
          );
          expect(bx.closing, x.balanceAsOf(a, d('2026-03-31')));
        }
        final px = DebtPosition.of(debt, [...repayments]..shuffle(Random(3)));
        final py = DebtPosition.of(debt, [...repayments]..shuffle(Random(4)));
        expect(px.remaining, py.remaining);
        expect(
          [for (final s in px.timeline) s.remainingAfter],
          [for (final s in py.timeline) s.remainingAfter],
        );
      }
    });
  });

  group('transfers and fees', () {
    test(
      'a fee is charged once, to one account, and net worth drops by it',
      () {
        final t = Transfer(
          id: 't',
          amount: rs(300),
          fromAccountId: 'a',
          toAccountId: 'b',
          date: d('2026-03-10'),
          charges: rs(7),
        );
        final ledger = ledgerOf(transfers: [t]);
        expect(ledger.balanceOf('a'), rs(1000 - 300 - 7));
        expect(ledger.balanceOf('b'), rs(1300));
        expect(ledger.netWorth(pkr), rs(2000 - 7));
      },
    );

    test('fee on the receiving account', () {
      final t = Transfer(
        id: 't',
        amount: rs(300),
        fromAccountId: 'a',
        toAccountId: 'b',
        date: d('2026-03-10'),
        charges: rs(7),
        chargesAccountId: 'b',
      );
      final ledger = ledgerOf(transfers: [t]);
      expect(ledger.balanceOf('a'), rs(700));
      expect(ledger.balanceOf('b'), rs(1000 + 300 - 7));
    });

    test('void then un-void restores exactly; correct after un-void works', () {
      final e = entry('e1', 100, EntryType.expense);
      final v = e.voidRecord(at: 5, reason: 'dup');
      expect(ledgerOf(entries: [v]).balanceOf('a'), rs(1000));
      final back = v.unvoid();
      expect(back, e);
      expect(ledgerOf(entries: [back]).balanceOf('a'), rs(900));
      final (o, r) = back.correct(newId: 'e2', amount: rs(40));
      expect(ledgerOf(entries: [o, r]).balanceOf('a'), rs(960));
    });
  });

  group('currency mixing is loud', () {
    test('a EUR entry on a PKR account throws instead of summing', () {
      final e = LedgerEntry(
        id: 'e',
        amount: Money(500, Currency.eur),
        type: EntryType.expense,
        accountId: 'a',
        date: d('2026-03-10'),
      );
      expect(
        () => ledgerOf(entries: [e]).balanceOf('a'),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('analytics and budgets ignore other currencies, never convert', () {
      final eur = LedgerEntry(
        id: 'e',
        amount: Money(500, Currency.eur),
        type: EntryType.expense,
        accountId: 'a',
        date: d('2026-03-10'),
        categoryId: 'food',
      );
      final month = LocalMonth(2026, 3);
      expect(
        SpendCalculator.byCategory([eur], currency: pkr, month: month),
        isEmpty,
      );
      expect(
        FinanceAnalytics.incomeVsExpense(
          [eur],
          currency: pkr,
          months: [month],
        ).single.expense,
        Money.zero(pkr),
      );
    });
  });
}
