/// Keeps the Android foreground service in step with the focus timer
/// (P3-T14).
///
/// One rule: **the presence follows the stored timer, never the other way
/// round.** `FocusController` calls [sync] with the timer after every
/// transition and every launch; this class builds what the notification shows
/// and tells the [FocusPresence] to show it or stop.
///
///  * start (idle to running)              -> service starts, counts down
///  * pause                                -> same service, frozen, "Resume"
///  * resume, skip, phase change, settings -> same service, new end instant
///  * phase over with auto-advance off     -> "waiting", End only
///  * stop, end of session, review prompt  -> service stops
///
/// Best effort, like the phase-end alert: a refused service start (Android 12+
/// forbids starting one from the background) never touches the timer. [sync]
/// returns false and the next transition tries again.
library;

import 'package:tf_domain/tf_domain.dart';

import '../../l10n/l10n.dart';
import '../../notifications/focus_presence.dart';
import '../../notifications/notification_scheduler.dart' show ReminderAction;
import 'focus_labels.dart';
import 'focus_model.dart';

/// What the ongoing notification shows for [timer], or null when it should
/// not exist (an idle timer). [nowMs] only matters for a paused timer's
/// frozen remaining time, which does not depend on it; it is taken for
/// symmetry with the rest of the focus code.
FocusPresenceView? focusPresenceView(
  AppLocalizations l10n,
  FocusTimer timer,
  int nowMs,
) {
  if (timer.isIdle) return null;
  final task = timer.taskTitle;
  final body = task == null || task.trim().isEmpty ? l10n.fgsBodyFree : task;
  final end = ReminderAction(id: focusActionEnd, label: l10n.fgsEnd);
  switch (timer.status) {
    case FocusStatus.idle:
      return null;
    case FocusStatus.running:
      return FocusPresenceView(
        kind: FocusPresenceKind.running,
        title: focusPhaseName(l10n, timer.phase),
        body: body,
        phaseEndsAtMs: timer.phaseEndsAtMs,
        actions: [
          ReminderAction(id: focusActionPause, label: l10n.focusPause),
          end,
        ],
        channelName: l10n.fgsChannelName,
        channelDescription: l10n.fgsChannelDescription,
      );
    case FocusStatus.paused:
      final left = l10n.fgsBodyPaused(
        clockText(secondsToShow(timer.remainingMs(nowMs))),
      );
      final pausedBody = body == l10n.fgsBodyFree ? left : '$left · $body';
      return FocusPresenceView(
        kind: FocusPresenceKind.paused,
        title: l10n.fgsTitlePaused(focusPhaseName(l10n, timer.phase)),
        body: pausedBody,
        actions: [
          ReminderAction(id: focusActionResume, label: l10n.focusResume),
          end,
        ],
        channelName: l10n.fgsChannelName,
        channelDescription: l10n.fgsChannelDescription,
      );
    case FocusStatus.overrun:
      return FocusPresenceView(
        kind: FocusPresenceKind.waiting,
        title: focusPhaseLabel(l10n, timer),
        body: body,
        actions: [end],
        channelName: l10n.fgsChannelName,
        channelDescription: l10n.fgsChannelDescription,
      );
  }
}

/// Drives one [FocusPresence] from timer states.
final class FocusPresenceSync {
  FocusPresenceSync({
    required this.presence,
    required this.now,
    required this.l10n,
  });

  final FocusPresence presence;

  /// The wall clock in epoch milliseconds.
  final int Function() now;

  /// Localisations, resolved at the moment of use (the language can change).
  final AppLocalizations Function() l10n;

  /// What is on screen, as far as this class knows.
  FocusPresenceView? _shown;

  /// For tests.
  FocusPresenceView? get shown => _shown;

  /// Brings the presence in line with [timer]. [force] shows again even when
  /// nothing changed (after a launch the OS may have lost the service) and
  /// stops even when nothing is known to be shown (a crash may have left one
  /// behind). Returns false when the platform refused; the timer is
  /// unaffected either way.
  Future<bool> sync(FocusTimer timer, {bool force = false}) async {
    if (!presence.isAvailable) return true;
    try {
      final view = focusPresenceView(l10n(), timer, now());
      if (view == null) {
        if (_shown != null || force) {
          _shown = null;
          await presence.stop();
        }
        return true;
      }
      if (!force && _shown == view) return true;
      // A failure clears _shown (below), so the next sync tries again.
      await presence.show(view);
      _shown = view;
      return true;
    } on Object {
      _shown = null;
      return false;
    }
  }
}
