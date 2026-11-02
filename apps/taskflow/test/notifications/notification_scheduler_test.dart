import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/notifications/fake_notification_scheduler.dart';
import 'package:taskflow/src/notifications/notification_link.dart';
import 'package:taskflow/src/notifications/notification_scheduler.dart';
import 'package:taskflow/src/notifications/windows_notification_scheduler.dart';
import 'package:timezone/data/latest_10y.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

const testNotificationStrings = NotificationStrings(
  channelName: 'Reminders',
  channelDescription: 'Task and habit reminders',
);

void main() {
  group('FakeNotificationScheduler', () {
    late FakeNotificationScheduler scheduler;
    final start = DateTime(2026, 11, 1, 9);

    setUp(() async {
      scheduler = FakeNotificationScheduler(now: start);
      await scheduler.initialize(strings: testNotificationStrings);
    });

    test('requires initialize before scheduling', () async {
      final fresh = FakeNotificationScheduler(now: start);
      expect(
        () => fresh.scheduleOnce(
          id: 1,
          title: 't',
          body: 'b',
          when: start.add(const Duration(seconds: 5)),
        ),
        throwsStateError,
      );
    });

    test('a scheduled reminder is pending, then shown when it falls due',
        () async {
      await scheduler.scheduleOnce(
        id: 1,
        title: 'Title',
        body: 'Body',
        when: start.add(const Duration(seconds: 10)),
      );
      expect(await scheduler.pendingIds(), [1]);

      expect(scheduler.advance(const Duration(seconds: 9)), isEmpty);
      expect(await scheduler.pendingIds(), [1]);

      final shown = scheduler.advance(const Duration(seconds: 1));
      expect(shown.map((r) => r.id), [1]);
      expect(await scheduler.pendingIds(), isEmpty);
      expect(scheduler.shown.single.title, 'Title');
    });

    test('a cancelled reminder never fires', () async {
      await scheduler.scheduleOnce(
        id: 7,
        title: 't',
        body: 'b',
        when: start.add(const Duration(minutes: 2)),
      );
      await scheduler.cancel(7);
      expect(await scheduler.pendingIds(), isEmpty);
      scheduler.advance(const Duration(hours: 1));
      expect(scheduler.shown, isEmpty);
    });

    test('cancelling an unknown id is harmless', () async {
      await scheduler.cancel(99);
      expect(await scheduler.pendingIds(), isEmpty);
    });

    test('scheduling an existing id replaces it', () async {
      await scheduler.scheduleOnce(
        id: 3,
        title: 'old',
        body: 'b',
        when: start.add(const Duration(seconds: 10)),
      );
      await scheduler.scheduleOnce(
        id: 3,
        title: 'new',
        body: 'b',
        when: start.add(const Duration(minutes: 5)),
      );
      expect(await scheduler.pendingIds(), [3]);
      expect(scheduler.advance(const Duration(minutes: 1)), isEmpty);
      expect(
        scheduler.advance(const Duration(minutes: 4)).single.title,
        'new',
      );
    });

    test('rejects a time in the past or now, and an out-of-range id', () async {
      expect(
        () => scheduler.scheduleOnce(
          id: 1,
          title: 't',
          body: 'b',
          when: start,
        ),
        throwsArgumentError,
      );
      expect(
        () => scheduler.scheduleOnce(
          id: -1,
          title: 't',
          body: 'b',
          when: start.add(const Duration(seconds: 1)),
        ),
        throwsRangeError,
      );
      expect(
        () => scheduler.scheduleOnce(
          id: maxNotificationId + 1,
          title: 't',
          body: 'b',
          when: start.add(const Duration(seconds: 1)),
        ),
        throwsRangeError,
      );
    });

    test('pending ids come back sorted and fired ones leave in time order',
        () async {
      for (final (id, secs) in [(5, 30), (2, 10), (9, 20)]) {
        await scheduler.scheduleOnce(
          id: id,
          title: 't$id',
          body: 'b',
          when: start.add(Duration(seconds: secs)),
        );
      }
      expect(await scheduler.pendingIds(), [2, 5, 9]);
      expect(
        scheduler.advance(const Duration(seconds: 30)).map((r) => r.id),
        [2, 9, 5],
      );
    });

    test('taps arrive on activations and a launch tap is reported once set',
        () async {
      final seen = <NotificationActivation>[];
      final sub = scheduler.activations.listen(seen.add);
      scheduler.tap(payload: 'taskflow://task/1', actionId: 'done');
      await Future<void>.delayed(Duration.zero);
      expect(
        seen,
        [
          const NotificationActivation(
              payload: 'taskflow://task/1', actionId: 'done')
        ],
      );
      await sub.cancel();

      expect(await scheduler.launchActivation(), isNull);
      scheduler.launchedBy = const NotificationActivation(payload: 'p');
      expect(await scheduler.launchActivation(), isNotNull);
    });

    test('permission answer is configurable', () async {
      expect(
          await scheduler.requestPermission(), NotificationPermission.granted);
      scheduler.permission = NotificationPermission.denied;
      final result = await scheduler.requestPermission();
      expect(result, NotificationPermission.denied);
      expect(result.allowsNotifications, isFalse);
      expect(NotificationPermission.notRequired.allowsNotifications, isTrue);
    });
  });

  group('NotificationLink', () {
    test('task link maps to /tasks/<id>', () {
      final link = NotificationLink.tryParse('taskflow://task/abc123');
      expect(link?.location, '/tasks/abc123');
      expect(link?.action, isNull);
    });

    test('action query parameter is exposed and the location is unchanged', () {
      final link = NotificationLink.tryParse('taskflow://task/abc?action=done');
      expect(link?.location, '/tasks/abc');
      expect(link?.action, 'done');
    });

    test('forTask round-trips, including awkward ids', () {
      for (final id in ['abc', 'a b', 'ünï', '01HZ-XYZ']) {
        final raw = NotificationLink.forTask(id, action: 'snooze');
        final link = NotificationLink.tryParse(raw);
        expect(link, isNotNull, reason: raw);
        expect(link!.location, '/tasks/${Uri.encodeComponent(id)}');
        expect(link.action, 'snooze');
      }
    });

    test('today link', () {
      expect(NotificationLink.tryParse('taskflow://today')?.location, '/today');
    });

    test('focus link opens the Focus hub (the phase-end notification)', () {
      expect(NotificationLink.tryParse('taskflow://focus')?.location, '/focus');
    });

    test('rejects other schemes, unknown hosts, empty ids and blanks', () {
      for (final raw in [
        null,
        '',
        '   ',
        'https://example.com/task/1',
        'taskflow://unknown/1',
        'taskflow://task',
        'taskflow://task/',
        'not a uri at all %%%',
      ]) {
        expect(NotificationLink.tryParse(raw), isNull, reason: '$raw');
      }
    });
  });

  group('malformed input', () {
    const bad = 'taskflow://task/a?x=%E0%A4%A';

    test('tryParse returns null instead of throwing', () {
      expect(NotificationLink.tryParse(bad), isNull);
      expect(NotificationLink.tryParse('taskflow://task/%E0%A4%A'), isNull);
    });

    test('argumentsFor survives a malformed payload', () {
      final args = WindowsNotificationScheduler.argumentsFor(bad, 'done');
      expect(args, contains('action=done'));
      expect(NotificationLink.tryParse(args)?.action, 'done');
    });
  });

  group('WindowsNotificationScheduler.activationFromResponse', () {
    test('a body tap carries the payload and no action', () {
      const response = NotificationResponse(
        notificationResponseType: NotificationResponseType.selectedNotification,
        payload: 'taskflow://task/9',
      );
      final activation =
          WindowsNotificationScheduler.activationFromResponse(response);
      expect(activation.payload, 'taskflow://task/9');
      expect(activation.actionId, isNull);
    });

    test('a button press carries its arguments and the action id', () {
      const response = NotificationResponse(
        notificationResponseType:
            NotificationResponseType.selectedNotificationAction,
        payload: 'taskflow://task/9?action=done',
      );
      final activation =
          WindowsNotificationScheduler.activationFromResponse(response);
      expect(activation.actionId, 'done');
      expect(
        NotificationLink.tryParse(activation.payload)?.location,
        '/tasks/9',
      );
    });
  });

  group('time zones', () {
    // One-shot reminders are scheduled as UTC instants, so the zone of the
    // device cannot shift them. This proves the instant survives the zones the
    // owner actually uses.
    setUpAll(tzdata.initializeTimeZones);

    test('Asia/Shanghai and Asia/Karachi resolve with the right offsets', () {
      final instant = DateTime.utc(2026, 11, 1, 4);
      final shanghai =
          tz.TZDateTime.from(instant, tz.getLocation('Asia/Shanghai'));
      final karachi =
          tz.TZDateTime.from(instant, tz.getLocation('Asia/Karachi'));
      expect(shanghai.timeZoneOffset, const Duration(hours: 8));
      expect(karachi.timeZoneOffset, const Duration(hours: 5));
      expect(shanghai.hour, 12);
      expect(karachi.hour, 9);
    });

    test('the UTC TZDateTime used for scheduling keeps the instant', () {
      final local = DateTime(2026, 11, 1, 12, 30, 15);
      final scheduled = tz.TZDateTime.from(local, tz.UTC);
      expect(scheduled.millisecondsSinceEpoch, local.millisecondsSinceEpoch);
    });
  });
}
