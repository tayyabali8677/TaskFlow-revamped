/// Today's schedule (P12-T01): timed tasks, planned blocks and focus phases on
/// a vertical timeline, with the now line in the signal (the one place this
/// panel uses it; README signature detail: "now" and "today", nothing else).
///
/// Colour on an entry means its kind only through the dot; the time text
/// ("Due at 2:00 PM", "9:00 AM to 10:30 AM") says the same in words.
///
/// P16-K1: the now line moves once a minute (a one-shot timer to the next
/// wall-clock minute, never per frame; none under reduced motion, where the
/// line is placed when the panel builds). A planned block is the plan for a
/// focus session: a block that has not ended offers "Focus" on its task, and
/// a session that is running shows on the timeline until its planned end.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart'
    show TodayScheduleEntry, TodayScheduleKind;
import 'package:tf_domain/tf_domain.dart' show FocusPhase, FocusStatus;
import 'package:tf_ui/tf_ui.dart';

import '../../../core/errors/error_boundary.dart';
import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart' show planPath;
import '../../calendar/calendar_labels.dart' show clockTime, rangeText;
import '../../focus/focus_actions.dart';
import '../../focus/focus_controller.dart';
import '../../onboarding/modules.dart';
import '../../onboarding/onboarding_providers.dart';
import '../today_board_providers.dart';
import 'panel_frame.dart';

/// Entries listed before the rest fold into "+N more".
const int scheduleVisibleEntries = 6;

/// The session that is running now, as the timeline shows it: from the start
/// of its work phase to the planned end. Breaks and an idle timer are not
/// shown.
typedef LiveFocus = ({
  String? taskId,
  String? title,
  int startMinute,
  int endMinute,
  bool paused,
});

class SchedulePanel extends ConsumerWidget {
  const SchedulePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final focusOn = ref.watch(
      moduleSelectionProvider.select(
        (s) => s.value?.isEnabled(AppModule.focus) ?? true,
      ),
    );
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
          final live = focusOn ? _liveFocus(ref) : null;
          if (entries.isEmpty && live == null) {
            return PanelMessage(l10n.tdashScheduleEmpty);
          }
          return NowMinute(
            builder: (context, minute) => ScheduleTimeline(
              entries: entries,
              nowMinute: minute,
              live: live,
              onFocus: focusOn
                  ? (e) => FocusActions(context, ref)
                      .start(taskId: e.id, taskTitle: e.title)
                  : null,
            ),
          );
        },
      ),
    );
  }

  static LiveFocus? _liveFocus(WidgetRef ref) {
    final timer = ref.watch(focusControllerProvider).value?.timer;
    if (timer == null || !timer.isActive || timer.phase != FocusPhase.work) {
      return null;
    }
    final start = DateTime.fromMillisecondsSinceEpoch(timer.phaseStartedAtMs);
    final end = DateTime.fromMillisecondsSinceEpoch(timer.phaseEndsAtMs);
    final startMinute = start.hour * 60 + start.minute;
    var endMinute = end.hour * 60 + end.minute;
    // A session that runs past midnight ends at the end of the day here.
    if (endMinute < startMinute || end.day != start.day) {
      endMinute = 24 * 60;
    }
    return (
      taskId: timer.taskId,
      title: timer.taskTitle,
      startMinute: startMinute,
      endMinute: endMinute == startMinute ? startMinute + 1 : endMinute,
      paused: timer.status == FocusStatus.paused,
    );
  }
}

/// Builds [builder] with the wall clock's minute of the day, again at each
/// new minute (P16-K1). One timer to the next minute boundary, re-armed when
/// it fires; nothing runs per frame. Under reduced motion no timer runs and
/// the minute is read when the widget builds, so the line never moves by
/// itself.
class NowMinute extends ConsumerStatefulWidget {
  const NowMinute({super.key, required this.builder});

  final Widget Function(BuildContext context, int minute) builder;

  @override
  ConsumerState<NowMinute> createState() => _NowMinuteState();
}

class _NowMinuteState extends ConsumerState<NowMinute> {
  Timer? _timer;
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still != _still || (_timer == null && !still)) {
      _still = still;
      _arm();
    }
  }

  void _arm() {
    _timer?.cancel();
    _timer = null;
    if (_still) return;
    final now = ref.read(clockProvider)();
    _timer = ref.read(minuteTimerProvider)(untilNextMinute(now), _fire);
  }

  void _fire() {
    if (!mounted) return;
    setState(() {});
    _arm();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.read(clockProvider)();
    return widget.builder(context, now.hour * 60 + now.minute);
  }
}

/// The rows of the day with the now line between the past and what is next.
class ScheduleTimeline extends StatelessWidget {
  const ScheduleTimeline({
    super.key,
    required this.entries,
    required this.nowMinute,
    this.live,
    this.onFocus,
  });

  final List<TodayScheduleEntry> entries;
  final int nowMinute;

  /// The session running now, shown in its place among the entries.
  final LiveFocus? live;

  /// Starts a focus session on a planned block's task; null hides the
  /// button (Focus is switched off).
  final void Function(TodayScheduleEntry block)? onFocus;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final current = live;
    final items = <Object>[
      ...entries,
      if (current != null) current,
    ]..sort((a, b) => _startOf(a).compareTo(_startOf(b)));
    final shown = items.take(scheduleVisibleEntries).toList();
    final more = items.length - shown.length;
    // The now line goes before the first entry that has not started.
    var nowAt = shown.indexWhere((e) => _startOf(e) > nowMinute);
    if (nowAt < 0) nowAt = shown.length;
    final rows = <Widget>[];
    for (var i = 0; i <= shown.length; i++) {
      if (i == nowAt) rows.add(_NowLine(minute: nowMinute));
      if (i < shown.length) {
        final item = shown[i];
        final last = i == shown.length - 1 && more == 0;
        if (item is TodayScheduleEntry) {
          final canFocus = onFocus != null &&
              item.kind == TodayScheduleKind.block &&
              !item.done &&
              (item.endMinute ?? item.startMinute) > nowMinute &&
              current?.taskId != item.id;
          rows.add(_EntryRow(
            entry: item,
            last: last,
            onFocus: canFocus ? () => onFocus!(item) : null,
          ));
        } else {
          rows.add(_LiveRow(focus: item as LiveFocus, last: last));
        }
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

  static int _startOf(Object item) => item is TodayScheduleEntry
      ? item.startMinute
      : (item as LiveFocus).startMinute;
}

const double _railWidth = 12;

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry, required this.last, this.onFocus});

  final TodayScheduleEntry entry;
  final bool last;
  final VoidCallback? onFocus;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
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
    final focus = onFocus;
    return _Row(
      dot: dot,
      last: last,
      spoken: spoken,
      time: time,
      title: title,
      done: entry.done,
      action: focus == null
          ? null
          : TfButton.secondary(
              key: ValueKey('today-schedule-focus-${entry.id}'),
              label: l10n.tdashScheduleFocusStart,
              semanticLabel: l10n.tdashScheduleFocusStartLabel(title),
              onPressed: focus,
            ),
    );
  }
}

/// The session running now (P16-K1): "Focus until 11:35 AM" with its task.
class _LiveRow extends StatelessWidget {
  const _LiveRow({required this.focus, required this.last});

  final LiveFocus focus;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final time = focus.paused
        ? l10n.tdashScheduleFocusPaused
        : l10n.tdashScheduleFocusUntil(clockTime(focus.endMinute));
    final title = focus.title ?? l10n.calFocusUntitled;
    return KeyedSubtree(
      key: const ValueKey('today-schedule-live-focus'),
      child: _Row(
        dot: c.copperFill,
        last: last,
        spoken: '$time, $title',
        time: time,
        title: title,
        done: false,
      ),
    );
  }
}

/// One row of the timeline: the rail with its dot, the time and title as one
/// spoken sentence, and an optional action beside them.
class _Row extends StatelessWidget {
  const _Row({
    required this.dot,
    required this.last,
    required this.spoken,
    required this.time,
    required this.title,
    required this.done,
    this.action,
  });

  final Color dot;
  final bool last;
  final String spoken;
  final String time;
  final String title;
  final bool done;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final words = Semantics(
      container: true,
      label: spoken,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            time,
            style: text.bodySmall?.copyWith(color: c.textSecondary),
          ),
          TfStrikeSweep(
            struck: done,
            color: done ? c.textSecondary : c.textPrimary,
            child: Text(
              title,
              style: text.bodyMedium?.copyWith(
                color: done ? c.textSecondary : c.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
    return IntrinsicHeight(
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
              // The action goes under the words, so a long title or large
              // text never squeezes either of them.
              child: action == null
                  ? words
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        words,
                        const SizedBox(height: TfSpacing.s2),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: action,
                        ),
                      ],
                    ),
            ),
          ),
        ],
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
