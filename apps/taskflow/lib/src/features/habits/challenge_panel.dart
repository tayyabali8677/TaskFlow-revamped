/// Challenges of one habit (S-38): the running one with a progress ring and a
/// grid of its days, a prompt to start one when there is none, and the past
/// ones. Progress is derived from the habit's completions (see
/// `challenge_model.dart`); nothing here stores a count.
library;

import 'package:flutter/material.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../calendar/calendar_labels.dart' show dateTimeOf;
import 'challenge_model.dart';
import 'habit_labels.dart';
import 'habit_model.dart';
import 'habit_widgets.dart';

class ChallengePanel extends StatelessWidget {
  const ChallengePanel({
    super.key,
    required this.model,
    required this.onStart,
    required this.onAbandon,
  });

  final HabitRowModel model;
  final VoidCallback onStart;
  final void Function(ChallengeView view) onAbandon;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final split =
        ChallengeSplit.of(model.challenges, model.history, model.today);
    final active = split.active;

    return Column(
      key: const ValueKey('challenge-panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            Semantics(
              header: true,
              child: Text(l10n.chalTitle, style: theme.textTheme.titleLarge),
            ),
            if (active == null)
              TfButton.secondary(label: l10n.chalStart, onPressed: onStart),
          ],
        ),
        const SizedBox(height: TfSpacing.s4),
        if (active != null)
          _ActiveCard(
            view: active,
            model: model,
            onAbandon: () => onAbandon(active),
          )
        else
          Text(
            l10n.chalEmpty,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: c.textSecondary,
            ),
          ),
        if (split.history.isNotEmpty) ...[
          const SizedBox(height: TfSpacing.s6),
          Semantics(
            header: true,
            child: Text(
              l10n.chalHistoryTitle,
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: TfSpacing.s3),
          for (final v in split.history) _HistoryRow(view: v),
        ],
      ],
    );
  }
}

String challengeStateName(AppLocalizations l10n, ChallengeState s) =>
    switch (s) {
      ChallengeState.active => l10n.chalStatusActive,
      ChallengeState.completed => l10n.chalStatusCompleted,
      ChallengeState.failed => l10n.chalStatusFailed,
      ChallengeState.abandoned => l10n.chalStatusAbandoned,
    };

class _ActiveCard extends StatelessWidget {
  const _ActiveCard({
    required this.view,
    required this.model,
    required this.onAbandon,
  });

  final ChallengeView view;
  final HabitRowModel model;
  final VoidCallback onAbandon;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final row = view.row;
    final days = view.days(model.history, model.today);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ProgressRing(
                  value: view.fraction,
                  size: 64,
                  stroke: 7,
                  semanticLabel: l10n.chalProgress(
                    view.progress.completed,
                    row.targetDays,
                  ),
                ),
                const SizedBox(width: TfSpacing.s5),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(row.title, style: theme.textTheme.titleMedium),
                      Text(
                        l10n.chalProgress(
                          view.progress.completed,
                          row.targetDays,
                        ),
                        key: const ValueKey('challenge-progress'),
                        style: theme.textTheme.bodyLarge,
                      ),
                      Text(
                        '${l10n.chalDaysLeft(view.progress.daysRemaining)}'
                        '${l10n.habitsSummarySeparator}'
                        '${l10n.chalDates(dateTimeOf(row.startDate), dateTimeOf(row.endDate))}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: TfSpacing.s4),
            Semantics(
              container: true,
              label: l10n.chalDayGridLabel,
              child: Wrap(
                spacing: TfSpacing.s2,
                runSpacing: TfSpacing.s2,
                children: [
                  for (final d in days)
                    _DayBox(
                      cell: d,
                      label: l10n.chalDayLabel(
                        dateTimeOf(d.date),
                        dayStateName(l10n, d.state),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: TfSpacing.s4),
            TfButton.tertiary(label: l10n.chalAbandon, onPressed: onAbandon),
          ],
        ),
      ),
    );
  }
}

class _DayBox extends StatelessWidget {
  const _DayBox({required this.cell, required this.label});

  final HabitDayCell cell;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final (Color? fill, Color border, IconData? mark, Color markColour) =
        switch (cell.state) {
      HabitDayState.done => (
          c.successFill,
          c.successFill,
          TfIcons.check,
          c.onPrimary
        ),
      HabitDayState.skipped => (
          null,
          c.borderStrong,
          TfIcons.skip,
          c.textSecondary
        ),
      HabitDayState.missed => (
          c.dangerSoft,
          c.dangerText,
          TfIcons.close,
          c.dangerText
        ),
      HabitDayState.notScheduled => (
          c.surfaceSubtle,
          c.borderDivider,
          null,
          c.textMuted
        ),
      HabitDayState.future => (null, c.borderInteractive, null, c.textMuted),
    };
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: fill,
          border: Border.all(color: border),
          borderRadius: BorderRadius.circular(TfRadius.sm),
        ),
        child: mark == null ? null : Icon(mark, size: 14, color: markColour),
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.view});

  final ChallengeView view;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final row = view.row;
    final status = challengeStateName(l10n, view.state);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: TfSpacing.s3,
        runSpacing: TfSpacing.s1,
        children: [
          Text(row.title, style: theme.textTheme.titleSmall),
          TfBadge.label(
            label: status,
            variant: view.state == ChallengeState.completed
                ? TfBadgeVariant.success
                : TfBadgeVariant.neutral,
          ),
          Text(
            '${l10n.chalProgress(view.progress.completed, row.targetDays)}'
            '${l10n.habitsSummarySeparator}'
            '${l10n.chalDates(dateTimeOf(row.startDate), dateTimeOf(row.endDate))}',
            style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}
