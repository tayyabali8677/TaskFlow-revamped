import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  TaskSnapshot template({int? time, int? estimate}) => TaskSnapshot(
    id: 'tpl',
    title: 'Water plants',
    status: TaskStatus.pending,
    createdAt: DateTime(2026),
    dueTimeMinute: time,
    estimateMinutes: estimate,
    isTemplate: true,
  );

  RecurrenceBinding binding(
    RecurrenceRule rule, {
    bool paused = false,
    bool auto = false,
  }) => RecurrenceBinding(
    taskId: 'tpl',
    rule: rule,
    paused: paused,
    autoAdvance: auto,
  );

  final weekly = RecurrenceRule(
    frequency: Frequency.weekly,
    startDate: LocalDate(2026, 11, 2),
  );

  List<ProjectedOccurrence> project(
    RecurrenceBinding b,
    LocalDate from,
    LocalDate to, {
    List<OccurrenceOverride> overrides = const [],
    LocalDate? today,
    bool openOnly = false,
  }) => OccurrenceProjector.project(
    binding: b,
    template: template(time: 600, estimate: 30),
    from: from,
    to: to,
    overrides: overrides,
    today: today,
    openOnly: openOnly,
  );

  test('plain projection carries the template details', () {
    final out = project(
      binding(weekly),
      LocalDate(2026, 11, 1),
      LocalDate(2026, 11, 30),
    );
    expect(out.map((o) => o.effectiveDate.toString()), [
      '2026-11-02',
      '2026-11-09',
      '2026-11-16',
      '2026-11-23',
      '2026-11-30',
    ]);
    expect(out.first.title, 'Water plants');
    expect(out.first.dueTimeMinute, 600);
    expect(out.first.estimateMinutes, 30);
    expect(out.first.taskId, 'tpl');
    expect(out.first.isOpen, isTrue);
    expect(out.first.toString(), contains('tpl'));
  });

  test('completed, skipped and rescheduled overrides', () {
    final out = project(
      binding(weekly),
      LocalDate(2026, 11, 1),
      LocalDate(2026, 11, 30),
      overrides: [
        OccurrenceOverride(
          scheduledDate: LocalDate(2026, 11, 9),
          status: TaskStatus.completed,
        ),
        OccurrenceOverride(
          scheduledDate: LocalDate(2026, 11, 16),
          status: TaskStatus.cancelled,
        ),
        OccurrenceOverride(
          scheduledDate: LocalDate(2026, 11, 23),
          rescheduledTo: LocalDate(2026, 11, 25),
        ),
      ],
    );
    expect(out.map((o) => o.effectiveDate.toString()), [
      '2026-11-02',
      '2026-11-09',
      '2026-11-16',
      '2026-11-25',
      '2026-11-30',
    ]);
    expect(out[1].isCompleted, isTrue);
    expect(out[2].isSkipped, isTrue);
    expect(out[3].scheduledDate, LocalDate(2026, 11, 23));

    final open = project(
      binding(weekly),
      LocalDate(2026, 11, 1),
      LocalDate(2026, 11, 30),
      openOnly: true,
      overrides: [
        OccurrenceOverride(
          scheduledDate: LocalDate(2026, 11, 9),
          status: TaskStatus.completed,
        ),
      ],
    );
    expect(open.length, 4);
  });

  test('an occurrence scheduled outside the window can land inside it', () {
    final out = project(
      binding(weekly),
      LocalDate(2026, 12, 1),
      LocalDate(2026, 12, 3),
      overrides: [
        OccurrenceOverride(
          scheduledDate: LocalDate(2026, 11, 23),
          rescheduledTo: LocalDate(2026, 12, 2),
        ),
      ],
    );
    expect(out.single.scheduledDate, LocalDate(2026, 11, 23));
    expect(out.single.effectiveDate, LocalDate(2026, 12, 2));
  });

  test('paused rule and empty window produce nothing', () {
    expect(
      project(
        binding(weekly, paused: true),
        LocalDate(2026, 11, 1),
        LocalDate(2026, 12, 1),
      ),
      isEmpty,
    );
    expect(
      project(binding(weekly), LocalDate(2026, 12, 1), LocalDate(2026, 11, 1)),
      isEmpty,
    );
  });

  test('stale overrides (dates the rule no longer produces) are ignored', () {
    final out = project(
      binding(weekly),
      LocalDate(2026, 11, 1),
      LocalDate(2026, 11, 10),
      overrides: [
        OccurrenceOverride(
          scheduledDate: LocalDate(2026, 11, 3),
          status: TaskStatus.completed,
        ),
      ],
    );
    expect(out.length, 2);
    expect(out.every((o) => o.isOpen), isTrue);
  });

  test('smart skip carries overdue occurrences to today', () {
    final daily = RecurrenceRule(
      frequency: Frequency.daily,
      startDate: LocalDate(2026, 11, 1),
    );
    final out = project(
      binding(daily, auto: true),
      LocalDate(2026, 11, 5),
      LocalDate(2026, 11, 5),
      today: LocalDate(2026, 11, 5),
    );
    // Missed days collapse onto today, alongside today's own occurrence.
    expect(out.length, 5);
    expect(out.where((o) => o.occurrence.isAutoAdvanced).length, 4);
  });

  test('monthly rule on the 31st clamps (Feb-31 case)', () {
    final monthly = RecurrenceRule(
      frequency: Frequency.monthly,
      startDate: LocalDate(2026, 1, 31),
    );
    final out = project(
      binding(monthly),
      LocalDate(2026, 2, 1),
      LocalDate(2026, 4, 30),
    );
    expect(out.map((o) => o.effectiveDate.toString()), [
      '2026-02-28',
      '2026-03-31',
      '2026-04-30',
    ]);
  });

  test('leap day anchor yields 28 Feb in common years', () {
    final yearly = RecurrenceRule(
      frequency: Frequency.monthly,
      startDate: LocalDate(2028, 2, 29),
    );
    final out = project(
      binding(yearly),
      LocalDate(2028, 2, 1),
      LocalDate(2028, 3, 31),
    );
    expect(out.map((o) => o.effectiveDate.toString()), [
      '2028-02-29',
      '2028-03-29',
    ]);
  });

  test('equality', () {
    final a = project(
      binding(weekly),
      LocalDate(2026, 11, 1),
      LocalDate(2026, 11, 2),
    );
    final b = project(
      binding(weekly),
      LocalDate(2026, 11, 1),
      LocalDate(2026, 11, 2),
    );
    expect(a.single, b.single);
    expect(a.single.hashCode, b.single.hashCode);
  });

  test('property: output sorted and inside the window', () {
    final rng = Random(7);
    final base = LocalDate(2026, 1, 1);
    for (var i = 0; i < 300; i++) {
      final freq = Frequency.values[rng.nextInt(Frequency.values.length)];
      final start = base.addDays(rng.nextInt(400));
      final rule = RecurrenceRule(
        frequency: freq,
        startDate: start,
        interval: 1 + rng.nextInt(5),
        end: switch (rng.nextInt(3)) {
          0 => const RecurrenceEnd.never(),
          1 => RecurrenceEnd.afterOccurrences(1 + rng.nextInt(20)),
          _ => RecurrenceEnd.onDate(start.addDays(rng.nextInt(200))),
        },
      );
      final overrides = <OccurrenceOverride>[];
      for (final d in rule.preview(6)) {
        if (rng.nextBool()) {
          overrides.add(
            OccurrenceOverride(
              scheduledDate: d,
              status: TaskStatus.values[rng.nextInt(TaskStatus.values.length)],
              rescheduledTo: rng.nextBool()
                  ? d.addDays(rng.nextInt(40) - 20)
                  : null,
            ),
          );
        }
      }
      final from = base.addDays(rng.nextInt(500));
      final to = from.addDays(rng.nextInt(60));
      final out = project(binding(rule), from, to, overrides: overrides);
      for (var j = 0; j < out.length; j++) {
        expect(out[j].effectiveDate.isBetween(from, to), isTrue);
        if (j > 0) {
          expect(out[j].effectiveDate >= out[j - 1].effectiveDate, isTrue);
        }
      }
    }
  });

  group('bounded scan window', () {
    final daily = RecurrenceRule(
      frequency: Frequency.daily,
      startDate: LocalDate(2026, 1, 1),
    );

    test('a far reschedule into the window is still found', () {
      final out = project(
        binding(daily),
        LocalDate(2026, 11, 1),
        LocalDate(2026, 11, 3),
        overrides: [
          OccurrenceOverride(
            scheduledDate: LocalDate(2026, 3, 1),
            rescheduledTo: LocalDate(2026, 11, 2),
          ),
        ],
      );
      expect(
        out.where((o) => o.scheduledDate == LocalDate(2026, 3, 1)),
        hasLength(1),
      );
      // And the day it left is no longer listed on its own date.
      final early = project(
        binding(daily),
        LocalDate(2026, 3, 1),
        LocalDate(2026, 3, 1),
        overrides: [
          OccurrenceOverride(
            scheduledDate: LocalDate(2026, 3, 1),
            rescheduledTo: LocalDate(2026, 11, 2),
          ),
        ],
      );
      expect(early, isEmpty);
    });

    test('matches the wide scan on random reschedules', () {
      final rng = Random(5);
      for (var i = 0; i < 60; i++) {
        final overrides = <OccurrenceOverride>[
          for (var k = 0; k < 6; k++)
            () {
              final d = LocalDate(2026, 1, 1).addDays(rng.nextInt(400));
              return OccurrenceOverride(
                scheduledDate: d,
                rescheduledTo: d.addDays(rng.nextInt(200) - 100),
              );
            }(),
        ];
        final from = LocalDate(2026, 1, 1).addDays(rng.nextInt(400));
        final to = from.addDays(rng.nextInt(30));
        final narrow = project(binding(daily), from, to, overrides: overrides);
        final wide = RecurrenceSchedule(
          rule: daily,
          defaultPriority: Priority.medium,
          overrides: overrides,
        ).occurrencesLandingBetween(from, to);
        expect(narrow.map((o) => o.occurrence).toSet(), wide.toSet());
      }
    });

    test('100 daily rules over a 14-day window project quickly', () {
      final sw = Stopwatch()..start();
      var n = 0;
      for (var i = 0; i < 100; i++) {
        n += project(
          binding(daily),
          LocalDate(2026, 11, 2),
          LocalDate(2026, 11, 16),
          today: LocalDate(2026, 11, 2),
        ).length;
      }
      expect(n, 1500);
      // About 20 ms measured; the bound only catches a return to the
      // year-wide scan (about 80 ms), with room for a slow box.
      expect(sw.elapsedMilliseconds, lessThan(70));
    });
  });
}
