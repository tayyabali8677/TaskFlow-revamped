/// Pure reminder planning.
///
/// Given reminders, tasks, recurrence rules and overrides, produces the list
/// of notifications that should be registered with the OS right now. The
/// platform layer diffs this against what is registered; because the output
/// is a pure function of its inputs and ids are stable, planning twice gives
/// the same list and the diff is empty.
///
/// Rules:
///  * Fire times are floating wall-clock ([LocalMoment]); [PlannedNotification.fireAtUtc]
///    is that moment on the device zone.
///  * A task without a due time uses [defaultTimeMinute] (09:00) as its base.
///  * Skipped: moments not after `now`, beyond the horizon, closed or skipped
///    occurrences, someday and on-hold tasks, paused rules, template tasks
///    without a rule, dismissed reminders, tasks that do not exist.
///  * Quiet hours push a fire time to the end of the quiet window. This can
///    bring back a reminder whose own time fell inside the window and would
///    otherwise have been past: intended, it fires when quiet hours end.
///  * Gap/overlap times follow the [ZoneResolver] rule (next valid minute /
///    first occurrence); `fireAtLocal` is the resolved time.
///  * The earliest [cap] notifications survive.
library;

import '../tasks/task_snapshot.dart';
import '../value_objects/local_date.dart';
import '../value_objects/local_moment.dart';
import '../value_objects/zone_resolver.dart';
import '../recurrence/occurrence_projector.dart';
import '../recurrence/recurrence_schedule.dart';

enum ReminderMode {
  atDue('at_due'),
  beforeDue('before_due'),
  absolute('absolute');

  const ReminderMode(this.dbValue);

  final String dbValue;

  static ReminderMode fromDb(String value) => values.firstWhere(
    (m) => m.dbValue == value,
    orElse: () =>
        throw ArgumentError.value(value, 'value', 'unknown reminder mode'),
  );
}

/// A reminder attached to a task.
final class ReminderSpec {
  ReminderSpec({
    required this.id,
    required this.taskId,
    required this.mode,
    this.offsetMinutes,
    this.remindDate,
    this.remindMinute,
    this.dismissedAt,
  }) {
    if (mode == ReminderMode.beforeDue &&
        (offsetMinutes == null || offsetMinutes! < 0)) {
      throw ArgumentError.value(
        offsetMinutes,
        'offsetMinutes',
        'before_due needs an offset >= 0',
      );
    }
    if (mode == ReminderMode.absolute &&
        (remindDate == null || remindMinute == null)) {
      throw ArgumentError('an absolute reminder needs remindDate and minute');
    }
  }

  final String id;
  final String taskId;
  final ReminderMode mode;

  /// Minutes before the due moment, for [ReminderMode.beforeDue].
  final int? offsetMinutes;

  /// The fixed moment, for [ReminderMode.absolute].
  final LocalDate? remindDate;
  final int? remindMinute;

  /// Epoch milliseconds when the user dismissed it, or null.
  final int? dismissedAt;

  LocalMoment? get absolute => remindDate == null || remindMinute == null
      ? null
      : LocalMoment(remindDate!, remindMinute!);
  bool get dismissed => dismissedAt != null;
}

/// A daily window in which nothing should buzz. May wrap midnight
/// (22:00 to 07:00). Start inclusive, end exclusive. An empty window
/// (start == end) disables quiet hours.
final class QuietHours {
  const QuietHours({required this.startMinute, required this.endMinute});

  final int startMinute;
  final int endMinute;

  bool get isEmpty => startMinute == endMinute;
  bool get wrapsMidnight => startMinute > endMinute;

  bool contains(int minute) => isEmpty
      ? false
      : wrapsMidnight
      ? minute >= startMinute || minute < endMinute
      : minute >= startMinute && minute < endMinute;

  /// [moment], or the end of the quiet window if it falls inside it.
  LocalMoment shift(LocalMoment moment) {
    if (!contains(moment.minute)) return moment;
    final nextDay = wrapsMidnight && moment.minute >= startMinute;
    return LocalMoment(
      nextDay ? moment.date.addDays(1) : moment.date,
      endMinute,
    );
  }
}

/// Everything the planner knows about one notification to register.
final class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.reminderId,
    required this.fireAtLocal,
    required this.fireAtUtc,
    required this.taskId,
    required this.title,
    this.occurrenceDate,
  });

  /// Stable, positive 31-bit id the OS registration uses.
  final int id;
  final String reminderId;
  final LocalMoment fireAtLocal;
  final DateTime fireAtUtc;
  final String taskId;

  /// The scheduled date of the occurrence, for recurring tasks.
  final LocalDate? occurrenceDate;
  final String title;

  @override
  bool operator ==(Object other) =>
      other is PlannedNotification &&
      other.id == id &&
      other.reminderId == reminderId &&
      other.fireAtLocal == fireAtLocal &&
      other.fireAtUtc == fireAtUtc &&
      other.taskId == taskId &&
      other.occurrenceDate == occurrenceDate &&
      other.title == title;

  @override
  int get hashCode => Object.hash(
    id,
    reminderId,
    fireAtLocal,
    fireAtUtc,
    taskId,
    occurrenceDate,
    title,
  );

  @override
  String toString() => 'PlannedNotification($id, $reminderId, $fireAtLocal)';
}

abstract final class ReminderPlanner {
  /// 09:00, the base time for tasks that have a date but no time.
  static const int defaultTimeMinute = 9 * 60;

  /// Stable id for a reminder on a given occurrence date (or `''`).
  ///
  /// FNV-1a over `reminderId|date`, masked to 31 bits so it fits an Android
  /// notification id.
  static int notificationId(String reminderId, LocalDate? date) {
    var hash = 0x811c9dc5;
    for (final unit in '$reminderId|${date ?? ''}'.codeUnits) {
      // hash * 0x01000193 split so no intermediate exceeds 2^41 (web-safe).
      final x = hash ^ unit;
      hash = (((x & 0xff) << 24) + x * 0x193) & 0xffffffff;
    }
    return hash & 0x7fffffff;
  }

  static List<PlannedNotification> plan({
    required Iterable<ReminderSpec> reminders,
    required Iterable<TaskSnapshot> tasks,
    required DateTime now,
    Iterable<RecurrenceBinding> rules = const [],
    Map<String, List<OccurrenceOverride>> overrides = const {},
    Duration horizon = const Duration(days: 14),
    int cap = 100,
    QuietHours? quietHours,
    ZoneResolver zone = platformZone,
    int defaultTimeMinute = ReminderPlanner.defaultTimeMinute,
  }) {
    // A UTC instant must be read on the device clock, not by its UTC fields.
    final nowMoment = LocalMoment.fromDateTime(now.toLocal());
    final limit = nowMoment.epochMinutes + horizon.inMinutes;
    final byId = {for (final t in tasks) t.id: t};
    final ruleByTask = {for (final r in rules) r.taskId: r};

    final candidates = <PlannedNotification>[];

    void consider(
      ReminderSpec reminder,
      TaskSnapshot task,
      LocalMoment fire,
      LocalDate? occurrence,
    ) {
      final wanted = quietHours == null ? fire : quietHours.shift(fire);
      final resolved = zone.resolve(wanted);
      final shifted = resolved.local;
      if (shifted.epochMinutes <= nowMoment.epochMinutes) return;
      if (shifted.epochMinutes > limit) return;
      candidates.add(
        PlannedNotification(
          id: notificationId(reminder.id, occurrence),
          reminderId: reminder.id,
          fireAtLocal: shifted,
          fireAtUtc: resolved.utc,
          taskId: task.id,
          occurrenceDate: occurrence,
          title: task.title,
        ),
      );
    }

    for (final reminder in reminders) {
      if (reminder.dismissed) continue;
      final task = byId[reminder.taskId];
      if (task == null || task.isParked || task.isArchived) continue;

      final rule = ruleByTask[task.id];
      if (task.isTemplate && rule == null) continue;

      if (rule != null) {
        if (rule.paused) continue;
        _recurring(
          reminder,
          task,
          rule,
          overrides[task.id] ?? const [],
          nowMoment,
          limit,
          defaultTimeMinute,
          consider,
        );
        continue;
      }
      if (task.status.isClosed) continue;

      if (reminder.mode == ReminderMode.absolute) {
        consider(reminder, task, reminder.absolute!, null);
        continue;
      }
      final due = task.dueDate;
      if (due == null) continue;
      consider(
        reminder,
        task,
        _fire(reminder, due, task.dueTimeMinute ?? defaultTimeMinute),
        null,
      );
    }

    candidates.sort((a, b) {
      final byTime = a.fireAtLocal.compareTo(b.fireAtLocal);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });

    // Resolve the (rare) 31-bit collision deterministically: later items in
    // fire order take the next free id.
    final seen = <int>{};
    final unique = <PlannedNotification>[];
    for (final n in candidates) {
      var id = n.id;
      while (!seen.add(id)) {
        id = (id + 1) & 0x7fffffff;
      }
      unique.add(
        id == n.id
            ? n
            : PlannedNotification(
                id: id,
                reminderId: n.reminderId,
                fireAtLocal: n.fireAtLocal,
                fireAtUtc: n.fireAtUtc,
                taskId: n.taskId,
                title: n.title,
                occurrenceDate: n.occurrenceDate,
              ),
      );
    }

    final capped = cap < unique.length ? unique.sublist(0, cap) : unique;
    return List.unmodifiable(capped);
  }

  static LocalMoment _fire(ReminderSpec reminder, LocalDate date, int minute) {
    final base = LocalMoment(date, minute);
    return reminder.mode == ReminderMode.beforeDue
        ? base.plusMinutes(-reminder.offsetMinutes!)
        : base;
  }

  static void _recurring(
    ReminderSpec reminder,
    TaskSnapshot template,
    RecurrenceBinding rule,
    List<OccurrenceOverride> overrides,
    LocalMoment now,
    int limit,
    int defaultTimeMinute,
    void Function(ReminderSpec, TaskSnapshot, LocalMoment, LocalDate?) consider,
  ) {
    if (reminder.mode == ReminderMode.absolute) {
      consider(reminder, template, reminder.absolute!, null);
      return;
    }
    // An occurrence's reminder can fire days before its date, so widen the
    // scan by the offset, rounded up, plus a day for midnight crossings.
    final lead = reminder.mode == ReminderMode.beforeDue
        ? (reminder.offsetMinutes! + minutesPerDay - 1) ~/ minutesPerDay
        : 0;
    final from = now.date.addDays(-1);
    final to = LocalMoment.fromEpochMinutes(limit).date.addDays(lead + 1);

    final projected = OccurrenceProjector.project(
      binding: rule,
      template: template,
      from: from,
      to: to,
      overrides: overrides,
      today: now.date,
      openOnly: true,
    );
    for (final o in projected) {
      consider(
        reminder,
        template,
        _fire(reminder, o.effectiveDate, o.dueTimeMinute ?? defaultTimeMinute),
        o.scheduledDate,
      );
    }
  }
}
