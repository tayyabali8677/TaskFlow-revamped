/// P1-T21, S-87: permission status and remedies, the per-type switches, quiet
/// hours validation and the default reminder time.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/reminders/reminder_service_providers.dart';
import 'package:taskflow/src/features/settings/notifications/notification_settings.dart';
import 'package:taskflow/src/features/settings/notifications/notification_settings_screen.dart';
import 'package:taskflow/src/notifications/fake_notification_scheduler.dart';
import 'package:taskflow/src/notifications/notification_providers.dart';
import 'package:taskflow/src/notifications/notification_scheduler.dart';
import 'package:taskflow/src/notifications/system_settings.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../support/overlay_helpers.dart';
import '../../../support/pump_app.dart';
import 'reminders_screen_test.dart' show RecordingSettings;

Future<
    ({
      AppHarness app,
      MemoryPreferenceStore prefs,
      FakeNotificationScheduler fake
    })> _pump(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 1400),
  double textScale = 1,
  NotificationPermission permission = NotificationPermission.granted,
  bool exact = true,
  RecordingSettings? settings,
}) async {
  final prefs = MemoryPreferenceStore();
  final app = await pumpApp(
    tester,
    home: const NotificationSettingsScreen(),
    platform: platform,
    size: size,
    textScale: textScale,
    overrides: [
      preferenceStoreProvider.overrideWith((ref) async => prefs),
      if (settings != null)
        systemSettingsOpenerProvider.overrideWithValue(settings),
    ],
  );
  final fake = app.container.read(notificationSchedulerProvider)
      as FakeNotificationScheduler;
  await fake.initialize(
    strings: const NotificationStrings(
      channelName: 'r',
      channelDescription: 'r',
    ),
  );
  fake
    ..permission = permission
    ..exactAllowed = exact;
  // Let the stored settings load, then refresh the status the screen shows.
  await tester.runAsync(() async {
    await app.container.read(notificationSettingsProvider.notifier).ready;
    await app.container.read(reminderReconcilerProvider).reconcile();
  });
  await app.settle();
  return (app: app, prefs: prefs, fake: fake);
}

void main() {
  testWidgets('shows the permission line and a test action', (tester) async {
    await _pump(tester);
    expect(find.text('Notification settings'), findsOneWidget);
    expect(find.text('Notifications are allowed.'), findsOneWidget);
    expect(find.text('Send a test notification'), findsOneWidget);
    expect(find.text('See scheduled reminders'), findsOneWidget);
  });

  testWidgets('task reminders are live; the others say when they arrive',
      (tester) async {
    await _pump(tester);
    final tasks =
        tester.widget<TfToggle>(find.byKey(const ValueKey('toggle-tasks')));
    expect(tasks.onChanged, isNotNull);
    expect(tasks.value, isTrue);

    for (final label in [
      'Habit reminders',
      'Streak at risk',
      'Scheduled triggers',
      'Celebration sounds',
    ]) {
      final toggle = tester.widget<TfToggle>(
        find.ancestor(of: find.text(label), matching: find.byType(TfToggle)),
      );
      expect(toggle.onChanged, isNull, reason: label);
      expect(toggle.value, isFalse, reason: label);
    }
    expect(find.text('Arrives with Habits.'), findsNWidgets(2));
    expect(find.text('Arrives with Automations.'), findsOneWidget);
    expect(find.text('Arrives with Progression.'), findsOneWidget);
  });

  testWidgets('switching task reminders off is applied and remembered',
      (tester) async {
    final h = await _pump(tester);
    await tester.tap(find.text('Task reminders'));
    await h.app.settle();
    await tester.pumpAndSettle();
    expect(
      h.app.container.read(notificationSettingsProvider).taskReminders,
      isFalse,
    );
    expect(h.prefs.values[NotificationSettingsKeys.taskReminders], 'false');
  });

  group('quiet hours', () {
    Future<void> turnOn(WidgetTester tester, AppHarness app) async {
      await tester.tap(find.text('Hold reminders during quiet hours'));
      await app.settle();
      await tester.pumpAndSettle();
    }

    testWidgets('on shows both times, 22:00 to 07:00 by default',
        (tester) async {
      final h = await _pump(tester);
      expect(find.byKey(const ValueKey('quiet-start')), findsNothing);
      await turnOn(tester, h.app);
      expect(find.byKey(const ValueKey('quiet-start')), findsOneWidget);
      expect(find.byKey(const ValueKey('quiet-end')), findsOneWidget);
      final s = h.app.container.read(notificationSettingsProvider);
      expect(s.quietEnabled, isTrue);
      expect(s.quietHours!.startMinute, 22 * 60);
      expect(s.quietHours!.endMinute, 7 * 60);
    });

    testWidgets('equal start and end is refused with a reason, then fixed',
        (tester) async {
      final h = await _pump(tester);
      await turnOn(tester, h.app);
      final start = tester.widget<TfTimeField>(
        find.byKey(const ValueKey('quiet-start')),
      );

      // 07:00 equals the end: not saved, and the message says why.
      start.onChanged!(7 * 60);
      await tester.pumpAndSettle();
      expect(
          find.text('Start and end must be different times.'), findsOneWidget);
      expect(
        h.app.container.read(notificationSettingsProvider).quietStartMinute,
        22 * 60,
      );
      expect(h.prefs.values[NotificationSettingsKeys.quietStart], '1320');

      // 23:00 is fine: saved, message gone.
      tester
          .widget<TfTimeField>(find.byKey(const ValueKey('quiet-start')))
          .onChanged!(23 * 60);
      await h.app.settle();
      await tester.pumpAndSettle();
      expect(find.text('Start and end must be different times.'), findsNothing);
      expect(h.prefs.values[NotificationSettingsKeys.quietStart], '1380');
    });
  });

  testWidgets('the default reminder time is chosen from the offsets',
      (tester) async {
    final h = await _pump(tester);
    final select = tester
        .widget<TfSelect<int>>(find.byKey(const ValueKey('default-offset')));
    expect(select.value, 0);
    expect(select.options.first.label, 'At due time');
    expect(select.options.map((o) => o.label), contains('1 hour before'));

    select.onChanged!(60);
    await h.app.settle();
    await tester.pumpAndSettle();
    expect(
      h.app.container.read(notificationSettingsProvider).defaultOffsetMinutes,
      60,
    );
    expect(h.prefs.values[NotificationSettingsKeys.defaultOffset], '60');
  });

  group('permission and platform states', () {
    testWidgets('Android denied: copy, blocked line, remedies', (tester) async {
      final settings = RecordingSettings();
      await _pump(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(390, 2400),
        permission: NotificationPermission.denied,
        settings: settings,
      );
      expect(find.text('Notifications are blocked.'), findsOneWidget);
      expect(find.text('Notifications are turned off'), findsOneWidget);
      expect(find.textContaining('Android is blocking'), findsOneWidget);
      expect(find.text('Allow notifications'), findsOneWidget);
      await tapLabel(tester, 'Open system settings');
      expect(settings.calls, ['notifications']);
      expectToast('Open Android Settings, then Apps, TaskFlow, Notifications.');
      await letToastsExpire(tester);
    });

    testWidgets('Android exact alarms and battery', (tester) async {
      final settings = RecordingSettings();
      await _pump(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(390, 2400),
        exact: false,
        settings: settings,
      );
      expect(
          find.text('Reminders may arrive a few minutes late'), findsOneWidget);
      expect(find.text('Some phones stop reminders to save battery'),
          findsOneWidget);
      await tapLabel(tester, 'Open battery settings');
      expect(settings.calls, ['battery']);
      expectToast(
          'Open Android Settings, then Battery, and set TaskFlow to Unrestricted.');
      await letToastsExpire(tester);
    });

    testWidgets(
        'Windows: OS-disabled copy and Focus assist, nothing about '
        'reduced capability', (tester) async {
      final settings = RecordingSettings();
      await _pump(
        tester,
        permission: NotificationPermission.denied,
        settings: settings,
      );
      expect(find.textContaining('Windows notifications are turned off'),
          findsOneWidget);
      expect(find.text('Focus assist can hold reminders back'), findsOneWidget);
      expect(find.textContaining('Android'), findsNothing);
      expect(find.textContaining('limited'), findsNothing);
      await tapLabel(tester, 'Open notification settings');
      expect(settings.calls, ['notifications']);
      expectToast(
          'Open Windows Settings, then System, Notifications, and turn on TaskFlow.');
      await letToastsExpire(tester);
    });
  });

  testWidgets('Android width at double text scale does not overflow',
      (tester) async {
    await _pump(
      tester,
      platform: TfPlatformKind.android,
      size: const Size(390, 844),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
