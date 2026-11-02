/// Pure helpers of the focus screens: how a [FocusTimer] reads on screen.
///
/// Nothing here touches a clock or a widget, so the rounding rules are
/// testable on their own. The timer itself derives every figure from an
/// absolute end instant (`FocusTimer.remainingMs`); this file only decides how
/// those figures are shown.
library;

import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

/// Whole seconds to show for [ms] left: rounded up, so a phase never reads
/// 0:00 while time remains and reads 0:00 exactly when it is over.
int secondsToShow(int ms) => ms <= 0 ? 0 : (ms + 999) ~/ 1000;

/// "24:59", or "1:05:00" from an hour up. [prefix] is "+" for over-run.
String clockText(int seconds, {String prefix = ''}) {
  final s = seconds < 0 ? 0 : seconds;
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final sec = s % 60;
  String two(int n) => n.toString().padLeft(2, '0');
  return h > 0
      ? '$prefix$h:${two(m)}:${two(sec)}'
      : '$prefix${two(m)}:${two(sec)}';
}

/// The digits of [timer] at [nowMs]: the time left, "+mm:ss" past the end
/// when auto-advance is off, or the configured work length when idle.
String digitsOf(FocusTimer timer, int nowMs) {
  switch (timer.status) {
    case FocusStatus.idle:
      return clockText(timer.settings.workMinutes * 60);
    case FocusStatus.overrun:
      return clockText(timer.overrunMs(nowMs) ~/ 1000, prefix: '+');
    case FocusStatus.running:
    case FocusStatus.paused:
      return clockText(secondsToShow(timer.remainingMs(nowMs)));
  }
}

/// Which visual state of the timer component [timer] is in.
TfTimerState timerStateOf(FocusTimer timer) => switch (timer.status) {
      FocusStatus.idle => TfTimerState.idle,
      FocusStatus.overrun => TfTimerState.overRun,
      FocusStatus.paused => TfTimerState.paused,
      FocusStatus.running => timer.phase.isBreak
          ? TfTimerState.runningBreak
          : TfTimerState.runningWork,
    };

/// Milliseconds until the digits next change, so a ticker can wake exactly on
/// the boundary instead of counting seconds (which drifts). Null when they
/// never change (paused, idle).
int? msUntilDigitsChange(FocusTimer timer, int nowMs) {
  switch (timer.status) {
    case FocusStatus.running:
      final left = timer.remainingMs(nowMs);
      // At zero the controller settles the phase; look again in a moment
      // rather than spinning if that is slow.
      if (left <= 0) return 250;
      final r = left % 1000;
      return r == 0 ? 1000 : r;
    case FocusStatus.overrun:
      return 1000 - (timer.overrunMs(nowMs) % 1000);
    case FocusStatus.paused:
    case FocusStatus.idle:
      return null;
  }
}

/// A long-absence replay that needs the person's say before it is credited.
final class FocusReplayPrompt {
  const FocusReplayPrompt({
    required this.workSessions,
    required this.phases,
    required this.awayMs,
  });

  /// Focus sessions that would be recorded.
  final int workSessions;

  /// All phases that would be recorded (focus and breaks).
  final int phases;

  /// How long the app was away.
  final int awayMs;

  @override
  bool operator ==(Object other) =>
      other is FocusReplayPrompt &&
      other.workSessions == workSessions &&
      other.phases == phases &&
      other.awayMs == awayMs;

  @override
  int get hashCode => Object.hash(workSessions, phases, awayMs);
}

/// What happened while the app was away, shown once as a banner.
final class FocusRecovery {
  const FocusRecovery({required this.phasesCompleted, required this.awayMs});

  /// Phases that ended meanwhile and were recorded. Always above zero: a
  /// banner is shown only when something was credited.
  final int phasesCompleted;
  final int awayMs;

  @override
  bool operator ==(Object other) =>
      other is FocusRecovery &&
      other.phasesCompleted == phasesCompleted &&
      other.awayMs == awayMs;

  @override
  int get hashCode => Object.hash(phasesCompleted, awayMs);
}
