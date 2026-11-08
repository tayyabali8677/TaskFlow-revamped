/// The month at a glance for one currency: income, spending and what is left,
/// with a small chart and the same numbers as text, the change from last month
/// and the savings rate.
///
/// Derived from the live records of the ledger. If the ledger cannot be read
/// the card says so; it never draws a zero in place of a figure.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../common/finance_charts.dart';
import '../common/finance_widgets.dart';
import '../currency_context.dart';
import '../finance_providers.dart';
import '../planning_providers.dart';
import 'dashboard_model.dart';

class MonthSummaryCard extends ConsumerWidget {
  const MonthSummaryCard(
      {super.key, required this.month, required this.currency});

  final LocalMonth month;
  final Currency currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final stats =
        ref.watch(monthStatsProvider((currency: currency, month: month)));
    final monthName = l10n.fcomMonthName(DateTime(month.year, month.month));
    return FinanceCard(
      key: const ValueKey('dash-month'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeading(title: l10n.fdashMonthTitle(monthName)),
          if (stats.hasError)
            CardError(
              message: l10n.fdashMonthUnavailable,
              onRetry: () => ref.invalidate(ledgerSnapshotProvider),
            )
          else if (stats.value == null)
            const CardSkeleton(lines: 3)
          else
            _Body(stats: stats.value!, monthName: monthName),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.stats, required this.monthName});

  final MonthStats stats;
  final String monthName;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final bars = flowBarPercents(stats.income, stats.expense);
    final change = stats.spendChangePercent;
    final rate = stats.savingsRatePercent;
    Widget figure(String label, Money money, {bool signed = false}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: c.textSecondary,
              ),
            ),
            MoneyText(
              money,
              compact: true,
              signed: signed,
              style: theme.textTheme.titleLarge,
            ),
          ],
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: TfSpacing.s6,
          runSpacing: TfSpacing.s3,
          children: [
            figure(l10n.fdashIncome, stats.income),
            figure(l10n.fdashExpense, stats.expense),
            figure(l10n.fdashNet, stats.net, signed: true),
          ],
        ),
        const SizedBox(height: TfSpacing.s3),
        StackedBars(
          semanticLabel: l10n.fdashBarsSpoken(
            stats.income.format(),
            stats.expense.format(),
          ),
          bars: [
            BarSpec(percent: bars.income, color: c.successFill),
            BarSpec(percent: bars.expense, color: c.copperFill),
          ],
        ),
        const SizedBox(height: TfSpacing.s2),
        if (stats.entryCount == 0)
          Text(
            l10n.fdashMonthEmpty(monthName),
            style: theme.textTheme.bodyMedium,
          )
        else ...[
          Text(
            change == null
                ? l10n.fdashChangeNone
                : change == 0
                    ? l10n.fdashChangeSame
                    : change > 0
                        ? l10n.fdashChangeMore(change)
                        : l10n.fdashChangeLess(-change),
            key: const ValueKey('dash-change'),
            style: theme.textTheme.bodyMedium,
          ),
          Text(
            rate == null ? l10n.fdashRateNone : l10n.fdashRate(rate),
            key: const ValueKey('dash-rate'),
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ],
    );
  }
}
