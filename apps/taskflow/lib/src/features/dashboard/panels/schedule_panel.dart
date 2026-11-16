/// Today's schedule (P12-T01): timed tasks, planned blocks and focus phases on
/// a vertical timeline, with the now line in the signal (the one place this
/// panel uses it; README signature detail: "now" and "today", nothing else).
///
/// Colour on an entry means its kind only through the dot; the time text
/// ("Due at 2:00 PM", "9:00 AM to 10:30 AM") says the same in words.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart'
    show TodayScheduleEntry, TodayScheduleKind;
import 'package:tf_ui/tf_ui.dart';

import '../../../core/errors/error_boundary.dart';
import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart' show planPath;
import '../../calendar/calendar_labels.dart' show clockTime, rangeText;
import '../today_board_providers.dart';
import 'panel_frame.dart';

/// Entries listed before the rest fold into "+N more".
const int scheduleVisibleEntries = 6;

class SchedulePanel extends ConsumerWidget {
  const SchedulePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return TodayPanelFrame(
      key: const ValueKey('today-schedule'),
      title: l10n.tdashScheduleTitle,
      linkLabel: l10n.tdashSchedulePlan,
      linkPath: planPath,
      child: ErrorBoundary<List<TodayScheduleEntry>>(
        value: ref.watch(todayScheduleProvider),
        level: ErrorBoundaryLevel.component,
        reportAs: 'TodaySchedule',
        onRetry: () => ref.invalidate(todayScheduleProvider),
        loading: (_) => const PanelLoading(),
        data: (context, entries) {
          if (entries.isEmpty) {
            return PanelMessage(l10n.tdashScheduleEmpty);
          }
          final now = ref.read(clockProvider)();
          return ScheduleTimeline(
            entries: entries,
            nowMinute: now.hour * 60 + now.minute,
          );
        },
      ),
    );
  }
}

/// The rows of the day with the now line between the past and what is next.
class ScheduleTimeline extends StatelessWidget {
  const ScheduleTimeline({
    super.key,
    required this.entries,
    required this.nowMinute,
  });

  final List<TodayScheduleEntry> entries;
  final int nowMinute;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shown = entries.take(scheduleVisibleEntries).toList();
    final more = entries.length - shown.length;
    // The now line goes before the first entry that has not started.
    var nowAt = shown.indexWhere((e) => e.startMinute > nowMinute);
    if (nowAt < 0) nowAt = shown.length;
    final rows = <Widget>[];
    for (var i = 0; i <= shown.length; i++) {
      if (i == nowAt) rows.add(_NowLine(minute: nowMinute));
      if (i < shown.length) {
        rows.add(_EntryRow(
          entry: shown[i],
          last: i == shown.length - 1 && more == 0,
        ));
      }
    }
    return Column(
      key: const ValueKey('today-schedule-timeline'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...rows,
        if (more > 0)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: _railWidth + TfSpacing.s3,
              top: TfSpacing.s2,
            ),
            child: Text(
              l10n.calAllDayMore(more),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}

const double _railWidth = 12;

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry, required this.last});

  final TodayScheduleEntry entry;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final end = entry.endMinute;
    final time = switch (entry.kind) {
      TodayScheduleKind.dueAt =>
        l10n.tdashScheduleDueAt(clockTime(entry.startMinute)),
      _ => end == null
          ? l10n.calTime(clockTime(entry.startMinute))
          : rangeText(l10n, entry.startMinute, end),
    };
    final title = entry.title ?? l10n.calFocusUntitled;
    final dot = switch (entry.kind) {
      TodayScheduleKind.block => c.copperFill,
      TodayScheduleKind.dueAt => c.borderStrong,
      TodayScheduleKind.focus => c.textMuted,
    };
    final spoken = entry.done
        ? '$time, $title, ${l10n.tdashScheduleDoneWord}'
        : '$time, $title';
    return Semantics(
      container: true,
      label: spoken,
      excludeSemantics: true,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: _railWidth,
              child: Column(
                children: [
                  const SizedBox(height: TfSpacing.s2),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: dot,
                      shape: BoxShape.circle,
                    ),
                  ),
                  if (!last)
                    Expanded(
                      child: Container(width: 2, color: c.borderDivider),
                    ),
                ],
              ),
            ),
            const SizedBox(width: TfSpacing.s3),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: TfSpacing.s4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      time,
                      style: text.bodySmall?.copyWith(color: c.textSecondary),
                    ),
                    TfStrikeSweep(
                      struck: entry.done,
                      color: entry.done ? c.textSecondary : c.textPrimary,
                      child: Text(
                        title,
                        style: text.bodyMedium?.copyWith(
                          color: entry.done ? c.textSecondary : c.textPrimary,
                        ),
                      ),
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

/// The now line: a short rule in the signal fill and the time in the
/// signal's text variant.
class _NowLine extends StatelessWidget {
  const _NowLine({required this.minute});

  final int minute;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final label = context.l10n.tdashScheduleNow(clockTime(minute));
    return Padding(
      key: const ValueKey('today-now-line'),
      padding: const EdgeInsets.only(bottom: TfSpacing.s3),
      child: Row(
        children: [
          Container(
            width: _railWidth,
            height: _railWidth,
            decoration:
                BoxDecoration(color: c.signalFill, shape: BoxShape.circle),
          ),
          const SizedBox(width: TfSpacing.s2),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: c.signalText),
            ),
          ),
          const SizedBox(width: TfSpacing.s2),
          Expanded(child: Container(height: 2, color: c.signalFill)),
        ],
      ),
    );
  }
}
