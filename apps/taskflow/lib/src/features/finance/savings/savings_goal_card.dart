/// One savings goal: a progress ring, what is saved of the target, what is
/// left, the date and the monthly amount needed, and the things to do with it.
///
/// Progress and the dates come from `SavingsProgress`; the ring is a picture of
/// the same percentage the text states.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../projects/entity_menu.dart';
import '../../tasks/form/form_labels.dart';
import '../common/finance_charts.dart';
import '../common/finance_widgets.dart';
import 'savings_model.dart';

class SavingsGoalCard extends StatelessWidget {
  const SavingsGoalCard({
    super.key,
    required this.item,
    required this.menu,
    required this.onContribute,
    required this.onWithdraw,
    required this.onMarkAchieved,
  });

  final GoalItem item;
  final List<TfMenuEntry> menu;
  final VoidCallback onContribute;
  final VoidCallback onWithdraw;
  final VoidCallback onMarkAchieved;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final p = item.progress;
    final goal = item.row;
    final name = (goal.emoji == null || goal.emoji!.isEmpty)
        ? goal.name
        : '${goal.emoji} ${goal.name}';
    final days = p.daysRemaining;
    final canWithdraw = p.saved.isPositive;
    return FinanceCard(
      muted: item.archived,
      semanticLabel: l10n.fsavCardSpoken(
        goal.name,
        p.percent,
        p.saved.format(),
        item.target.format(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  DonutChart(
                    size: 72,
                    semanticLabel: l10n.fsavRingSpoken(p.percent),
                    arcs: [
                      DonutArc(
                        basisPoints: p.barPercent * 100,
                        color: p.isAchieved ? c.successFill : c.copperFill,
                      ),
                    ],
                  ),
                  ExcludeSemantics(
                    child: Text(
                      l10n.fsavPercentShort(p.percent),
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: TfSpacing.s4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      l10n.fsavSavedOf(p.saved.format(), item.target.format()),
                      key: ValueKey('goal-saved-${goal.id}'),
                      style: theme.textTheme.bodyMedium,
                    ),
                    if (!p.isAchieved && !p.isOverWithdrawn)
                      Text(
                        l10n.fsavRemaining(p.remaining.format()),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              EntityMenuButton(
                label: l10n.fsavCardActions(goal.name),
                sheetTitle: goal.name,
                entriesBuilder: () => menu,
              ),
            ],
          ),
          const SizedBox(height: TfSpacing.s3),
          if (item.archived)
            _Note(text: l10n.fsavArchivedBadge, color: c.textSecondary),
          if (item.markedAchieved)
            _Note(text: l10n.fsavAchievedBadge, color: c.successText)
          else if (p.isAchieved)
            _Note(text: l10n.fsavReachedNote, color: c.successText),
          if (p.isOverWithdrawn)
            _Note(
              text: l10n.fsavOverWithdrawnNote(p.saved.format()),
              color: c.warningText,
            ),
          if (goal.targetDate != null) ...[
            _Note(
              text: l10n.fsavTargetDate(dateText(context, goal.targetDate!)),
              color: c.textSecondary,
            ),
            if (days != null && !p.isAchieved)
              _Note(
                text: days < 0
                    ? l10n.fsavOverdue(-days)
                    : days == 0
                        ? l10n.fsavDueToday
                        : l10n.fsavDaysLeft(days),
                color: days < 0 ? c.dangerText : c.textSecondary,
              ),
            if (p.requiredMonthly != null && !p.isAchieved)
              _Note(
                text: l10n.fsavRequiredMonthly(p.requiredMonthly!.format()),
                color: c.textSecondary,
              ),
          ],
          const SizedBox(height: TfSpacing.s3),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              TfButton.primary(
                label: l10n.fsavContribute,
                onPressed: onContribute,
              ),
              TfButton.secondary(
                label: l10n.fsavWithdraw,
                disabledReason: canWithdraw ? null : l10n.fsavWithdrawNothing,
                onPressed: canWithdraw ? onWithdraw : null,
              ),
              if (p.isAchieved && !item.markedAchieved && !item.archived)
                TfButton.tertiary(
                  label: l10n.fsavMarkAchieved,
                  onPressed: onMarkAchieved,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: TfSpacing.s1),
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
        ),
      );
}
