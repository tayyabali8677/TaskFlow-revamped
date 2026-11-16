/// The printed monthly statement (S-68): a PDF layout and a CSV, both from the
/// `Statement` that `StatementBuilder` made, so the file and the screen read
/// the same figures.
///
/// Pure Dart. Money is integer minor units until the last moment: the PDF
/// writes it through [StatementLabels.format] (the language's digits, symbol
/// and separators), the CSV writes the minor units themselves with the ISO
/// currency code, so a spreadsheet never has to parse a symbol.
library;

import '../finance/ledger.dart' show LedgerRecordKind;
import '../finance/statement_builder.dart';
import '../format/locale_data.dart';
import '../format/locale_format.dart';
import '../value_objects/local_date.dart';
import '../value_objects/local_month.dart';
import '../value_objects/money.dart';
import 'print_layout.dart';

/// Every word the statement prints, in the person's language, and the format
/// that writes its figures and dates.
final class StatementLabels {
  const StatementLabels({
    required this.format,
    required this.title,
    required this.account,
    required this.period,
    required this.generated,
    required this.opening,
    required this.closing,
    required this.moneyIn,
    required this.moneyOut,
    required this.columnDate,
    required this.columnDescription,
    required this.columnCategory,
    required this.columnChange,
    required this.columnBalance,
    required this.uncategorised,
    required this.transfer,
    required this.contribution,
    required this.repayment,
    required this.edited,
    required this.reversal,
    required this.noTransactions,
    required this.byCategory,
    required this.leftOut,
  });

  final TfLocaleFormat format;
  final String title;
  final String account;
  final String period;
  final String generated;
  final String opening;
  final String closing;
  final String moneyIn;
  final String moneyOut;
  final String columnDate;
  final String columnDescription;
  final String columnCategory;
  final String columnChange;
  final String columnBalance;
  final String uncategorised;
  final String transfer;
  final String contribution;
  final String repayment;
  final String edited;
  final String reversal;
  final String noTransactions;
  final String byCategory;

  /// A sentence saying how many rows were left out (voided or replaced).
  final String Function(int count) leftOut;

  /// English, Latin digits, for tests and as the fallback.
  static StatementLabels english = StatementLabels(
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
    contribution: 'Savings contribution',
    repayment: 'Debt repayment',
    edited: 'edited',
    reversal: 'reversal',
    noTransactions: 'No transactions this month.',
    byCategory: 'Spending by category',
    leftOut: (n) => '$n voided or replaced rows are not on this statement.',
  );
}

/// The month written in the language: `November 2026`, `2026年11月`.
String statementMonthTitle(LocalMonth month, TfLocaleFormat format) {
  final lang = format.locale.lang;
  final text = lang == TfLang.zh
      ? '${month.year}年${month.month}月'
      : '${monthNames[lang]![month.month - 1]} ${month.year}';
  return format.digits(text);
}

String _kindWord(StatementLabels l, LedgerRecordKind kind) => switch (kind) {
      LedgerRecordKind.entry => '',
      LedgerRecordKind.transfer => l.transfer,
      LedgerRecordKind.contribution => l.contribution,
      LedgerRecordKind.repayment => l.repayment,
    };

/// A line's description as printed: its note, else what kind of record it is,
/// with the "edited" or "reversal" mark.
String statementLineText(StatementLine line, StatementLabels l) {
  final note = (line.note ?? '').trim();
  final base = note.isNotEmpty ? note : _kindWord(l, line.kind);
  final marks = [
    if (line.isCorrection) l.edited,
    if (line.isReversal) l.reversal,
  ];
  if (marks.isEmpty) return base;
  final suffix = '(${marks.join(', ')})';
  return base.isEmpty ? suffix : '$base $suffix';
}

/// The statement as a print document: summary, every line with its running
/// balance between the opening and closing rows, and the spending by category.
///
/// [categoryNames] maps a category id to its name; the empty id (and any id
/// without a name) prints as [StatementLabels.uncategorised].
///
/// [canDraw] says which code points beyond Latin-1 the PDF fonts cover. A
/// currency symbol they cannot draw (the rupee sign is in no bundled font) is
/// written as the ISO code instead, so a figure never prints as `?`.
PrintDocument buildStatementDocument({
  required Statement statement,
  required String accountName,
  required Map<String, String> categoryNames,
  required StatementLabels labels,
  required LocalDate generatedOn,
  bool Function(int rune)? canDraw,
}) {
  final l = labels;
  final f = l.format;
  String money(Money m) {
    final text = f.formatMoney(m);
    if (unsupportedScripts([text], canDraw: canDraw).isEmpty) return text;
    return '${m.currency.code}\u00a0${f.formatFixed(m.minorUnits, m.currency.decimals)}';
  }

  String category(String? id) =>
      (id == null || id.isEmpty ? null : categoryNames[id]) ?? l.uncategorised;
  final month = statementMonthTitle(statement.month, f);
  final blocks = <PrintBlock>[
    PrintHeading('${l.title}: $accountName', level: 1),
    PrintLine('${l.period}: $month'),
    PrintLine(
      '${l.generated}: ${f.formatDate(generatedOn)}',
      muted: true,
    ),
    PrintTable(
      headers: const [],
      flex: const [3, 2],
      rows: [
        [l.opening, money(statement.opening)],
        [l.moneyIn, money(statement.moneyIn)],
        [l.moneyOut, money(statement.moneyOut)],
        [l.closing, money(statement.closing)],
      ],
    ),
    if (statement.lines.isEmpty) PrintLine(l.noTransactions),
    PrintTable(
      headers: [
        l.columnDate,
        l.columnDescription,
        l.columnCategory,
        l.columnChange,
        l.columnBalance,
      ],
      flex: const [2, 5, 3, 3, 3],
      rows: [
        [
          f.formatDate(statement.month.start),
          l.opening,
          '',
          '',
          money(statement.opening),
        ],
        for (final line in statement.lines)
          [
            f.formatDate(line.date),
            statementLineText(line, l),
            line.kind == LedgerRecordKind.entry
                ? category(line.categoryId)
                : '',
            money(line.change),
            money(line.balance),
          ],
        [
          f.formatDate(statement.month.end),
          l.closing,
          '',
          '',
          money(statement.closing),
        ],
      ],
    ),
    if (statement.expenseByCategory.isNotEmpty) ...[
      PrintHeading(l.byCategory),
      PrintTable(
        headers: const [],
        flex: const [3, 2],
        rows: [
          for (final e in (statement.expenseByCategory.entries.toList()
            ..sort((a, b) {
              final byAmount = b.value.compareTo(a.value);
              return byAmount != 0 ? byAmount : a.key.compareTo(b.key);
            })))
            [category(e.key), money(e.value)],
        ],
      ),
    ],
    if (statement.audit.isNotEmpty)
      PrintLine(f.digits(l.leftOut(statement.audit.length)), muted: true),
  ];
  return PrintDocument(
    title: '${l.title}: $accountName, $month',
    blocks: blocks,
  );
}

/// The CSV header of [buildStatementCsvRows].
const List<String> statementCsvHeader = [
  'date',
  'kind',
  'description',
  'category',
  'change_minor',
  'balance_minor',
  'currency',
  'edited',
  'reversal',
  'id',
];

/// The statement as CSV rows (header first): an `opening` row, one row per
/// line, a `closing` row. Money is integer minor units, so the rows add up
/// exactly: `opening + sum(change_minor) = closing`.
List<List<Object?>> buildStatementCsvRows({
  required Statement statement,
  required Map<String, String> categoryNames,
}) {
  final code = statement.opening.currency.code;
  return [
    statementCsvHeader,
    [
      statement.month.start.toString(),
      'opening',
      null,
      null,
      null,
      statement.opening.minorUnits,
      code,
      false,
      false,
      null,
    ],
    for (final line in statement.lines)
      [
        line.date.toString(),
        line.kind.name,
        line.note,
        line.categoryId == null ? null : categoryNames[line.categoryId],
        line.change.minorUnits,
        line.balance.minorUnits,
        code,
        line.isCorrection,
        line.isReversal,
        line.recordId,
      ],
    [
      statement.month.end.toString(),
      'closing',
      null,
      null,
      null,
      statement.closing.minorUnits,
      code,
      false,
      false,
      null,
    ],
  ];
}
