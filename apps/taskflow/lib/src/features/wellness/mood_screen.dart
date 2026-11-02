/// The mood tracker (S-41): log or change a day's mood, add a note, go to a
/// past day, and see 30 days as a chart and as a list.
///
/// One mood per day: the entry says "Update mood" when the day already has one.
/// The chart and the list read the window, the entry reads the selected day;
/// each section has its own loading and error states.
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
import 'mood_entry.dart';
import 'wellness_labels.dart';
import 'wellness_model.dart';
import 'wellness_providers.dart';
import 'wellness_trends.dart';
import 'wellness_widgets.dart';

const double _maxWidth = 1000;

class MoodScreen extends ConsumerWidget {
  const MoodScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final date = ref.watch(moodDateProvider) ?? today;
    final day = ref.watch(moodOnDayProvider(date));
    final window = ref.watch(moodWindowProvider);
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: ListView(
          key: const ValueKey('mood'),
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
                    l10n.moodTitle,
                    style: theme.textTheme.headlineLarge,
                  ),
                ),
                TfButton.tertiary(
                  label: l10n.wellTitle,
                  onPressed: () => goBackOr(context, const WellnessRoute()),
                ),
              ],
            ),
            const SizedBox(height: TfSpacing.s4),
            DayNavigator(
              date: date,
              today: today,
              fieldLabel: l10n.moodDateField,
              onChanged: (d) => ref
                  .read(moodDateProvider.notifier)
                  .goTo(d == today ? null : d),
            ),
            const SizedBox(height: TfSpacing.s5),
            WellnessCard(
              title: date == today
                  ? l10n.moodPromptToday
                  : l10n.moodPromptDate(dateTimeOf(date)),
              child: CardBody<MoodLogRow?>(
                value: day,
                name: l10n.moodTitle,
                onRetry: () => ref.invalidate(moodOnDayProvider(date)),
                data: (row) => MoodEntry(
                  key: ValueKey('mood-entry-$date'),
                  date: date,
                  row: row,
                ),
              ),
            ),
            const SizedBox(height: TfSpacing.s5),
            WellnessCard(
              title: l10n.moodChartTitle(chartDays),
              child: CardBody<List<MoodLogRow>>(
                value: window,
                name: l10n.moodTitle,
                onRetry: () => ref.invalidate(moodWindowProvider),
                data: (rows) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    MoodTrend(rows: rows, today: today, days: chartDays),
                    const SizedBox(height: TfSpacing.s5),
                    _History(
                      rows: rows,
                      today: today,
                      selected: date,
                      onOpen: (d) => ref
                          .read(moodDateProvider.notifier)
                          .goTo(d == today ? null : d),
                    ),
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

/// The last 30 days' moods as a list, newest first. A row opens that day in
/// the entry above (the keyboard and screen-reader route into the chart's
/// data).
class _History extends StatelessWidget {
  const _History({
    required this.rows,
    required this.today,
    required this.selected,
    required this.onOpen,
  });

  final List<MoodLogRow> rows;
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
            l10n.moodHistoryTitle,
            style: theme.textTheme.labelLarge,
          ),
        ),
        const SizedBox(height: TfSpacing.s2),
        if (recent.isEmpty)
          Text(
            key: const ValueKey('mood-history-empty'),
            l10n.moodHistoryEmpty,
            style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
          )
        else
          for (final r in recent)
            _HistoryRow(
              key: ValueKey('mood-row-${r.date}'),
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

  final MoodLogRow row;
  final bool selected;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final date = l10n.moodHistoryDate(dateTimeOf(row.date));
    final name = moodName(l10n, row.level);
    final note = row.note;
    return Semantics(
      container: true,
      excludeSemantics: true,
      button: true,
      selected: selected,
      label: note == null
          ? l10n.moodHistoryRow(date, name)
          : l10n.moodHistoryRowNote(date, name, note),
      onTap: onOpen,
      child: TfInteractive(
        onActivate: onOpen,
        builder: (context, state) => DecoratedBox(
          decoration: BoxDecoration(
            color: selected ? c.copperSubtle : null,
            borderRadius: BorderRadius.circular(TfRadius.md),
            boxShadow: tfFocusRing(c, focused: state.focused),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: TfSpacing.s3,
              vertical: TfSpacing.s3,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(moodIcon(row.level), size: TfIcons.dense),
                const SizedBox(width: TfSpacing.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.moodHistoryRow(date, name),
                        style: theme.textTheme.titleSmall,
                      ),
                      if (note != null)
                        Text(
                          note,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                    ],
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
