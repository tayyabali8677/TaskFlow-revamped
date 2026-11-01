/// Local reminders, behind one abstraction (docs/ROADMAP.md section 4: no FCM,
/// no Google Play Services; everything is scheduled on the device).
///
/// Nothing outside `lib/src/notifications` names a notification plugin. The
/// platform implementations are `AndroidNotificationScheduler` and
/// `WindowsNotificationScheduler`; tests and the spike screen's widget test use
/// `FakeNotificationScheduler`.
library;

import 'dart:async';

/// Outcome of asking the user for permission to show notifications.
enum NotificationPermission {
  /// Notifications can be shown.
  granted,

  /// The user (or system policy) refused. The reminder UI must say so.
  denied,

  /// The platform has no runtime permission (Windows, Android before 13).
  notRequired;

  bool get allowsNotifications => this != denied;
}

/// A button on a reminder. [id] comes back in [NotificationActivation.actionId].
class ReminderAction {
  const ReminderAction({required this.id, required this.label});

  final String id;

  /// Already localised by the caller.
  final String label;
}

/// The user tapped a reminder or one of its [ReminderAction]s.
class NotificationActivation {
  const NotificationActivation({this.payload, this.actionId});

  /// The `payload` given to [NotificationScheduler.scheduleOnce], normally a
  /// `taskflow://` link (see `notification_link.dart`).
  final String? payload;

  /// The tapped [ReminderAction.id], or null when the body was tapped.
  final String? actionId;

  @override
  bool operator ==(Object other) =>
      other is NotificationActivation &&
      other.payload == payload &&
      other.actionId == actionId;

  @override
  int get hashCode => Object.hash(payload, actionId);

  @override
  String toString() => 'NotificationActivation($payload, $actionId)';
}

/// Text the operating system shows about the app's notifications, outside any
/// widget tree (Android lists the channel in system settings). The app layer
/// builds it from `AppLocalizations`; the schedulers never hold English.
class NotificationStrings {
  const NotificationStrings({
    required this.channelName,
    required this.channelDescription,
  });

  final String channelName;
  final String channelDescription;
}

/// Schedules and cancels one-shot local reminders.
abstract interface class NotificationScheduler {
  /// Prepares the platform. Must be called once, before any other member.
  /// [strings] is the localised text the OS displays (channel name).
  Future<void> initialize({required NotificationStrings strings});

  /// Asks for permission to notify. Safe to call repeatedly.
  Future<NotificationPermission> requestPermission();

  /// The current permission WITHOUT asking (the reconciler runs unattended
  /// and must never pop a dialog).
  Future<NotificationPermission> permissionStatus();

  /// Whether a reminder fires at its exact minute. Android 14+ denies
  /// `SCHEDULE_EXACT_ALARM` until the user allows it, and the scheduler then
  /// falls back to an inexact (still Doze-tolerant) alarm. Always true where
  /// the platform has no such switch.
  Future<bool> canScheduleExact();

  /// Whether buttons on a reminder ([ReminderAction]) work on this platform.
  bool get supportsActions;

  /// Shows a notification at [when]. The platform, not this process, fires it:
  /// it must appear even if the app has been swiped away or closed.
  ///
  /// Scheduling the same [id] again replaces the earlier reminder. [when] in
  /// the past throws [ArgumentError]. [id] must fit in 31 bits (Android).
  Future<void> scheduleOnce({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    String? payload,
    List<ReminderAction> actions = const [],
  });

  /// Removes a scheduled reminder (and a shown one, where the platform allows).
  Future<void> cancel(int id);

  /// Ids of reminders scheduled and not yet shown.
  Future<List<int>> pendingIds();

  /// The tap that launched the app, if it was launched by a reminder. Null
  /// otherwise. Taps while the app runs arrive on [activations].
  Future<NotificationActivation?> launchActivation();

  /// Taps on reminders and their actions while the app is running.
  Stream<NotificationActivation> get activations;
}

/// Largest id both platforms accept.
const int maxNotificationId = 0x7fffffff;

/// Validates arguments the same way on every platform, so the fake and the real
/// implementations reject the same input.
void validateSchedule({
  required int id,
  required DateTime when,
  required DateTime now,
}) {
  if (id < 0 || id > maxNotificationId) {
    throw RangeError.range(id, 0, maxNotificationId, 'id');
  }
  if (!when.isAfter(now)) {
    throw ArgumentError.value(when, 'when', 'must be in the future');
  }
}
