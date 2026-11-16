/// The sleep tracker (S-42): log last night, edit a night, log a past night,
/// set a goal, and see 30 days as a chart and as a list.
///
/// The night is filed under the day it ends on. A wake time before the bedtime
/// is a night that crossed midnight and is computed as one, live, beside the
/// time fields.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../calendar/calendar_labels.dart' show dateTimeOf;
import 'day_navigator.dart';
import 'goals_sheet.dart';
import 'sleep_entry.dart';
import 'wellness_labels.dart';
import 'wellness_model.dart';
import 'wellness_providers.dart';
import 'wellness_trends.dart';
import 'wellness_widgets.dart';

const double _maxWidth = 1000;

class SleepScreen extends ConsumerWidget {
  const SleepScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final date = ref.watch(sleepDateProvider) ?? today;
    final night = ref.watch(sleepOnDayProvider(date));
    final window = ref.watch(sleepWindowProvider);
    final goal = ref.watch(goalsOrDefaultProvider).sleepMinutes;
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    void goTo(LocalDate d) =>
        ref.read(sleepDateProvider.notifier).goTo(d == today ? null : d);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: ListView(
          key: const ValueKey('sleep'),
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, TfSpacing.s8),
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TfSpacing.s4,
              runSpacing: TfSpacing.s3,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.sleepTitle,
                    style: theme.textTheme.headlineLarge,
                  ),
                ),
                Wrap(
                  spacing: TfSpacing.s3,
                  runSpacing: TfSpacing.s3,
                  children: [
                    TfButton.tertiary(
                      label: l10n.wellTitle,
                      onPressed: () => goBackOr(context, const WellnessRoute()),
                    ),
                    TfButton.secondary(
                      label: l10n.sleepGoalButton(durationText(l10n, goal)),
                      onPressed: () => openGoalsSheet(context),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: TfSpacing.s4),
            DayNavigator(
              date: date,
              today: today,
              fieldLabel: l10n.sleepDateField,
              onChanged: goTo,
            ),
            const SizedBox(height: TfSpacing.s5),
            WellnessCard(
              title: date == today
                  ? l10n.sleepPromptToday
                  : l10n.sleepPromptDate(dateTimeOf(date)),
              child: CardBody<SleepLogRow?>(
                value: night,
                name: l10n.sleepTitle,
                onRetry: () => ref.invalidate(sleepOnDayProvider(date)),
                data: (row) => SleepEntry(
                  key: ValueKey('sleep-entry-$date'),
                  date: date,
                  row: row,
                ),
              ),
            ),
            const SizedBox(height: TfSpacing.s5),
            WellnessCard(
              title: l10n.sleepChartTitle(chartDays),
              child: CardBody<List<SleepLogRow>>(
                value: window,
                name: l10n.sleepTitle,
                onRetry: () => ref.invalidate(sleepWindowProvider),
                data: (rows) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SleepTrend(
                      rows: rows,
                      today: today,
                      days: chartDays,
                      goalMinutes: goal,
                    ),
                    const SizedBox(height: TfSpacing.s5),
                    _History(
                        rows: rows, today: today, selected: date, onOpen: goTo),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _History extends StatelessWidget {
  const _History({
    required this.rows,
    required this.today,
    required this.selected,
    required this.onOpen,
  });

  final List<SleepLogRow> rows;
  final LocalDate today;
  final LocalDate selected;
  final ValueChanged<LocalDate> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final from = windowStart(today, chartDays);
    final recent = [
      for (final r in rows.reversed)
        if (r.date >= from) r,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.sleepHistoryTitle,
            style: theme.textTheme.labelLarge,
          ),
        ),
        const SizedBox(height: TfSpacing.s2),
        if (recent.isEmpty)
          Text(
            key: const ValueKey('sleep-history-empty'),
            l10n.sleepHistoryEmpty,
            style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
          )
        else
          for (final r in recent)
            _HistoryRow(
              key: ValueKey('sleep-row-${r.date}'),
              row: r,
              selected: r.date == selected,
              onOpen: () => onOpen(r.date),
            ),
      ],
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    super.key,
    required this.row,
    required this.selected,
    required this.onOpen,
  });

  final SleepLogRow row;
  final bool selected;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final date = l10n.sleepHistoryDate(dateTimeOf(row.date));
    final duration = durationText(l10n, nightMinutes(row));
    final quality = row.quality;
    final line = quality == null
        ? l10n.sleepHistoryRow(date, duration)
        : l10n.sleepHistoryRowQuality(date, duration, quality);
    return Semantics(
      container: true,
      excludeSemantics: true,
      button: true,
      selected: selected,
      label: line,
      onTap: onOpen,
      child: TfInteractive(
        onActivate: onOpen,
        builder: (context, state) => DecoratedBox(
          decoration: BoxDecoration(
            color: selected ? c.accentSubtle : null,
            borderRadius: BorderRadius.circular(TfRadius.md),
            boxShadow: tfFocusRing(c, focused: state.focused),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: TfSpacing.s3,
              vertical: TfSpacing.s3,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line, style: theme.textTheme.titleSmall),
                Text(
                  l10n.sleepHistoryTimes(row.bedtime, row.wakeTime),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
