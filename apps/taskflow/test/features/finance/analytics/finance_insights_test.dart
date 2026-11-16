/// Finance trends insights (P16, S-69): savings rate, this month's projection
/// with its basis and no false precision, top payees, the weekday pattern in
/// the week order, the month comparison, and the trends CSV through the
/// export framework. Each chart's numbers equal the domain's; one lead accent;
/// the layout at 360 px and 2x text; the accessibility guidelines.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/analytics/chart_painters.dart';
import 'package:taskflow/src/features/finance/analytics/finance_analytics_providers.dart';
import 'package:taskflow/src/features/finance/analytics/finance_analytics_screen.dart';
import 'package:taskflow/src/features/finance/currency_context.dart';
import 'package:taskflow/src/features/settings/data_backup/file_gateway.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../support/pump_app.dart';
import '../finance_harness.dart';

final class _Gateway implements FileGateway {
  final List<({String name, Uint8List bytes})> saved = [];

  @override
  Future<PickedFile?> pickFile({
    required String dialogTitle,
    required int maxBytes,
  }) async =>
      null;

  @override
  Future<bool> saveFile({
    required String dialogTitle,
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    saved.add((name: fileName, bytes: bytes));
    return true;
  }
}

/// Today is 1 November 2026 unless a test pins another day.
Future<void> _seed(FinanceSeed s) async {
  final bank = await s.account('Bank', opening: 1000000);
  final food = await s.category('Food');
  final rent = await s.category('Rent');
  await s.income(bank, 900000, description: 'Salary', daysAgo: 40); // 22 Sep
  await s.income(bank, 900000, description: 'Salary', daysAgo: 9); // 23 Oct
  await s.expense(bank, 250000,
      category: rent, description: 'Landlord', daysAgo: 38); // 24 Sep
  await s.expense(bank, 60000,
      category: food, description: 'Imtiaz', daysAgo: 37); // 25 Sep
  await s.expense(bank, 30000,
      category: food, description: ' imtiaz', daysAgo: 8); // 24 Oct
  await s.expense(bank, 45000,
      category: food, description: 'Daraz', daysAgo: 3); // 29 Oct
  await s.expense(bank, 20000,
      category: food, description: 'Imtiaz', daysAgo: 0); // 1 Nov
}

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 4000),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  LocalDate? today,
  _Gateway? gateway,
}) =>
    openFinance(
      tester,
      const FinanceAnalyticsScreen(),
      platform: platform,
      size: size,
      textScale: textScale,
      brightness: brightness,
      seed: _seed,
      today: today,
      overrides: [
        fileGatewayProvider.overrideWithValue(gateway ?? _Gateway()),
      ],
    );

String _rs(int minor) => moneyLabel(Money(minor, Currency.pkr));

T _painter<T extends CustomPainter>(WidgetTester tester, String chartKey) =>
    tester
        .widgetList<CustomPaint>(find.descendant(
          of: find.byKey(ValueKey('chart-$chartKey')),
          matching: find.byType(CustomPaint),
        ))
        .map((w) => w.painter)
        .whereType<T>()
        .single;

Future<void> _showNumbers(WidgetTester tester, String chartKey) async {
  final button = find.byKey(ValueKey('chart-$chartKey-numbers'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

List<(String, String)> _table(WidgetTester tester, String chartKey) {
  final table = find.byKey(ValueKey('chart-$chartKey-table'));
  final rows = tester.widgetList<Row>(find.descendant(
    of: table,
    matching: find.byType(Row),
  ));
  String textOf(Widget w) => switch (w) {
        Text(:final data) => data!,
        Flexible(:final child) => textOf(child),
        _ => '',
      };
  return [
    for (final row in rows)
      (textOf(row.children.first), textOf(row.children.last)),
  ];
}

String _summary(WidgetTester tester, String chartKey) =>
    tester.widget<Text>(find.byKey(ValueKey('chart-$chartKey-summary'))).data!;

Future<void> _pause(AppHarness h) async {
  for (var i = 0; i < 10; i++) {
    await h.tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await h.tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  tearDown(() => testLocale = null);

  testWidgets('savings rate: the figure and every month equal the domain',
      (tester) async {
    final h = await _open(tester);
    final t = h.container.read(financeTrendsProvider).requireValue;
    final bp = t.savingsRateBasisPoints!;
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('savings-figure'))).data,
      '${bp ~/ 100}%',
    );
    await _showNumbers(tester, 'savings-rate');
    final table = _table(tester, 'savings-rate');
    expect(table, hasLength(t.months.length));
    // October: 9,000.00 in, 750.00 out: 91%.
    expect(table.firstWhere((r) => r.$1 == 'Oct 2026').$2,
        '91% (${_rs(900000)} in, ${_rs(75000)} out)');
    expect(table.firstWhere((r) => r.$1 == 'Aug 2026').$2,
        'No income, so no rate');
    await unmount(tester);
  });

  testWidgets('projection on the first day says it is too early',
      (tester) async {
    await _open(tester);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('projection-figure'))).data,
      'Spent ${_rs(20000)} so far. Check back after the second day for a '
      'projection.',
    );
    expect(find.byKey(const ValueKey('projection-basis')), findsNothing);
    await unmount(tester);
  });

  testWidgets('projection is rounded and shown with its basis', (tester) async {
    final h = await _open(tester, today: LocalDate(2026, 11, 16));
    final p = h.container.read(financeTrendsProvider).requireValue.projection!;
    // 200.00 in 16 of 30 days is 375.00 at that pace: shown as about 380.00.
    expect(p.projected, const Money(37500, Currency.pkr));
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('projection-figure'))).data,
      'About ${_rs(38000)} by the end of Nov 2026',
    );
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('projection-basis'))).data,
      'Based on ${_rs(20000)} spent in 16 of 30 days, at the same pace every '
      'day. Rounded, because a few days of spending are only a guide.',
    );
    expect(find.textContaining(_rs(37500)), findsNothing,
        reason: 'the exact straight line is never shown as a figure');
    await unmount(tester);
  });

  testWidgets('top payees fold the spelling and equal the domain',
      (tester) async {
    final h = await _open(tester);
    final t = h.container.read(financeTrendsProvider).requireValue;
    await _showNumbers(tester, 'top-payees');
    final table = _table(tester, 'top-payees');
    expect(
        table.map((r) => r.$1), [for (final p in t.topPayees) p.description]);
    expect(table.first, ('Landlord', '${_rs(250000)}, 1 payment'));
    expect(table[1], ('Imtiaz', '${_rs(110000)}, 3 payments'));
    expect(_summary(tester, 'top-payees'),
        'Landlord is the biggest at ${_rs(250000)}.');
    await unmount(tester);
  });

  testWidgets('weekday pattern: bars are the averages, in week order',
      (tester) async {
    final h = await _open(tester);
    final t = h.container.read(financeTrendsProvider).requireValue;
    final bars = _painter<BarsPainter>(tester, 'weekday-pattern');
    expect(bars.series.single, hasLength(7));
    expect(bars.colors, [
      chartLead(TfColorSet.of(
          tester.element(find.byKey(const ValueKey('chart-weekday-pattern')))))
    ]);
    // The week starts where the Calendar's does: Sunday in English.
    expect(bars.xLabels.first, 'Sun');
    final sunday = t.weekdays.firstWhere((w) => w.weekday == 7);
    expect(bars.series.single.first, sunday.average.minorUnits.toDouble());
    await _showNumbers(tester, 'weekday-pattern');
    expect(_table(tester, 'weekday-pattern'), hasLength(7));
    await unmount(tester);
  });

  testWidgets('month comparison: last month by default, then a chosen one',
      (tester) async {
    final h = await _open(tester);
    expect(
      _summary(tester, 'month-compare'),
      'Spending in Oct 2026 was ${_rs(75000)}, against ${_rs(310000)} in '
      'Sep 2026: ${_rs(235000)} less (75%).',
    );
    final bars = _painter<BarsPainter>(tester, 'month-compare');
    final c = TfColorSet.of(
        tester.element(find.byKey(const ValueKey('chart-month-compare'))));
    expect(bars.colors, [chartNeutral(c, 0), chartLead(c)],
        reason: 'the later month is the lead, the earlier a neutral step');
    expect(find.byKey(const ValueKey('compare-not-over')), findsNothing);
    h.container
        .read(financeCompareMonthProvider.notifier)
        .set(LocalMonth(2026, 11));
    await tester.pumpAndSettle();
    expect(
        find.text('Nov 2026 is not over yet, so it holds fewer days than '
            'the month before.'),
        findsOneWidget);
    await _showNumbers(tester, 'month-compare');
    expect(_table(tester, 'month-compare').first,
        ('Food', '${_rs(75000)} then ${_rs(20000)}'));
    await unmount(tester);
  });

  testWidgets('Export CSV writes the trends through the export framework',
      (tester) async {
    final gateway = _Gateway();
    final h = await _open(tester, gateway: gateway);
    final t = h.container.read(financeTrendsProvider).requireValue;
    await tester.tap(find.byKey(const ValueKey('finance-trends-export')));
    await _pause(h);
    await tester.pumpAndSettle();
    expect(gateway.saved, hasLength(1));
    final file = gateway.saved.single;
    expect(file.name, startsWith('taskflow-trends-pkr-months6-'));
    final rows = decodeCsv(utf8.decode(file.bytes));
    expect(rows.first, trendsCsvHeader);
    final last = rows.lastWhere((r) => r[0] == 'net_worth');
    expect(last[3], '${t.netWorth.last.netWorth.minorUnits}');
    expect(rows.where((r) => r[0] == 'payee'), hasLength(t.topPayees.length));
    expect(rows.where((r) => r[0] == 'compare_after'), isNotEmpty,
        reason: 'the comparison on screen is in the file too');
    await unmount(tester);
  });

  for (final platform in TfPlatformKind.values) {
    testWidgets(
        'at 360 px and 2x text every insight chart lays out '
        '(${platform.name})', (tester) async {
      await _open(
        tester,
        platform: platform,
        size: const Size(360, 800),
        textScale: 2,
      );
      final list = find
          .descendant(
            of: find.byKey(const ValueKey('finance-analytics-scroll')),
            matching: find.byType(Scrollable),
          )
          .first;
      for (final key in [
        'savings-rate',
        'projection',
        'month-compare',
        'top-payees',
        'weekday-pattern',
      ]) {
        await tester.scrollUntilVisible(
          find.byKey(ValueKey('chart-$key')),
          300,
          scrollable: list,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: key);
      }
      await unmount(tester);
    });
  }

  group('accessibility guidelines with data', () {
    for (final platform in TfPlatformKind.values) {
      for (final brightness in Brightness.values) {
        testWidgets('${platform.name}, ${brightness.name}', (tester) async {
          final handle = tester.ensureSemantics();
          await _open(
            tester,
            platform: platform,
            brightness: brightness,
            size: const Size(1280, 4000),
          );
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          if (platform == TfPlatformKind.android) {
            await expectLater(
                tester, meetsGuideline(androidTapTargetGuideline));
          }
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          handle.dispose();
          await unmount(tester);
        });
      }
    }
  });
}
