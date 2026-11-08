import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  // Floating local clock: 2026-11-01 10:00.
  final now = DateTime(2026, 11, 1, 10);

  TaskSnapshot task(
    String id, {
    LocalDate? due,
    int? time,
    TaskStatus status = TaskStatus.pending,
    bool someday = false,
    bool template = false,
    String title = 'Pay rent',
  }) => TaskSnapshot(
    id: id,
    title: title,
    status: status,
    createdAt: DateTime(2026),
    dueDate: due,
    dueTimeMinute: time,
    isSomeday: someday,
    isTemplate: template,
  );

  ReminderSpec atDue(String id, String taskId) =>
      ReminderSpec(id: id, taskId: taskId, mode: ReminderMode.atDue);
  ReminderSpec before(String id, String taskId, int minutes) => ReminderSpec(
    id: id,
    taskId: taskId,
    mode: ReminderMode.beforeDue,
    offsetMinutes: minutes,
  );

  List<PlannedNotification> plan(
    List<ReminderSpec> reminders,
    List<TaskSnapshot> tasks, {
    List<RecurrenceBinding> rules = const [],
    Map<String, List<OccurrenceOverride>> overrides = const {},
    DateTime? at,
    Duration horizon = const Duration(days: 14),
    int cap = 100,
    QuietHours? quiet,
  }) => ReminderPlanner.plan(
    reminders: reminders,
    tasks: tasks,
    rules: rules,
    overrides: overrides,
    now: at ?? now,
    horizon: horizon,
    cap: cap,
    quietHours: quiet,
  );

  group('one-off tasks', () {
    test('at_due uses the due time; local and utc agree', () {
      final out = plan(
        [atDue('r', 't')],
        [task('t', due: LocalDate(2026, 11, 2), time: 570)],
      );
      expect(out.single.fireAtLocal.toString(), '2026-11-02 09:30');
      expect(out.single.fireAtUtc, DateTime(2026, 11, 2, 9, 30).toUtc());
      expect(out.single.fireAtUtc.isUtc, isTrue);
      expect(out.single.taskId, 't');
      expect(out.single.title, 'Pay rent');
      expect(out.single.occurrenceDate, isNull);
      expect(out.single.reminderId, 'r');
    });

    test('date-only task falls back to 09:00', () {
      final out = plan(
        [atDue('r', 't')],
        [task('t', due: LocalDate(2026, 11, 2))],
      );
      expect(out.single.fireAtLocal.minute, 540);
    });

    test('before_due offset crossing midnight', () {
      final out = plan(
        [before('r', 't', 30)],
        [task('t', due: LocalDate(2026, 11, 2), time: 10)],
      );
      expect(out.single.fireAtLocal.toString(), '2026-11-01 23:40');
    });

    test('before_due across month end and leap day', () {
      final out = plan(
        [before('r', 't', 1440 + 60)],
        [task('t', due: LocalDate(2028, 3, 1), time: 30)],
        at: DateTime(2028, 2, 27, 10),
      );
      expect(out.single.fireAtLocal.toString(), '2028-02-28 23:30');
      final eom = plan(
        [before('r', 't', 600)],
        [task('t', due: LocalDate(2026, 12, 1), time: 60)],
        at: DateTime(2026, 11, 29, 10),
        horizon: const Duration(days: 30),
      );
      expect(eom.single.fireAtLocal.toString(), '2026-11-30 15:00');
    });

    test('absolute fires at its own moment, even without a due date', () {
      final r = ReminderSpec(
        id: 'a',
        taskId: 't',
        mode: ReminderMode.absolute,
        remindDate: LocalDate(2026, 11, 3),
        remindMinute: 480,
      );
      final out = plan([r], [task('t')]);
      expect(out.single.fireAtLocal.toString(), '2026-11-03 08:00');
    });

    test('skips past, closed, parked, undated, dismissed, unknown', () {
      final tasks = [
        task('past', due: LocalDate(2026, 11, 1), time: 600), // == now
        task('old', due: LocalDate(2026, 10, 1)),
        task('done', due: LocalDate(2026, 11, 5), status: TaskStatus.completed),
        task(
          'cancel',
          due: LocalDate(2026, 11, 5),
          status: TaskStatus.cancelled,
        ),
        task('some', due: LocalDate(2026, 11, 5), someday: true),
        task('hold', due: LocalDate(2026, 11, 5), status: TaskStatus.onHold),
        task('undated'),
        task('tpl', due: LocalDate(2026, 11, 5), template: true),
        task('ok', due: LocalDate(2026, 11, 5)),
      ];
      final reminders = [
        for (final t in tasks) atDue('r-${t.id}', t.id),
        atDue('r-missing', 'nope'),
        ReminderSpec(
          id: 'r-dis',
          taskId: 'ok',
          mode: ReminderMode.atDue,
          dismissedAt: 1,
        ),
      ];
      final out = plan(reminders, tasks);
      expect(out.map((n) => n.reminderId), ['r-ok']);
    });

    test('a reminder one minute after now is kept; beyond horizon is not', () {
      final t1 = task('a', due: LocalDate(2026, 11, 1), time: 601);
      final edge = task('b', due: LocalDate(2026, 11, 15), time: 600);
      final over = task('c', due: LocalDate(2026, 11, 15), time: 601);
      final out = plan(
        [atDue('ra', 'a'), atDue('rb', 'b'), atDue('rc', 'c')],
        [t1, edge, over],
      );
      expect(out.map((n) => n.reminderId), ['ra', 'rb']);
    });

    test('cap keeps the earliest', () {
      final tasks = [
        for (var i = 0; i < 10; i++)
          task('t$i', due: LocalDate(2026, 11, 2).addDays(i)),
      ];
      final out = plan(
        [for (final t in tasks) atDue('r${t.id}', t.id)],
        tasks,
        cap: 3,
      );
      expect(out.map((n) => n.taskId), ['t0', 't1', 't2']);
    });
  });

  group('quiet hours', () {
    const overnight = const QuietHours(startMinute: 22 * 60, endMinute: 7 * 60);

    test('late evening shifts to next morning', () {
      final out = plan(
        [atDue('r', 't')],
        [task('t', due: LocalDate(2026, 11, 2), time: 23 * 60 + 30)],
        quiet: overnight,
      );
      expect(out.single.fireAtLocal.toString(), '2026-11-03 07:00');
    });

    test('early morning shifts to the same morning', () {
      final out = plan(
        [atDue('r', 't')],
        [task('t', due: LocalDate(2026, 11, 2), time: 3 * 60)],
        quiet: overnight,
      );
      expect(out.single.fireAtLocal.toString(), '2026-11-02 07:00');
    });

    test('outside the window is untouched; boundaries', () {
      expect(overnight.contains(7 * 60), isFalse);
      expect(overnight.contains(22 * 60), isTrue);
      expect(overnight.contains(0), isTrue);
      expect(overnight.contains(12 * 60), isFalse);
      expect(overnight.wrapsMidnight, isTrue);
    });

    test('daytime window and empty window', () {
      const lunch = QuietHours(startMinute: 720, endMinute: 780);
      expect(lunch.shift(LocalMoment(LocalDate(2026, 1, 1), 750)).minute, 780);
      expect(lunch.shift(LocalMoment(LocalDate(2026, 1, 1), 780)).minute, 780);
      const none = QuietHours(startMinute: 0, endMinute: 0);
      expect(none.isEmpty, isTrue);
      expect(none.contains(0), isFalse);
    });

    test('a shifted reminder that lands past the horizon is dropped', () {
      final out = plan(
        [atDue('r', 't')],
        [task('t', due: LocalDate(2026, 11, 15), time: 9 * 60 + 59)],
        quiet: const QuietHours(startMinute: 9 * 60, endMinute: 12 * 60),
      );
      expect(out, isEmpty);
    });
  });

  group('recurring', () {
    final daily = RecurrenceBinding(
      taskId: 'tpl',
      rule: RecurrenceRule(
        frequency: Frequency.daily,
        startDate: LocalDate(2026, 11, 1),
      ),
    );
    final tpl = task('tpl', template: true, time: 540, title: 'Stretch');

    test('one notification per open occurrence inside the horizon', () {
      final out = plan([atDue('r', 'tpl')], [tpl], rules: [daily]);
      // 11-01 09:00 is past; 11-02 .. 11-15 09:00 are within 14 days.
      expect(out.length, 14);
      expect(out.first.occurrenceDate, LocalDate(2026, 11, 2));
      expect(out.last.occurrenceDate, LocalDate(2026, 11, 15));
      expect(out.first.title, 'Stretch');
      expect(out.map((n) => n.id).toSet().length, 14);
    });

    test(
      'completed and skipped occurrences are not planned; reschedules move',
      () {
        final out = plan(
          [atDue('r', 'tpl')],
          [tpl],
          rules: [daily],
          overrides: {
            'tpl': [
              OccurrenceOverride(
                scheduledDate: LocalDate(2026, 11, 3),
                status: TaskStatus.completed,
              ),
              OccurrenceOverride(
                scheduledDate: LocalDate(2026, 11, 4),
                status: TaskStatus.cancelled,
              ),
              OccurrenceOverride(
                scheduledDate: LocalDate(2026, 11, 5),
                rescheduledTo: LocalDate(2026, 11, 20),
              ),
            ],
          },
        );
        final dates = out.map((n) => n.occurrenceDate.toString()).toList();
        expect(dates, isNot(contains('2026-11-03')));
        expect(dates, isNot(contains('2026-11-04')));
        // The 5th now lands on the 20th: outside the 14-day horizon.
        expect(dates, isNot(contains('2026-11-05')));
        expect(out.length, 11);
      },
    );

    test('completing occurrence N makes N+1 the next one', () {
      final first = plan(
        [atDue('r', 'tpl')],
        [tpl],
        rules: [daily],
        at: DateTime(2026, 11, 1, 8),
      );
      expect(first.first.occurrenceDate, LocalDate(2026, 11, 1));
      final after = plan(
        [atDue('r', 'tpl')],
        [tpl],
        rules: [daily],
        at: DateTime(2026, 11, 1, 8),
        overrides: {
          'tpl': [
            OccurrenceOverride(
              scheduledDate: LocalDate(2026, 11, 1),
              status: TaskStatus.completed,
            ),
          ],
        },
      );
      expect(after.first.occurrenceDate, LocalDate(2026, 11, 2));
    });

    test('paused rule and template without rule plan nothing', () {
      final paused = RecurrenceBinding(
        taskId: 'tpl',
        rule: daily.rule,
        paused: true,
      );
      expect(plan([atDue('r', 'tpl')], [tpl], rules: [paused]), isEmpty);
      expect(plan([atDue('r', 'tpl')], [tpl]), isEmpty);
    });

    test('offset larger than a day pulls in later occurrences', () {
      final weekly = RecurrenceBinding(
        taskId: 'tpl',
        rule: RecurrenceRule(
          frequency: Frequency.weekly,
          startDate: LocalDate(2026, 11, 22),
        ),
      );
      final out = plan([before('r', 'tpl', 2 * 1440)], [tpl], rules: [weekly]);
      // Occurrence 11-22 09:00 fires 11-20 09:00: outside 14 days of 11-01.
      expect(out, isEmpty);
      final wide = plan(
        [before('r', 'tpl', 2 * 1440)],
        [tpl],
        rules: [weekly],
        horizon: const Duration(days: 21),
      );
      expect(wide.single.fireAtLocal.toString(), '2026-11-20 09:00');
      expect(wide.single.occurrenceDate, LocalDate(2026, 11, 22));
    });

    test('offset crossing midnight on a recurring task', () {
      final early = task('tpl', template: true, time: 15);
      final out = plan(
        [before('r', 'tpl', 30)],
        [early],
        rules: [daily],
        horizon: const Duration(days: 2),
      );
      expect(out.first.fireAtLocal.toString(), '2026-11-01 23:45');
      expect(out.first.occurrenceDate, LocalDate(2026, 11, 2));
    });

    test('monthly rule anchored on the 31st plans 28 Feb', () {
      final monthly = RecurrenceBinding(
        taskId: 'tpl',
        rule: RecurrenceRule(
          frequency: Frequency.monthly,
          startDate: LocalDate(2026, 1, 31),
        ),
      );
      final out = plan(
        [atDue('r', 'tpl')],
        [tpl],
        rules: [monthly],
        at: DateTime(2026, 2, 20, 10),
      );
      expect(out.single.occurrenceDate, LocalDate(2026, 2, 28));
      expect(out.single.fireAtLocal.toString(), '2026-02-28 09:00');
    });

    test('absolute reminder on a template fires once', () {
      final r = ReminderSpec(
        id: 'a',
        taskId: 'tpl',
        mode: ReminderMode.absolute,
        remindDate: LocalDate(2026, 11, 4),
        remindMinute: 600,
      );
      final out = plan([r], [tpl], rules: [daily]);
      expect(out.single.fireAtLocal.toString(), '2026-11-04 10:00');
      expect(out.single.occurrenceDate, isNull);
    });
  });

  group('determinism', () {
    test('re-planning is idempotent and ids ignore due-date edits', () {
      final tasks = [task('t', due: LocalDate(2026, 11, 2), time: 600)];
      final a = plan([atDue('r', 't')], tasks);
      final b = plan([atDue('r', 't')], tasks);
      expect(a, b);
      expect(a.single.hashCode, b.single.hashCode);
      final moved = plan(
        [atDue('r', 't')],
        [task('t', due: LocalDate(2026, 11, 9), time: 600)],
      );
      expect(moved.single.id, a.single.id);
      expect(moved.single.fireAtLocal == a.single.fireAtLocal, isFalse);
      expect(a.single.toString(), contains('r'));
    });

    test('ids are positive 31-bit and differ by occurrence date', () {
      final one = ReminderPlanner.notificationId('r', LocalDate(2026, 11, 2));
      final two = ReminderPlanner.notificationId('r', LocalDate(2026, 11, 3));
      expect(one, isNot(two));
      expect(one, inInclusiveRange(0, 0x7fffffff));
      expect(
        ReminderPlanner.notificationId('r', null),
        ReminderPlanner.notificationId('r', null),
      );
    });

    test('colliding hashes are separated deterministically', () {
      // Birthday search for two reminder ids sharing a 31-bit hash.
      final seen = <int, String>{};
      String? a;
      String? b;
      final rng = Random(3);
      for (var i = 0; i < 600000 && a == null; i++) {
        final id = rng.nextInt(1 << 32).toRadixString(36) + i.toString();
        final h = ReminderPlanner.notificationId(id, null);
        final prior = seen[h];
        if (prior != null) {
          a = prior;
          b = id;
        } else {
          seen[h] = id;
        }
      }
      expect(a, isNotNull, reason: 'no collision found to exercise the path');
      final tasks = [
        task('x', due: LocalDate(2026, 11, 2)),
        task('y', due: LocalDate(2026, 11, 3)),
      ];
      final out = plan([atDue(a!, 'x'), atDue(b!, 'y')], tasks);
      expect(out.length, 2);
      expect(out[0].id, isNot(out[1].id));
      expect(plan([atDue(a, 'x'), atDue(b, 'y')], tasks), out);
    });
  });

  group('value types', () {
    test('ReminderMode.fromDb', () {
      for (final m in ReminderMode.values) {
        expect(ReminderMode.fromDb(m.dbValue), m);
      }
      expect(() => ReminderMode.fromDb('x'), throwsArgumentError);
    });
    test('ReminderSpec validates', () {
      expect(
        () => ReminderSpec(
          id: 'r',
          taskId: 't',
          mode: ReminderMode.beforeDue,
          offsetMinutes: -1,
        ),
        throwsArgumentError,
      );
      expect(
        () => ReminderSpec(id: 'r', taskId: 't', mode: ReminderMode.absolute),
        throwsArgumentError,
      );
    });
  });
}
