/// Shows the notifications that automation produces: a rule's "send
/// notification" action and a scheduled trigger's message (S-80, S-81).
///
/// It sits on the [NotificationScheduler] abstraction like every other
/// notification of the app, so a widget test drives it with the fake. The
/// scheduler has no "show now"; a notification is scheduled a moment ahead
/// ([lead]) and the platform shows it, even if the window is hidden.
///
/// **Honesty.** When notifications are turned off for the app, [notify]
/// throws an [UnsupportedError] carrying [automationNotificationsOffMessage]:
/// the runner then logs the action as FAILED with that reason instead of
/// recording a notification nobody saw. A platform failure is thrown the same
/// way and logged as a failed action. Neither reaches the write that raised
/// the event (the runner catches per action).
library;

import 'dart:async';

import 'package:tf_data/tf_data.dart' show automationNotificationsOffMessage;

import 'notification_scheduler.dart';

/// Where in time a shown notification goes: the next second.
const Duration automationNotificationLead = Duration(seconds: 1);

/// How long the platform may take to accept one before the action is failed.
const Duration automationNotificationPatience = Duration(seconds: 3);

final class AutomationNotifier {
  AutomationNotifier({
    required this.scheduler,
    required this.now,
    this.lead = automationNotificationLead,
  });

  final NotificationScheduler scheduler;
  final DateTime Function() now;
  final Duration lead;

  int _counter = 0;

  /// Whether a notification would be shown right now (permission only).
  Future<bool> canNotify() async =>
      (await scheduler.permissionStatus()).allowsNotifications;

  /// Shows [body] under [title]. Throws [UnsupportedError] when the system
  /// refuses.
  Future<void> notify({required String title, required String body}) async {
    if (!await canNotify()) {
      throw UnsupportedError(automationNotificationsOffMessage);
    }
    final at = now();
    await scheduler
        .scheduleOnce(
          id: _nextId(at),
          title: title,
          body: body,
          when: at.add(lead),
        )
        .timeout(automationNotificationPatience);
  }

  /// A 31-bit id that differs for two notifications in the same millisecond
  /// and is unlikely to meet a reminder's (those hash a task and a day).
  int _nextId(DateTime at) {
    var hash = 0x811c9dc5;
    for (final unit
        in 'automation|${at.microsecondsSinceEpoch}|${_counter++}'.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash & maxNotificationId;
  }
}
