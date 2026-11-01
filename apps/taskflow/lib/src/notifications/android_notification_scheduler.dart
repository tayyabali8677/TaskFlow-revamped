import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'notification_scheduler.dart';

/// Android reminders through `flutter_local_notifications` (AlarmManager; no
/// Google Play Services, no FCM; see docs/spikes/P0-android-notification.md).
///
/// UNVERIFIED on a device: compiled and analysed only (no Android SDK or
/// device in the authoring container). The owner script is in
/// docs/handoff/OWNER-CHECKLIST.md.
class AndroidNotificationScheduler implements NotificationScheduler {
  AndroidNotificationScheduler({
    FlutterLocalNotificationsPlugin? plugin,
    DateTime Function()? clock,
  })  : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
        _clock = clock ?? DateTime.now;

  /// Notification channel id. Channels cannot be edited after creation, so a
  /// change of importance needs a new id.
  static const String channelId = 'reminders';

  final FlutterLocalNotificationsPlugin _plugin;
  final DateTime Function() _clock;
  final StreamController<NotificationActivation> _activations =
      StreamController<NotificationActivation>.broadcast();

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  @override
  Stream<NotificationActivation> get activations => _activations.stream;

  @override
  Future<void> initialize({required NotificationStrings strings}) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) => _activations.add(
        NotificationActivation(
          payload: response.payload,
          actionId: response.actionId,
        ),
      ),
    );
    await _android?.createNotificationChannel(
      AndroidNotificationChannel(
        channelId,
        strings.channelName,
        description: strings.channelDescription,
        importance: Importance.high,
      ),
    );
  }

  @override
  Future<NotificationPermission> requestPermission() async {
    final android = _android;
    if (android == null) return NotificationPermission.notRequired;
    // API 33+: shows the system dialog. Below 33 it returns true at once.
    final granted = await android.requestNotificationsPermission();
    return (granted ?? false)
        ? NotificationPermission.granted
        : NotificationPermission.denied;
  }

  @override
  bool get supportsActions => true;

  @override
  Future<NotificationPermission> permissionStatus() async {
    final android = _android;
    if (android == null) return NotificationPermission.notRequired;
    final enabled = await android.areNotificationsEnabled();
    return (enabled ?? false)
        ? NotificationPermission.granted
        : NotificationPermission.denied;
  }

  /// Whether exact alarms can be set. On Android 14+ `SCHEDULE_EXACT_ALARM` is
  /// denied until the user allows it in system settings; without it
  /// [scheduleOnce] falls back to an inexact (still doze-tolerant) alarm.
  @override
  Future<bool> canScheduleExact() async =>
      await _android?.canScheduleExactNotifications() ?? false;

  /// Opens the system page where the user grants exact alarms.
  Future<bool> requestExactAlarmPermission() async =>
      await _android?.requestExactAlarmsPermission() ?? false;

  @override
  Future<void> scheduleOnce({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    String? payload,
    List<ReminderAction> actions = const [],
  }) async {
    validateSchedule(id: id, when: when, now: _clock());
    final exact = await canScheduleExact();
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      // An absolute instant: UTC is exact and needs no timezone database or
      // device-zone lookup. Only recurring reminders (P1) need a local zone.
      scheduledDate: tz.TZDateTime.from(when, tz.UTC),
      payload: payload,
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          'Reminders',
          channelDescription: 'Task and habit reminders',
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
          actions: [
            for (final a in actions)
              AndroidNotificationAction(
                a.id,
                a.label,
                // Bring the app forward so the tap can navigate.
                showsUserInterface: true,
              ),
          ],
        ),
      ),
    );
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  @override
  Future<List<int>> pendingIds() async => [
        for (final r in await _plugin.pendingNotificationRequests()) r.id
      ]..sort();

  @override
  Future<NotificationActivation?> launchActivation() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    final response = details?.notificationResponse;
    if (details == null || !details.didNotificationLaunchApp) return null;
    return NotificationActivation(
      payload: response?.payload,
      actionId: response?.actionId,
    );
  }
}
