/// P1-T20: the reconciler against the fake scheduler and a fake clock.
library;

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/reminders/reminder_reconciler.dart';
import 'package:taskflow/src/notifications/fake_notification_scheduler.dart';
import 'package:taskflow/src/notifications/notification_link.dart';
import 'package:taskflow/src/notifications/notification_scheduler.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'reminder_harness.dart';

void main() {
  late ReminderHarness h;

  tearDown(() async => h.close());

  group('diff', () {
    test('registers a new reminder and records it', () async {
      h = await ReminderHarness.open();
      final task = await h.taskWithReminder('Pay rent');
      await h.reconciler.reconcile();

      final reg = await h.only();
      expect(reg.status, RegistrationStatus.registered);
      expect(reg.error, isNull);
      expect(await h.scheduler.pendingIds(), [reg.osId]);
      expect(h.reconciler.status.value.registered, 1);
      expect(h.reconciler.status.value.failed, 0);
      // 10:00 local tomorrow.
      expect(DateTime.fromMillisecondsSinceEpoch(reg.fireAtUtcMs).toLocal(),
          DateTime(2026, 11, 2, 10));
      expect(h.scheduler.scheduleCalls, 1);
      expect(task.id, isNotEmpty);
    });

    test('is idempotent: a second pass makes no scheduler call', () async {
      h = await ReminderHarness.open();
      await h.taskWithReminder('A');
      await h.taskWithReminder('B', days: 2);
      await h.reconciler.reconcile();
      final before = await h.regs();
      final calls = (h.scheduler.scheduleCalls, h.scheduler.cancelCalls);

      await h.reconciler.reconcile();
      await h.reconciler.reconcile();

      expect((h.scheduler.scheduleCalls, h.scheduler.cancelCalls), calls);
      expect(await h.regs(), before);
    });

    test('editing the due time moves the fire time without a cancel', () async {
      h = await ReminderHarness.open();
      final task = await h.taskWithReminder('A');
      await h.reconciler.reconcile();
      final before = await h.only();

      await h.tasks.update(task.id, dueTimeMinute: const Value(15 * 60));
      await h.reconciler.reconcile();

      final after = await h.only();
      expect(after.osId, before.osId, reason: 'same registration, replaced');
      expect(after.fireAtUtcMs, isNot(before.fireAtUtcMs));
      expect(DateTime.fromMillisecondsSinceEpoch(after.fireAtUtcMs).toLocal(),
          DateTime(2026, 11, 2, 15));
      expect(h.scheduler.cancelCalls, 0);
      expect((await h.scheduler.pendingIds()).length, 1);
      final pending = await h.scheduler.pendingIds();
      expect(pending, [after.osId]);
    });

    test('completing the task cancels its reminder', () async {
      h = await ReminderHarness.open();
      final task = await h.taskWithReminder('A');
      await h.reconciler.reconcile();

      await h.tasks.complete(task.id);
      await h.reconciler.reconcile();

      expect(await h.scheduler.pendingIds(), isEmpty);
      expect((await h.only()).status, RegistrationStatus.cancelled);
      expect(h.reconciler.status.value.registered, 0);
    });

    test('deleting the task cancels its reminder', () async {
      h = await ReminderHarness.open();
      final task = await h.taskWithReminder('A');
      await h.reconciler.reconcile();

      await h.tombstones.softDelete('tasks', task.id);
      await h.reconciler.reconcile();

      expect(await h.scheduler.pendingIds(), isEmpty);
      expect((await h.only()).status, RegistrationStatus.cancelled);
    });

    test('removing the reminder cancels it', () async {
      h = await ReminderHarness.open();
      final task = await h.taskWithReminder('A');
      await h.reconciler.reconcile();
      await h.reminders.setForTask(task.id, []);
      await h.reconciler.reconcile();
      expect(await h.scheduler.pendingIds(), isEmpty);
    });

    test('a fired reminder is recorded as fired, not cancelled', () async {
      h = await ReminderHarness.open();
      await h.taskWithReminder('A', days: 0, minute: 600);
      await h.reconciler.reconcile();
      expect(await h.scheduler.pendingIds(), hasLength(1));

      final shown = h.advance(const Duration(hours: 2));
      expect(shown, hasLength(1));
      await h.reconciler.reconcile();

      expect((await h.only()).status, RegistrationStatus.fired);
      expect(h.scheduler.cancelCalls, 0);
    });

    test('old fired and cancelled rows are pruned after the retention',
        () async {
      h = await ReminderHarness.open();
      final task = await h.taskWithReminder('A');
      await h.reconciler.reconcile();
      await h.tasks.complete(task.id);
      await h.reconciler.reconcile();
      expect(await h.regs(), hasLength(1));
      h.advance(const Duration(days: 9));
      await h.reconciler.reconcile();
      expect(await h.regs(), isEmpty);
    });
  });

  group('recurring tasks', () {
    Future<(TaskRow, RecurrenceRuleEntry)> daily() async {
      final task = await h.tasks.create(
        title: 'Water plants',
        dueDate: LocalDate(2026, 11, 2),
        dueTimeMinute: 8 * 60,
      );
      final rule = await h.rules.create(
        taskId: task.id,
        rule: RecurrenceRule(
          frequency: Frequency.daily,
          startDate: LocalDate(2026, 11, 2),
        ),
      );
      await h.reminders.setForTask(task.id, [
        ReminderSpec(id: 'rem-r', taskId: task.id, mode: ReminderMode.atDue),
      ]);
      return (task, rule);
    }

    test('one registration per upcoming occurrence, each with its own id',
        () async {
      h = await ReminderHarness.open();
      await daily();
      await h.reconciler.reconcile();
      final regs = await h.regs();
      expect(regs.length, greaterThan(10));
      expect({for (final r in regs) r.osId}.length, regs.length);
      expect({for (final r in regs) r.occurrenceDate}.length, regs.length);
    });

    test('dismissing ONE occurrence leaves the next ones registered', () async {
      h = await ReminderHarness.open();
      await daily();
      await h.reconciler.reconcile();
      final first = (await h.regs()).first;
      final before = (await h.regs()).length;

      await h.reconciler.dismiss(
        reminderId: first.reminderId,
        taskId: 'ignored',
        occurrence: first.occurrenceDate,
      );

      final regs = await h.regs();
      expect(regs.length, before);
      final dismissed =
          regs.singleWhere((r) => r.occurrenceDate == first.occurrenceDate);
      expect(dismissed.status, RegistrationStatus.fired);
      expect(regs.where((r) => r.status == RegistrationStatus.registered),
          hasLength(before - 1));
      expect(await h.scheduler.pendingIds(), isNot(contains(first.osId)));

      // And it stays dismissed on later passes (no re-register).
      final calls = h.scheduler.scheduleCalls;
      await h.reconciler.reconcile();
      expect(h.scheduler.scheduleCalls, calls);
      // The reminder row itself is NOT dismissed: later occurrences live.
      expect(
        await h.db
            .customSelect('SELECT dismissed_at FROM reminders')
            .map((r) => r.read<int?>('dismissed_at'))
            .getSingle(),
        isNull,
      );
    });

    test('dismissing a one-off reminder sets dismissed_at', () async {
      h = await ReminderHarness.open();
      await h.taskWithReminder('A');
      await h.reconciler.reconcile();
      final reg = await h.only();
      await h.reconciler.dismiss(reminderId: reg.reminderId, taskId: 'x');
      expect(
        await h.db
            .customSelect('SELECT dismissed_at FROM reminders')
            .map((r) => r.read<int?>('dismissed_at'))
            .getSingle(),
        isNotNull,
      );
      expect(await h.scheduler.pendingIds(), isEmpty);
    });

    test('completing an occurrence cancels only that one (N+1 stays)',
        () async {
      h = await ReminderHarness.open();
      final (task, rule) = await daily();
      await h.reconciler.reconcile();
      final first = (await h.regs()).first;
      final before = (await h.regs())
          .where((r) => r.status == RegistrationStatus.registered)
          .length;

      final handled = await h.actions.handle(NotificationActivation(
        payload: NotificationLink.forTask(task.id,
            occurrence: first.occurrenceDate.toString()),
        actionId: reminderActionDone,
      ));
      expect(handled, isTrue);

      final ov = await h.overrides.find(rule.id, first.occurrenceDate!);
      expect(ov!.status, TaskStatus.completed);
      expect((await h.tasks.find(task.id))!.status, TaskStatus.notStarted,
          reason: 'the template task is never completed');
      final after = (await h.regs())
          .where((r) => r.status == RegistrationStatus.registered)
          .length;
      expect(after, before - 1);
    });
  });

  group('platform conditions', () {
    test('permission denied: nothing is scheduled, every one is failed',
        () async {
      h = await ReminderHarness.open();
      await h.taskWithReminder('A');
      h.scheduler.permission = NotificationPermission.denied;
      await h.reconciler.reconcile();

      expect(h.scheduler.scheduleCalls, 0);
      final reg = await h.only();
      expect(reg.status, RegistrationStatus.failed);
      expect(reg.error, ReminderErrorCode.permissionDenied);
      final status = h.reconciler.status.value;
      expect(status.blocked, isTrue);
      expect(status.failed, 1);

      // Granting later (resume) registers it.
      h.scheduler.permission = NotificationPermission.granted;
      await h.reconciler.reconcile();
      expect((await h.only()).status, RegistrationStatus.registered);
      expect(h.reconciler.status.value.blocked, isFalse);
    });

    test('exact alarms not allowed: still registered, status says approximate',
        () async {
      h = await ReminderHarness.open();
      await h.taskWithReminder('A');
      h.scheduler.exactAllowed = false;
      await h.reconciler.reconcile();
      expect((await h.only()).status, RegistrationStatus.registered);
      expect(h.reconciler.status.value.exactAlarms, isFalse);
    });

    test('a platform failure is recorded with a code, never the message',
        () async {
      h = await ReminderHarness.open();
      await h.taskWithReminder('Secret title');
      h.scheduler.failScheduling = StateError('/home/me/secret path failed');
      await h.reconciler.reconcile();

      final reg = await h.only();
      expect(reg.status, RegistrationStatus.failed);
      expect(reg.error, ReminderErrorCode.platform);
      expect(reg.error, isNot(contains('secret')));
      expect(h.reconciler.status.value.lastFailureCode,
          ReminderErrorCode.platform);

      // Retried on the next pass, and heals.
      h.scheduler.failScheduling = null;
      await h.reconciler.reconcile();
      expect((await h.only()).status, RegistrationStatus.registered);
      expect((await h.only()).error, isNull);
    });

    test('the OS cap: earliest first, the rest counted, picked up later',
        () async {
      h = await ReminderHarness.open(osCap: 3);
      for (var i = 1; i <= 5; i++) {
        await h.taskWithReminder('T$i', days: i);
      }
      await h.reconciler.reconcile();
      expect(await h.scheduler.pendingIds(), hasLength(3));
      expect(h.reconciler.status.value.overflow, 2);
      final titles = (await h.regs()).length;
      expect(titles, 3);

      // Two days pass: the first two have fired, room for the others.
      h.advance(const Duration(days: 2, hours: 2));
      await h.reconciler.reconcile();
      expect(await h.scheduler.pendingIds(), hasLength(3));
      expect(h.reconciler.status.value.overflow, 0);
    });

    test('the planner cap of 100 holds for a daily rule over the horizon',
        () async {
      h = await ReminderHarness.open();
      final task = await h.tasks.create(
        title: 'Hourly-ish',
        dueDate: LocalDate(2026, 11, 2),
        dueTimeMinute: 60,
      );
      await h.rules.create(
        taskId: task.id,
        rule: RecurrenceRule(
            frequency: Frequency.daily, startDate: LocalDate(2026, 11, 2)),
      );
      // Many reminders per occurrence: 12 offsets x 14 days = 168 > 100.
      await h.reminders.setForTask(task.id, [
        for (var i = 0; i < 12; i++)
          ReminderSpec(
              id: 'r$i',
              taskId: task.id,
              mode: ReminderMode.beforeDue,
              offsetMinutes: i),
      ]);
      await h.reconciler.reconcile();
      expect((await h.scheduler.pendingIds()).length, lessThanOrEqualTo(100));
    });

    test('quiet hours push a fire time to the end of the window', () async {
      h = await ReminderHarness.open(
        quietHours: const QuietHours(startMinute: 22 * 60, endMinute: 7 * 60),
      );
      await h.taskWithReminder('Late', minute: 23 * 60);
      await h.reconciler.reconcile();
      final reg = await h.only();
      expect(DateTime.fromMillisecondsSinceEpoch(reg.fireAtUtcMs).toLocal(),
          DateTime(2026, 11, 3, 7));
    });

    test('a zone change re-registers at the same wall time', () async {
      h = await ReminderHarness.open(
          zone: const OffsetZone(Duration(hours: 5)));
      await h.taskWithReminder('A');
      await h.reconciler.reconcile();
      final before = await h.only();

      // The device moves to UTC+1 (a restart of the service sees a new zone).
      h.rebuild(zone: const OffsetZone(Duration(hours: 1)));
      await h.reconciler.reconcile();

      final after = await h.only();
      expect(after.osId, before.osId);
      expect(before.fireAtUtcMs - after.fireAtUtcMs,
          const Duration(hours: -4).inMilliseconds);
      expect(await h.scheduler.pendingIds(), [after.osId]);
    });

    test('DST: a wall time that does not exist moves to the next valid minute',
        () async {
      // The planner owns this rule; the reconciler must register what it
      // resolved, not the requested wall time.
      h = await ReminderHarness.open(zone: const _GapZone());
      await h.taskWithReminder('Gap', minute: 2 * 60 + 30);
      await h.reconciler.reconcile();
      final reg = await h.only();
      expect(DateTime.fromMillisecondsSinceEpoch(reg.fireAtUtcMs).toUtc(),
          DateTime.utc(2026, 11, 2, 3, 0));
    });
  });

  group('process death', () {
    test('registrations persist; a restarted service changes nothing',
        () async {
      h = await ReminderHarness.open();
      await h.taskWithReminder('A');
      await h.reconciler.reconcile();
      final before = await h.regs();
      final calls = h.scheduler.scheduleCalls;

      h.rebuild(); // new service object, same database, same OS
      await h.reconciler.reconcile();

      expect(await h.regs(), before);
      expect(h.scheduler.scheduleCalls, calls);
    });

    test('if the OS lost the alarms (reboot, cleared data) they come back',
        () async {
      h = await ReminderHarness.open();
      await h.taskWithReminder('A');
      await h.reconciler.reconcile();

      final fresh = FakeNotificationScheduler(now: h.now);
      await fresh.initialize(
        strings: const NotificationStrings(
            channelName: 'r', channelDescription: 'r'),
      );
      h.rebuild(scheduler: fresh);
      await h.reconciler.reconcile();

      expect(await fresh.pendingIds(), hasLength(1));
      expect(fresh.scheduleCalls, 1);
    });

    test('concurrent triggers coalesce into one extra pass', () async {
      h = await ReminderHarness.open();
      await h.taskWithReminder('A');
      final all = [for (var i = 0; i < 6; i++) h.reconciler.reconcile()];
      await Future.wait(all);
      expect(h.scheduler.scheduleCalls, 1);
      expect(await h.regs(), hasLength(1));
    });
  });

  group('buttons', () {
    test('Mark done on a one-off completes the task and cancels', () async {
      h = await ReminderHarness.open();
      final task = await h.taskWithReminder('A');
      await h.reconciler.reconcile();
      await h.actions.handle(NotificationActivation(
        payload: NotificationLink.forTask(task.id),
        actionId: reminderActionDone,
      ));
      expect((await h.tasks.find(task.id))!.status, TaskStatus.completed);
      expect(await h.scheduler.pendingIds(), isEmpty);
    });

    test('Windows carries the action in the link; a plain tap is not handled',
        () async {
      h = await ReminderHarness.open();
      final task = await h.taskWithReminder('A');
      await h.reconciler.reconcile();
      expect(
        await h.actions.handle(
            NotificationActivation(payload: NotificationLink.forTask(task.id))),
        isFalse,
      );
      expect(
        await h.actions.handle(NotificationActivation(
            payload: NotificationLink.forTask(task.id, action: 'done'))),
        isTrue,
      );
      expect((await h.tasks.find(task.id))!.status, TaskStatus.completed);
    });

    test('Snooze registers +10 minutes and survives reconciling', () async {
      h = await ReminderHarness.open();
      final task = await h.taskWithReminder('A');
      await h.reconciler.reconcile();
      await h.actions.handle(NotificationActivation(
        payload: NotificationLink.forTask(task.id),
        actionId: reminderActionSnooze,
      ));
      final snooze =
          (await h.regs()).singleWhere((r) => r.id.startsWith(snoozeIdPrefix));
      expect(snooze.status, RegistrationStatus.registered);
      expect(DateTime.fromMillisecondsSinceEpoch(snooze.fireAtUtcMs),
          h.now.add(const Duration(minutes: 10)));
      await h.reconciler.reconcile();
      expect(await h.scheduler.pendingIds(), contains(snooze.osId));

      // Completing the task cancels the snooze too.
      await h.tasks.complete(task.id);
      await h.reconciler.reconcile();
      expect(await h.scheduler.pendingIds(), isEmpty);
    });

    test('buttons are not offered where the platform has none', () async {
      h = await ReminderHarness.open();
      h.scheduler.supportsActions = false;
      await h.taskWithReminder('A');
      await h.reconciler.reconcile();
      expect(h.scheduler.pendingReminders.values.single.actions, isEmpty);
    });

    test('the tap payload routes to the right detail', () async {
      h = await ReminderHarness.open();
      final task = await h.taskWithReminder('A');
      await h.reconciler.reconcile();
      final payload = h.scheduler.pendingReminders.values.single.payload;
      final link = NotificationLink.tryParse(payload);
      expect(link!.location, '/tasks/${task.id}');
      expect(link.taskId, task.id);
    });
  });
}

/// A zone whose 02:00-03:00 on 2026-11-02 does not exist (spring forward).
final class _GapZone implements ZoneResolver {
  const _GapZone();

  @override
  ResolvedMoment resolve(LocalMoment wall) {
    var m = wall;
    if (wall.date == LocalDate(2026, 11, 2) &&
        wall.minute >= 2 * 60 &&
        wall.minute < 3 * 60) {
      m = LocalMoment(wall.date, 3 * 60);
    }
    return (
      local: m,
      utc: DateTime.utc(
          m.date.year, m.date.month, m.date.day, m.minute ~/ 60, m.minute % 60),
    );
  }
}
