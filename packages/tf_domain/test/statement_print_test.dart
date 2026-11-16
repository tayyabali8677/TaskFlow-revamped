// ignore_for_file: prefer_const_constructors
import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);
LocalMonth m(String s) => LocalMonth.parse(s);

const currencies = [
  Currency.pkr,
  Currency.usd,
  Currency.jpy,
  Currency.cny,
  Currency.kwd,
];

Ledger randomLedger(Random rng, Currency currency) {
  final accounts = [
    for (var i = 0; i < 2; i++)
      AccountOpening(
        accountId: 'a$i',
        openingBalance: Money(rng.nextInt(2000000) - 500000, currency),
      ),
  ];
  final entries = [
    for (var i = 0; i < 40; i++)
      LedgerEntry(
        id: 'e$i',
        amount: Money(rng.nextInt(90000) + 1, currency),
        type: rng.nextBool() ? EntryType.income : EntryType.expense,
        accountId: 'a${rng.nextInt(2)}',
        date: d('2025-11-20').addDays(rng.nextInt(180)),
        categoryId: rng.nextBool() ? 'c${rng.nextInt(3)}' : null,
        description: rng.nextInt(4) == 0 ? null : 'Row $i',
      ),
  ];
  final transfers = [
    for (var i = 0; i < 4; i++)
      Transfer(
        id: 't$i',
        amount: Money(rng.nextInt(5000) + 1, currency),
        fromAccountId: 'a0',
        toAccountId: 'a1',
        date: d('2025-11-20').addDays(rng.nextInt(180)),
      ),
  ];
  return Ledger(accounts: accounts, entries: entries, transfers: transfers);
}

void main() {
  test(
      'the closing balance is the ledger balance at the month end '
      '(random months, accounts and currencies)', () {
    var checked = 0;
    for (var seed = 0; seed < 60; seed++) {
      final rng = Random(seed);
      final currency = currencies[seed % currencies.length];
      final ledger = randomLedger(rng, currency);
      final month = m('2025-11').plusMonths(rng.nextInt(8));
      for (final id in ledger.accountIds) {
        final s = StatementBuilder.build(ledger, accountId: id, month: month);
        expect(s.closing, ledger.balanceAsOf(id, month.end),
            reason: 'seed $seed $id $month');
        var running = s.opening;
        for (final line in s.lines) {
          running += line.change;
          expect(line.balance, running, reason: 'seed $seed $id $month');
        }
        expect(running, s.closing);
        checked++;
      }
    }
    expect(checked, 120);
  });

  test('the CSV rows add up: opening plus every change is the closing', () {
    for (var seed = 0; seed < 30; seed++) {
      final rng = Random(seed + 100);
      final currency = currencies[seed % currencies.length];
      final ledger = randomLedger(rng, currency);
      final month = m('2026-01').plusMonths(rng.nextInt(4));
      final s = StatementBuilder.build(ledger, accountId: 'a0', month: month);
      final rows = buildStatementCsvRows(
        statement: s,
        categoryNames: const {'c0': 'Food'},
      );
      expect(rows.first, statementCsvHeader);
      final body = rows.skip(1).toList();
      expect(body.first[1], 'opening');
      expect(body.last[1], 'closing');
      final opening = body.first[5] as int;
      final closing = body.last[5] as int;
      expect(opening, s.opening.minorUnits);
      expect(closing, s.closing.minorUnits);
      final changes = body
          .skip(1)
          .take(body.length - 2)
          .fold<int>(0, (a, r) => a + (r[4] as int));
      expect(opening + changes, closing, reason: 'seed $seed');
      expect(body.every((r) => r[6] == currency.code), isTrue);
      // Re-read through the CSV writer: every cell survives.
      final text = encodeCsv(rows);
      final back = decodeCsv(text);
      expect(back.length, rows.length);
      expect(back.last[5], '$closing');
    }
  });

  group('the printed document', () {
    final ledger = Ledger(
      accounts: [
        AccountOpening(
          accountId: 'bank',
          openingBalance: Money(10000000, Currency.pkr),
        ),
      ],
      entries: [
        LedgerEntry(
          id: 'pay',
          amount: Money(50000000, Currency.pkr),
          type: EntryType.income,
          accountId: 'bank',
          date: d('2026-03-01'),
          description: 'Salary',
          categoryId: 'salary',
        ),
        LedgerEntry(
          id: 'food',
          amount: Money(123456, Currency.pkr),
          type: EntryType.expense,
          accountId: 'bank',
          date: d('2026-03-05'),
          description: 'Groceries',
          categoryId: 'food',
        ),
        LedgerEntry(
          id: 'dup',
          amount: Money(999, Currency.pkr),
          type: EntryType.expense,
          accountId: 'bank',
          date: d('2026-03-06'),
        ).voidRecord(at: 5),
      ],
    );
    final statement = StatementBuilder.build(
      ledger,
      accountId: 'bank',
      month: m('2026-03'),
    );

    test('English: opening, every line, closing, totals', () {
      final doc = buildStatementDocument(
        statement: statement,
        accountName: 'Bank',
        categoryNames: const {'food': 'Food', 'salary': 'Salary'},
        labels: StatementLabels.english,
        generatedOn: d('2026-04-02'),
        canDraw: (_) => true,
      );
      final text = renderPrintText(doc);
      expect(doc.title, 'Statement: Bank, March 2026');
      expect(text, contains('Opening balance'));
      expect(text, contains('Closing balance'));
      expect(text, contains('Groceries'));
      expect(text, contains('Food'));
      expect(text, contains('₨\u00a0100,000.00'),
          reason: 'opening, 2 decimals');
      expect(text, contains('₨\u00a01,234.56'));
      expect(text, contains('1 voided or replaced rows'));
      expect(statement.closing.minorUnits, 10000000 + 50000000 - 123456);
      expect(statement.closing.minorUnits, 59876544);
      expect(text, contains('₨\u00a0598,765.44'));
    });

    test('Arabic: locale digits, symbol after the amount, Arabic words', () {
      final labels = StatementLabels(
        format: TfLocaleFormat('ar', nativeDigits: true),
        title: 'كشف الحساب',
        account: 'الحساب',
        period: 'الفترة',
        generated: 'تاريخ الإنشاء',
        opening: 'الرصيد الافتتاحي',
        closing: 'الرصيد الختامي',
        moneyIn: 'الداخل',
        moneyOut: 'الخارج',
        columnDate: 'التاريخ',
        columnDescription: 'الوصف',
        columnCategory: 'الفئة',
        columnChange: 'التغيير',
        columnBalance: 'الرصيد',
        uncategorised: 'بدون فئة',
        transfer: 'تحويل',
        contribution: 'مساهمة',
        repayment: 'سداد',
        edited: 'معدل',
        reversal: 'عكس',
        noTransactions: 'لا توجد معاملات.',
        byCategory: 'الإنفاق حسب الفئة',
        leftOut: (n) => '$n',
      );
      final doc = buildStatementDocument(
        statement: statement,
        accountName: 'Bank',
        categoryNames: const {},
        labels: labels,
        generatedOn: d('2026-04-02'),
        canDraw: (_) => true,
      );
      final text = renderPrintText(doc);
      expect(text, contains('الرصيد الافتتاحي'));
      expect(text, contains('مارس'));
      expect(text, contains('٢٠٢٦'), reason: 'Arabic-Indic year');
      expect(text, isNot(contains('2026')));
      expect(RegExp(r'[0-9]').hasMatch(text.replaceAll('Bank', '')), isFalse,
          reason: 'no Latin digits are left in the figures');
    });

    test('a symbol the fonts cannot draw is written as the ISO code', () {
      final doc = buildStatementDocument(
        statement: statement,
        accountName: 'Bank',
        categoryNames: const {},
        labels: StatementLabels.english,
        generatedOn: d('2026-04-02'),
      );
      final text = renderPrintText(doc);
      expect(text, contains('PKR\u00a0598,765.44'));
      expect(text, contains('PKR\u00a0-1,234.56'));
      expect(text, isNot(contains('₨')));
      expect(unsupportedScripts(doc.allText), isEmpty);
    });

    test('an empty month still reconciles and says so', () {
      final s = StatementBuilder.build(
        ledger,
        accountId: 'bank',
        month: m('2026-07'),
      );
      expect(s.lines, isEmpty);
      expect(s.opening, s.closing);
      final doc = buildStatementDocument(
        statement: s,
        accountName: 'Bank',
        categoryNames: const {},
        labels: StatementLabels.english,
        generatedOn: d('2026-08-01'),
      );
      expect(renderPrintText(doc), contains('No transactions this month.'));
    });

    test('Chinese month title', () {
      expect(
          statementMonthTitle(m('2026-03'), TfLocaleFormat('zh')), '2026年3月');
    });
  });
}
