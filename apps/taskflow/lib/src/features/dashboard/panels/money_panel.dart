/// The month's money (P12-T01): the net as the card's one figure (in the
/// palette's numerals face, never animated: money is static, D-5), income
/// and spending under it, and how much of the budget is used. Only on Today
/// while the Money module is shown. The same calculators as Finance, so the
/// two never disagree.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/errors/error_boundary.dart';
import '../../../l10n/format_scope.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart' show financePath;
import '../../finance/currency_context.dart' show MoneyText, moneyLabel;
import '../../finance/finance_providers.dart' show ledgerSnapshotProvider;
import '../../finance/planning_providers.dart' show budgetRowsProvider;
import '../today_board_providers.dart';
import 'panel_frame.dart';

class MoneyPanel extends ConsumerWidget {
  const MoneyPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return TodayPanelFrame(
      key: const ValueKey('today-money'),
      title: l10n.dashwKindMoney,
      linkLabel:
          l10n.tdashOpenNamed(destinationLabel(context, TfDestination.finance)),
      linkPath: financePath,
      child: ErrorBoundary<MoneyGlance>(
        value: ref.watch(todayMoneyProvider),
        level: ErrorBoundaryLevel.component,
        reportAs: 'TodayMoney',
        onRetry: () => ref
          ..invalidate(ledgerSnapshotProvider)
          ..invalidate(budgetRowsProvider),
        loading: (_) => const PanelLoading(),
        data: (context, glance) => glance.isEmpty
            ? PanelMessage(l10n.tdashMoneyEmpty)
            : MoneyGlanceView(glance: glance),
      ),
    );
  }
}

/// The figures of [glance].
class MoneyGlanceView extends StatelessWidget {
  const MoneyGlanceView({super.key, required this.glance});

  final MoneyGlance glance;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final used = glance.budgetUsedPercent;
    final format = TfFormatScope.of(context);
    Widget figure(String label, Money money) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label,
                style: text.bodySmall?.copyWith(color: c.textSecondary)),
            MoneyText(
              money,
              style: TfTextStyles.numerals(context, size: 16),
            ),
          ],
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.tdashMoneyNet,
          style: text.bodySmall?.copyWith(color: c.textSecondary),
        ),
        MoneyText(
          glance.net,
          key: const ValueKey('today-money-net'),
          signed: true,
          style: TfTextStyles.numerals(
            context,
            size: 28,
            color: glance.net.isNegative ? c.dangerText : c.textPrimary,
          ),
        ),
        const SizedBox(height: TfSpacing.s3),
        Wrap(
          spacing: TfSpacing.s6,
          runSpacing: TfSpacing.s2,
          children: [
            figure(l10n.tdashMoneyIncome, glance.income),
            figure(l10n.tdashMoneySpent, glance.spent),
          ],
        ),
        const SizedBox(height: TfSpacing.s4),
        if (used == null)
          Text(
            l10n.tdashMoneyNoBudget,
            style: text.bodySmall?.copyWith(color: c.textSecondary),
          )
        else ...[
          PanelBar(
            value: used / 100,
            color: used > 100 ? c.dangerFill : null,
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(
            // Anchored (P13-T04): the amount against the budget, not a bare
            // share, in the language's digits.
            l10n.tdashMoneyBudget(
              moneyLabel(glance.budgetSpent, format: format),
              moneyLabel(glance.budgeted, format: format),
              used,
            ),
            key: const ValueKey('today-money-budget'),
            style: text.bodySmall?.copyWith(
              color: used > 100 ? c.dangerText : c.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}
