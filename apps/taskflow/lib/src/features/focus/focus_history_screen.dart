/// Focus history and totals (S-48, minimal): sessions grouped by day with a
/// total for each day, a total for the range, the best day, the streak, focus
/// time by task, and delete with a guarded Undo.
///
/// Not built: filtering by project, estimate accuracy, charts, weekly totals
/// and export (logged as deviations). The range is 7, 30 or 90 days ending
/// today.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart' show FocusSessionRow;
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../../shell/page_column.dart';
import '../calendar/calendar_labels.dart' show dateTimeOf;
import 'focus_history_model.dart';
import 'focus_labels.dart';
import 'focus_loading.dart';
import 'focus_session_tile.dart';
import 'focus_stats_providers.dart';

/// The ranges the screen offers, in days.
const List<int> focusRangeChoices = [7, 30, 90];

class FocusHistoryScreen extends ConsumerStatefulWidget {
  const FocusHistoryScreen({super.key});

  @override
  ConsumerState<FocusHistoryScreen> createState() => _FocusHistoryScreenState();
}

class _FocusHistoryScreenState extends ConsumerState<FocusHistoryScreen> {
  int _days = 7;

  String _rangeLabel(int days) {
    final l10n = context.l10n;
    return switch (days) {
      7 => l10n.fhistRange7,
      30 => l10n.fhistRange30,
      _ => l10n.fhistRange90,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    final rows = ref.watch(focusRangeRowsProvider(FocusRange(_days)));

    return PageColumn(
      child: ListView(
        key: const ValueKey('focus-history'),
        padding: EdgeInsets.all(gutter),
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: TfSpacing.s3,
            children: [
              TfIconButton(
                icon: TfIcons.back,
                semanticLabel: l10n.fhistBack,
                onPressed: () => goBackOr(context, const FocusRoute()),
              ),
              Semantics(
                header: true,
                child: Text(
                  l10n.fhistTitle,
                  style: theme.textTheme.headlineLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: TfSpacing.s4),
          TfSegmentedControl<int>(
            key: const ValueKey('focus-range'),
            semanticLabel: l10n.fhistRangeLabel,
            value: _days,
            segments: [
              for (final d in focusRangeChoices)
                TfSegment(value: d, label: _rangeLabel(d)),
            ],
            onChanged: (d) => setState(() => _days = d),
          ),
          const SizedBox(height: TfSpacing.s5),
          rows.when(
            skipLoadingOnReload: true,
            loading: () => const FocusLoading(),
            error: (_, __) => TfErrorState.component(
              title: l10n.fhistLoadErrorTitle,
              message: l10n.fhistLoadError,
              retryLabel: l10n.fhistRetry,
              onRetry: () =>
                  ref.invalidate(focusRangeRowsProvider(FocusRange(_days))),
            ),
            data: (data) => _Body(rows: data, days: _days),
          ),
        ],
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.rows, required this.days});

  final List<FocusSessionRow> rows;

  /// The range shown; the longest one empty means there is nothing at all.
  final int days;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final sessions = workSessions(rows);
    final byDay = groupByDay(sessions);
    final streak = ref.watch(focusStreakProvider).value ?? 0;

    if (byDay.isEmpty) {
      final nothingAtAll = days == focusRangeChoices.last;
      return TfEmptyState.allDone(
        key: const ValueKey('focus-history-empty'),
        title: nothingAtAll ? l10n.fhistEmptyTitle : l10n.fhistEmptyRangeTitle,
        message: nothingAtAll ? l10n.fhistEmptyBody : l10n.fhistEmptyRangeBody,
      );
    }

    final total = totalWorkSeconds(sessions);
    final best = bestDay(byDay);
    final byTask = totalsByTask(sessions);

    Widget figure(String label, String value, {Key? key}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style:
                  theme.textTheme.labelMedium?.copyWith(color: c.textSecondary),
            ),
            Text(value, key: key, style: theme.textTheme.titleMedium),
          ],
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: TfSpacing.s7,
          runSpacing: TfSpacing.s4,
          children: [
            figure(
              l10n.fhistTotal,
              '${focusDuration(l10n, total)}, '
              '${l10n.focusSessionsCount(sessions.length)}',
              key: const ValueKey('focus-history-total'),
            ),
            if (best != null)
              figure(
                l10n.fhistBestDay,
                l10n.fhistBestDayValue(
                  focusDuration(l10n, best.workSeconds),
                  dateTimeOf(best.date),
                ),
                key: const ValueKey('focus-history-best'),
              ),
            figure(
              l10n.fhistStreak,
              l10n.focusStreak(streak),
              key: const ValueKey('focus-history-streak'),
            ),
          ],
        ),
        const SizedBox(height: TfSpacing.s6),
        Semantics(
          header: true,
          child: Text(l10n.fhistByTask, style: theme.textTheme.titleMedium),
        ),
        const SizedBox(height: TfSpacing.s2),
        Column(
          key: const ValueKey('focus-history-by-task'),
          children: [
            for (final t in byTask.take(8))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: TfSpacing.s1),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        t.title == null || t.title!.trim().isEmpty
                            ? l10n.fhistFreeSessions
                            : t.title!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: TfSpacing.s3),
                    Text(
                      focusDuration(l10n, t.seconds),
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: TfSpacing.s6),
        for (final day in byDay) ...[
          Semantics(
            header: true,
            child: Text(
              l10n.fhistDayHeading(dateTimeOf(day.date)),
              key: ValueKey('focus-day-${day.date}'),
              style: theme.textTheme.titleMedium,
            ),
          ),
          Text(
            l10n.fhistDayTotal(
              focusDuration(l10n, day.workSeconds),
              l10n.focusSessionsCount(day.sessions.length),
            ),
            key: ValueKey('focus-day-total-${day.date}'),
            style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: TfSpacing.s2),
          for (final row in day.sessions) FocusSessionTile(row: row),
          const SizedBox(height: TfSpacing.s5),
        ],
      ],
    );
  }
}
