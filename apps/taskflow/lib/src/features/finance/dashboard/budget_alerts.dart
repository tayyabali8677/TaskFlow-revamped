/// How the month's budgets stand: the overall state and the categories near,
/// at or over their limit.
///
/// Status is derived (`BudgetSummary`); an alert can be dismissed for this
/// visit only, which hides it here and changes no data. A ledger that cannot be
/// read gives an explicit message, not "all clear".
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../budgets/budget_labels.dart';
import '../common/finance_widgets.dart';
import '../finance_providers.dart';
import '../planning_providers.dart';

/// Most alerts the card lists; the rest are counted.
const int dashboardAlertsShown = 3;

/// The alerts dismissed in this visit, as `month|category`.
class DismissedAlertsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void dismiss(String key) => state = {...state, key};
}

final dismissedAlertsProvider =
    NotifierProvider.autoDispose<DismissedAlertsNotifier, Set<String>>(
  DismissedAlertsNotifier.new,
);

class BudgetHealthCard extends ConsumerWidget {
  const BudgetHealthCard({
    super.key,
    required this.month,
    required this.currency,
  });

  final LocalMonth month;
  final Currency currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final summary =
        ref.watch(budgetSummaryProvider((currency: currency, month: month)));
    final dismissed = ref.watch(dismissedAlertsProvider);
    final names = {
      for (final c in ref.watch(financeCategoriesProvider).value ??
          const <FinanceCategoryRow>[])
        c.id: c.name,
    };
    return FinanceCard(
      key: const ValueKey('dash-budgets'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeading(
            title: l10n.fdashBudgetsTitle,
            trailing: TfButton.tertiary(
              label: l10n.fdashViewBudgets,
              onPressed: () => const FinanceBudgetsRoute().go(context),
            ),
          ),
          if (summary.hasError)
            CardError(
              message: l10n.fdashBudgetsUnavailable,
              onRetry: () {
                ref.invalidate(ledgerSnapshotProvider);
                ref.invalidate(budgetRowsProvider);
              },
            )
          else if (summary.value == null)
            const CardSkeleton()
          else ...[
            () {
              final s = summary.value!;
              if (s.statuses.isEmpty) {
                return Text(
                  l10n.fdashBudgetsNone,
                  style: theme.textTheme.bodyMedium,
                );
              }
              final alerts = [
                for (final a in s.alerts)
                  if (!dismissed.contains('$month|${a.categoryId}')) a,
              ];
              final shown = alerts.take(dashboardAlertsShown).toList();
              final state = budgetStateLabel(l10n, s.overall.state);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.fdashBudgetsOverall(
                      state,
                      s.totalSpent.format(),
                      s.totalBudgeted.format(),
                    ),
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: TfSpacing.s2),
                  StatusBar(
                    percent: s.overall.barPercent,
                    tone: budgetTone(s.overall.state),
                    semanticLabel: l10n.fbudBarSpoken(s.overall.percentUsed),
                  ),
                  const SizedBox(height: TfSpacing.s3),
                  if (alerts.isEmpty)
                    Text(
                      l10n.fdashBudgetsClear,
                      style: theme.textTheme.bodyMedium,
                    ),
                  for (final a in shown)
                    _AlertLine(
                      key: ValueKey('dash-alert-${a.categoryId}'),
                      status: a,
                      name: names[a.categoryId] ?? l10n.fdashUnknownCategory,
                      onDismiss: () => ref
                          .read(dismissedAlertsProvider.notifier)
                          .dismiss('$month|${a.categoryId}'),
                    ),
                  if (alerts.length > shown.length)
                    Text(
                      l10n.fdashBudgetsMore(alerts.length - shown.length),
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

class _AlertLine extends StatelessWidget {
  const _AlertLine({
    super.key,
    required this.status,
    required this.name,
    required this.onDismiss,
  });

  final BudgetStatus status;
  final String name;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final tone = budgetTone(status.state);
    final colour = tone == StatusTone.danger ? c.dangerText : c.warningText;
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s2),
      child: Semantics(
        container: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: theme.textTheme.titleSmall),
                  Text(
                    budgetStateLabel(l10n, status.state),
                    style: theme.textTheme.labelLarge?.copyWith(color: colour),
                  ),
                  Text(
                    budgetAmountsLine(l10n, status),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            TfIconButton(
              icon: TfIcons.close,
              semanticLabel: l10n.fdashDismissAlert(name),
              tooltip: l10n.fdashDismissAlert(name),
              onPressed: onDismiss,
            ),
          ],
        ),
      ),
    );
  }
}
