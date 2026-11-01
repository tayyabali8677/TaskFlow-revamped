import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'notification_link.dart';
import 'notification_scheduler.dart';

/// Windows toasts through `flutter_local_notifications` 22.3.3 and its
/// `flutter_local_notifications_windows` 3.1.1 FFI implementation, which hands
/// the toast to the OS with `ScheduledToastNotification.AddToSchedule`. The OS,
/// not this process, shows it, so it appears with the app closed.
///
/// Button presses and body taps come back as the toast's launch arguments: the
/// body carries the `payload`, a button carries its `arguments`. Buttons are
/// built with `taskflow://task/<id>?action=<id>` style links so that one parse
/// ([NotificationLink]) serves both platforms.
///
/// Needs package identity for [cancel] and [pendingIds] to work (installed
/// MSIX); scheduling and showing work unpackaged. See
/// docs/spikes/P0-windows-notification.md.
///
/// UNVERIFIED on Windows: compiled and analysed on Linux only.
class WindowsNotificationScheduler implements NotificationScheduler {
  WindowsNotificationScheduler({
    FlutterLocalNotificationsPlugin? plugin,
    DateTime Function()? clock,
  })  : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
        _clock = clock ?? DateTime.now;

  /// Shown in the toast header.
  static const String appName = 'TaskFlow';

  /// Identifies the app to the shell for unpackaged runs. Packaged (MSIX)
  /// builds are identified by their package family name instead. Decision D1.
  static const String appUserModelId = 'TayyabAli.TaskFlow';

  /// CLSID of the toast activation COM class. Fixed for the life of the app:
  /// changing it orphans toasts scheduled by the previous build. Not a secret.
  static const String activatorGuid = 'b3d1c7a4-6f0e-4c52-9a1b-7e5d2f8a4c10';

  final FlutterLocalNotificationsPlugin _plugin;
  final DateTime Function() _clock;
  final StreamController<NotificationActivation> _activations =
      StreamController<NotificationActivation>.broadcast();

  @override
  Stream<NotificationActivation> get activations => _activations.stream;

  @override
  Future<void> initialize({required NotificationStrings strings}) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        windows: WindowsInitializationSettings(
          appName: appName,
          appUserModelId: appUserModelId,
          guid: activatorGuid,
        ),
      ),
      onDidReceiveNotificationResponse: (response) =>
          _activations.add(activationFromResponse(response)),
    );
  }

  /// Windows has no runtime notification permission. The user can still mute
  /// the app in Settings > System > Notifications, which cannot be detected.
  @override
  Future<NotificationPermission> requestPermission() async =>
      NotificationPermission.notRequired;

  @override
  Future<NotificationPermission> permissionStatus() async =>
      NotificationPermission.notRequired;

  /// Scheduled toasts have no exact/inexact switch.
  @override
  Future<bool> canScheduleExact() async => true;

  @override
  bool get supportsActions => true;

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
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, tz.UTC),
      payload: payload,
      // Ignored on Windows; the parameter is required by the shared facade.
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      notificationDetails: NotificationDetails(
        windows: WindowsNotificationDetails(
          actions: [
            for (final a in actions)
              WindowsAction(
                content: a.label,
                arguments: argumentsFor(payload, a.id),
              ),
          ],
        ),
      ),
    );
  }

  /// A button's launch arguments: the reminder's link with `action` added, so
  /// the tap resolves to the same screen plus the chosen action.
  @visibleForTesting
  static String argumentsFor(String? payload, String actionId) {
    Uri? uri = payload == null ? null : Uri.tryParse(payload);
    Map<String, String> query = const {};
    try {
      query = uri?.queryParameters ?? const {};
    } on FormatException {
      uri = null;
    }
    if (uri == null || uri.scheme != linkScheme) {
      return Uri(
        scheme: linkScheme,
        host: 'today',
        queryParameters: {'action': actionId},
      ).toString();
    }
    return uri.replace(
      queryParameters: {...query, 'action': actionId},
    ).toString();
  }

  /// Maps a plugin response to an activation. On Windows both a body tap and a
  /// button press deliver their string in `payload`; a button press is the one
  /// whose type is [NotificationResponseType.selectedNotificationAction], and
  /// its action id is the `action` query parameter of the arguments.
  static NotificationActivation activationFromResponse(
    NotificationResponse response,
  ) {
    final payload = response.payload;
    final isAction = response.notificationResponseType ==
        NotificationResponseType.selectedNotificationAction;
    return NotificationActivation(
      payload: payload,
      actionId: isAction ? NotificationLink.tryParse(payload)?.action : null,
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
    return response == null ? null : activationFromResponse(response);
  }
}
