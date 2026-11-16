/// The insight charts of the finance trends screen (P16, S-69): savings rate,
/// this month's projection, top payees, the weekday pattern and the month
/// comparison. Each sits in the analytics `ChartFrame` like the four trend
/// charts (skeleton, "not enough data", its own retry, "Show the numbers").
///
/// * **One lead accent.** The figure a chart is about is the lead accent; any
///   second series is a neutral step and is named in a legend.
/// * **Money never animates.** Bars draw in once and not at all under reduced
///   motion (`ChartDrawIn`); no amount is a count tween.
/// * **No false precision.** The projection is shown rounded to two
///   significant digits with its basis written beside it (what was spent, in
///   how many of the month's days, at the same pace every day).
/// * **Week order.** The weekday pattern starts on the first day of the week
///   the person uses, and its time axis follows the text direction.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/format_scope.dart';
import '../../../l10n/l10n.dart';
import '../../analytics/analytics_providers.dart' show mapAsync;
import '../../analytics/chart_frame.dart';
import '../../analytics/chart_painters.dart';
import '../../analytics/charts.dart' show axisStyle;
import '../../calendar/calendar_providers.dart' show weekStartProvider;
import '../../habits/habit_labels.dart' show weekdayShort;
import '../currency_context.dart';
import '../finance_providers.dart';
import 'finance_analytics_providers.dart';
import 'finance_trend_charts.dart';

AsyncValue<ChartResult<T>> _result<T>(
  AsyncValue<T> value,
  bool Function(T t) enough,
) =>
    mapAsync(
      value,
      (t) => enough(t)
          ? ChartResult.data(t)
          : ChartResult<T>.insufficient(needs: ''),
    );

/// A rate in basis points as a whole percent, toward zero.
String _percent(AppLocalizations l10n, TfLocaleFormat format, int bp) =>
    format.digits(l10n.fanlShare(bp ~/ 100));

Widget _figure(BuildContext context, String text, {Key? key}) => Text(
      text,
      key: key,
      style: Theme.of(context).textTheme.headlineSmall,
    );

// ── savings rate ────────────────────────────────────────────────────────────

class SavingsRateChart extends ConsumerWidget {
  const SavingsRateChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final format = TfFormatScope.of(context);
    final value = _result(
      ref.watch(financeTrendsProvider),
      (FinanceTrends t) => t.savingsRateBasisPoints != null,
    );
    String money(Money m) => moneyLabel(m, format: format);
    return ChartFrame<FinanceTrends>(
      chartKey: 'savings-rate',
      title: l10n.fanlSavingsTitle,
      subtitle: l10n.fanlSavingsSubtitle,
      needs: l10n.fanlNeedsSavings,
      value: value,
      skeletonHeight: 80,
      onRetry: () => ref.invalidate(ledgerSnapshotProvider),
      build: (context, t) {
        final rate = _percent(l10n, format, t.savingsRateBasisPoints!);
        return ChartBody.flow(
          chart: _figure(context, rate, key: const ValueKey('savings-figure')),
          summary: l10n.fanlSavingsSummary(
            rate,
            money(t.totalIncome),
            money(t.totalExpense),
          ),
          rows: [
            for (var i = 0; i < t.cashFlow.length; i++)
              (
                label: trendMonthLabel(l10n, t.cashFlow[i].month),
                value: t.monthlySavingsRate[i] == null
                    ? l10n.fanlSavingsNoIncome
                    : l10n.fanlSavingsRow(
                        _percent(l10n, format, t.monthlySavingsRate[i]!),
                        money(t.cashFlow[i].income),
                        money(t.cashFlow[i].expense),
                      ),
              ),
          ],
        );
      },
    );
  }
}

// ── projection ──────────────────────────────────────────────────────────────

class ProjectionChart extends ConsumerWidget {
  const ProjectionChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final format = TfFormatScope.of(context);
    final c = TfColorSet.of(context);
    final value = _result(
      ref.watch(financeTrendsProvider),
      (FinanceTrends t) => t.projection?.spentSoFar.isPositive ?? false,
    );
    String money(Money m) => moneyLabel(m, format: format);
    return ChartFrame<FinanceTrends>(
      chartKey: 'projection',
      title: l10n.fanlProjectionTitle,
      subtitle: l10n.fanlProjectionSubtitle,
      needs: l10n.fanlNeedsProjection,
      value: value,
      skeletonHeight: 80,
      onRetry: () => ref.invalidate(ledgerSnapshotProvider),
      build: (context, t) {
        final p = t.projection!;
        final month = trendMonthLabel(l10n, p.month);
        final spent = money(p.spentSoFar);
        final elapsed = format.formatInt(p.daysElapsed);
        final total = format.formatInt(p.daysInMonth);
        final estimate = p.estimate;
        final headline = estimate == null
            ? l10n.fanlProjectionTooEarly(spent)
            : l10n.fanlProjectionEstimate(money(estimate), month);
        final basis = estimate == null
            ? null
            : l10n.fanlProjectionBasis(spent, elapsed, total);
        return ChartBody.flow(
          chart: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _figure(
                context,
                headline,
                key: const ValueKey('projection-figure'),
              ),
              if (basis != null) ...[
                const SizedBox(height: TfSpacing.s2),
                Text(
                  basis,
                  key: const ValueKey('projection-basis'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: c.textSecondary,
                      ),
                ),
              ],
            ],
          ),
          summary: basis == null ? headline : '$headline. $basis',
          rows: [
            (label: l10n.fanlProjectionRowSpent, value: spent),
            (
              label: l10n.fanlProjectionRowDays,
              value: l10n.fanlProjectionRowDaysValue(elapsed, total),
            ),
            if (estimate != null)
              (
                label: l10n.fanlProjectionRowEstimate,
                value: money(estimate),
              ),
          ],
        );
      },
    );
  }
}

// ── top payees ──────────────────────────────────────────────────────────────

class TopPayeesChart extends ConsumerWidget {
  const TopPayeesChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final format = TfFormatScope.of(context);
    final value = _result(
      ref.watch(financeTrendsProvider),
      (FinanceTrends t) => t.topPayees.isNotEmpty,
    );
    return ChartFrame<FinanceTrends>(
      chartKey: 'top-payees',
      title: l10n.fanlPayeesTitle,
      subtitle: l10n.fanlPayeesSubtitle,
      needs: l10n.fanlNeedsPayees,
      value: value,
      onRetry: () => ref.invalidate(ledgerSnapshotProvider),
      build: (context, t) {
        final top = t.topPayees;
        final biggest = top.first.total.minorUnits;
        String valueOf(DescriptionTotal p) =>
            l10n.fanlPayeeValue(moneyLabel(p.total, format: format), p.count);
        return ChartBody.flow(
          chart: HBarList(
            color: chartLead(c),
            items: [
              for (final p in top)
                (
                  label: p.description,
                  fraction: biggest <= 0 ? 0.0 : p.total.minorUnits / biggest,
                  value: valueOf(p),
                ),
            ],
          ),
          summary: l10n.fanlPayeesSummary(
            top.first.description,
            moneyLabel(top.first.total, format: format),
          ),
          rows: [
            for (final p in top) (label: p.description, value: valueOf(p)),
          ],
        );
      },
    );
  }
}

// ── weekday pattern ─────────────────────────────────────────────────────────

class WeekdayPatternChart extends ConsumerWidget {
  const WeekdayPatternChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final format = TfFormatScope.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final first = ref.watch(weekStartProvider).isoWeekday;
    final value = _result(
      ref.watch(financeTrendsProvider),
      (FinanceTrends t) => t.weekdays.any((w) => w.total.isPositive),
    );
    return ChartFrame<FinanceTrends>(
      chartKey: 'weekday-pattern',
      title: l10n.fanlPatternTitle,
      subtitle: l10n.fanlPatternSubtitle,
      needs: l10n.fanlNeedsCategories,
      value: value,
      onRetry: () => ref.invalidate(ledgerSnapshotProvider),
      build: (context, t) {
        final byDay = {for (final w in t.weekdays) w.weekday: w};
        final order = [
          for (var i = 0; i < 7; i++) byDay[(first - 1 + i) % 7 + 1]!,
        ];
        WeekdaySpend? top;
        for (final w in order) {
          if (top == null || w.average > top.average) top = w;
        }
        String money(Money m) => moneyLabel(m, format: format);
        DateTime dayOf(int iso) => DateTime(2026, 11, 1 + iso);
        return ChartBody(
          chart: ChartDrawIn(
            builder: (context, progress) => CustomPaint(
              painter: BarsPainter(
                series: [
                  [for (final w in order) w.average.minorUnits.toDouble()],
                ],
                colors: [chartLead(c)],
                xLabels: [
                  for (final w in order) weekdayShort(context, w.weekday)
                ],
                style: axisStyle(context),
                axis: c.borderStrong,
                progress: progress,
                leftGutter: 64,
                axisLabel: (v) => moneyLabel(
                  Money(v.round(), t.currency),
                  compact: true,
                  format: format,
                ),
                mirror: rtl,
              ),
            ),
          ),
          summary: l10n.fanlPatternSummary(
            dayOf(top!.weekday),
            money(top.average),
          ),
          rows: [
            for (final w in order)
              (
                label: weekdayShort(context, w.weekday),
                value: l10n.fanlPatternRow(
                  money(w.average),
                  money(w.total),
                  w.days,
                ),
              ),
          ],
        );
      },
    );
  }
}

// ── month comparison ────────────────────────────────────────────────────────

class MonthComparisonChart extends ConsumerWidget {
  const MonthComparisonChart({super.key});

  /// Categories drawn: the biggest changes.
  static const int shown = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final format = TfFormatScope.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final names = <String, String>{
      for (final cat
          in ref.watch(financeCategoriesProvider).value ?? const <Never>[])
        cat.id: cat.name,
    };
    final after = ref.watch(financeCompareMonthOrDefaultProvider);
    final trends = ref.watch(financeTrendsProvider).asData?.value;
    final current = trends?.months.last;
    final months = [
      ...?trends?.months.skip(1),
      if (trends != null && !trends.months.skip(1).contains(after)) after,
    ]..sort();
    final value = _result(
      ref.watch(financeComparisonProvider),
      (MonthComparison m) => m.categories.isNotEmpty,
    );
    String money(Money m) => moneyLabel(m, format: format);
    final picker = months.isEmpty
        ? null
        : Align(
            alignment: AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 160, maxWidth: 240),
              child: TfSelect<LocalMonth>(
                key: const ValueKey('finance-compare-month'),
                semanticLabel: l10n.fanlCompareMonthLabel,
                sheetTitle: l10n.fanlCompareMonthLabel,
                emptyMessage: l10n.fanlCompareMonthLabel,
                reserveErrorSpace: false,
                value: after,
                options: [
                  for (final m in months.reversed)
                    TfSelectOption(value: m, label: trendMonthLabel(l10n, m)),
                ],
                onChanged: (m) =>
                    ref.read(financeCompareMonthProvider.notifier).set(m),
              ),
            ),
          );
    return ChartFrame<MonthComparison>(
      chartKey: 'month-compare',
      title: l10n.fanlCompareTitle,
      subtitle: l10n.fanlCompareSubtitle,
      needs: l10n.fanlNeedsCompare,
      value: value,
      controls: picker,
      onRetry: () => ref.invalidate(ledgerSnapshotProvider),
      build: (context, cmp) {
        final top = cmp.categories.take(shown).toList();
        final beforeName = trendMonthLabel(l10n, cmp.before);
        final afterName = trendMonthLabel(l10n, cmp.after);
        final percent = cmp.percentChange;
        final delta = cmp.delta;
        final change = delta.isZero
            ? l10n.fanlCompareSame
            : percent == null
                ? l10n.fanlCompareMoreNoBase(money(delta.abs))
                : delta.isPositive
                    ? l10n.fanlCompareMore(
                        money(delta.abs),
                        format.digits(l10n.fanlShare(percent.abs())),
                      )
                    : l10n.fanlCompareLess(
                        money(delta.abs),
                        format.digits(l10n.fanlShare(percent.abs())),
                      );
        final before = chartNeutral(c, 0);
        final lead = chartLead(c);
        return ChartBody(
          minWidth: top.length > 4 ? top.length * 90.0 : 0,
          chart: ChartDrawIn(
            builder: (context, progress) => CustomPaint(
              painter: BarsPainter(
                series: [
                  [for (final x in top) x.before.minorUnits.toDouble()],
                  [for (final x in top) x.after.minorUnits.toDouble()],
                ],
                colors: [before, lead],
                xLabels: [
                  for (final x in top)
                    trendCategoryName(l10n, names, x.categoryId),
                ],
                style: axisStyle(context),
                axis: c.borderStrong,
                progress: progress,
                leftGutter: 64,
                axisLabel: (v) => moneyLabel(
                  Money(v.round(), cmp.spendAfter.currency),
                  compact: true,
                  format: format,
                ),
                mirror: rtl,
              ),
            ),
          ),
          legend: [
            (label: beforeName, color: before),
            (label: afterName, color: lead),
          ],
          summary: l10n.fanlCompareSummary(
            afterName,
            money(cmp.spendAfter),
            beforeName,
            money(cmp.spendBefore),
            change,
          ),
          footer: cmp.after == current
              ? Text(
                  l10n.fanlCompareNotOver(afterName),
                  key: const ValueKey('compare-not-over'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: c.textSecondary,
                      ),
                )
              : null,
          rows: [
            for (final x in cmp.categories)
              (
                label: trendCategoryName(l10n, names, x.categoryId),
                value: l10n.fanlCompareRow(money(x.before), money(x.after)),
              ),
          ],
        );
      },
    );
  }
}
