/// The four charts of the finance trends screen (S-69), each in the analytics
/// `ChartFrame`: a skeleton while loading, a plain "not enough data" sentence,
/// a retry card of its own on error, and otherwise the chart with a spoken
/// summary and "Show the numbers" (the same figures as text).
///
/// * **Net worth over time** is the lead chart: one line in the lead accent.
/// * **Income and expenses by month**: grouped bars, income in a neutral step,
///   expenses in the lead accent.
/// * **Top categories**: a ranked list with a bar and the amount and share as
///   text, and a "See ... transactions" button per category that opens the
///   transaction list filtered to that category, period and currency (the
///   drill-down). Uncategorised spending has one too (`drill-uncategorised`):
///   the list opens on the expenses with no category (P17-N4).
/// * **Category spending by month**: the top three categories as lines, the
///   first in the lead accent and the others in neutral steps, each named in a
///   legend.
///
/// **Money never animates.** The line and bars draw in once, and not at all
/// under reduced motion (`ChartDrawIn`); no amount is ever tweened as a
/// number. The painters get the integer minor units of the model as doubles,
/// the table gets the same `Money` through the same formatter, so the two
/// cannot disagree. Month order follows the text direction (D-12): the first
/// month is at the right in a right-to-left language.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/format_scope.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../../analytics/analytics_providers.dart' show mapAsync;
import '../../analytics/chart_frame.dart';
import '../../analytics/chart_painters.dart';
import '../../analytics/charts.dart' show axisStyle, joinPairs;
import '../currency_context.dart';
import '../finance_providers.dart';
import 'finance_analytics_providers.dart';

/// A month as an axis or table label: `Nov 2026`.
String trendMonthLabel(AppLocalizations l10n, LocalMonth month) =>
    l10n.fanlMonthShort(DateTime(month.year, month.month));

/// A category's display name; the empty id is uncategorised.
String trendCategoryName(
  AppLocalizations l10n,
  Map<String, String> names,
  String id,
) =>
    (id.isEmpty ? null : names[id]) ?? l10n.fanlUncategorised;

/// The category id to name map, live.
Map<String, String> _categoryNames(WidgetRef ref) {
  final rows = ref.watch(financeCategoriesProvider).value ?? const [];
  return {for (final c in rows) c.id: c.name};
}

AsyncValue<ChartResult<FinanceTrends>> _result(
  AsyncValue<FinanceTrends> trends,
  bool Function(FinanceTrends t) enough,
) =>
    mapAsync(
      trends,
      (t) => enough(t)
          ? ChartResult.data(t)
          : const ChartResult<FinanceTrends>.insufficient(needs: ''),
    );

/// Compact amounts on the value axis.
String Function(double) _axisLabel(Currency currency, TfLocaleFormat format) =>
    (v) =>
        moneyLabel(Money(v.round(), currency), compact: true, format: format);

// ── net worth ───────────────────────────────────────────────────────────────

class NetWorthChart extends ConsumerWidget {
  const NetWorthChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final format = TfFormatScope.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final value = _result(
      ref.watch(financeTrendsProvider),
      (t) => t.hasRecords && t.months.length >= 2,
    );
    return ChartFrame<FinanceTrends>(
      chartKey: 'net-worth',
      title: l10n.fanlNetWorthTitle,
      subtitle: l10n.fanlNetWorthSubtitle,
      needs: l10n.fanlNeedsNetWorth,
      value: value,
      skeletonHeight: 220,
      onRetry: () => ref.invalidate(ledgerSnapshotProvider),
      build: (context, t) {
        final points = t.netWorth;
        final first = points.first.netWorth;
        final last = points.last.netWorth;
        return ChartBody(
          height: 220,
          minWidth: points.length > 14 ? points.length * 22.0 : 0,
          chart: ChartDrawIn(
            builder: (context, progress) => CustomPaint(
              painter: LinesPainter(
                series: [
                  [for (final p in points) p.netWorth.minorUnits.toDouble()],
                ],
                colors: [chartLead(c)],
                xLabels: [
                  for (final p in points) trendMonthLabel(l10n, p.month)
                ],
                style: axisStyle(context),
                axis: c.borderStrong,
                progress: progress,
                leftGutter: 64,
                axisLabel: _axisLabel(t.currency, format),
                allowNegative: true,
                mirror: rtl,
              ),
            ),
          ),
          summary: l10n.fanlNetWorthSummary(
            trendMonthLabel(l10n, points.first.month),
            moneyLabel(first, format: format),
            trendMonthLabel(l10n, points.last.month),
            moneyLabel(last, format: format),
            moneyLabel(last - first, format: format),
          ),
          rows: [
            for (final p in points)
              (
                label: trendMonthLabel(l10n, p.month),
                value: moneyLabel(p.netWorth, format: format),
              ),
          ],
        );
      },
    );
  }
}

// ── cash flow ───────────────────────────────────────────────────────────────

class CashFlowChart extends ConsumerWidget {
  const CashFlowChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final format = TfFormatScope.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final value = _result(
      ref.watch(financeTrendsProvider),
      (t) => t.cashFlow.any((f) => !f.income.isZero || !f.expense.isZero),
    );
    return ChartFrame<FinanceTrends>(
      chartKey: 'cash-flow',
      title: l10n.fanlCashFlowTitle,
      subtitle: l10n.fanlCashFlowSubtitle,
      needs: l10n.fanlNeedsCashFlow,
      value: value,
      onRetry: () => ref.invalidate(ledgerSnapshotProvider),
      build: (context, t) {
        final income = chartNeutral(c, 0);
        final expense = chartLead(c);
        final flow = t.cashFlow;
        String money(Money m) => moneyLabel(m, format: format);
        return ChartBody(
          minWidth: flow.length > 8 ? flow.length * 38.0 : 0,
          chart: ChartDrawIn(
            builder: (context, progress) => CustomPaint(
              painter: BarsPainter(
                series: [
                  [for (final f in flow) f.income.minorUnits.toDouble()],
                  [for (final f in flow) f.expense.minorUnits.toDouble()],
                ],
                colors: [income, expense],
                xLabels: [for (final f in flow) trendMonthLabel(l10n, f.month)],
                style: axisStyle(context),
                axis: c.borderStrong,
                progress: progress,
                leftGutter: 64,
                axisLabel: _axisLabel(t.currency, format),
                mirror: rtl,
              ),
            ),
          ),
          legend: [
            (label: l10n.fanlLegendIncome, color: income),
            (label: l10n.fanlLegendExpense, color: expense),
          ],
          summary: l10n.fanlCashFlowSummary(
            money(t.totalIncome),
            money(t.totalExpense),
            money(t.totalIncome - t.totalExpense),
          ),
          rows: [
            for (final f in flow)
              (
                label: trendMonthLabel(l10n, f.month),
                value: l10n.fanlCashFlowRow(
                  money(f.income),
                  money(f.expense),
                  money(f.net),
                ),
              ),
          ],
        );
      },
    );
  }
}

// ── ranked categories ───────────────────────────────────────────────────────

class TopCategoriesChart extends ConsumerWidget {
  const TopCategoriesChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final format = TfFormatScope.of(context);
    final names = _categoryNames(ref);
    final value = _result(
      ref.watch(financeTrendsProvider),
      (t) => t.categories.isNotEmpty,
    );
    return ChartFrame<FinanceTrends>(
      chartKey: 'top-categories',
      title: l10n.fanlCategoriesTitle,
      subtitle: l10n.fanlCategoriesSubtitle,
      needs: l10n.fanlNeedsCategories,
      value: value,
      onRetry: () => ref.invalidate(ledgerSnapshotProvider),
      build: (context, t) {
        final top = t.categories;
        final biggest = top.first.total.minorUnits;
        String share(CategoryTrend c) =>
            format.digits(l10n.fanlShare(c.shareBasisPoints ~/ 100));
        String valueOf(CategoryTrend c) => l10n.fanlCategoryValue(
              moneyLabel(c.total, format: format),
              share(c),
            );
        return ChartBody.flow(
          chart: HBarList(
            color: chartLead(c),
            items: [
              for (final cat in top)
                (
                  label: trendCategoryName(l10n, names, cat.categoryId),
                  fraction: biggest <= 0 ? 0.0 : cat.total.minorUnits / biggest,
                  value: valueOf(cat),
                ),
            ],
          ),
          summary: l10n.fanlCategoriesSummary(
            trendCategoryName(l10n, names, top.first.categoryId),
            moneyLabel(top.first.total, format: format),
            share(top.first),
          ),
          footer: Wrap(
            key: const ValueKey('top-categories-drill'),
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s2,
            children: [
              for (final cat in top)
                TfButton.tertiary(
                  key: ValueKey(
                    'drill-${cat.categoryId.isEmpty ? 'uncategorised' : cat.categoryId}',
                  ),
                  label: l10n.fanlDrillButton(
                    trendCategoryName(l10n, names, cat.categoryId),
                  ),
                  onPressed: () => FinanceTransactionsRoute(
                    categoryId: cat.categoryId.isEmpty ? null : cat.categoryId,
                    uncategorised: cat.categoryId.isEmpty,
                    from: t.months.first.start,
                    to: t.months.last.end,
                    currency: t.currency,
                  ).go(context),
                ),
            ],
          ),
          rows: [
            for (final cat in top)
              (
                label: trendCategoryName(l10n, names, cat.categoryId),
                value: valueOf(cat),
              ),
          ],
        );
      },
    );
  }
}

// ── category trends over months ─────────────────────────────────────────────

class CategoryTrendChart extends ConsumerWidget {
  const CategoryTrendChart({super.key});

  /// Lines drawn: the lead accent and two neutral steps.
  static const int lines = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final format = TfFormatScope.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final names = _categoryNames(ref);
    final value = _result(
      ref.watch(financeTrendsProvider),
      (t) => t.categories.isNotEmpty && t.months.length >= 2,
    );
    return ChartFrame<FinanceTrends>(
      chartKey: 'category-trend',
      title: l10n.fanlTrendTitle,
      subtitle: l10n.fanlTrendSubtitle,
      needs: l10n.fanlNeedsTrend,
      value: value,
      onRetry: () => ref.invalidate(ledgerSnapshotProvider),
      build: (context, t) {
        final shown = t.categories.take(lines).toList();
        final colors = [
          for (var i = 0; i < shown.length; i++)
            i == 0 ? chartLead(c) : chartNeutral(c, i - 1),
        ];
        String name(CategoryTrend cat) =>
            trendCategoryName(l10n, names, cat.categoryId);
        return ChartBody(
          minWidth: t.months.length > 14 ? t.months.length * 22.0 : 0,
          chart: ChartDrawIn(
            builder: (context, progress) => CustomPaint(
              painter: LinesPainter(
                series: [
                  for (final cat in shown)
                    [for (final m in cat.perMonth) m.minorUnits.toDouble()],
                ],
                colors: colors,
                xLabels: [
                  for (final m in t.months) trendMonthLabel(l10n, m),
                ],
                style: axisStyle(context),
                axis: c.borderStrong,
                progress: progress,
                leftGutter: 64,
                axisLabel: _axisLabel(t.currency, format),
                allowNegative: true,
                mirror: rtl,
              ),
            ),
          ),
          legend: [
            for (var i = 0; i < shown.length; i++)
              (label: name(shown[i]), color: colors[i]),
          ],
          summary: l10n.fanlTrendSummary(
            name(shown.first),
            trendMonthLabel(l10n, t.months.first),
            trendMonthLabel(l10n, t.months.last),
          ),
          rows: [
            for (var i = 0; i < t.months.length; i++)
              (
                label: trendMonthLabel(l10n, t.months[i]),
                value: joinPairs([
                  for (final cat in shown)
                    (
                      label: name(cat),
                      value: moneyLabel(cat.perMonth[i], format: format),
                    ),
                ]),
              ),
          ],
        );
      },
    );
  }
}
