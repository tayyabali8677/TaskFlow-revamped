/// A reminder service over an in-memory database, the real repositories, a
/// fake scheduler and a fake clock. No widgets, no platform.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:taskflow/src/features/reminders/reminder_actions.dart';
import 'package:taskflow/src/features/reminders/reminder_reconciler.dart';
import 'package:taskflow/src/notifications/fake_notification_scheduler.dart';
import 'package:taskflow/src/notifications/notification_scheduler.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// A zone with a fixed UTC offset, to prove a zone change moves fire times.
final class OffsetZone implements ZoneResolver {
  const OffsetZone(this.offset);
  final Duration offset;

  @override
  ResolvedMoment resolve(LocalMoment wall) => (
        local: wall,
        utc: DateTime.utc(
          wall.date.year,
          wall.date.month,
          wall.date.day,
          wall.minute ~/ 60,
          wall.minute % 60,
        ).subtract(offset),
      );
}

ReminderText testText(String title) => ReminderText(
      title: title,
      body: 'Reminder',
      actions: const [
        ReminderAction(id: reminderActionDone, label: 'Mark done'),
        ReminderAction(id: reminderActionSnooze, label: 'Snooze'),
      ],
    );

final class ReminderHarness {
  ReminderHarness._(this.db, this.sync, this.clock);

  final TaskFlowDatabase db;
  final SyncContext sync;
  final TestClock clock;
  late TaskRepository tasks;
  late ReminderRepository reminders;
  late ReminderRegistrationStore registrations;
  late RecurrenceRuleRepository rules;
  late RecurrenceOverrideRepository overrides;
  late FakeNotificationScheduler scheduler;
  late ReminderReconciler reconciler;
  late ReminderActionHandler actions;
  int _n = 0;

  /// 09:00 local on 2026-11-01.
  static final DateTime start = DateTime(2026, 11, 1, 9);

  DateTime get now => clock.now;

  static Future<ReminderHarness> open({
    int osCap = 400,
    ZoneResolver zone = platformZone,
    QuietHours? quietHours,
  }) async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final db = TaskFlowDatabase(NativeDatabase.memory());
    final clock = TestClock(start);
    final device = await DeviceProvisioning(
      db,
      wallClock: () => clock.now.millisecondsSinceEpoch,
    ).ensureDevice(platform: 'windows', label: 'Test');
    final sync = SyncContext(
      deviceId: device,
      wallClock: () => clock.now.millisecondsSinceEpoch,
    );
    final h = ReminderHarness._(db, sync, clock);
    final tomb = TombstoneService(db, sync);
    h.tasks = TaskRepository(db, sync, tomb);
    h.reminders = ReminderRepository(db, sync, tomb);
    h.registrations = ReminderRegistrationStore(db);
    h.rules = RecurrenceRuleRepository(db, sync, tomb);
    h.overrides = RecurrenceOverrideRepository(db, sync, tomb);
    h.scheduler = FakeNotificationScheduler(now: start);
    await h.scheduler.initialize(
      strings:
          const NotificationStrings(channelName: 'r', channelDescription: 'r'),
    );
    h.tombstones = tomb;
    h.rebuild(osCap: osCap, zone: zone, quietHours: quietHours);
    return h;
  }

  late TombstoneService tombstones;

  /// A new reconciler over the same database and OS (a process restart).
  void rebuild({
    int osCap = 400,
    ZoneResolver zone = platformZone,
    QuietHours? quietHours,
    FakeNotificationScheduler? scheduler,
  }) {
    if (scheduler != null) this.scheduler = scheduler;
    reconciler = ReminderReconciler(
      reminders: reminders,
      registrations: registrations,
      scheduler: this.scheduler,
      now: () => clock.now,
      text: testText,
      osCap: osCap,
      zone: zone,
      quietHours: () => quietHours,
    );
    actions = ReminderActionHandler(
      tasks: tasks,
      rules: rules,
      overrides: overrides,
      reconciler: reconciler,
      text: testText,
    );
  }

  /// Moves the clock and the fake OS together.
  List<FakeReminder> advance(Duration by) {
    clock.now = clock.now.add(by);
    return scheduler.advance(by);
  }

  /// A task due [days] from the start day at [minute] with an at-due reminder.
  Future<TaskRow> taskWithReminder(
    String title, {
    int days = 1,
    int minute = 600,
    ReminderMode mode = ReminderMode.atDue,
    int? offset,
  }) async {
    final due = LocalDate(2026, 11, 1).addDays(days);
    final task = await tasks.create(
      title: title,
      dueDate: due,
      dueTimeMinute: minute,
    );
    await reminders.setForTask(task.id, [
      ReminderSpec(
        id: 'rem-${++_n}',
        taskId: task.id,
        mode: mode,
        offsetMinutes: offset,
      ),
    ]);
    return task;
  }

  Future<List<ReminderRegistration>> regs() => registrations.listAll();

  Future<ReminderRegistration> only() async => (await regs()).single;

  Future<void> close() => db.close();
}

final class TestClock {
  TestClock(this.now);
  DateTime now;
}
