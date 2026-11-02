/// The focus timer's presence outside the window (P3-T14).
///
/// While a focus session runs, Android must keep it visible and alive when the
/// app is in the background: a foreground service with an ongoing notification
/// that counts down and offers Pause (or Resume) and End (01 S-46, 03 §7.3).
/// Windows has no equivalent; the timer stays in the window and the phase-end
/// toast (`FocusNotifications`) covers the rest, so its implementation does
/// nothing.
///
/// The service only PRESENTS. The timer's truth is the database row
/// (`FocusTimerStateStore`); this layer is told what to show and can be killed
/// at any moment without losing a second. Nothing outside
/// `lib/src/notifications` names a notification plugin, and tests use
/// `FakeFocusPresence`.
library;

import 'notification_scheduler.dart' show ReminderAction;

/// The OS id of the ongoing focus notification (the foreground service's).
/// One below `focusNotificationId`, the phase-end alert, far from the hashed
/// ids reminders use. Never 0: Android refuses it for a foreground service.
const int focusPresenceNotificationId = 0x7ffffff0;

/// Button ids that come back in `NotificationActivation.actionId`. They carry
/// a prefix no reminder action uses, so the activation listener can route
/// them without parsing a payload.
const String focusActionPause = 'focus.pause';
const String focusActionResume = 'focus.resume';
const String focusActionEnd = 'focus.end';

/// Whether [actionId] is one of the focus presence buttons.
bool isFocusPresenceAction(String? actionId) =>
    actionId == focusActionPause ||
    actionId == focusActionResume ||
    actionId == focusActionEnd;

/// What the ongoing notification is doing.
enum FocusPresenceKind {
  /// Counting down to [FocusPresenceView.phaseEndsAtMs].
  running,

  /// Frozen; the remaining time is in the body text, nothing ticks.
  paused,

  /// The phase ended and the timer waits for the person (auto-advance off).
  waiting,
}

/// Everything the notification shows, already localised. Value equality lets
/// the caller skip an update that would change nothing.
final class FocusPresenceView {
  const FocusPresenceView({
    required this.kind,
    required this.title,
    required this.body,
    required this.actions,
    required this.channelName,
    required this.channelDescription,
    this.phaseEndsAtMs,
  }) : assert(
          (kind == FocusPresenceKind.running) == (phaseEndsAtMs != null),
          'only a running view has an end instant',
        );

  final FocusPresenceKind kind;
  final String title;
  final String body;

  /// Pause or Resume, then End. Ids are the `focusAction...` constants.
  final List<ReminderAction> actions;

  /// For the OS channel list; the channel is created on first use.
  final String channelName;
  final String channelDescription;

  /// Epoch ms the running phase ends at: the OS counts down to it by itself,
  /// so this layer never updates the notification once a second.
  final int? phaseEndsAtMs;

  @override
  bool operator ==(Object other) =>
      other is FocusPresenceView &&
      other.kind == kind &&
      other.title == title &&
      other.body == body &&
      other.channelName == channelName &&
      other.channelDescription == channelDescription &&
      other.phaseEndsAtMs == phaseEndsAtMs &&
      _sameActions(other.actions, actions);

  @override
  int get hashCode => Object.hash(
        kind,
        title,
        body,
        channelName,
        channelDescription,
        phaseEndsAtMs,
        Object.hashAll([for (final a in actions) Object.hash(a.id, a.label)]),
      );

  static bool _sameActions(List<ReminderAction> a, List<ReminderAction> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id || a[i].label != b[i].label) return false;
    }
    return true;
  }
}

/// Starts, updates and stops the focus session's presence outside the window.
abstract interface class FocusPresence {
  /// Whether this platform has a presence to show (Android). When false the
  /// caller need not build a view.
  bool get isAvailable;

  /// Starts the presence, or replaces what it shows when already started.
  /// Safe to call repeatedly. May throw (a refused service start); the caller
  /// treats a failure as "not shown", never as a timer failure.
  Future<void> show(FocusPresenceView view);

  /// Removes the presence. Safe to call when nothing is shown.
  Future<void> stop();
}

/// The presence of a platform that has none (Windows, and Linux/macOS where
/// the app only runs for development).
final class NoFocusPresence implements FocusPresence {
  const NoFocusPresence();

  @override
  bool get isAvailable => false;

  @override
  Future<void> show(FocusPresenceView view) async {}

  @override
  Future<void> stop() async {}
}
