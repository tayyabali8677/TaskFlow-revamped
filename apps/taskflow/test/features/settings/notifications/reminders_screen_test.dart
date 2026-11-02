/// P1-T21, S-24: the reminders list and its error states, at desktop width and
/// at Android width, with the real repositories and the fake OS.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/reminders/reminder_service_providers.dart';
import 'package:taskflow/src/features/settings/notifications/reminder_list.dart';
import 'package:taskflow/src/features/settings/notifications/reminders_screen.dart';
import 'package:taskflow/src/notifications/fake_notification_scheduler.dart';
import 'package:taskflow/src/notifications/notification_providers.dart';
import 'package:taskflow/src/notifications/notification_scheduler.dart';
import 'package:taskflow/src/notifications/system_settings.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../support/overlay_helpers.dart';
import '../../../support/pump_app.dart';

class RecordingSettings implements SystemSettingsOpener {
  RecordingSettings({this.opens = false});

  final bool opens;
  final List<String> calls = [];

  @override
  Future<bool> openNotificationSettings() async {
    calls.add('notifications');
    return opens;
  }

  @override
  Future<bool> openExactAlarmSettings() async {
    calls.add('exact');
    return opens;
  }

  @override
  Future<bool> openBatterySettings() async {
    calls.add('battery');
    return opens;
  }
}

/// The fake OS `pumpApp` installed.
FakeNotificationScheduler fakeOf(AppHarness app) =>
    app.container.read(notificationSchedulerProvider)
        as FakeNotificationScheduler;

Future<AppHarness> pumpReminders(
  WidgetTester tester, {
  void Function(FakeNotificationScheduler fake)? configure,
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 900),
  double textScale = 1,
  bool withReminder = true,
  RecordingSettings? settings,
  List<Override> overrides = const [],
}) async {
  final memory = MemoryPreferenceStore();
  final app = await pumpApp(
    tester,
    home: const RemindersScreen(),
    platform: platform,
    size: size,
    textScale: textScale,
    overrides: [
      preferenceStoreProvider.overrideWith((ref) async => memory),
      if (settings != null)
        systemSettingsOpenerProvider.overrideWithValue(settings),
      ...overrides,
    ],
    seed: withReminder
        ? (seed) async {
            final task = await seed.task('Call the bank', dueInDays: 1);
            await seed.container
                .read(reminderRepositoryProvider)
                .setForTask(task.id, [
              ReminderSpec(
                id: 'r1',
                taskId: task.id,
                mode: ReminderMode.absolute,
                remindDate: LocalDate(2026, 11, 1),
                remindMinute: 10 * 60,
              ),
            ]);
          }
        : null,
  );
  final fake = fakeOf(app);
  await fake.initialize(
    strings: const NotificationStrings(
      channelName: 'r',
      channelDescription: 'r',
    ),
  );
  configure?.call(fake);
  await reconcileNow(app);
  return app;
}

Future<void> reconcileNow(AppHarness app) async {
  await app.tester.runAsync(
    () => app.container.read(reminderReconcilerProvider).reconcile(),
  );
  await app.settle();
}

void main() {
  testWidgets('no reminders: an empty state that points to Tasks',
      (tester) async {
    await pumpReminders(tester, withReminder: false);
    expect(find.text('No reminders scheduled'), findsOneWidget);
    expect(find.text('Go to Tasks'), findsOneWidget);
  });

  testWidgets('loading shows a skeleton', (tester) async {
    final never = StreamController<List<ReminderRowData>>();
    addTearDown(never.close);
    await pumpReminders(
      tester,
      withReminder: false,
      overrides: [
        reminderRowsProvider.overrideWith((ref) => never.stream),
      ],
    );
    expect(find.bySemanticsLabel('Loading reminders'), findsWidgets);
  });

  testWidgets('a load error says so and offers Try again', (tester) async {
    await pumpReminders(
      tester,
      withReminder: false,
      overrides: [
        reminderRowsProvider
            .overrideWith((ref) => Stream.error(StateError('boom'))),
      ],
    );
    expect(find.text('Reminders could not be loaded.'), findsOneWidget);
    expect(find.text('Try again'), findsWidgets);
  });

  testWidgets(
      'a registered reminder shows title, local time, source, repeat '
      'and its OS status', (tester) async {
    final fake = fakeOf(await pumpReminders(tester));
    expect(fake.pendingReminders, hasLength(1));
    expect(find.text('Call the bank'), findsOneWidget);
    expect(find.textContaining('Nov 1, 2026'), findsOneWidget);
    expect(find.textContaining('10:00'), findsOneWidget);
    expect(find.text('Task · Once'), findsOneWidget);
    expect(find.text('Scheduled'), findsOneWidget);
    expect(find.text('Not registered'), findsNothing);
  });

  testWidgets('cancel asks first, then cancels with the OS and the list',
      (tester) async {
    final app = await pumpReminders(tester);
    final fake = fakeOf(app);

    await tester.tap(find.byKey(const ValueKey('reminder-cancel')));
    await tester.pumpAndSettle();
    expect(find.text('Cancel this reminder?'), findsOneWidget);

    // Keep it: nothing changes.
    await tapLabel(tester, 'Keep it');
    expect(fake.pendingReminders, hasLength(1));

    await tester.tap(find.byKey(const ValueKey('reminder-cancel')));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
      of: find.byType(TfDialog),
      matching: find.text('Cancel reminder'),
    ));
    await tester.pumpAndSettle();
    await app.settle();

    expect(fake.pendingReminders, isEmpty);
    expect(find.text('No reminders scheduled'), findsOneWidget);
    expectToast('Reminder cancelled.');
    await letToastsExpire(tester);
  });

  testWidgets('cancel all asks with the count, then clears the list',
      (tester) async {
    final app = await pumpReminders(tester);
    final fake = fakeOf(app);
    await tester.tap(find.byKey(const ValueKey('reminders-cancel-all')));
    await tester.pumpAndSettle();
    expect(
        find.text('This cancels the 1 reminder listed here. Your tasks stay.'),
        findsOneWidget);
    await tester.tap(find.descendant(
      of: find.byType(TfDialog),
      matching: find.text('Cancel all'),
    ));
    await tester.pumpAndSettle();
    await app.settle();
    expect(fake.pendingReminders, isEmpty);
    expect(find.text('No reminders scheduled'), findsOneWidget);
    await letToastsExpire(tester);
  });

  testWidgets('removing a reminder from its editor deletes it from the task',
      (tester) async {
    final app = await pumpReminders(tester);
    final fake = fakeOf(app);
    await tester.tap(find.byKey(const ValueKey('reminder-change')));
    await tester.pumpAndSettle();
    expect(find.text('Change reminder time'), findsOneWidget);
    await tapLabel(tester, 'Remove reminder');
    await app.settle();
    expect(fake.pendingReminders, isEmpty);
    final input = await tester.runAsync(
      () => app.container.read(reminderRepositoryProvider).loadPlanInput(),
    );
    expect(input!.reminders, isEmpty);
  });

  group('permission denied', () {
    testWidgets(
        'Android: its own copy, a failed row with the reason and '
        'Try again, and Allow notifications recovers', (tester) async {
      final app = await pumpReminders(
        tester,
        configure: (f) => f.permission = NotificationPermission.denied,
        platform: TfPlatformKind.android,
        size: const Size(390, 2600),
      );
      final fake = fakeOf(app);
      expect(find.text('Notifications are turned off'), findsOneWidget);
      expect(find.textContaining('Android is blocking'), findsOneWidget);
      expect(find.textContaining('Windows notifications'), findsNothing);
      expect(find.text('Not registered'), findsOneWidget);
      expect(
        find.text(
            'Notifications are not allowed, so the system was not given this reminder.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('reminder-retry')), findsOneWidget);

      // Ask again: a rationale first, then the system prompt (the user
      // allows it), then the reminder registers.
      await tester.ensureVisible(find.text('Allow notifications'));
      await tapLabel(tester, 'Allow notifications');
      expect(find.text('Allow reminders to notify you?'), findsOneWidget);
      fake.permission = NotificationPermission.granted;
      await tapLabel(tester, 'Continue');
      await app.settle();
      await reconcileNow(app);
      expect(fake.pendingReminders, hasLength(1));
      expect(find.text('Notifications are turned off'), findsNothing);
      expect(find.text('Scheduled'), findsOneWidget);
    });

    testWidgets('Windows: its own copy, with no capability-difference notice',
        (tester) async {
      await pumpReminders(
        tester,
        configure: (f) => f.permission = NotificationPermission.denied,
      );
      expect(find.textContaining('Windows notifications are turned off'),
          findsOneWidget);
      expect(find.textContaining('Android is blocking'), findsNothing);
      expect(find.textContaining('limited'), findsNothing);
      expect(find.textContaining('not supported'), findsNothing);
    });

    testWidgets(
        'Open system settings falls back to exact steps when the '
        'platform cannot open the page', (tester) async {
      final settings = RecordingSettings();
      await pumpReminders(
        tester,
        configure: (f) => f.permission = NotificationPermission.denied,
        platform: TfPlatformKind.android,
        size: const Size(390, 2600),
        settings: settings,
      );
      await tester.ensureVisible(find.text('Open system settings'));
      await tapLabel(tester, 'Open system settings');
      expect(settings.calls, ['notifications']);
      expectToast('Open Android Settings, then Apps, TaskFlow, Notifications.');
      await letToastsExpire(tester);
    });

    testWidgets('a page that opens shows no fallback toast', (tester) async {
      final settings = RecordingSettings(opens: true);
      await pumpReminders(
        tester,
        configure: (f) => f.permission = NotificationPermission.denied,
        settings: settings,
      );
      await tapLabel(tester, 'Open system settings');
      expect(settings.calls, ['notifications']);
      expectNoToast(
          'Open Windows Settings, then System, Notifications, and turn on TaskFlow.');
    });
  });

  testWidgets('Android 13+: exact alarms missing is named with its remedy',
      (tester) async {
    final settings = RecordingSettings(opens: true);
    await pumpReminders(
      tester,
      configure: (f) => f.exactAllowed = false,
      platform: TfPlatformKind.android,
      size: const Size(390, 2600),
      settings: settings,
    );
    expect(
        find.text('Reminders may arrive a few minutes late'), findsOneWidget);
    await tester.ensureVisible(find.text('Allow exact alarms'));
    await tapLabel(tester, 'Allow exact alarms');
    expect(settings.calls, ['exact']);
  });

  testWidgets(
      'a reminder the OS refused shows the error and Try again '
      're-runs the reconciler', (tester) async {
    final app = await pumpReminders(
      tester,
      configure: (f) => f.failScheduling = StateError('os said no'),
    );
    final fake = fakeOf(app);
    expect(find.text('1 reminder could not be set'), findsOneWidget);
    expect(
        find.text('The system did not accept this reminder.'), findsOneWidget);
    expect(fake.pendingReminders, isEmpty);

    fake.failScheduling = null;
    await tester.tap(find.byKey(const ValueKey('reminder-retry')));
    await app.settle();
    await reconcileNow(app);
    expect(fake.pendingReminders, hasLength(1));
    expect(find.text('Scheduled'), findsOneWidget);
    expect(find.text('1 reminder could not be set'), findsNothing);
  });

  group('platform advice', () {
    testWidgets('Android: battery optimisation', (tester) async {
      await pumpReminders(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(390, 2600),
        withReminder: false,
      );
      expect(find.text('Some phones stop reminders to save battery'),
          findsOneWidget);
      expect(find.text('Focus assist can hold reminders back'), findsNothing);
    });

    testWidgets('Windows: Focus assist', (tester) async {
      await pumpReminders(tester, withReminder: false);
      expect(find.text('Focus assist can hold reminders back'), findsOneWidget);
      expect(find.text('Some phones stop reminders to save battery'),
          findsNothing);
    });
  });

  group('test notification', () {
    testWidgets('schedules a real notification a few seconds away',
        (tester) async {
      final fake = fakeOf(await pumpReminders(tester, withReminder: false));
      await tapLabel(tester, 'Send a test notification');
      final test = fake.pendingReminders[testNotificationOsId]!;
      expect(test.title, 'TaskFlow test');
      expect(test.when.difference(testNow).inSeconds,
          testNotificationDelay.inSeconds);
      expectToast('A test notification arrives in a few seconds.');
      await letToastsExpire(tester);
    });

    testWidgets('says so when the system refuses it', (tester) async {
      await pumpReminders(
        tester,
        withReminder: false,
        configure: (f) => f.failScheduling = StateError('no'),
      );
      await tapLabel(tester, 'Send a test notification');
      expectToast(
          'The test notification could not be scheduled. See the problems above.');
      await letToastsExpire(tester);
    });
  });

  testWidgets('Android width and double text scale do not overflow',
      (tester) async {
    await pumpReminders(
      tester,
      platform: TfPlatformKind.android,
      size: const Size(390, 2600),
      textScale: 2,
    );
    expect(find.text('Call the bank'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
