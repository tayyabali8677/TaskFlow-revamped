import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  final today = LocalDate(2026, 11, 1);
  final now = DateTime(2026, 11, 1, 12);
  final old = now.subtract(const Duration(days: 3));
  final fresh = now.subtract(const Duration(hours: 2));

  TaskSnapshot t({
    LocalDate? due,
    LocalDate? scheduled,
    TaskStatus status = TaskStatus.pending,
    DateTime? created,
    String? project,
    String? category,
    bool someday = false,
    bool template = false,
    bool archived = false,
  }) => TaskSnapshot(
    id: 'x',
    title: 'x',
    status: status,
    createdAt: created ?? old,
    dueDate: due,
    scheduledDate: scheduled,
    projectId: project,
    category: category,
    isSomeday: someday,
    isTemplate: template,
    isArchived: archived,
  );

  bool m(SmartView v, TaskSnapshot task) =>
      v.rule.matches(task, today: today, now: now);

  group('Today', () {
    test('open and due <= today, overdue included', () {
      expect(m(SmartView.today, t(due: today)), isTrue);
      expect(m(SmartView.today, t(due: today.addDays(-40))), isTrue);
      expect(m(SmartView.today, t(due: today.addDays(1))), isFalse);
    });
    test('undated is not Today, unless scheduled for today', () {
      expect(m(SmartView.today, t()), isFalse);
      expect(m(SmartView.today, t(scheduled: today)), isTrue);
      expect(
        m(SmartView.today, t(scheduled: today, due: today.addDays(9))),
        isTrue,
      );
      expect(m(SmartView.today, t(scheduled: today.addDays(1))), isFalse);
    });
    test('closed, template, archived, someday-flagged are excluded', () {
      expect(
        m(SmartView.today, t(due: today, status: TaskStatus.completed)),
        isFalse,
      );
      expect(
        m(SmartView.today, t(due: today, status: TaskStatus.cancelled)),
        isFalse,
      );
      expect(m(SmartView.today, t(due: today, template: true)), isFalse);
      expect(m(SmartView.today, t(due: today, archived: true)), isFalse);
      expect(m(SmartView.today, t(due: today, someday: true)), isFalse);
    });
    test('on hold but dated stays (old app behaviour)', () {
      expect(
        m(SmartView.today, t(due: today, status: TaskStatus.onHold)),
        isTrue,
      );
    });
  });

  group('Upcoming (today, +30d]', () {
    test('boundaries', () {
      expect(m(SmartView.upcoming, t(due: today)), isFalse);
      expect(m(SmartView.upcoming, t(due: today.addDays(1))), isTrue);
      expect(m(SmartView.upcoming, t(due: today.addDays(30))), isTrue);
      expect(m(SmartView.upcoming, t(due: today.addDays(31))), isFalse);
      expect(m(SmartView.upcoming, t()), isFalse);
    });
  });

  group('Anytime (+30d, +365d] plus undated non-inbox', () {
    test('boundaries', () {
      expect(m(SmartView.anytime, t(due: today.addDays(30))), isFalse);
      expect(m(SmartView.anytime, t(due: today.addDays(31))), isTrue);
      expect(m(SmartView.anytime, t(due: today.addDays(365))), isTrue);
      expect(m(SmartView.anytime, t(due: today.addDays(366))), isFalse);
    });
    test(
      'undated with project or category is Anytime, bare undated is Inbox',
      () {
        expect(m(SmartView.anytime, t(project: 'p')), isTrue);
        expect(m(SmartView.anytime, t(category: 'work')), isTrue);
        expect(m(SmartView.anytime, t()), isFalse);
        expect(m(SmartView.anytime, t(project: 'p', someday: true)), isFalse);
      },
    );
  });

  group('Someday', () {
    test('flag, on hold, or due beyond a year', () {
      expect(m(SmartView.someday, t(someday: true)), isTrue);
      expect(m(SmartView.someday, t(status: TaskStatus.onHold)), isTrue);
      expect(m(SmartView.someday, t(due: today.addDays(366))), isTrue);
      expect(m(SmartView.someday, t(due: today.addDays(365))), isFalse);
      expect(m(SmartView.someday, t()), isFalse);
      expect(m(SmartView.someday, t(due: today)), isFalse);
    });
    test('closed someday is excluded', () {
      expect(
        m(SmartView.someday, t(someday: true, status: TaskStatus.completed)),
        isFalse,
      );
    });
  });

  group('Inbox', () {
    test('no category, no project, undated: in', () {
      expect(m(SmartView.inbox, t()), isTrue);
    });
    test('dated: only while created < 24h ago', () {
      expect(m(SmartView.inbox, t(due: today, created: fresh)), isTrue);
      expect(m(SmartView.inbox, t(due: today, created: old)), isFalse);
      expect(
        m(
          SmartView.inbox,
          t(due: today, created: now.subtract(const Duration(hours: 24))),
        ),
        isFalse,
      );
      expect(
        m(
          SmartView.inbox,
          t(
            due: today,
            created: now.subtract(const Duration(hours: 23, minutes: 59)),
          ),
        ),
        isTrue,
      );
    });
    test('triage removes it', () {
      expect(m(SmartView.inbox, t(project: 'p')), isFalse);
      expect(m(SmartView.inbox, t(category: 'work')), isFalse);
      expect(m(SmartView.inbox, t(category: '  ')), isTrue);
      expect(m(SmartView.inbox, t(someday: true)), isFalse);
      expect(m(SmartView.inbox, t(status: TaskStatus.onHold)), isFalse);
      expect(m(SmartView.inbox, t(status: TaskStatus.completed)), isFalse);
      expect(m(SmartView.inbox, t(template: true)), isFalse);
    });
  });

  group('All', () {
    test('every open non-archived non-template task', () {
      expect(m(SmartView.all, t()), isTrue);
      expect(m(SmartView.all, t(someday: true)), isTrue);
      expect(m(SmartView.all, t(due: today.addDays(900))), isTrue);
      expect(m(SmartView.all, t(archived: true)), isFalse);
      expect(m(SmartView.all, t(template: true)), isFalse);
      expect(m(SmartView.all, t(status: TaskStatus.cancelled)), isFalse);
    });
  });

  test('leap-day window uses calendar days', () {
    final eve = LocalDate(2028, 2, 28);
    final rule = SmartView.upcoming.rule;
    bool at(LocalDate d) => rule.matches(
      t(due: d),
      today: eve,
      now: now,
    );
    expect(
      [
        at(LocalDate(2028, 2, 29)),
        at(LocalDate(2028, 3, 29)),
        at(LocalDate(2028, 3, 30)),
      ],
      [true, true, false],
    );
  });

  test('fromDb round-trips and rejects unknown', () {
    for (final v in SmartView.values) {
      expect(SmartView.fromDb(v.dbValue), v);
    }
    expect(() => SmartView.fromDb('nope'), throwsArgumentError);
    expect(SmartView.today.rule.hasDueWindow, isTrue);
    expect(SmartView.all.rule.matchesEveryOpenTask, isTrue);
  });
}
