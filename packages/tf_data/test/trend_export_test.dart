/// The finance trends output (P16, S-69) over a real database: one CSV from
/// the same `FinanceTrends` the screen draws, through the framework's
/// build-then-save path: cancel writes nothing, nothing recorded means no file.
library;

import 'dart:convert';

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

const pkr = Currency.pkr;
Money rs(int minor) => Money(minor, pkr);

final _now = DateTime(2026, 11, 16, 10);

void main() {
  late TaskFlowDatabase db;
  late ExporterRegistry registry;

  ExportContext ctx({
    Currency? currency = pkr,
    FinanceTrendPeriod period = FinanceTrendPeriod.months3,
    LocalMonth? compare,
    ExportCancellation? cancellation,
    void Function(ExportProgress)? onProgress,
  }) =>
      ExportContext(
        now: _now,
        options: ExportOptions(
          trendCurrency: currency,
          trendPeriod: period,
          trendCompareMonth: compare,
        ),
        cancellation: cancellation,
        onProgress: onProgress,
      );

  setUp(() async {
    db = openTestDatabase();
    final fx = Fixture(db);
    await fx.installDevice();
    final tombstones = TombstoneService(db, fx.sync);
    final accounts = AccountRepository(db, fx.sync, tombstones);
    final categories = FinanceCategoryRepository(db, fx.sync, tombstones);
    final txs = TransactionRepository(db, fx.sync);
    final bank = await accounts.create(
        name: 'Bank', kind: 'bank', openingBalance: rs(0));
    final food = await categories.create(name: 'Food', kind: 'expense');
    await txs.create(
      accountId: bank.id,
      type: EntryType.income,
      amount: rs(1000000),
      date: LocalDate(2026, 10, 1),
      description: 'Salary',
    );
    await txs.create(
      accountId: bank.id,
      type: EntryType.expense,
      amount: rs(123456),
      date: LocalDate(2026, 10, 5),
      description: 'Imtiaz',
      categoryId: food.id,
    );
    await txs.create(
      accountId: bank.id,
      type: EntryType.expense,
      amount: rs(20000),
      date: LocalDate(2026, 11, 2),
      description: 'Imtiaz',
      categoryId: food.id,
    );
    registry = buildExporterRegistry(db);
  });
  tearDown(() => db.close());

  test('registered alone in the trends group', () {
    expect(registry.inGroup(TrendExportIds.group).map((s) => s.id),
        [TrendExportIds.csv]);
    expect(registry[TrendExportIds.csv]!.format, ExportFormat.csv);
  });

  test('every figure of the screen, in minor units, equal to the domain',
      () async {
    final a = await registry[TrendExportIds.csv]!
        .build(ctx(compare: LocalMonth(2026, 11)));
    expect(a.fileName, 'taskflow-trends-pkr-months3-2026-11-16.csv');
    final rows = const LineSplitter()
        .convert(utf8.decode(a.bytes))
        .map((l) => l.split(','))
        .toList();
    expect(rows.first, trendsCsvHeader);
    List<String> find(String section, {String? month, String? item}) =>
        rows.firstWhere((r) =>
            r[0] == section &&
            (month == null || r[1] == month) &&
            (item == null || r[2] == item));
    expect(find('income', month: '2026-10')[3], '1000000');
    expect(find('expense', month: '2026-10')[3], '123456');
    expect(find('net_worth', month: '2026-11')[3], '856544');
    expect(find('savings_rate', month: '2026-10')[6], '8765');
    expect(find('category_total', item: 'Food')[3], '143456');
    expect(find('payee', item: 'Imtiaz')[5], '2');
    expect(find('projection', item: 'spent_so_far')[3], '20000');
    expect(find('projection', item: 'spent_so_far')[5], '16');
    expect(find('projection', item: 'projected')[3], '37500',
        reason: '20,000 over 16 of 30 days, exact; the screen rounds');
    expect(find('compare_before', month: '2026-10')[3], '123456');
    expect(find('compare_after', month: '2026-11')[3], '20000');
    expect(rows.where((r) => r[0].startsWith('weekday_total')), hasLength(7));
    expect(rows.every((r) => !r.join().contains('₨')), isTrue,
        reason: 'no symbol for a spreadsheet to parse');
  });

  test('no currency or nothing recorded in it offers no file', () async {
    expect(
        (await registry[TrendExportIds.csv]!.build(ctx(currency: null)))
            .isEmpty,
        isTrue);
    expect(
        (await registry[TrendExportIds.csv]!.build(ctx(currency: Currency.usd)))
            .isEmpty,
        isTrue);
  });

  test('a cancel while building throws and no artifact exists', () async {
    final cancel = ExportCancellation();
    ExportArtifact? artifact;
    await expectLater(
      () async {
        artifact = await registry[TrendExportIds.csv]!.build(ctx(
          cancellation: cancel,
          onProgress: (p) {
            if (p.stage == 'build') cancel.cancel();
          },
        ));
      }(),
      throwsA(isA<ExportCancelled>()),
    );
    expect(artifact, isNull);
  });
}
