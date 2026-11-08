import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);
LocalMonth m(String s) => LocalMonth.parse(s);
const pkr = Currency.pkr;
Money rs(int rupees) => Money.of(rupees, 0, pkr);

const bank = 'bank';
const wallet = 'wallet';

LedgerEntry entry(
  String id,
  int rupees, {
  EntryType type = EntryType.expense,
  String date = '2026-03-10',
  String? category,
  String account = bank,
  String? note,
}) => LedgerEntry(
  id: id,
  amount: rs(rupees),
  type: type,
  accountId: account,
  date: d(date),
  categoryId: category,
  description: note,
);

Ledger ledger({
  List<LedgerEntry> entries = const [],
  List<Transfer> transfers = const [],
  List<SavingsContribution> contributions = const [],
}) => Ledger(
  accounts: [
    AccountOpening(accountId: bank, openingBalance: rs(10000)),
    AccountOpening(accountId: wallet, openingBalance: rs(500)),
  ],
  entries: entries,
  transfers: transfers,
  contributions: contributions,
);

void main() {
  group('current basis', () {
    final entries = [
      entry('feb', 300, date: '2026-02-20'),
      entry(
        'pay',
        5000,
        type: EntryType.income,
        date: '2026-03-01',
        category: 'salary',
      ),
      entry('food1', 200, date: '2026-03-05', category: 'food'),
      entry('food2', 100, date: '2026-03-20', category: 'food'),
      entry('misc', 50, date: '2026-03-31'),
      entry('apr', 999, date: '2026-04-01'),
    ];

    test('opens, runs and closes; the arithmetic reconciles', () {
      final s = StatementBuilder.build(
        ledger(entries: entries),
        accountId: bank,
        month: m('2026-03'),
      );
      expect(s.opening, rs(9700));
      expect(s.lines.map((l) => l.recordId), ['pay', 'food1', 'food2', 'misc']);
      expect(s.lines.map((l) => l.balance), [
        rs(14700),
        rs(14500),
        rs(14400),
        rs(14350),
      ]);
      expect(s.closing, rs(14350));
      expect(s.moneyIn, rs(5000));
      expect(s.moneyOut, rs(350));
      expect(s.isAsRecorded, isFalse);
      expect(s.audit, isEmpty);
    });

    test('equals Ledger.statement and the ledger balances', () {
      final l = ledger(entries: entries);
      final s = StatementBuilder.build(l, accountId: bank, month: m('2026-03'));
      final plain = l.statement(
        bank,
        from: d('2026-03-01'),
        to: d('2026-03-31'),
      );
      expect(s.opening, plain.opening);
      expect(s.closing, plain.closing);
      expect(s.lines.map((x) => x.change), plain.lines.map((x) => x.change));
      expect(s.closing, l.balanceAsOf(bank, d('2026-03-31')));
    });

    test('totals by category net refunds; uncategorised is keyed empty', () {
      final food = entries[2];
      final refund = food.reverse(newId: 'refund', on: d('2026-03-25'));
      final s = StatementBuilder.build(
        ledger(entries: [...entries, refund]),
        accountId: bank,
        month: m('2026-03'),
      );
      expect(s.expenseByCategory['food'], rs(100)); // 200 + 100 - 200
      expect(s.expenseByCategory[''], rs(50));
      expect(s.incomeByCategory['salary'], rs(5000));
      expect(s.expenseByCategory.containsKey('salary'), isFalse);
    });

    test('a correction shows once, flagged; the original is in the audit', () {
      final food = entries[2];
      final (old, fresh) = food.correct(newId: 'food1b', amount: rs(250));
      final s = StatementBuilder.build(
        ledger(entries: [...entries.where((e) => e.id != 'food1'), old, fresh]),
        accountId: bank,
        month: m('2026-03'),
      );
      final line = s.lines.firstWhere((l) => l.recordId == 'food1b');
      expect(line.isCorrection, isTrue);
      expect(line.change, rs(-250));
      expect(s.lines.where((l) => l.recordId == 'food1'), isEmpty);
      final audit = s.audit.single;
      expect(audit.recordId, 'food1');
      expect(audit.reason, AuditReason.superseded);
      expect(audit.supersededById, 'food1b');
      expect(audit.change, rs(-200));
    });

    test('voided rows are audit only, with the reason', () {
      final voided = entries[3].voidRecord(at: 1700000000000, reason: 'dup');
      final s = StatementBuilder.build(
        ledger(entries: [...entries.where((e) => e.id != 'food2'), voided]),
        accountId: bank,
        month: m('2026-03'),
      );
      expect(s.lines.map((l) => l.recordId), ['pay', 'food1', 'misc']);
      expect(s.audit.single.reason, AuditReason.voided);
      expect(s.audit.single.voidReason, 'dup');
      expect(s.audit.single.voidedAt, 1700000000000);
      expect(s.closing, rs(14450));
    });

    test('reversals are lines of their own', () {
      final pay = entries[1];
      final back = pay.reverse(newId: 'pay-r', on: d('2026-03-15'));
      final s = StatementBuilder.build(
        ledger(entries: [...entries, back]),
        accountId: bank,
        month: m('2026-03'),
      );
      final line = s.lines.firstWhere((l) => l.recordId == 'pay-r');
      expect(line.isReversal, isTrue);
      expect(s.incomeByCategory['salary'], rs(0));
      expect(s.closing, rs(9350));
    });

    test('transfers, contributions and repayments appear as lines', () {
      final t = Transfer(
        id: 't',
        amount: rs(1000),
        fromAccountId: bank,
        toAccountId: wallet,
        date: d('2026-03-02'),
        charges: rs(10),
      );
      final c = SavingsContribution(
        id: 'c',
        goalId: 'g',
        amount: rs(400),
        kind: ContributionKind.contribution,
        date: d('2026-03-03'),
        accountId: bank,
      );
      final l = ledger(transfers: [t], contributions: [c]);
      final s = StatementBuilder.build(l, accountId: bank, month: m('2026-03'));
      expect(s.lines.map((x) => x.kind), [
        LedgerRecordKind.transfer,
        LedgerRecordKind.contribution,
      ]);
      expect(s.lines.map((x) => x.change), [rs(-1010), rs(-400)]);
      expect(s.closing, rs(8590));
      final w = StatementBuilder.build(
        l,
        accountId: wallet,
        month: m('2026-03'),
      );
      expect(w.closing, rs(1500));
      expect(w.moneyIn, rs(1000));
    });

    test('an empty month still reconciles', () {
      final s = StatementBuilder.build(
        ledger(entries: entries),
        accountId: bank,
        month: m('2026-06'),
      );
      expect(s.lines, isEmpty);
      expect(s.opening, s.closing);
      expect(s.opening, rs(13351));
    });

    test('accountTotals covers every account', () {
      final totals = StatementBuilder.accountTotals(
        ledger(entries: entries),
        m('2026-03'),
      );
      expect(totals.map((t) => t.accountId), [bank, wallet]);
      expect(totals.first.opening, rs(9700));
      expect(totals.first.closing, rs(14350));
      expect(totals.first.moneyIn, rs(5000));
      expect(totals.last.opening, rs(500));
      expect(totals.last.closing, rs(500));
    });

    test('an unknown account is an error, not an empty statement', () {
      expect(
        () => StatementBuilder.build(
          ledger(),
          accountId: 'nope',
          month: m('2026-03'),
        ),
        throwsArgumentError,
      );
    });
  });

  group('as recorded', () {
    // March spending recorded in March; one correction and one void made in
    // April, after the statement for March would have been printed.
    const endOfMarch = 1000;
    final food = entry('food', 200, date: '2026-03-05', category: 'food');
    final rent = entry('rent', 700, date: '2026-03-06');
    final dup = entry('dup', 50, date: '2026-03-07');
    final (foodOld, foodNew) = food.correct(newId: 'food2', amount: rs(260));
    final voidedDup = dup.voidRecord(at: 2000, reason: 'duplicate');
    final recordedAt = {
      'food': 100,
      'rent': 200,
      'dup': 300,
      'food2': 1500, // April
    };
    final l = ledger(entries: [foodOld, foodNew, rent, voidedDup]);

    test('shows the rows as they stood at the instant', () {
      final s = StatementBuilder.build(
        l,
        accountId: bank,
        month: m('2026-03'),
        asOfRecorded: endOfMarch,
        recordedAt: recordedAt,
      );
      expect(s.lines.map((x) => x.recordId), ['food', 'rent', 'dup']);
      expect(s.lines.map((x) => x.change), [rs(-200), rs(-700), rs(-50)]);
      expect(s.closing, rs(9050));
      expect(s.isAsRecorded, isTrue);
      expect(s.asOfRecorded, endOfMarch);
    });

    test('later corrections and voids are flagged, not hidden', () {
      final s = StatementBuilder.build(
        l,
        accountId: bank,
        month: m('2026-03'),
        asOfRecorded: endOfMarch,
        recordedAt: recordedAt,
      );
      final f = s.lines.firstWhere((x) => x.recordId == 'food');
      expect(f.correctedLater, isTrue);
      expect(f.supersededById, 'food2');
      final v = s.lines.firstWhere((x) => x.recordId == 'dup');
      expect(v.voidedLater, isTrue);
      expect(
        s.lines.firstWhere((x) => x.recordId == 'rent').correctedLater,
        isFalse,
      );
      expect(s.hasLaterCorrections, isTrue);
      // The correction itself was not on the March statement.
      expect(s.audit.single.recordId, 'food2');
      expect(s.audit.single.reason, AuditReason.recordedLater);
    });

    test('a later view equals the current basis', () {
      final later = StatementBuilder.build(
        l,
        accountId: bank,
        month: m('2026-03'),
        asOfRecorded: 9999,
        recordedAt: recordedAt,
      );
      final current = StatementBuilder.build(
        l,
        accountId: bank,
        month: m('2026-03'),
      );
      expect(
        later.lines.map((x) => x.recordId),
        current.lines.map((x) => x.recordId),
      );
      expect(later.closing, current.closing);
      expect(later.hasLaterCorrections, isFalse);
      expect(
        later.audit.map((a) => a.reason),
        containsAll([AuditReason.superseded, AuditReason.voided]),
      );
    });

    test('opening balance honours what was recorded before the month', () {
      final jan = entry('jan', 100, date: '2026-01-10');
      final lateJan = entry('late-jan', 30, date: '2026-01-11');
      final s = StatementBuilder.build(
        ledger(entries: [jan, lateJan]),
        accountId: bank,
        month: m('2026-03'),
        asOfRecorded: 500,
        recordedAt: {'jan': 100, 'late-jan': 900},
      );
      expect(s.opening, rs(9900), reason: 'late-jan was recorded afterwards');
      expect(s.audit, isEmpty, reason: 'audit lists only rows dated in March');
    });

    test('rows with no recorded time count as recorded from the start', () {
      final s = StatementBuilder.build(
        ledger(entries: [rent]),
        accountId: bank,
        month: m('2026-03'),
        asOfRecorded: 0,
      );
      expect(s.lines, hasLength(1));
    });

    test('totals by category use the as-recorded rows', () {
      final s = StatementBuilder.build(
        l,
        accountId: bank,
        month: m('2026-03'),
        asOfRecorded: endOfMarch,
        recordedAt: recordedAt,
      );
      expect(s.expenseByCategory['food'], rs(200));
      expect(s.expenseByCategory[''], rs(750));
    });
  });

  group('invariants (seeded)', () {
    for (var seed = 0; seed < 25; seed++) {
      test('seed $seed: lines reconcile and current equals the ledger', () {
        final rng = Random(seed);
        var n = 0;
        final entries = <LedgerEntry>[];
        for (var i = 0; i < 30; i++) {
          final e = entry(
            'e${n++}',
            1 + rng.nextInt(900),
            type: rng.nextInt(4) == 0 ? EntryType.income : EntryType.expense,
            date: LocalDate(2026, 2, 1).addDays(rng.nextInt(75)).toString(),
            account: rng.nextBool() ? bank : wallet,
            category: ['a', 'b', null][rng.nextInt(3)],
          );
          switch (rng.nextInt(5)) {
            case 0:
              final (o, r) = e.correct(
                newId: 'e${n++}',
                amount: rs(1 + rng.nextInt(900)),
              );
              entries.addAll([o, r]);
            case 1:
              entries
                ..add(e)
                ..add(e.reverse(newId: 'e${n++}', on: d('2026-03-20')));
            case 2:
              entries.add(e.voidRecord(at: 1));
            default:
              entries.add(e);
          }
        }
        final l = ledger(entries: entries);
        for (final month in [m('2026-02'), m('2026-03'), m('2026-04')]) {
          for (final account in [bank, wallet]) {
            final s = StatementBuilder.build(
              l,
              accountId: account,
              month: month,
            );
            var running = s.opening;
            for (final line in s.lines) {
              running += line.change;
              expect(line.balance, running);
            }
            expect(s.closing, running);
            expect(s.opening, l.balanceAsOf(account, month.start.addDays(-1)));
            expect(s.closing, l.balanceAsOf(account, month.end));
            expect(s.moneyIn - s.moneyOut, s.closing - s.opening);
            // Everything dated in the month is on the statement or the audit.
            final dated = l
                .movementsOf(account, includeExcluded: true)
                .where((x) => month.contains(x.date))
                .length;
            expect(s.lines.length + s.audit.length, dated);
          }
        }
      });
    }
  });
}
