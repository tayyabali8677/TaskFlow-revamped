// ignore_for_file: prefer_const_constructors
/// Statements, P16 (S-68): the recorded instant read from v7 ids, the month
/// against the month before on either basis, and the print layout's basis
/// line, later-correction marks and comparison table.
library;

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

const pkr = Currency.pkr;
LocalDate d(String s) => LocalDate.parse(s);
Money rs(int major) => Money(major * 100, pkr);

String v7(DateTime at) => Uuid.v7(at: at).toString();

void main() {
  final feb = LocalMonth(2026, 2);
  final march = LocalMonth(2026, 3);
  final marchEnd = DateTime.utc(2026, 4).millisecondsSinceEpoch - 1;
  final febEnd = DateTime.utc(2026, 3).millisecondsSinceEpoch - 1;

  // Food on 10 March entered on 10 March, corrected on 5 April; rent on
  // 2 February; a late entry for 20 March typed on 3 April.
  final foodId = v7(DateTime.utc(2026, 3, 10, 12));
  final fixId = v7(DateTime.utc(2026, 4, 5, 12));
  final rentId = v7(DateTime.utc(2026, 2, 2, 12));
  final lateId = v7(DateTime.utc(2026, 4, 3, 12));
  final food = LedgerEntry(
    id: foodId,
    amount: rs(100),
    type: EntryType.expense,
    accountId: 'a',
    date: d('2026-03-10'),
    categoryId: 'food',
    description: 'Groceries',
  );
  final (orig, fixed) = food.correct(newId: fixId, amount: rs(150));
  final ledger = Ledger(
    accounts: [AccountOpening(accountId: 'a', openingBalance: rs(1000))],
    entries: [
      orig,
      fixed,
      LedgerEntry(
        id: rentId,
        amount: rs(300),
        type: EntryType.expense,
        accountId: 'a',
        date: d('2026-02-02'),
        categoryId: 'rent',
      ),
      LedgerEntry(
        id: lateId,
        amount: rs(40),
        type: EntryType.expense,
        accountId: 'a',
        date: d('2026-03-20'),
        categoryId: 'food',
        description: 'Taxi',
      ),
      LedgerEntry(
        id: 'imported-1',
        amount: rs(5),
        type: EntryType.expense,
        accountId: 'a',
        date: d('2026-03-01'),
      ),
    ],
  );
  final recordedAt = StatementBuilder.recordedAtFromIds(ledger);

  test('the recorded instant is the v7 id time; other ids are absent', () {
    expect(Uuid.v7Millis(foodId),
        DateTime.utc(2026, 3, 10, 12).millisecondsSinceEpoch);
    expect(Uuid.v7Millis('imported-1'), isNull);
    expect(Uuid.v7Millis(Uuid.v5(Uuid.parse(rentId), 'x').toString()), isNull);
    expect(recordedAt.keys, containsAll([foodId, fixId, rentId, lateId]));
    expect(recordedAt.containsKey('imported-1'), isFalse,
        reason: 'counts as recorded from the beginning');
  });

  test(
      'as recorded at the month end: the original amount, marked, and '
      'late entries left out', () {
    final s = StatementBuilder.build(
      ledger,
      accountId: 'a',
      month: march,
      asOfRecorded: marchEnd,
      recordedAt: recordedAt,
    );
    expect(s.isAsRecorded, isTrue);
    final groceries = s.lines.singleWhere((l) => l.note == 'Groceries');
    expect(groceries.change, rs(-100));
    expect(groceries.correctedLater, isTrue);
    expect(s.lines.any((l) => l.note == 'Taxi'), isFalse);
    expect(
      s.audit.where((a) => a.reason == AuditReason.recordedLater).length,
      2,
      reason: 'the correction and the late taxi',
    );
    // Opening 700 (1,000 less February's rent), less 5 and 100.
    expect(s.closing, rs(595));
    final now = StatementBuilder.build(ledger, accountId: 'a', month: march);
    expect(now.closing, rs(505), reason: 'as corrected: 150 and the taxi');
    expect(now.closing, ledger.balanceAsOf('a', march.end));
  });

  test('the month against the month before, on either basis', () {
    final current = StatementBuilder.compareWithPrevious(
      ledger,
      accountId: 'a',
      month: march,
    );
    expect(current.before.month, feb);
    expect(current.before.closing, rs(700));
    expect(current.after.opening, current.before.closing);
    expect(current.closingChange, rs(505) - rs(700));
    expect(current.moneyOutChange, rs(195) - rs(300));
    expect(current.categories.map((c) => c.categoryId), ['rent', 'food', '']);
    expect(current.categories.first.before, rs(300));
    expect(current.categories.first.after, rs(0));

    final recorded = StatementBuilder.compareWithPrevious(
      ledger,
      accountId: 'a',
      month: march,
      asOfRecorded: (m) => m == march ? marchEnd : febEnd,
      recordedAt: recordedAt,
    );
    expect(recorded.after.isAsRecorded, isTrue);
    expect(recorded.before.isAsRecorded, isTrue);
    expect(recorded.after.closing, rs(595));
    expect(recorded.closingChange, rs(595) - rs(700));
  });

  group('print layout', () {
    test('says its basis, marks later corrections, compares months', () {
      final s = StatementBuilder.build(
        ledger,
        accountId: 'a',
        month: march,
        asOfRecorded: marchEnd,
        recordedAt: recordedAt,
      );
      final doc = buildStatementDocument(
        statement: s,
        accountName: 'Bank',
        categoryNames: const {'food': 'Food', 'rent': 'Rent'},
        labels: StatementLabels(
          format: TfLocaleFormat('en'),
          title: 'Statement',
          account: 'Account',
          period: 'Period',
          generated: 'Generated',
          opening: 'Opening balance',
          closing: 'Closing balance',
          moneyIn: 'Money in',
          moneyOut: 'Money out',
          columnDate: 'Date',
          columnDescription: 'Description',
          columnCategory: 'Category',
          columnChange: 'Change',
          columnBalance: 'Balance',
          uncategorised: 'Uncategorised',
          transfer: 'Transfer',
          contribution: 'Contribution',
          repayment: 'Repayment',
          edited: 'edited',
          reversal: 'reversal',
          noTransactions: 'None.',
          byCategory: 'By category',
          leftOut: (n) => '$n left out.',
          enteredLater: (n) => '$n entered later.',
        ),
        generatedOn: d('2026-04-10'),
        canDraw: (_) => true,
        comparison: StatementBuilder.compareWithPrevious(
          ledger,
          accountId: 'a',
          month: march,
          asOfRecorded: (m) => m == march ? marchEnd : febEnd,
          recordedAt: recordedAt,
        ),
      );
      final text = renderPrintText(doc);
      expect(text, contains('Basis: as recorded at the end of the month'));
      expect(text, contains('Groceries (corrected later)'));
      expect(text, contains('Against the month before'));
      expect(text, contains('February 2026'));
      expect(text, contains('2 entered later.'));
      expect(text, isNot(contains('left out.')),
          reason: 'nothing was voided or replaced by the month end');
    });

    test(
        'Arabic and Urdu keep their digits and the ISO fallback in the '
        'comparison', () {
      for (final lang in ['ar', 'ur']) {
        final labels = StatementLabels.english;
        final arabic = StatementLabels(
          format: TfLocaleFormat(lang, nativeDigits: true),
          title: labels.title,
          account: labels.account,
          period: labels.period,
          generated: labels.generated,
          opening: labels.opening,
          closing: labels.closing,
          moneyIn: labels.moneyIn,
          moneyOut: labels.moneyOut,
          columnDate: labels.columnDate,
          columnDescription: labels.columnDescription,
          columnCategory: labels.columnCategory,
          columnChange: labels.columnChange,
          columnBalance: labels.columnBalance,
          uncategorised: labels.uncategorised,
          transfer: labels.transfer,
          contribution: labels.contribution,
          repayment: labels.repayment,
          edited: labels.edited,
          reversal: labels.reversal,
          noTransactions: labels.noTransactions,
          byCategory: labels.byCategory,
          leftOut: (n) => '',
        );
        final doc = buildStatementDocument(
          statement: StatementBuilder.build(
            ledger,
            accountId: 'a',
            month: march,
          ),
          accountName: 'Bank',
          categoryNames: const {},
          labels: arabic,
          generatedOn: d('2026-04-10'),
          // Naskh: no rupee sign.
          canDraw: (rune) => rune != 0x20A8,
          comparison: StatementBuilder.compareWithPrevious(
            ledger,
            accountId: 'a',
            month: march,
          ),
        );
        final text = renderPrintText(doc);
        expect(text, contains('PKR'), reason: lang);
        expect(text, isNot(contains('₨')), reason: lang);
        expect(RegExp(r'[0-9]').hasMatch(text), isFalse,
            reason: '$lang: no Latin digits in the figures or months');
      }
    });
  });
}
