/// P1-T21: the data and actions behind the reminders screen, against the real
/// repositories and the fake OS (no widgets).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/reminders/reminder_reconciler.dart';
import 'package:taskflow/src/features/settings/notifications/reminder_list.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../reminders/reminder_harness.dart';

void main() {
  late ReminderHarness h;
  late ReminderListActions actions;

  setUp(() async {
    h = await ReminderHarness.open();
    actions = ReminderListActions(
      reminders: h.reminders,
      registrations: h.registrations,
      scheduler: h.scheduler,
      reconciler: h.reconciler,
      now: () => h.now,
    );
  });
  tearDown(() => h.close());

  Future<List<ReminderRowData>> rows() async => buildReminderRows(
        await h.registrations.listAll(),
        await h.reminders.loadPlanInput(),
      );

  test('rows carry the task title, local fire time and are sorted by time',
      () async {
    await h.taskWithReminder('Later', days: 2);
    await h.taskWithReminder('Sooner', days: 1);
    await h.reconciler.reconcile();
    final list = await rows();
    expect(list.map((r) => r.title), ['Sooner', 'Later']);
    expect(list.first.fireAt, DateTime(2026, 11, 2, 10));
    expect(list.first.source, ReminderSource.task);
    expect(list.first.failed, isFalse);
    expect(list.first.repeating, isFalse);
    expect(list.first.hasDueDate, isTrue);
  });

  test('fired, cancelled and orphaned registrations are not listed', () async {
    final task = await h.taskWithReminder('Gone', days: 1);
    await h.reconciler.reconcile();
    expect(await rows(), hasLength(1));
    // The task is completed: the reconciler cancels it and the row goes.
    await h.tasks.complete(task.id);
    await h.reconciler.reconcile();
    expect(await rows(), isEmpty);
  });

  test('a registration the OS refused is listed as failed with its code',
      () async {
    h.scheduler.failScheduling = StateError('no');
    await h.taskWithReminder('Refused', days: 1);
    await h.reconciler.reconcile();
    final row = (await rows()).single;
    expect(row.failed, isTrue);
    expect(row.registration.error, ReminderErrorCode.platform);

    // Try again after the OS recovers.
    h.scheduler.failScheduling = null;
    await actions.retry();
    expect((await rows()).single.failed, isFalse);
    expect(h.scheduler.pendingReminders, hasLength(1));
  });

  test('change moves the fire time and keeps the reminder id', () async {
    await h.taskWithReminder('Move me', days: 1);
    await h.reconciler.reconcile();
    final row = (await rows()).single;

    await actions.change(
      row,
      ReminderSpec(
        id: row.spec!.id,
        taskId: row.taskId,
        mode: ReminderMode.beforeDue,
        offsetMinutes: 60,
      ),
    );

    final moved = (await rows()).single;
    expect(moved.fireAt, DateTime(2026, 11, 2, 9));
    expect(moved.spec!.id, row.spec!.id);
    expect(h.scheduler.pendingReminders.values.single.when.toLocal(),
        DateTime(2026, 11, 2, 9));
  });

  test('remove deletes the reminder from the task (soft) and the OS', () async {
    final task = await h.taskWithReminder('Clear me', days: 1);
    await h.reconciler.reconcile();
    await actions.remove((await rows()).single);
    expect(await rows(), isEmpty);
    expect(h.scheduler.pendingReminders, isEmpty);
    expect(await h.reminders.listForTask(task.id), isEmpty);
  });

  test('cancel dismisses a one-off reminder; the task is untouched', () async {
    final task = await h.taskWithReminder('Cancel me', days: 1);
    await h.reconciler.reconcile();
    await actions.cancel((await rows()).single);
    expect(h.scheduler.pendingReminders, isEmpty);
    expect(await rows(), isEmpty);
    expect((await h.tasks.find(task.id))!.deletedAt, isNull);
    // Dismissed, not deleted: it still belongs to the task.
    expect(await h.reminders.listForTask(task.id), hasLength(1));
  });

  test('cancel all clears every listed reminder', () async {
    await h.taskWithReminder('A', days: 1);
    await h.taskWithReminder('B', days: 2);
    await h.reconciler.reconcile();
    await actions.cancelAll(await rows());
    expect(h.scheduler.pendingReminders, isEmpty);
    expect(await rows(), isEmpty);
  });

  test('a snooze is listed, cannot be edited, and cancels with the OS',
      () async {
    final task = await h.taskWithReminder('Snoozed', days: 1);
    await h.reconciler.reconcile();
    await h.reconciler.snooze(
      taskId: task.id,
      built: testText('Snoozed'),
    );
    final snooze = (await rows()).firstWhere((r) => r.isSnooze);
    expect(snooze.spec, isNull);
    expect(snooze.fireAt, h.now.add(const Duration(minutes: 10)));

    await actions.cancel(snooze);
    expect((await rows()).where((r) => r.isSnooze), isEmpty);
    expect(h.scheduler.pendingReminders.containsKey(snooze.registration.osId),
        isFalse);
  });

  test('a repeating task lists each day and cancel affects only that day',
      () async {
    final task = await h.tasks.create(
      title: 'Standup',
      dueDate: LocalDate(2026, 11, 2),
      dueTimeMinute: 600,
    );
    await h.rules.create(
      taskId: task.id,
      rule: RecurrenceRule(
        frequency: Frequency.daily,
        startDate: LocalDate(2026, 11, 2),
      ),
    );
    await h.reminders.setForTask(task.id, [
      ReminderSpec(id: 'rep', taskId: task.id, mode: ReminderMode.atDue),
    ]);
    await h.reconciler.reconcile();
    final before = await rows();
    expect(before.length, greaterThan(2));
    expect(before.every((r) => r.repeating), isTrue);

    await actions.cancel(before.first);
    final after = await rows();
    expect(after.length, before.length - 1);
    expect(after.first.fireAt, before[1].fireAt);
  });

  test('the test notification is scheduled a few seconds ahead', () async {
    final ok = await actions.sendTest(title: 'T', body: 'B');
    expect(ok, isTrue);
    final test = h.scheduler.pendingReminders[testNotificationOsId]!;
    expect(test.when.difference(h.now), testNotificationDelay);

    h.scheduler.failScheduling = StateError('no');
    expect(await actions.sendTest(title: 'T', body: 'B'), isFalse);
  });
}
