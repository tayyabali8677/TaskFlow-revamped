import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);

/// Every weekday from Monday 2026-03-02.
RecurrenceRule weekdayRule() =>
    RecurrenceRule(frequency: Frequency.weekdays, startDate: d('2026-03-02'));

RecurrenceSchedule schedule({
  Iterable<OccurrenceOverride> overrides = const [],
  bool autoAdvance = false,
  RecurrenceRule? rule,
}) => RecurrenceSchedule(
  rule: rule ?? weekdayRule(),
  defaultPriority: Priority.medium,
  overrides: overrides,
  autoAdvance: autoAdvance,
);

void main() {
  group('untouched occurrences', () {
    test('need no stored row', () {
      final s = schedule();
      expect(s.overrides, isEmpty);

      final occurrence = s.resolve(d('2026-03-03'));
      expect(occurrence.status, TaskStatus.pending);
      expect(occurrence.priority, Priority.medium);
      expect(occurrence.effectiveDate, d('2026-03-03'));
      expect(occurrence.isRescheduled, isFalse);
    });

    test('inherit the rule priority', () {
      final s = RecurrenceSchedule(
        rule: weekdayRule(),
        defaultPriority: Priority.veryHigh,
      );
      for (final o in s.preview(5)) {
        expect(o.priority, Priority.veryHigh);
      }
    });
  });

  group('overrides do not leak', () {
    test('changing one occurrence leaves its neighbours alone', () {
      // The whole reason exceptions are stored per occurrence. Completing
      // Tuesday must not complete every Tuesday.
      final s = schedule(
        overrides: [
          OccurrenceOverride(
            scheduledDate: d('2026-03-03'),
            status: TaskStatus.completed,
            priority: Priority.veryHigh,
          ),
        ],
      );

      expect(s.resolve(d('2026-03-03')).status, TaskStatus.completed);
      expect(s.resolve(d('2026-03-03')).priority, Priority.veryHigh);

      for (final other in ['2026-03-02', '2026-03-04', '2026-03-05']) {
        final o = s.resolve(d(other));
        expect(o.status, TaskStatus.pending, reason: other);
        expect(o.priority, Priority.medium, reason: other);
      }
    });

    test('one stored row per touched occurrence, no more', () {
      final s = schedule(
        overrides: [
          OccurrenceOverride(
            scheduledDate: d('2026-03-03'),
            status: TaskStatus.completed,
          ),
          OccurrenceOverride(
            scheduledDate: d('2026-03-05'),
            status: TaskStatus.cancelled,
          ),
        ],
      );
      expect(s.overrides.length, 2);
      expect(s.overrideFor(d('2026-03-04')), isNull);
    });
  });

  group('rescheduling', () {
    test('identity stays the scheduled date, not the new one', () {
      // Moving Tuesday to Thursday must not collide with Thursday's own
      // instance, and moving it again must update the same row.
      final s = schedule(
        overrides: [
          OccurrenceOverride(
            scheduledDate: d('2026-03-03'),
            rescheduledTo: d('2026-03-05'),
          ),
        ],
      );

      final moved = s.resolve(d('2026-03-03'));
      expect(moved.scheduledDate, d('2026-03-03'));
      expect(moved.effectiveDate, d('2026-03-05'));
      expect(moved.isRescheduled, isTrue);

      // Thursday's own occurrence is untouched and still where it belongs.
      final thursday = s.resolve(d('2026-03-05'));
      expect(thursday.scheduledDate, d('2026-03-05'));
      expect(thursday.effectiveDate, d('2026-03-05'));
      expect(thursday.isRescheduled, isFalse);
    });

    test('moving twice updates one row rather than creating two', () {
      var s = schedule();
      s = s.withOverride(
        OccurrenceOverride(
          scheduledDate: d('2026-03-03'),
          rescheduledTo: d('2026-03-05'),
        ),
      );
      s = s.withOverride(
        OccurrenceOverride(
          scheduledDate: d('2026-03-03'),
          rescheduledTo: d('2026-03-06'),
        ),
      );

      expect(s.overrides.length, 1);
      expect(s.resolve(d('2026-03-03')).effectiveDate, d('2026-03-06'));
    });

    test('an occurrence can be moved backwards', () {
      final s = schedule(
        overrides: [
          OccurrenceOverride(
            scheduledDate: d('2026-03-05'),
            rescheduledTo: d('2026-03-03'),
          ),
        ],
      );
      expect(s.resolve(d('2026-03-05')).effectiveDate, d('2026-03-03'));
    });

    test('clearing the reschedule puts it back', () {
      var s = schedule(
        overrides: [
          OccurrenceOverride(
            scheduledDate: d('2026-03-03'),
            rescheduledTo: d('2026-03-05'),
          ),
        ],
      );
      final cleared = s
          .overrideFor(d('2026-03-03'))!
          .copyWith(clearReschedule: true);
      s = s.withOverride(cleared);

      expect(s.resolve(d('2026-03-03')).effectiveDate, d('2026-03-03'));
      expect(s.resolve(d('2026-03-03')).isRescheduled, isFalse);
    });
  });

  group('calendar view', () {
    test('finds an occurrence rescheduled into the window', () {
      // "What is due in this window" is not the same question as "what did
      // the rule schedule in this window".
      final s = schedule(
        overrides: [
          OccurrenceOverride(
            scheduledDate: d('2026-03-03'),
            rescheduledTo: d('2026-03-20'),
          ),
        ],
      );

      final landing = s.occurrencesLandingBetween(
        d('2026-03-20'),
        d('2026-03-20'),
      );
      expect(
        landing.map((o) => o.scheduledDate.toString()),
        contains('2026-03-03'),
      );
    });

    test('excludes an occurrence rescheduled out of the window', () {
      final s = schedule(
        overrides: [
          OccurrenceOverride(
            scheduledDate: d('2026-03-03'),
            rescheduledTo: d('2026-04-15'),
          ),
        ],
      );

      final landing = s.occurrencesLandingBetween(
        d('2026-03-02'),
        d('2026-03-06'),
      );
      expect(
        landing.map((o) => o.scheduledDate.toString()),
        isNot(contains('2026-03-03')),
      );
      expect(landing.length, 4, reason: 'the other four weekdays remain');
    });

    test('is sorted by the date things actually land on', () {
      final s = schedule(
        overrides: [
          OccurrenceOverride(
            scheduledDate: d('2026-03-06'),
            rescheduledTo: d('2026-03-02'),
          ),
        ],
      );
      final landing = s.occurrencesLandingBetween(
        d('2026-03-02'),
        d('2026-03-06'),
      );
      final dates = landing.map((o) => o.effectiveDate).toList();
      for (var i = 1; i < dates.length; i++) {
        expect(dates[i] >= dates[i - 1], isTrue);
      }
    });

    test('an inverted window is empty', () {
      expect(
        schedule().occurrencesLandingBetween(d('2026-04-01'), d('2026-03-01')),
        isEmpty,
      );
    });
  });

  group('smart skip', () {
    final today = d('2026-03-20'); // a Friday

    test('is off by default, so missed work stays where it was', () {
      final s = schedule();
      final missed = s.resolve(d('2026-03-03'), today: today);
      expect(missed.effectiveDate, d('2026-03-03'));
      expect(missed.isAutoAdvanced, isFalse);
    });

    test('carries an open past occurrence forward to today', () {
      final s = schedule(autoAdvance: true);
      final missed = s.resolve(d('2026-03-03'), today: today);

      expect(missed.effectiveDate, today);
      expect(missed.isAutoAdvanced, isTrue);
      expect(
        missed.scheduledDate,
        d('2026-03-03'),
        reason: 'identity is unchanged by an auto-advance',
      );
    });

    test('collapses a backlog instead of stacking it up', () {
      // The old runSmartSkip advanced each missed occurrence by exactly one
      // day per run, so a backlog only cleared if the app was opened every
      // day, which is precisely when it was not. Ten missed weekdays should
      // become one thing due today, not ten.
      final s = schedule(autoAdvance: true);
      final all = s.between(d('2026-03-02'), today, today: today);
      final landingToday = all.where((o) => o.effectiveDate == today).toList();

      expect(all.length, 15, reason: 'fifteen weekdays in the window');
      expect(
        landingToday.length,
        15,
        reason: 'all open past occurrences collapse onto today',
      );
      for (final o in landingToday) {
        expect(o.effectiveDate, today);
      }
    });

    test('leaves completed work on the day it was completed', () {
      final s = schedule(
        autoAdvance: true,
        overrides: [
          OccurrenceOverride(
            scheduledDate: d('2026-03-03'),
            status: TaskStatus.completed,
          ),
        ],
      );
      final done = s.resolve(d('2026-03-03'), today: today);

      expect(done.effectiveDate, d('2026-03-03'));
      expect(done.isAutoAdvanced, isFalse);
    });

    test('leaves cancelled work alone too', () {
      final s = schedule(
        autoAdvance: true,
        overrides: [
          OccurrenceOverride(
            scheduledDate: d('2026-03-03'),
            status: TaskStatus.cancelled,
          ),
        ],
      );
      expect(s.resolve(d('2026-03-03'), today: today).isAutoAdvanced, isFalse);
    });

    test('does not touch future occurrences', () {
      final s = schedule(autoAdvance: true);
      final future = s.resolve(d('2026-03-25'), today: today);

      expect(future.effectiveDate, d('2026-03-25'));
      expect(future.isAutoAdvanced, isFalse);
    });

    test('does not touch today itself', () {
      final s = schedule(autoAdvance: true);
      final now = s.resolve(today, today: today);
      expect(now.effectiveDate, today);
      expect(now.isAutoAdvanced, isFalse);
    });

    test('needs a today to act on', () {
      // Without a reference date there is no "past", so nothing moves.
      final s = schedule(autoAdvance: true);
      expect(s.resolve(d('2026-03-03')).isAutoAdvanced, isFalse);
    });
  });

  group('overdue', () {
    final today = d('2026-03-20');

    test('lists open past occurrences', () {
      final s = schedule();
      final overdue = s.overdueAsOf(today);

      expect(overdue, isNotEmpty);
      for (final o in overdue) {
        expect(o.effectiveDate < today, isTrue);
        expect(o.isOpen, isTrue);
      }
    });

    test('excludes completed and cancelled ones', () {
      final s = schedule(
        overrides: [
          OccurrenceOverride(
            scheduledDate: d('2026-03-03'),
            status: TaskStatus.completed,
          ),
          OccurrenceOverride(
            scheduledDate: d('2026-03-04'),
            status: TaskStatus.cancelled,
          ),
        ],
      );
      final dates = s.overdueAsOf(today).map((o) => o.scheduledDate.toString());

      expect(dates, isNot(contains('2026-03-03')));
      expect(dates, isNot(contains('2026-03-04')));
      expect(dates, contains('2026-03-05'));
    });

    test('is empty when smart skip is on, because nothing is left behind', () {
      final s = schedule(autoAdvance: true);
      expect(s.overdueAsOf(today), isEmpty);
    });
  });

  group('withOverride validation', () {
    test('refuses a date the rule never produces', () {
      // 2026-03-07 is a Saturday, so a weekday rule has no such occurrence.
      // Storing one would create a phantom that no query can reach.
      final s = schedule();
      expect(
        () =>
            s.withOverride(OccurrenceOverride(scheduledDate: d('2026-03-07'))),
        throwsArgumentError,
      );
    });

    test('refuses a date before the rule starts', () {
      final s = schedule();
      expect(
        () =>
            s.withOverride(OccurrenceOverride(scheduledDate: d('2026-02-27'))),
        throwsArgumentError,
      );
    });

    test('accepts a real occurrence', () {
      final s = schedule().withOverride(
        OccurrenceOverride(
          scheduledDate: d('2026-03-04'),
          status: TaskStatus.completed,
        ),
      );
      expect(s.resolve(d('2026-03-04')).status, TaskStatus.completed);
    });

    test('withoutOverride reverts to the rule', () {
      var s = schedule().withOverride(
        OccurrenceOverride(
          scheduledDate: d('2026-03-04'),
          status: TaskStatus.completed,
          priority: Priority.veryHigh,
        ),
      );
      expect(s.overrides.length, 1);

      s = s.withoutOverride(d('2026-03-04'));
      expect(s.overrides, isEmpty);
      expect(s.resolve(d('2026-03-04')).status, TaskStatus.pending);
      expect(s.resolve(d('2026-03-04')).priority, Priority.medium);
    });

    test('removing an override that was never there is harmless', () {
      final s = schedule().withoutOverride(d('2026-03-04'));
      expect(s.overrides, isEmpty);
    });
  });

  group('immutability', () {
    test(
      'withOverride returns a new schedule and leaves the old one alone',
      () {
        final original = schedule();
        final updated = original.withOverride(
          OccurrenceOverride(
            scheduledDate: d('2026-03-04'),
            status: TaskStatus.completed,
          ),
        );

        expect(original.overrides, isEmpty);
        expect(updated.overrides.length, 1);
        expect(original.resolve(d('2026-03-04')).status, TaskStatus.pending);
      },
    );

    test('the overrides list cannot be modified in place', () {
      final s = schedule(
        overrides: [OccurrenceOverride(scheduledDate: d('2026-03-04'))],
      );
      expect(
        () =>
            s.overrides.add(OccurrenceOverride(scheduledDate: d('2026-03-05'))),
        throwsUnsupportedError,
      );
    });
  });

  group('monthly schedule with overrides', () {
    test(
      'a clamped occurrence can still be overridden by its scheduled date',
      () {
        // 28 February is what the rule produced for a 31st anchor, so that is
        // the key, even though it is not the 31st.
        final rule = RecurrenceRule(
          frequency: Frequency.monthly,
          startDate: d('2026-01-31'),
        );
        final s = RecurrenceSchedule(rule: rule, defaultPriority: Priority.low)
            .withOverride(
              OccurrenceOverride(
                scheduledDate: d('2026-02-28'),
                status: TaskStatus.completed,
              ),
            );

        expect(s.resolve(d('2026-02-28')).status, TaskStatus.completed);
        expect(
          s.resolve(d('2026-03-31')).status,
          TaskStatus.pending,
          reason: 'March is untouched',
        );
      },
    );
  });

  group('preview with overrides', () {
    test('shows stored state alongside generated dates', () {
      final s = schedule(
        overrides: [
          OccurrenceOverride(
            scheduledDate: d('2026-03-03'),
            status: TaskStatus.completed,
          ),
        ],
      );
      final preview = s.preview(3);

      expect(preview.length, 3);
      expect(preview[0].status, TaskStatus.pending);
      expect(preview[1].status, TaskStatus.completed);
      expect(preview[2].status, TaskStatus.pending);
    });
  });
}
