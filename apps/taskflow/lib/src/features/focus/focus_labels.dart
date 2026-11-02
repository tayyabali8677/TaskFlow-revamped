/// Text of the focus screens: phase names, the timer's labels, durations and
/// the line under a session. Every string comes from the ARB through
/// `context.l10n`; this file only decides which message and which values.
library;

import 'package:flutter/widgets.dart';
import 'package:tf_data/tf_data.dart' show FocusSessionRow;
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../calendar/calendar_labels.dart';
import 'focus_history_model.dart';

/// "25m", "1h 5m", "2h" for [seconds], never "0m" for a session that ran.
String focusDuration(AppLocalizations l10n, int seconds) =>
    durationText(l10n, focusMinutes(seconds));

/// The name of what the timer is doing now: the phase, or the state that
/// matters more than the phase (paused, time is up).
String focusPhaseLabel(AppLocalizations l10n, FocusTimer timer) {
  switch (timer.status) {
    case FocusStatus.idle:
      return l10n.focusPhaseReady;
    case FocusStatus.paused:
      return l10n.focusPhasePaused;
    case FocusStatus.overrun:
      return timer.phase.isBreak
          ? l10n.focusPhaseBreakOver
          : l10n.focusPhaseFocusOver;
    case FocusStatus.running:
      return focusPhaseName(l10n, timer.phase);
  }
}

String focusPhaseName(AppLocalizations l10n, FocusPhase phase) =>
    switch (phase) {
      FocusPhase.work => l10n.focusPhaseWork,
      FocusPhase.shortBreak => l10n.focusPhaseShortBreak,
      FocusPhase.longBreak => l10n.focusPhaseLongBreak,
    };

/// The timer's accessible name: the phase and the task, never the digits
/// (they change every second; the visible digits are read on demand).
String focusSemantics(AppLocalizations l10n, FocusTimer timer) {
  final phase = focusPhaseLabel(l10n, timer);
  final task = timer.taskTitle;
  return task == null || task.trim().isEmpty
      ? l10n.focusSemantics(phase)
      : l10n.focusSemanticsTask(phase, task);
}

/// The timer's button labels for its current state. What "skip" does depends
/// on where the timer is, so its label says so.
TfTimerLabels focusTimerLabels(AppLocalizations l10n, FocusTimer timer) {
  final skip = switch (timer.status) {
    FocusStatus.overrun =>
      timer.nextPhase.isBreak ? l10n.focusStartBreak : l10n.focusStartNextFocus,
    _ => timer.phase.isBreak ? l10n.focusSkipBreak : l10n.focusSkipToBreak,
  };
  return TfTimerLabels(
    start: l10n.focusStart,
    pause: l10n.focusPause,
    resume: l10n.focusResume,
    skip: skip,
    stop: l10n.focusStop,
  );
}

/// "Focus session 2 of 4 in this set", or null when no session is active.
String? focusCycleLine(AppLocalizations l10n, FocusTimer timer) {
  if (timer.isIdle) return null;
  final total = timer.settings.longBreakEvery;
  // While working, the session in progress is the next to be counted; on a
  // break, the one just finished.
  final n = timer.phase.isBreak ? timer.cycleIndex : timer.cycleIndex + 1;
  final clamped = n < 1 ? 1 : (n > total ? total : n);
  return l10n.focusCycle(clamped, total);
}

/// Who a session was for: its task's title as recorded, or "Free session".
String focusSessionTitle(AppLocalizations l10n, FocusSessionRow row) {
  final title = row.taskTitleSnapshot;
  return title == null || title.trim().isEmpty ? l10n.focusSessionFree : title;
}

/// "9:00 AM to 9:25 AM, 25m".
String focusSessionLine(AppLocalizations l10n, FocusSessionRow row) {
  final range = l10n.calTimeRange(
    DateTime.fromMillisecondsSinceEpoch(row.startedAt),
    DateTime.fromMillisecondsSinceEpoch(row.endedAt),
  );
  return l10n.focusSessionLine(
    range,
    focusDuration(l10n, row.actualSeconds),
  );
}

/// The window the whole app is in: for an icon-only sheet title and the like.
bool isCompactWidth(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 600;
