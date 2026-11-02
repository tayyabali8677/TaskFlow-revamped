/// The phase-end notification of the focus timer (P3-T13).
///
/// Out-of-app presence is a native notification on both platforms
/// (`00 §1.2.1`): while the timer runs, one notification is scheduled for the
/// end of the current phase through the app's `NotificationScheduler`, so it
/// fires with the window minimised or the app closed. Pause, stop, skip and
/// every other change that moves the end replace or cancel it.
///
/// Only the current phase's end is scheduled. With auto-advance the next
/// phase's end is scheduled when the app next runs (a launch, or the phase
/// change while it is open); a closed app gets one alert, not a chain.
///
/// Best effort by design: a refused permission or a platform failure never
/// stops the timer. The caller learns of it through the returned flag.
library;

import 'package:tf_domain/tf_domain.dart';

import '../../l10n/l10n.dart';
import '../../notifications/notification_link.dart';
import '../../notifications/notification_scheduler.dart';

/// The OS id of the one focus notification: the top of the 31-bit range, far
/// from the hashed ids reminders and snoozes use.
const int focusNotificationId = 0x7ffffff1;

/// The deep link a tap opens: the Focus hub.
const String focusNotificationPayload = '$linkScheme://focus';

/// Notification text for the end of [ending] (the phase now running); [next]
/// is the phase that follows it. Resolved outside any widget tree, so it takes
/// the localisations as an argument.
({String title, String body}) focusNotificationText(
  AppLocalizations l10n, {
  required FocusPhase ending,
  required FocusPhase next,
  String? taskTitle,
}) {
  if (ending.isBreak) {
    return (
      title: l10n.fnotifyTitleBreakOver,
      body: l10n.fnotifyBodyBreakOver,
    );
  }
  return (
    title: next == FocusPhase.longBreak
        ? l10n.fnotifyTitleLongBreak
        : l10n.fnotifyTitleShortBreak,
    body: taskTitle == null || taskTitle.trim().isEmpty
        ? l10n.fnotifyBodyWork
        : l10n.fnotifyBodyWorkTask(taskTitle),
  );
}

/// Keeps the one scheduled notification in step with the timer.
final class FocusNotifications {
  FocusNotifications({
    required this.scheduler,
    required this.now,
    required this.l10n,
  });

  final NotificationScheduler scheduler;

  /// The wall clock, for refusing to schedule an instant already past.
  final DateTime Function() now;

  /// Localisations, resolved at the moment of use (the language can change).
  final AppLocalizations Function() l10n;

  /// The end instant currently scheduled, or null.
  int? _scheduledFor;

  /// What is scheduled (epoch ms), for tests.
  int? get scheduledFor => _scheduledFor;

  /// Brings the OS in line with [timer]: schedules the end of a running phase
  /// (replacing an earlier one), cancels otherwise. [force] re-registers even
  /// when the same instant is already scheduled (after a launch, the OS may
  /// have lost it) and cancels even when nothing is known to be scheduled
  /// (a crash may have left one behind).
  ///
  /// Returns false when the scheduler refused or failed; the timer is
  /// unaffected either way.
  Future<bool> sync(FocusTimer timer, {bool force = false}) async {
    try {
      if (timer.status == FocusStatus.running &&
          timer.phaseEndsAtMs > now().millisecondsSinceEpoch) {
        if (!force && _scheduledFor == timer.phaseEndsAtMs) return true;
        final text = focusNotificationText(
          l10n(),
          ending: timer.phase,
          next: timer.nextPhase,
          taskTitle: timer.taskTitle,
        );
        await scheduler.scheduleOnce(
          id: focusNotificationId,
          title: text.title,
          body: text.body,
          when: DateTime.fromMillisecondsSinceEpoch(timer.phaseEndsAtMs),
          payload: focusNotificationPayload,
        );
        _scheduledFor = timer.phaseEndsAtMs;
        return true;
      }
      if (_scheduledFor != null || force) {
        await scheduler.cancel(focusNotificationId);
        _scheduledFor = null;
      }
      return true;
    } on Object {
      return false;
    }
  }
}
