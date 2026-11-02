/// The data and the actions behind the reminders screen (S-24), with no widgets
/// so they are tested against the real repositories and the fake OS.
///
/// A row is one OS registration the reconciler made (or failed to make), joined
/// to its reminder and task for a title. All changes go through the
/// repositories (soft delete, HLC stamps) and the reconciler; nothing here
/// writes a table directly except the local-only registration cache.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../di/providers.dart';
import '../../../notifications/notification_providers.dart';
import '../../../notifications/notification_scheduler.dart';
import '../../reminders/reminder_reconciler.dart';
import '../../reminders/reminder_service_providers.dart';

/// Where a reminder comes from. Only tasks exist in P1; habits and scheduled
/// triggers join the same list when their phases land.
enum ReminderSource { task }

/// One pending reminder as the screen shows it.
final class ReminderRowData {
  const ReminderRowData({
    required this.registration,
    required this.taskId,
    required this.title,
    required this.spec,
    required this.hasDueDate,
    this.source = ReminderSource.task,
  });

  final ReminderRegistration registration;
  final ReminderSource source;
  final String taskId;
  final String title;

  /// The stored reminder, or null for a snooze (which has no reminder row).
  final ReminderSpec? spec;
  final bool hasDueDate;

  bool get isSnooze => spec == null;
  bool get failed => registration.status == RegistrationStatus.failed;
  bool get repeating => registration.occurrenceDate != null && !isSnooze;

  /// The fire time on this device's clock.
  DateTime get fireAt =>
      DateTime.fromMillisecondsSinceEpoch(registration.fireAtUtcMs);
}

/// Joins the pending (registered or failed) registrations with their tasks.
/// A registration whose reminder or task is gone is omitted: the reconciler
/// is about to cancel it, so the screen would show a ghost.
List<ReminderRowData> buildReminderRows(
  List<ReminderRegistration> registrations,
  ReminderPlanInput input,
) {
  final specById = {for (final r in input.reminders) r.id: r};
  final taskById = {for (final t in input.tasks) t.id: t};
  final rows = <ReminderRowData>[];
  for (final r in registrations) {
    if (r.status != RegistrationStatus.registered &&
        r.status != RegistrationStatus.failed) {
      continue;
    }
    final String? taskId;
    final ReminderSpec? spec;
    if (r.id.startsWith(snoozeIdPrefix)) {
      taskId = r.id.split('|')[1];
      spec = null;
    } else {
      spec = specById[r.reminderId];
      taskId = spec?.taskId;
    }
    final task = taskId == null ? null : taskById[taskId];
    if (taskId == null || task == null) continue;
    rows.add(ReminderRowData(
      registration: r,
      taskId: taskId,
      title: task.title,
      spec: spec,
      hasDueDate: task.dueDate != null,
    ));
  }
  rows.sort((a, b) {
    final byTime = a.registration.fireAtUtcMs - b.registration.fireAtUtcMs;
    return byTime != 0
        ? byTime
        : a.registration.id.compareTo(b.registration.id);
  });
  return rows;
}

/// The pending reminders, live: re-read when a registration changes (the
/// reconciler wrote) and when any reminder, task or rule changes (a rename).
final reminderRowsProvider =
    StreamProvider.autoDispose<List<ReminderRowData>>((ref) {
  final repo = ref.watch(reminderRepositoryProvider);
  final store = ref.watch(reminderRegistrationStoreProvider);
  final out = StreamController<List<ReminderRowData>>();
  var running = false;
  var again = false;
  var closed = false;

  Future<void> refresh() async {
    if (running) {
      again = true;
      return;
    }
    running = true;
    try {
      do {
        again = false;
        final regs = await store.listAll();
        final input = await repo.loadPlanInput();
        if (closed) return;
        out.add(buildReminderRows(regs, input));
      } while (again && !closed);
    } on Object catch (error, stack) {
      if (!closed) out.addError(error, stack);
    } finally {
      running = false;
    }
  }

  final subs = <StreamSubscription<void>>[
    store.watchAll().listen((_) => unawaited(refresh())),
    repo.changes().listen((_) => unawaited(refresh())),
  ];
  ref.onDispose(() {
    closed = true;
    for (final s in subs) {
      unawaited(s.cancel());
    }
    unawaited(out.close());
  });
  return out.stream;
});

/// OS id of the test notification; far from the planner's hashed ids only by
/// being fixed, so a second press replaces the first.
const int testNotificationOsId = 0x7ffffff0;

/// How long after pressing "test" the notification arrives.
const Duration testNotificationDelay = Duration(seconds: 5);

/// Actions of the reminders screen. Methods throw only when a repository
/// write fails; the screen turns that into the standard write-failed toast.
final class ReminderListActions {
  ReminderListActions({
    required this.reminders,
    required this.registrations,
    required this.scheduler,
    required this.reconciler,
    required this.now,
  });

  final ReminderRepository reminders;
  final ReminderRegistrationStore registrations;
  final NotificationScheduler scheduler;
  final ReminderReconciler reconciler;
  final DateTime Function() now;

  /// Cancels one reminder. A reminder of a repeating task is cancelled for
  /// that day only; a snooze is cancelled with the OS and its cache row.
  Future<void> cancel(ReminderRowData row) async {
    if (row.isSnooze) {
      try {
        await scheduler.cancel(row.registration.osId);
      } on Object {
        // The cache row below still goes; a leftover OS entry is removed by
        // the next reconcile (it compares with the OS's own list).
      }
      await registrations.markStatus(
        row.registration.id,
        RegistrationStatus.cancelled,
      );
      await reconciler.reconcile();
      return;
    }
    await reconciler.dismiss(
      reminderId: row.spec!.id,
      taskId: row.taskId,
      occurrence: row.registration.occurrenceDate,
    );
  }

  Future<void> cancelAll(Iterable<ReminderRowData> rows) async {
    for (final row in List.of(rows)) {
      await cancel(row);
    }
  }

  /// Replaces [row]'s reminder with [replacement] (same id, so the row is
  /// updated in place) and re-plans.
  Future<void> change(ReminderRowData row, ReminderSpec replacement) async {
    final spec = row.spec;
    if (spec == null) return;
    final all = await reminders.listForTask(row.taskId);
    await reminders.setForTask(row.taskId, [
      for (final r in all) r.id == spec.id ? replacement : r,
    ]);
    await reconciler.reconcile();
  }

  /// Removes [row]'s reminder from its task.
  Future<void> remove(ReminderRowData row) async {
    final spec = row.spec;
    if (spec == null) return;
    final all = await reminders.listForTask(row.taskId);
    await reminders.setForTask(row.taskId, [
      for (final r in all)
        if (r.id != spec.id) r,
    ]);
    await reconciler.reconcile();
  }

  /// Runs the reconciler again (the "try again" of a failed registration).
  Future<void> retry() => reconciler.reconcile();

  /// Schedules a real notification a few seconds away. Returns false when the
  /// OS refused it (permission, platform error).
  Future<bool> sendTest({required String title, required String body}) async {
    try {
      await scheduler.scheduleOnce(
        id: testNotificationOsId,
        title: title,
        body: body,
        when: now().add(testNotificationDelay),
      );
      return true;
    } on Object {
      return false;
    }
  }
}

final reminderListActionsProvider = Provider<ReminderListActions>((ref) {
  return ReminderListActions(
    reminders: ref.watch(reminderRepositoryProvider),
    registrations: ref.watch(reminderRegistrationStoreProvider),
    scheduler: ref.watch(notificationSchedulerProvider),
    reconciler: ref.watch(reminderReconcilerProvider),
    now: ref.watch(clockProvider),
  );
});
