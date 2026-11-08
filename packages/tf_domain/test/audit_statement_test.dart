// ignore_for_file: prefer_const_constructors
/// Adversarial audit of the as-recorded statement basis and reconciliation.
library;

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

const pkr = Currency.pkr;

LocalDate d(String s) => LocalDate.parse(s);
Money rs(int major) => Money(major * 100, pkr);

Ledger ledgerOf(
  List<LedgerEntry> entries, {
  List<Transfer> transfers = const [],
}) => Ledger(
  accounts: [
    AccountOpening(accountId: 'a', openingBalance: rs(1000)),
    AccountOpening(accountId: 'b', openingBalance: rs(0)),
  ],
  entries: entries,
  transfers: transfers,
);

void main() {
  final march = LocalMonth(2026, 3);
  final e = LedgerEntry(
    id: 'e1',
    amount: rs(100),
    type: EntryType.expense,
    accountId: 'a',
    date: d('2026-03-10'),
  );

  group('as-recorded basis', () {
    test(
      'a later correction is flagged, not applied, at an earlier instant',
      () {
        final (orig, repl) = e.correct(newId: 'e2', amount: rs(150));
        final ledger = ledgerOf([orig, repl]);
        final recordedAt = {'e1': 100, 'e2': 300};

        final early = StatementBuilder.build(
          ledger,
          accountId: 'a',
          month: march,
          asOfRecorded: 200,
          recordedAt: recordedAt,
        );
        expect(early.closing, rs(900));
        expect(early.lines.single.recordId, 'e1');
        expect(early.lines.single.correctedLater, isTrue);
        expect(early.lines.single.supersededById, 'e2');
        expect(early.audit.single.recordId, 'e2');
        expect(early.audit.single.reason, AuditReason.recordedLater);

        final late = StatementBuilder.build(
          ledger,
          accountId: 'a',
          month: march,
          asOfRecorded: 400,
          recordedAt: recordedAt,
        );
        expect(late.closing, rs(850));
        expect(late.lines.single.recordId, 'e2');
        expect(late.audit.single.recordId, 'e1');
        expect(late.audit.single.reason, AuditReason.superseded);

        final current = StatementBuilder.build(
          ledger,
          accountId: 'a',
          month: march,
        );
        expect(current.closing, ledger.balanceAsOf('a', march.end));
        expect(current.closing, late.closing);
      },
    );

    test('void boundary is inclusive and the instant before still counts', () {
      final voided = e.voidRecord(at: 250);
      final ledger = ledgerOf([voided]);
      final rec = {'e1': 100};
      Statement at(int t) => StatementBuilder.build(
        ledger,
        accountId: 'a',
        month: march,
        asOfRecorded: t,
        recordedAt: rec,
      );
      expect(at(249).closing, rs(900));
      expect(at(249).lines.single.voidedLater, isTrue);
      expect(at(250).closing, rs(1000));
      expect(at(250).audit.single.reason, AuditReason.voided);
      expect(at(99).closing, rs(1000));
      expect(at(99).audit.single.reason, AuditReason.recordedLater);
      expect(at(100).closing, rs(900));
    });

    test('opening, lines and closing always reconcile, any instant', () {
      final (o1, r1) = e.correct(newId: 'e2', amount: rs(30));
      final prior = LedgerEntry(
        id: 'p',
        amount: rs(200),
        type: EntryType.income,
        accountId: 'a',
        date: d('2026-02-15'),
      );
      final t = Transfer(
        id: 't',
        amount: rs(50),
        fromAccountId: 'a',
        toAccountId: 'b',
        date: d('2026-03-12'),
        charges: rs(2),
      );
      final ledger = ledgerOf([prior, o1, r1], transfers: [t]);
      final rec = {'p': 10, 'e1': 100, 'e2': 300, 't': 150};
      for (final at in [0, 10, 99, 100, 149, 150, 299, 300, 10000]) {
        final s = StatementBuilder.build(
          ledger,
          accountId: 'a',
          month: march,
          asOfRecorded: at,
          recordedAt: rec,
        );
        var running = s.opening;
        for (final l in s.lines) {
          running += l.change;
          expect(l.balance, running, reason: 'at $at');
        }
        expect(s.closing, running, reason: 'at $at');
        expect(s.moneyIn - s.moneyOut, s.closing - s.opening, reason: 'at $at');
      }
    });

    test('a transfer fee is netted once into the fee-bearing account line', () {
      final t = Transfer(
        id: 't',
        amount: rs(50),
        fromAccountId: 'a',
        toAccountId: 'b',
        date: d('2026-03-12'),
        charges: rs(2),
        chargesAccountId: 'b',
      );
      final ledger = ledgerOf([], transfers: [t]);
      final a = StatementBuilder.build(ledger, accountId: 'a', month: march);
      final b = StatementBuilder.build(ledger, accountId: 'b', month: march);
      expect(a.moneyOut, rs(50));
      expect(a.moneyIn, Money.zero(pkr));
      // One transfer is one line per account: 50 in less the 2 fee.
      expect(b.lines.length, 1);
      expect(b.moneyIn, rs(48));
      expect(b.moneyOut, Money.zero(pkr));
      expect(a.closing + b.closing, rs(1000 - 2));
    });
  });

  group('reconciliation', () {
    test('difference is stated - computed and the suggestion closes it', () {
      final r = AccountReconciliation.compare(rs(900), rs(950));
      expect(r.difference, rs(50));
      expect(r.suggestedAdjustment!.type, EntryType.income);
      expect(r.suggestedAdjustment!.amount, rs(50));
      final r2 = AccountReconciliation.compare(rs(900), rs(-5));
      expect(r2.suggestedAdjustment!.type, EntryType.expense);
      expect(r2.suggestedAdjustment!.amount, rs(905));
      expect(AccountReconciliation.compare(rs(1), rs(1)).isReconciled, isTrue);
      expect(
        () => AccountReconciliation.compare(rs(1), Money(100, Currency.usd)),
        throwsArgumentError,
      );
    });
  });
}
