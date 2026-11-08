/// One category's budget: its limit, what was spent, what is left (or by how
/// much it is over), a bar and the state written out.
///
/// A limit a month only inherits says where it comes from. Colour reinforces
/// the state; the state is always in words, and the bar has a spoken label.
library;

import 'package:flutter/material.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../projects/entity_menu.dart';
import '../common/finance_widgets.dart';
import '../finance_category_style.dart';
import 'budget_labels.dart';

class BudgetRowCard extends StatelessWidget {
  const BudgetRowCard({
    super.key,
    required this.status,
    required this.name,
    required this.icon,
    required this.colour,
    required this.menu,
  });

  final BudgetStatus status;
  final String name;
  final String? icon;
  final String? colour;
  final List<TfMenuEntry> menu;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final state = budgetStateLabel(l10n, status.state);
    final tone = budgetTone(status.state);
    final stateColour = switch (tone) {
      StatusTone.danger => c.dangerText,
      StatusTone.warning => c.warningText,
      StatusTone.good => c.successText,
      StatusTone.neutral => c.textSecondary,
    };
    final inherited = status.inheritedFrom;
    final amounts = budgetAmountsLine(l10n, status);
    return FinanceCard(
      semanticLabel: l10n.fbudRowSpoken(name, state, amounts),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                financeCategoryIcon(icon),
                size: 20,
                color: financeCategoryColour(colour) ?? c.textSecondary,
              ),
              const SizedBox(width: TfSpacing.s3),
              Expanded(
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              EntityMenuButton(
                label: l10n.fbudRowActions(name),
                sheetTitle: name,
                entriesBuilder: () => menu,
              ),
            ],
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(
            state,
            key: ValueKey('budget-state-${status.categoryId}'),
            style: theme.textTheme.labelLarge?.copyWith(color: stateColour),
          ),
          const SizedBox(height: TfSpacing.s2),
          StatusBar(
            percent: status.barPercent,
            tone: tone,
            semanticLabel: l10n.fbudBarSpoken(status.percentUsed),
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(amounts, style: theme.textTheme.bodyMedium),
          Text(
            l10n.fbudPercentAndAlert(
                status.percentUsed, status.thresholdPercent),
            style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
          if (inherited != null)
            Text(
              l10n.fbudInheritedFrom(DateTime(inherited.year, inherited.month)),
              key: ValueKey('budget-inherited-${status.categoryId}'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: c.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}
