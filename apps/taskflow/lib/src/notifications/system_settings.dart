/// Opens the operating system's own settings pages for notifications, the
/// remedy the reminder screens offer when delivery is blocked.
///
/// Behind an interface so widget tests inject a recorder and no screen names a
/// platform API. Every method answers whether the page opened; `false` makes
/// the screen show the exact steps to take by hand instead (never silence).
library;

import 'dart:io' show Process;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'android_notification_scheduler.dart';
import 'notification_providers.dart';

abstract interface class SystemSettingsOpener {
  /// The page where the user allows or blocks this app's notifications.
  Future<bool> openNotificationSettings();

  /// Android 13+: the page where exact alarms are allowed.
  Future<bool> openExactAlarmSettings();

  /// Android: the page that exempts the app from battery optimisation.
  Future<bool> openBatterySettings();
}

/// What each platform can open without a further plugin:
///  - Windows: `ms-settings:notifications` through the shell.
///  - Android: the exact-alarm page (the notification plugin exposes it).
///    The general notification and battery pages have no API in the plugin
///    set the project pins, so those answer false and the screen shows the
///    steps. Adding one needs a native channel or a pinned package.
final class PlatformSystemSettings implements SystemSettingsOpener {
  PlatformSystemSettings(this._ref);

  final Ref _ref;

  @override
  Future<bool> openNotificationSettings() async {
    if (defaultTargetPlatform != TargetPlatform.windows) return false;
    try {
      await Process.start('explorer.exe', ['ms-settings:notifications']);
      return true;
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> openExactAlarmSettings() async {
    final scheduler = _ref.read(notificationSchedulerProvider);
    if (scheduler is! AndroidNotificationScheduler) return false;
    try {
      return await scheduler.requestExactAlarmPermission();
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> openBatterySettings() async => false;
}

final systemSettingsOpenerProvider = Provider<SystemSettingsOpener>(
  (ref) => PlatformSystemSettings(ref),
);
