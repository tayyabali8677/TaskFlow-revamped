/// Finance analytics (P15-T07, S-69): net worth over time as the lead chart,
/// income against expenses by month, ranked categories and their monthly
/// trend. Every chart has its numbers beside it and they are the same numbers;
/// money never animates; the draw-in is off under reduced motion; the period
/// selector, the states, the layout at 360 px and 2x text, right to left.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/analytics/chart_painters.dart';
import 'package:taskflow/src/features/finance/analytics/finance_analytics_providers.dart';
import 'package:taskflow/src/features/finance/analytics/finance_analytics_screen.dart';
import 'package:taskflow/src/features/finance/currency_context.dart';
import 'package:taskflow/src/features/finance/finance_providers.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../support/pump_app.dart';
import '../finance_harness.dart';

late AccountRow _bank;
late FinanceCategoryRow _food;
late FinanceCategoryRow _rent;

/// Today is 1 November 2026. Records over the last four months.
Future<void> _seed(FinanceSeed s) async {
  _bank = await s.account('Bank', opening: 1000000);
  _food = await s.category('Food');
  _rent = await s.category('Rent');
  await s.income(_bank, 900000, description: 'Salary', daysAgo: 100); // 23 Jul
  await s.expense(_bank, 250000, category: _rent, daysAgo: 99);
  await s.expense(_bank, 40000, category: _food, daysAgo: 70); // 23 Aug
  await s.income(_bank, 900000, description: 'Salary', daysAgo: 40); // 22 Sep
  await s.expense(_bank, 250000, category: _rent, daysAgo: 38);
  await s.expense(_bank, 60000, category: _food, daysAgo: 37);
  await s.expense(_bank, 15000, daysAgo: 10); // 22 Oct, uncategorised
  await s.expense(_bank, 20000, category: _food, daysAgo: 0); // 1 Nov
}

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 1800),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  Future<void> Function(FinanceSeed s)? seed = _seed,
  List<Override> overrides = const [],
  bool settle = true,
}) =>
    openFinance(
      tester,
      const FinanceAnalyticsScreen(),
      platform: platform,
      size: size,
      textScale: textScale,
      brightness: brightness,
      seed: seed,
      settle: settle,
      overrides: overrides,
    );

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

/// The text of every row of a chart's numbers table, label then value.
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

String _money(double minor) => moneyLabel(Money(minor.round(), Currency.pkr));

void main() {
  tearDown(() => testLocale = null);

  testWidgets('shows the four charts, the lead one first', (tester) async {
    await _open(tester);
    for (final key in [
      'net-worth',
      'cash-flow',
      'top-categories',
      'category-trend',
    ]) {
      expect(find.byKey(ValueKey('chart-$key')), findsOneWidget, reason: key);
    }
    final lead =
        tester.getTopLeft(find.byKey(const ValueKey('chart-net-worth')));
    final cash =
        tester.getTopLeft(find.byKey(const ValueKey('chart-cash-flow')));
    expect(lead.dy, lessThan(cash.dy));
    expect(find.text('Net worth over time'), findsOneWidget);
    expect(find.text('Income and expenses by month'), findsOneWidget);
    expect(find.text('Top spending categories'), findsOneWidget);
    expect(find.text('Category spending by month'), findsOneWidget);
    await unmount(tester);
  });

  group('the chart numbers are the table numbers', () {
    testWidgets('net worth: line, table and the domain agree', (tester) async {
      final h = await _open(tester);
      final trends = h.container.read(financeTrendsProvider).requireValue;
      await _showNumbers(tester, 'net-worth');
      final painter = _painter<LinesPainter>(tester, 'net-worth');
      expect(painter.series, hasLength(1));
      final table = _table(tester, 'net-worth');
      expect(table, hasLength(trends.months.length));
      for (var i = 0; i < table.length; i++) {
        final expected = trends.netWorth[i].netWorth;
        expect(painter.series.single[i], expected.minorUnits.toDouble());
        expect(table[i].$2, _money(painter.series.single[i]),
            reason: '${table[i].$1}: chart and table');
        expect(table[i].$2, moneyLabel(expected));
      }
      // The last month is the ledger's net worth now.
      final ledger =
          h.container.read(ledgerSnapshotProvider).requireValue.ledger;
      expect(trends.netWorth.last.netWorth,
          ledger.netWorthByCurrency()[Currency.pkr]);
      await unmount(tester);
    });

    testWidgets('cash flow: bars and rows carry the same income and expense',
        (tester) async {
      final h = await _open(tester);
      final trends = h.container.read(financeTrendsProvider).requireValue;
      await _showNumbers(tester, 'cash-flow');
      final painter = _painter<BarsPainter>(tester, 'cash-flow');
      final table = _table(tester, 'cash-flow');
      expect(table, hasLength(trends.months.length));
      for (var i = 0; i < table.length; i++) {
        final income = painter.series[0][i];
        final expense = painter.series[1][i];
        expect(income, trends.cashFlow[i].income.minorUnits.toDouble());
        expect(expense, trends.cashFlow[i].expense.minorUnits.toDouble());
        expect(table[i].$2, contains(_money(income)));
        expect(table[i].$2, contains(_money(expense)));
        expect(table[i].$2, contains(_money(income - expense)));
      }
      await unmount(tester);
    });

    testWidgets('categories: the ranked list and the trend lines',
        (tester) async {
      final h = await _open(tester);
      final trends = h.container.read(financeTrendsProvider).requireValue;
      await _showNumbers(tester, 'top-categories');
      final ranked = _table(tester, 'top-categories');
      expect(ranked.map((r) => r.$1), ['Rent', 'Food', 'Uncategorised']);
      expect(ranked.first.$2,
          startsWith(moneyLabel(trends.categories.first.total)));
      expect(ranked.first.$2, contains('%'));
      await _showNumbers(tester, 'category-trend');
      final painter = _painter<LinesPainter>(tester, 'category-trend');
      expect(painter.series, hasLength(3));
      for (var c = 0; c < 3; c++) {
        expect(
          painter.series[c],
          [
            for (final m in trends.categories[c].perMonth)
              m.minorUnits.toDouble()
          ],
        );
      }
      final trend = _table(tester, 'category-trend');
      expect(trend, hasLength(trends.months.length));
      // Rent was paid in July and September: the September row says so.
      final sep = trend.firstWhere((r) => r.$1.contains('Sep'));
      expect(sep.$2, contains('Rent ${_money(250000)}'));
      await unmount(tester);
    });
  });

  testWidgets('one lead chart: lead accent plus neutral steps only',
      (tester) async {
    await _open(tester);
    final c =
        TfColorSet.of(tester.element(find.byType(FinanceAnalyticsScreen)));
    expect(_painter<LinesPainter>(tester, 'net-worth').colors, [c.chart[0]]);
    final bars = _painter<BarsPainter>(tester, 'cash-flow');
    expect(bars.colors, [chartNeutral(c, 0), chartLead(c)]);
    final lines = _painter<LinesPainter>(tester, 'category-trend');
    expect(lines.colors.first, chartLead(c));
    expect(
      lines.colors.skip(1).every(c.chart.skip(1).contains),
      isTrue,
      reason: 'the others are neutral steps of the theme ramp',
    );
    await unmount(tester);
  });

  group('period selector', () {
    Future<void> choose(WidgetTester tester, String label) async {
      await tester.tap(find.byKey(const ValueKey('finance-trend-period')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    testWidgets('3, 6, 12 months and all time change the window',
        (tester) async {
      final h = await _open(tester);
      int months() =>
          h.container.read(financeTrendsProvider).requireValue.months.length;
      expect(months(), 6, reason: 'six months is the start');
      await choose(tester, '3 months');
      expect(months(), 3);
      expect(_painter<LinesPainter>(tester, 'net-worth').xLabels, hasLength(3));
      await choose(tester, '12 months');
      expect(months(), 12);
      await choose(tester, 'All time');
      // From July (the first record) to November.
      expect(months(), 5);
      expect(
        h.container.read(financeTrendsProvider).requireValue.months.first,
        LocalMonth(2026, 7),
      );
      await unmount(tester);
    });
  });

  testWidgets('a second currency is its own set of charts', (tester) async {
    final h = await _open(tester, seed: (s) async {
      await _seed(s);
      final usd =
          await s.account('Dollars', opening: 100000, currency: Currency.usd);
      await s.income(usd, 50000, daysAgo: 40);
    });
    await tester.tap(find.text('USD'));
    await tester.pumpAndSettle();
    final trends = h.container.read(financeTrendsProvider).requireValue;
    expect(trends.currency, Currency.usd);
    expect(trends.netWorth.last.netWorth, const Money(150000, Currency.usd));
    expect(find.byKey(const ValueKey('chart-category-trend-needs')),
        findsOneWidget,
        reason: 'no spending in dollars: the chart says what it needs');
    await unmount(tester);
  });

  group('states', () {
    testWidgets('no accounts: a way to add one', (tester) async {
      await _open(tester, seed: null);
      expect(find.text('No accounts yet'), findsOneWidget);
      expect(find.text('Add an account'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('an account with no records: each chart says what it needs',
        (tester) async {
      await _open(tester, seed: (s) async => s.account('Bank'));
      for (final key in [
        'net-worth',
        'cash-flow',
        'top-categories',
        'category-trend',
      ]) {
        expect(find.byKey(ValueKey('chart-$key-needs')), findsOneWidget,
            reason: key);
      }
      expect(find.text('Not enough data yet'), findsWidgets);
      expect(find.byType(CustomPaint), findsWidgets);
      await unmount(tester);
    });

    testWidgets('a failed ledger is an error in each chart, never a drawing',
        (tester) async {
      await _open(
        tester,
        overrides: [
          ledgerSnapshotProvider.overrideWith(
            (ref) => Future<LedgerSnapshot>.error(StateError('db')),
          ),
        ],
      );
      // Nine charts (four trends, five insights, P16), each failing alone.
      expect(find.byType(TfErrorState), findsNWidgets(9));
      expect(
          find.byKey(const ValueKey('chart-net-worth-summary')), findsNothing);
      await unmount(tester);
    });

    testWidgets('loading shows skeletons of the chart size', (tester) async {
      final never = Completer<LedgerSnapshot>();
      await _open(
        tester,
        settle: false,
        overrides: [ledgerSnapshotProvider.overrideWith((ref) => never.future)],
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(TfSkeleton), findsWidgets);
      await unmount(tester);
    });
  });

  group('motion', () {
    testWidgets('the draw-in runs once and money is plain text throughout',
        (tester) async {
      final gate = Completer<LedgerSnapshot>();
      final h = await _open(
        tester,
        settle: false,
        overrides: [ledgerSnapshotProvider.overrideWith((ref) => gate.future)],
      );
      gate.complete(
        (await tester.runAsync(() => LedgerReadModel(h.db).snapshot()))!,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      // Mid draw-in: the line is part drawn, but every figure is final.
      final mid = _painter<LinesPainter>(tester, 'net-worth');
      expect(mid.progress, inExclusiveRange(0, 1));
      String summary() => tester
          .widget<Text>(find.byKey(const ValueKey('chart-net-worth-summary')))
          .data!;
      final before = summary();
      await tester.pump(const Duration(milliseconds: 100));
      expect(summary(), before, reason: 'no figure counts up');
      await tester.pumpAndSettle();
      expect(_painter<LinesPainter>(tester, 'net-worth').progress, 1);
      expect(summary(), before);
      await unmount(tester);
    });

    testWidgets('reduced motion draws everything at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await _open(tester, settle: false);
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(_painter<LinesPainter>(tester, 'net-worth').progress, 1);
      expect(_painter<BarsPainter>(tester, 'cash-flow').progress, 1);
      await unmount(tester);
    });
  });

  group('direction and layout', () {
    testWidgets('Arabic mirrors the time axis, English does not',
        (tester) async {
      await _open(tester);
      expect(_painter<LinesPainter>(tester, 'net-worth').mirror, isFalse);
      await unmount(tester);
      testLocale = const Locale('ar');
      await _open(tester);
      expect(_painter<LinesPainter>(tester, 'net-worth').mirror, isTrue);
      expect(_painter<BarsPainter>(tester, 'cash-flow').mirror, isTrue);
      await unmount(tester);
    });

    testWidgets('a net worth below zero is drawn on an axis that goes below',
        (tester) async {
      await _open(tester, seed: (s) async {
        final loan = await s.account('Overdraft', opening: -500000);
        await s.expense(loan, 100000, daysAgo: 40);
        await s.expense(loan, 50000, daysAgo: 5);
      });
      final painter = _painter<LinesPainter>(tester, 'net-worth');
      expect(painter.allowNegative, isTrue);
      expect(painter.series.single.every((v) => v < 0), isTrue);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });

    for (final platform in TfPlatformKind.values) {
      for (final brightness in Brightness.values) {
        testWidgets(
            'at 360 px and 2x text (${platform.name}, ${brightness.name})',
            (tester) async {
          final handle = tester.ensureSemantics();
          await _open(
            tester,
            platform: platform,
            brightness: brightness,
            size: const Size(360, 800),
            textScale: 2,
          );
          expect(tester.takeException(), isNull);
          expect(find.byKey(const ValueKey('chart-net-worth')), findsOneWidget);
          handle.dispose();
          await unmount(tester);
        });
      }
    }
  });

  group('accessibility guidelines with data', () {
    for (final platform in TfPlatformKind.values) {
      for (final brightness in Brightness.values) {
        testWidgets('${platform.name}, ${brightness.name}', (tester) async {
          final handle = tester.ensureSemantics();
          await _open(
            tester,
            platform: platform,
            brightness: brightness,
            size: const Size(412, 900),
          );
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          if (platform == TfPlatformKind.android) {
            // Desktop controls are 40 px by design (density), a phone's 48.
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
