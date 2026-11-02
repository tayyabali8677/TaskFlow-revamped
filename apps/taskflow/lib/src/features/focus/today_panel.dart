/// Today on the Focus hub: focus time against the daily goal, the streak, and
/// the list of today's sessions.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../calendar/calendar_labels.dart' show durationText;
import 'focus_history_model.dart';
import 'focus_labels.dart';
import 'focus_loading.dart';
import 'focus_session_tile.dart';
import 'focus_stats_providers.dart';

class FocusTodayPanel extends ConsumerWidget {
  const FocusTodayPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final totals = ref.watch(focusTodayTotalsProvider).value;
    final goal = ref.watch(focusGoalProvider).value;
    final streak = ref.watch(focusStreakProvider).value;
    final rows = ref.watch(focusTodayRowsProvider);

    final workSeconds = totals?.workSeconds ?? 0;
    final met = goal != null && goalMet(workSeconds, goal);

    return Column(
      key: const ValueKey('focus-today'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.focusTodayTitle, style: theme.textTheme.titleMedium),
        ),
        const SizedBox(height: TfSpacing.s3),
        if (goal != null) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.focusGoalFigure(
                    focusDuration(l10n, workSeconds),
                    durationText(l10n, goal),
                  ),
                  key: const ValueKey('focus-goal-figure'),
                  style: theme.textTheme.bodyLarge,
                ),
              ),
              if (met)
                Text(
                  l10n.focusGoalMet,
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: c.successText),
                ),
            ],
          ),
          const SizedBox(height: TfSpacing.s2),
          TfProgressBar(
            semanticLabel: l10n.focusGoalLabel,
            value: goalFraction(workSeconds, goal),
          ),
          const SizedBox(height: TfSpacing.s3),
        ],
        Wrap(
          spacing: TfSpacing.s5,
          runSpacing: TfSpacing.s1,
          children: [
            Text(
              l10n.focusSessionsCount(totals?.completedWorkSessions ?? 0),
              key: const ValueKey('focus-sessions-count'),
              style:
                  theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
            ),
            if (streak != null && streak > 0)
              Text(
                l10n.focusStreak(streak),
                key: const ValueKey('focus-streak'),
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: c.textSecondary),
              ),
          ],
        ),
        const SizedBox(height: TfSpacing.s5),
        Semantics(
          header: true,
          child: Text(
            l10n.focusTodaySessions,
            style: theme.textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: TfSpacing.s2),
        rows.when(
          skipLoadingOnReload: true,
          loading: () => const FocusLoading(),
          error: (_, __) => Text(l10n.focusLoadError),
          data: (sessions) => sessions.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: TfSpacing.s3),
                  child: Column(
                    key: const ValueKey('focus-today-empty'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.focusTodayEmptyTitle,
                        style: theme.textTheme.bodyLarge,
                      ),
                      Text(
                        l10n.focusTodayEmptyBody,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: c.textSecondary),
                      ),
                    ],
                  ),
                )
              : Column(
                  key: const ValueKey('focus-today-list'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final row in sessions) FocusSessionTile(row: row),
                  ],
                ),
        ),
      ],
    );
  }
}
