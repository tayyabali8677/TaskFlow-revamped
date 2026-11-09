import 'package:tf_domain/tf_domain.dart';
import 'package:test/test.dart';

void main() {
  final today = LocalDate(2026, 11, 1);
  const rule = EisenhowerRule.standard;

  group('quadrantOf', () {
    // priority x due -> quadrant, with the standard rule (important: high or
    // above; urgent: due within 2 days, overdue included).
    final cases = <(Priority, int?, Quadrant)>[
      (Priority.veryHigh, 0, Quadrant.doNow),
      (Priority.high, 2, Quadrant.doNow),
      (Priority.high, 3, Quadrant.schedule),
      (Priority.high, null, Quadrant.schedule),
      (Priority.high, -5, Quadrant.doNow),
      (Priority.medium, 1, Quadrant.delegate),
      (Priority.medium, -1, Quadrant.delegate),
      (Priority.medium, 10, Quadrant.eliminate),
      (Priority.low, null, Quadrant.eliminate),
      (Priority.veryLow, 0, Quadrant.delegate),
    ];
    for (final (p, d, q) in cases) {
      test('${p.name} due ${d ?? 'never'} is ${q.name}', () {
        expect(
          rule.quadrantOf(
            priority: p,
            due: d == null ? null : today.addDays(d),
            today: today,
          ),
          q,
        );
      });
    }

    test('the thresholds are tunable', () {
      const strict = EisenhowerRule(
        importantAtOrAbove: Priority.veryHigh,
        urgentWithinDays: 0,
      );
      expect(
        strict.quadrantOf(priority: Priority.high, due: today, today: today),
        Quadrant.delegate,
      );
      const loose = EisenhowerRule(
        importantAtOrAbove: Priority.medium,
        urgentWithinDays: 7,
      );
      expect(
        loose.quadrantOf(
            priority: Priority.medium, due: today.addDays(7), today: today),
        Quadrant.doNow,
      );
    });
  });

  group('editFor', () {
    QuadrantEdit edit(Quadrant q, Priority p, int? d) => rule.editFor(
          q,
          priority: p,
          due: d == null ? null : today.addDays(d),
          today: today,
        );

    test('a task already there needs no edit', () {
      expect(edit(Quadrant.doNow, Priority.high, 0).isEmpty, isTrue);
      expect(edit(Quadrant.eliminate, Priority.low, null).isEmpty, isTrue);
    });

    test('to important raises the priority to the threshold only', () {
      expect(edit(Quadrant.schedule, Priority.low, null),
          const QuadrantEdit(priority: Priority.high));
      expect(edit(Quadrant.schedule, Priority.veryHigh, null).isEmpty, isTrue);
    });

    test('to not important drops just below the threshold', () {
      expect(edit(Quadrant.eliminate, Priority.veryHigh, null),
          const QuadrantEdit(priority: Priority.medium));
      expect(edit(Quadrant.delegate, Priority.high, 0),
          const QuadrantEdit(priority: Priority.medium));
    });

    test('to urgent sets the due date to today, leaving a sooner one alone',
        () {
      expect(edit(Quadrant.delegate, Priority.medium, null),
          QuadrantEdit(dueDate: today));
      expect(edit(Quadrant.delegate, Priority.medium, 9),
          QuadrantEdit(dueDate: today));
      expect(edit(Quadrant.delegate, Priority.medium, -3).isEmpty, isTrue);
    });

    test('to not urgent postpones to the first day outside the window', () {
      expect(edit(Quadrant.schedule, Priority.high, 0),
          QuadrantEdit(dueDate: today.addDays(3)));
      expect(edit(Quadrant.schedule, Priority.high, null).isEmpty, isTrue);
    });

    test('both fields can change in one move', () {
      expect(edit(Quadrant.doNow, Priority.low, null),
          QuadrantEdit(priority: Priority.high, dueDate: today));
      expect(edit(Quadrant.eliminate, Priority.veryHigh, 1),
          QuadrantEdit(priority: Priority.medium, dueDate: today.addDays(3)));
    });

    test('every move lands in the quadrant asked for', () {
      for (final p in Priority.values) {
        for (final d in [null, -4, 0, 2, 3, 30]) {
          for (final target in Quadrant.values) {
            final e = edit(target, p, d);
            final landed = rule.quadrantOf(
              priority: e.priority ?? p,
              due: e.dueDate ?? (d == null ? null : today.addDays(d)),
              today: today,
            );
            expect(landed, target, reason: '${p.name} $d -> ${target.name}');
          }
        }
      }
    });

    test('month and year ends are plain dates', () {
      final eoy = LocalDate(2026, 12, 31);
      final e = rule.editFor(Quadrant.schedule,
          priority: Priority.high, due: eoy, today: eoy);
      expect(e.dueDate, LocalDate(2027, 1, 3));
    });
  });
}
