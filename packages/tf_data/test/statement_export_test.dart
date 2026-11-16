/// The monthly statement outputs (P15-T06, S-68) over a real database: PDF and
/// CSV from the same `Statement` the screen shows, in the framework's one
/// build-then-save path: progress, cancel writes nothing, empty means no file.
library;

import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

const pkr = Currency.pkr;
Money rs(int minor) => Money(minor, pkr);

final _now = DateTime(2026, 4, 2, 10);
final _march = LocalMonth(2026, 3);

PdfFontSet _fonts() => PdfFontSet(
      naskhRegular:
          File('../tf_ui/fonts/NotoNaskhArabic-Regular.ttf').readAsBytesSync(),
      naskhBold:
          File('../tf_ui/fonts/NotoNaskhArabic-Bold.ttf').readAsBytesSync(),
    );

/// The visible text of an uncompressed PDF: the strings of its text-showing
/// operators, in order.
String _pdfText(List<int> bytes) {
  final raw = latin1.decode(bytes);
  final out = StringBuffer();
  for (final m
      in RegExp(r'\[?\(((?:\\.|[^\\)])*)\)\]?\s*TJ?').allMatches(raw)) {
    out.write(m[1]);
    out.write(' ');
  }
  return out.toString();
}

void main() {
  late TaskFlowDatabase db;
  late Fixture fx;
  late TombstoneService tombstones;
  late AccountRepository accounts;
  late FinanceCategoryRepository categories;
  late TransactionRepository txs;
  late AccountRow bank;

  ExportContext ctx({
    String? accountId,
    LocalMonth? month,
    StatementLabels? labels,
    ExportCancellation? cancellation,
    void Function(ExportProgress)? onProgress,
    bool bom = false,
  }) =>
      ExportContext(
        now: _now,
        options: ExportOptions(
          statementAccountId: accountId ?? bank.id,
          statementMonth: month ?? _march,
          statementLabels: labels,
          csvUtf8Bom: bom,
        ),
        cancellation: cancellation,
        onProgress: onProgress,
      );

  setUp(() async {
    db = openTestDatabase();
    fx = Fixture(db);
    await fx.installDevice();
    tombstones = TombstoneService(db, fx.sync);
    accounts = AccountRepository(db, fx.sync, tombstones);
    categories = FinanceCategoryRepository(db, fx.sync, tombstones);
    txs = TransactionRepository(db, fx.sync);
    bank = await accounts.create(
        name: 'Bank', kind: 'bank', openingBalance: rs(1000000));
    final food = await categories.create(name: 'Food', kind: 'expense');
    await txs.create(
      accountId: bank.id,
      type: EntryType.income,
      amount: rs(500000),
      date: LocalDate(2026, 3, 1),
      description: 'Salary',
    );
    await txs.create(
      accountId: bank.id,
      type: EntryType.expense,
      amount: rs(123456),
      date: LocalDate(2026, 3, 5),
      description: 'Groceries',
      categoryId: food.id,
    );
    await txs.create(
      accountId: bank.id,
      type: EntryType.expense,
      amount: rs(99900),
      date: LocalDate(2026, 4, 2),
      description: 'April rent',
    );
  });
  tearDown(() => db.close());

  late ExporterRegistry registry;
  setUp(() => registry = buildExporterRegistry(db, compressPdf: false));

  test('both outputs are registered in the statement group', () {
    expect(registry.inGroup(StatementExportIds.group).map((s) => s.id),
        [StatementExportIds.pdf, StatementExportIds.csv]);
    expect(registry[StatementExportIds.pdf]!.format, ExportFormat.pdf);
    expect(registry[StatementExportIds.csv]!.format, ExportFormat.csv);
  });

  test('the CSV opens at the opening balance and closes at the ledger balance',
      () async {
    final a = await registry[StatementExportIds.csv]!.build(ctx());
    expect(a.fileName, 'taskflow-statement-2026-03-2026-04-02.csv');
    expect(a.recordCount, 2);
    final rows = decodeCsv(utf8.decode(a.bytes));
    expect(rows.first, statementCsvHeader);
    expect(rows[1][1], 'opening');
    expect(rows[1][5], '1000000');
    expect(rows[2][2], 'Salary');
    expect(rows[2][4], '500000');
    expect(rows[3][2], 'Groceries');
    expect(rows[3][3], 'Food');
    expect(rows[3][4], '-123456');
    expect(rows[3][5], '1376544');
    expect(rows.last[1], 'closing');
    final closing = int.parse(rows.last[5]);
    final live = await LedgerReadModel(db).snapshot();
    expect(
        rs(closing), live.ledger.balanceAsOf(bank.id, LocalDate(2026, 3, 31)));
    expect(rows.skip(1).every((r) => r[6] == 'PKR'), isTrue);
  });

  test('the CSV can start with a byte order mark for Excel', () async {
    final a = await registry[StatementExportIds.csv]!.build(ctx(bom: true));
    expect(a.bytes.take(3), [0xEF, 0xBB, 0xBF]);
  });

  test('the PDF carries the opening, the lines and the closing balance',
      () async {
    final a = await registry[StatementExportIds.pdf]!.build(ctx());
    expect(a.mimeType, 'application/pdf');
    expect(a.recordCount, 2);
    expect(latin1.decode(a.bytes).startsWith('%PDF'), isTrue);
    final text = _pdfText(a.bytes);
    expect(text, contains('Groceries'));
    expect(text, contains('Opening balance'));
    expect(text, contains('Closing balance'));
    expect(text, contains('13,765.44'));
    expect(text, contains('10,000.00'));
    expect(text, contains('Statement: Bank'));
  });

  test('no figure needs a glyph the fonts lack: the rupee sign becomes PKR',
      () async {
    final withFonts = buildExporterRegistry(
      db,
      compressPdf: false,
      pdfFonts: _fonts(),
    );
    final a = await withFonts[StatementExportIds.pdf]!.build(ctx());
    expect(a.warnings, isEmpty);
    expect(_pdfText(a.bytes), contains('PKR'));
    expect(_pdfText(a.bytes), isNot(contains('?')));
  });

  test('Arabic and Urdu text is embedded with Naskh, not replaced by ?',
      () async {
    final withFonts = buildExporterRegistry(
      db,
      compressPdf: false,
      pdfFonts: _fonts(),
    );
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
    final a = await withFonts[StatementExportIds.pdf]!.build(
      ctx(labels: labels),
    );
    expect(a.warnings, isEmpty);
    expect(latin1.decode(a.bytes), contains('NotoNaskhArabic'));
    // Without the fonts the same labels are reported as undrawable.
    final plain = await registry[StatementExportIds.pdf]!.build(
      ctx(labels: labels),
    );
    expect(plain.warnings, contains('script-arabic'));
  });

  test('progress is reported in steps and ends complete', () async {
    final seen = <ExportProgress>[];
    await registry[StatementExportIds.pdf]!.build(ctx(onProgress: seen.add));
    expect(seen, isNotEmpty);
    expect(seen.first.done, 0);
    expect(seen.last.done, seen.last.total);
    final dones = seen.map((p) => p.done).toList();
    expect(dones, [...dones]..sort());
  });

  test('a cancel while building throws and no artifact exists', () async {
    for (final id in [StatementExportIds.pdf, StatementExportIds.csv]) {
      final cancel = ExportCancellation();
      ExportArtifact? artifact;
      await expectLater(
        () async {
          artifact = await registry[id]!.build(ctx(
            cancellation: cancel,
            onProgress: (p) {
              if (p.stage == 'build') cancel.cancel();
            },
          ));
        }(),
        throwsA(isA<ExportCancelled>()),
        reason: id,
      );
      expect(artifact, isNull, reason: '$id wrote nothing');
    }
  });

  test('a month with no lines, or an unknown account, offers no file',
      () async {
    final july = await registry[StatementExportIds.pdf]!
        .build(ctx(month: LocalMonth(2026, 7)));
    expect(july.isEmpty, isTrue);
    final ghost = await registry[StatementExportIds.csv]!
        .build(ctx(accountId: 'no-such-account'));
    expect(ghost.isEmpty, isTrue);
    final unset = await registry[StatementExportIds.csv]!.build(
      ExportContext(now: _now),
    );
    expect(unset.isEmpty, isTrue);
  });

  test('exporting never writes: the ledger is the same afterwards', () async {
    final before = (await LedgerReadModel(db).snapshot()).balances();
    await registry[StatementExportIds.pdf]!.build(ctx());
    await registry[StatementExportIds.csv]!.build(ctx());
    expect((await LedgerReadModel(db).snapshot()).balances(), before);
  });

  test(
      'as recorded at the month end: late rows left out, basis printed, '
      'the month before compared (P16)', () async {
    final snap = await LedgerReadModel(db).snapshot();
    final march = snap.ledger
        .movementsOf(bank.id)
        .where((m) => _march.contains(m.date))
        .toList();
    final end = DateTime.utc(2026, 4).millisecondsSinceEpoch - 1;
    // The salary was entered in March, the groceries only after it ended.
    final salary = march.firstWhere((m) => m.note == 'Salary').recordId;
    final groceries = march.firstWhere((m) => m.note == 'Groceries').recordId;
    ExportContext recorded() => ExportContext(
          now: _now,
          options: ExportOptions(
            statementAccountId: bank.id,
            statementMonth: _march,
            statementAsRecorded: true,
            statementRecordedAt: {salary: end - 10, groceries: end + 10},
            statementMonthEnd: (m) =>
                DateTime.utc(m.year, m.month + 1).millisecondsSinceEpoch - 1,
          ),
        );
    final csv = await registry[StatementExportIds.csv]!.build(recorded());
    expect(
        csv.fileName, 'taskflow-statement-2026-03-as-recorded-2026-04-02.csv');
    expect(csv.recordCount, 1, reason: 'the groceries were entered later');
    final pdf = await registry[StatementExportIds.pdf]!.build(recorded());
    final text = _pdfText(pdf.bytes);
    expect(text, contains('Basis: as recorded at the end of the month'));
    expect(text, contains('Against the month before'));
    expect(text, contains('February 2026'));
    final current = await registry[StatementExportIds.pdf]!.build(ctx());
    expect(_pdfText(current.bytes), contains('Basis: as corrected'));
  });
}
