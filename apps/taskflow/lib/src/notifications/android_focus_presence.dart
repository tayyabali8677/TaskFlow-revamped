import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'focus_presence.dart';

/// The Android focus presence: the foreground service that
/// `flutter_local_notifications` ships (`ForegroundService`), so the project
/// keeps its one notification plugin and writes no Kotlin. The reminders
/// (`AndroidNotificationScheduler`) use the same plugin, and its single
/// `initialize` call also receives the taps on this notification's buttons.
///
/// UNVERIFIED on a device: compiled, analysed and unit-tested against the fake
/// only (no Android SDK or device in the authoring container). The owner steps
/// are in docs/handoff/OWNER-CHECKLIST.md, "P3 time on devices".
///
/// Choices that matter:
///  * Type `specialUse`. No standard foreground service type describes a
///    focus timer (`shortService` ends after about three minutes, `health`
///    and `mediaPlayback` are not true). With `targetSdk` 34 and up the type
///    is mandatory and must match the manifest; both name `specialUse`. Google
///    Play wants the use declared in the Play Console (checklist).
///  * `START_NOT_STICKY`. The plugin's service reads its parameters from the
///    start intent and would fail on the null intent a sticky restart sends.
///    A killed service is simply gone; the state is in the database, and the
///    next launch shows the presence again if the timer is still running.
///  * The notification counts down by itself (`usesChronometer` with
///    `chronometerCountDown`, `when` = the phase end). Dart does not update it
///    every second; it updates only on start, pause, resume, skip, a phase
///    change and a settings change.
///  * Buttons open the app (`showsUserInterface`), so the tap arrives in the
///    main isolate through the plugin's response callback and reaches the
///    `FocusController`. A button handled in a background isolate would have no
///    access to the controller or the open database.
class AndroidFocusPresence implements FocusPresence {
  AndroidFocusPresence({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  /// Notification channel id. Low importance: an ongoing timer must never
  /// make a sound or pop up. A channel cannot be edited once created, so a
  /// change of importance needs a new id.
  static const String channelId = 'focus_session';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _channelCreated = false;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  @override
  bool get isAvailable => true;

  @override
  Future<void> show(FocusPresenceView view) async {
    final android = _android;
    if (android == null) return;
    if (!_channelCreated) {
      await android.createNotificationChannel(
        AndroidNotificationChannel(
          channelId,
          view.channelName,
          description: view.channelDescription,
          importance: Importance.low,
          playSound: false,
          enableVibration: false,
          showBadge: false,
        ),
      );
      _channelCreated = true;
    }
    final running = view.kind == FocusPresenceKind.running;
    await android.startForegroundService(
      id: focusPresenceNotificationId,
      title: view.title,
      body: view.body,
      payload: 'taskflow://focus',
      startType: AndroidServiceStartType.startNotSticky,
      foregroundServiceTypes: const {
        AndroidServiceForegroundType.foregroundServiceTypeSpecialUse,
      },
      notificationDetails: AndroidNotificationDetails(
        channelId,
        view.channelName,
        channelDescription: view.channelDescription,
        importance: Importance.low,
        priority: Priority.low,
        category: AndroidNotificationCategory.stopwatch,
        visibility: NotificationVisibility.public,
        ongoing: true,
        autoCancel: false,
        onlyAlertOnce: true,
        playSound: false,
        enableVibration: false,
        // The OS counts down to the phase end; a paused or waiting timer
        // shows no clock (its remaining time is in the body).
        showWhen: running,
        when: running ? view.phaseEndsAtMs : null,
        usesChronometer: running,
        chronometerCountDown: running,
        actions: [
          for (final a in view.actions)
            AndroidNotificationAction(
              a.id,
              a.label,
              showsUserInterface: true,
              cancelNotification: false,
            ),
        ],
      ),
    );
  }

  @override
  Future<void> stop() async {
    await _android?.stopForegroundService();
    // stopForegroundService removes the service's notification. Cancel by id
    // as well so one orphaned by a killed process is removed too.
    await _plugin.cancel(id: focusPresenceNotificationId);
  }
}
