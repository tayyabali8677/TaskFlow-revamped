import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'android_focus_presence.dart';
import 'android_notification_scheduler.dart';
import 'fake_notification_scheduler.dart';
import 'focus_presence.dart';
import 'notification_link.dart';
import 'notification_scheduler.dart';
import 'windows_notification_scheduler.dart';

/// The scheduler for this platform. Override in tests with a
/// [FakeNotificationScheduler].
///
/// Linux and macOS exist only for development and `flutter test`; they get the
/// in-memory fake, so a reminder scheduled there never reaches the user.
final notificationSchedulerProvider = Provider<NotificationScheduler>((ref) {
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => AndroidNotificationScheduler(),
    TargetPlatform.windows => WindowsNotificationScheduler(),
    _ => FakeNotificationScheduler(),
  };
});

/// The focus timer's presence outside the window: the Android foreground
/// service (P3-T14). Everywhere else nothing is shown. Override in tests with
/// a `FakeFocusPresence`.
final focusPresenceProvider = Provider<FocusPresence>((ref) {
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => AndroidFocusPresence(),
    _ => const NoFocusPresence(),
  };
});

/// The most recent reminder tap this run, for the notification check screen.
class LastActivation {
  const LastActivation(this.activation, this.link);

  final NotificationActivation activation;
  final NotificationLink? link;
}

class LastActivationNotifier extends Notifier<LastActivation?> {
  @override
  LastActivation? build() => null;

  void record(NotificationActivation activation, NotificationLink? link) =>
      state = LastActivation(activation, link);
}

final lastActivationProvider =
    NotifierProvider<LastActivationNotifier, LastActivation?>(
  LastActivationNotifier.new,
);
