/// Savings goals and debts at a glance: a few lines each, with a way into the
/// full screen. Progress and what is owed are derived from the ledger; a ledger
/// that cannot be read says so on the card and does not disturb the others.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../common/finance_widgets.dart';
import '../currency_context.dart';
import '../debts/debts_model.dart';
import '../finance_providers.dart';
import '../planning_providers.dart';

/// Most goals the glance lists.
const int dashboardGoalsShown = 3;

class GoalsGlanceCard extends ConsumerWidget {
  const GoalsGlanceCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final goals = ref.watch(goalItemsProvider);
    return FinanceCard(
      key: const ValueKey('dash-goals'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeading(
            title: l10n.fdashGoalsTitle,
            trailing: TfButton.tertiary(
              label: l10n.fdashViewGoals,
              onPressed: () => const FinanceSavingsRoute().go(context),
            ),
          ),
          if (goals.hasError)
            CardError(
              message: l10n.fdashGoalsUnavailable,
              onRetry: () => ref.invalidate(ledgerSnapshotProvider),
            )
          else if (goals.value == null)
            const CardSkeleton()
          else ...[
            () {
              final open = [
                for (final g in goals.value!)
                  if (g.isActive) g,
              ];
              if (open.isEmpty) {
                return Text(
                  l10n.fdashGoalsNone,
                  style: theme.textTheme.bodyMedium,
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final g in open.take(dashboardGoalsShown))
                    Padding(
                      padding: const EdgeInsets.only(bottom: TfSpacing.s3),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.fdashGoalLine(g.row.name, g.progress.percent),
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: TfSpacing.s1),
                          StatusBar(
                            percent: g.progress.barPercent,
                            tone: g.progress.isAchieved
                                ? StatusTone.good
                                : StatusTone.neutral,
                            semanticLabel: l10n.fdashGoalBarSpoken(
                              g.row.name,
                              g.progress.percent,
                            ),
                          ),
                          Text(
                            l10n.fdashGoalAmounts(
                              g.progress.saved.format(),
                              g.target.format(),
                            ),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  if (open.length > dashboardGoalsShown)
                    Text(
                      l10n.fdashMoreGoals(open.length - dashboardGoalsShown),
                      style: theme.textTheme.bodySmall,
                    ),
                ],
              );
            }(),
          ],
        ],
      ),
    );
  }
}

class DebtsGlanceCard extends ConsumerWidget {
  const DebtsGlanceCard({super.key, required this.currency});

  final Currency currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final debts = ref.watch(debtItemsProvider);
    return FinanceCard(
      key: const ValueKey('dash-debts'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeading(
            title: l10n.fdashDebtsTitle,
            trailing: TfButton.tertiary(
              label: l10n.fdashViewDebts,
              onPressed: () => const FinanceDebtsRoute().go(context),
            ),
          ),
          if (debts.hasError)
            CardError(
              message: l10n.fdashDebtsUnavailable,
              onRetry: () => ref.invalidate(ledgerSnapshotProvider),
            )
          else if (debts.value == null)
            const CardSkeleton()
          else ...[
            () {
              final items = [
                for (final i in debts.value!)
                  if (i.currency == currency) i,
              ];
              final open = [
                for (final i in items)
                  if (!i.settled) i,
              ];
              if (open.isEmpty) {
                return Text(
                  l10n.fdashDebtsNone,
                  style: theme.textTheme.bodyMedium,
                );
              }
              final totals = totalsOf(items)[currency] ??
                  DebtTotals(
                    owedToMe: Money.zero(currency),
                    iOwe: Money.zero(currency),
                  );
              Widget figure(String label, Money m) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                      MoneyText(m,
                          compact: true, style: theme.textTheme.titleMedium),
                    ],
                  );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: TfSpacing.s6,
                    runSpacing: TfSpacing.s3,
                    children: [
                      figure(l10n.fdashOwedToYou, totals.owedToMe),
                      figure(l10n.fdashYouOwe, totals.iOwe),
                    ],
                  ),
                  const SizedBox(height: TfSpacing.s2),
                  Text(
                    l10n.fdashDebtsOpen(open.length),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              );
            }(),
          ],
        ],
      ),
    );
  }
}
