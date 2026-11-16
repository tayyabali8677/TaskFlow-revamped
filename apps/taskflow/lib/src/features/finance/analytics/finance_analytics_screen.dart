/// Finance analytics (S-69): how money moved over time. Net worth, income
/// against expenses by month, the biggest spending categories and how the top
/// ones moved, the savings rate, this month's projection, the top payees, the
/// weekday pattern and a month-against-month comparison, for the last 3, 6 or
/// 12 months or everything, in one currency. "Export CSV" writes the same
/// figures through the export framework (progress, Cancel, one save).
///
/// One lead chart (net worth), the rest beside or below it; every chart has
/// its numbers one tap away (the `ChartFrame` "Show the numbers" table) and a
/// plain sentence when there is not enough to draw. Each chart fails on its
/// own. The figures come from `FinanceAnalytics.trends` in tf_domain.
///
/// Reached from the Finance sections (tab strip on desktop, list on Android)
/// and the command palette. Hidden with the Finance module like the rest of
/// `/finance`.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart' show TrendExportIds;
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../../settings/export/export_controller.dart';
import '../../settings/export/export_screen.dart'
    show ExportNoticeView, ExportRunBlock;
import '../common/currency_switcher.dart';
import '../finance_providers.dart';
import '../finance_shell_scaffold.dart';
import '../planning_providers.dart' show financeCurrencyProvider;
import 'finance_analytics_providers.dart';
import 'finance_insight_charts.dart';
import 'finance_trend_charts.dart';

/// From this width the second row of charts sits in two columns.
const double financeAnalyticsTwoColumnWidth = 760;

String financeTrendPeriodLabel(AppLocalizations l10n, FinanceTrendPeriod p) =>
    switch (p) {
      FinanceTrendPeriod.months3 => l10n.fanlPeriodMonths(3),
      FinanceTrendPeriod.months6 => l10n.fanlPeriodMonths(6),
      FinanceTrendPeriod.months12 => l10n.fanlPeriodMonths(12),
      FinanceTrendPeriod.all => l10n.fanlPeriodAll,
    };

class FinanceAnalyticsScreen extends ConsumerWidget {
  const FinanceAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final accounts = ref.watch(financeAccountsProvider);
    final period = ref.watch(financeTrendPeriodProvider);
    final run = ref.watch(exportControllerProvider);
    final trends = ref.watch(financeTrendsProvider).asData?.value;
    final hasData = trends?.hasRecords ?? false;

    void export() => unawaited(
          ref.read(exportControllerProvider.notifier).run(
                TrendExportIds.csv,
                dialogTitle: l10n.fanlExportTitle,
                dueLabel: l10n.exportIcsDueWord,
                trendCurrency: ref.read(financeCurrencyProvider),
                trendPeriod: ref.read(financeTrendPeriodProvider),
                trendCompareMonth:
                    ref.read(financeCompareMonthOrDefaultProvider),
              ),
        );

    Widget pair(Widget a, Widget b) => LayoutBuilder(
          builder: (context, box) {
            if (box.maxWidth < financeAnalyticsTwoColumnWidth) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [a, const SizedBox(height: TfSpacing.s4), b],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: a),
                const SizedBox(width: TfSpacing.s4),
                Expanded(child: b),
              ],
            );
          },
        );

    return FinanceScaffold(
      section: FinanceSection.analytics,
      actions: [
        if (trends != null)
          TfButton.secondary(
            key: const ValueKey('finance-trends-export'),
            label: l10n.fanlExportCsv,
            onPressed: run.isRunning || !hasData ? null : export,
            disabledReason: run.isRunning
                ? l10n.exportBusyReason
                : !hasData
                    ? l10n.exportNothingReason
                    : null,
          ),
      ],
      body: accounts.when(
        skipLoadingOnReload: true,
        loading: () => const FinanceLoading(rows: 3),
        error: (error, _) => TfErrorState.component(
          title: l10n.finLoadErrorTitle,
          message: l10n.finLoadError,
          retryLabel: l10n.finRetry,
          onRetry: () => ref.invalidate(financeAccountsProvider),
        ),
        data: (rows) => rows.isEmpty
            ? Center(
                child: TfEmptyState.firstUse(
                  icon: TfIcons.destination[TfDestination.finance]!,
                  title: l10n.fanlNoAccountsTitle,
                  message: l10n.fanlNoAccountsBody,
                  actionLabel: l10n.fanlNoAccountsAction,
                  onAction: () => const FinanceAccountsRoute().go(context),
                ),
              )
            : ListView(
                key: const ValueKey('finance-analytics-scroll'),
                padding: const EdgeInsets.only(bottom: TfSpacing.s8),
                children: [
                  Text(
                    l10n.fanlSubtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: TfSpacing.s4),
                  Wrap(
                    spacing: TfSpacing.s4,
                    runSpacing: TfSpacing.s3,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 160,
                          maxWidth: 220,
                        ),
                        child: TfSelect<FinanceTrendPeriod>(
                          key: const ValueKey('finance-trend-period'),
                          semanticLabel: l10n.fanlPeriodLabel,
                          sheetTitle: l10n.fanlPeriodLabel,
                          emptyMessage: l10n.fanlPeriodLabel,
                          reserveErrorSpace: false,
                          value: period,
                          options: [
                            for (final p in FinanceTrendPeriod.values)
                              TfSelectOption(
                                value: p,
                                label: financeTrendPeriodLabel(l10n, p),
                              ),
                          ],
                          onChanged: (p) => ref
                              .read(financeTrendPeriodProvider.notifier)
                              .set(p),
                        ),
                      ),
                      CurrencySwitcher(semanticLabel: l10n.fdashCurrencyLabel),
                    ],
                  ),
                  if (run.isRunning && run.runningId == TrendExportIds.csv) ...[
                    const SizedBox(height: TfSpacing.s4),
                    ExportRunBlock(run: run),
                  ],
                  if (run.notice != null) ...[
                    const SizedBox(height: TfSpacing.s4),
                    ExportNoticeView(notice: run.notice!),
                  ],
                  const SizedBox(height: TfSpacing.s5),
                  const NetWorthChart(),
                  const SizedBox(height: TfSpacing.s4),
                  pair(const SavingsRateChart(), const ProjectionChart()),
                  const SizedBox(height: TfSpacing.s4),
                  LayoutBuilder(
                    builder: (context, box) {
                      final two =
                          box.maxWidth >= financeAnalyticsTwoColumnWidth;
                      const cashFlow = CashFlowChart();
                      const ranked = TopCategoriesChart();
                      if (!two) {
                        return const Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            cashFlow,
                            SizedBox(height: TfSpacing.s4),
                            ranked,
                          ],
                        );
                      }
                      return const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: cashFlow),
                          SizedBox(width: TfSpacing.s4),
                          Expanded(child: ranked),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: TfSpacing.s4),
                  const CategoryTrendChart(),
                  const SizedBox(height: TfSpacing.s4),
                  const MonthComparisonChart(),
                  const SizedBox(height: TfSpacing.s4),
                  pair(const TopPayeesChart(), const WeekdayPatternChart()),
                ],
              ),
      ),
    );
  }
}
