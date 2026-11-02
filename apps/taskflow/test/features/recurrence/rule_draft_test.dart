/// Validation and notes of the rule form, and that the preview equals what the
/// domain produces for a table of rules.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/recurrence/rule_draft.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  final start = LocalDate(2026, 11, 2);
  RuleDraft draft({
    Frequency frequency = Frequency.weekly,
    LocalDate? startDate,
    String interval = '1',
    RuleEndKind endKind = RuleEndKind.never,
    LocalDate? endDate,
    String count = '5',
    String title = 'Task',
  }) =>
      RuleDraft(
        frequency: frequency,
        startDate: startDate ?? start,
        interval: interval,
        endKind: endKind,
        endDate: endDate,
        count: count,
        title: title,
      );

  group('validation', () {
    test('a plain weekly draft is valid', () {
      final check = checkDraft(draft());
      expect(check.isValid, isTrue);
      expect(check.rule!.frequency, Frequency.weekly);
    });

    test('custom needs an interval of at least 1', () {
      for (final bad in ['0', '-2', '', 'x', '1.5']) {
        final c = checkDraft(draft(frequency: Frequency.custom, interval: bad));
        expect(c.problems[RuleField.interval], RuleProblem.intervalInvalid,
            reason: bad);
        expect(c.isValid, isFalse);
      }
      expect(
        checkDraft(draft(frequency: Frequency.custom, interval: '3'))
            .rule!
            .interval,
        3,
      );
      expect(
        checkDraft(draft(frequency: Frequency.custom, interval: '99999'))
            .problems[RuleField.interval],
        RuleProblem.intervalTooLarge,
      );
    });

    test('the interval is ignored unless the frequency is custom', () {
      expect(checkDraft(draft(interval: '0')).isValid, isTrue);
    });

    test('an end date must exist and not precede the start', () {
      expect(
        checkDraft(draft(endKind: RuleEndKind.onDate))
            .problems[RuleField.endDate],
        RuleProblem.endDateMissing,
      );
      expect(
        checkDraft(draft(
          endKind: RuleEndKind.onDate,
          endDate: start.addDays(-1),
        )).problems[RuleField.endDate],
        RuleProblem.endBeforeStart,
      );
      expect(
        checkDraft(draft(endKind: RuleEndKind.onDate, endDate: start)).isValid,
        isTrue,
        reason: 'ending on the start day is a one-off, allowed',
      );
    });

    test('a count must be at least 1', () {
      for (final bad in ['0', '-1', '', 'many']) {
        expect(
          checkDraft(draft(endKind: RuleEndKind.afterCount, count: bad))
              .problems[RuleField.count],
          RuleProblem.countInvalid,
          reason: bad,
        );
      }
      expect(
        checkDraft(draft(endKind: RuleEndKind.afterCount, count: '20000'))
            .problems[RuleField.count],
        RuleProblem.countTooLarge,
      );
    });

    test('a hidden end value does not block saving', () {
      // Switched back to "never": the stale count is irrelevant.
      expect(checkDraft(draft(count: 'garbage')).isValid, isTrue);
    });

    test('a new series needs a title; every problem is reported at once', () {
      final c = checkDraft(
        draft(
          title: '  ',
          frequency: Frequency.custom,
          interval: '0',
          endKind: RuleEndKind.afterCount,
          count: '0',
        ),
        needsTitle: true,
      );
      expect(c.problems.keys, {
        RuleField.title,
        RuleField.interval,
        RuleField.count,
      });
    });
  });

  group('notes', () {
    test('monthly on the 31st explains short months, with an example', () {
      final rule = RecurrenceRule(
        frequency: Frequency.monthly,
        startDate: LocalDate(2026, 1, 31),
      );
      expect(notesFor(rule, LocalDate(2026, 1, 1)),
          contains(RuleNote.shortMonthClamp));
      expect(
        clampExample(rule, rule.preview(5)),
        LocalDate(2026, 2, 28),
      );
    });

    test('monthly on the 29th, 30th and (leap) Feb 29 all explain it', () {
      for (final d in [
        LocalDate(2026, 3, 29),
        LocalDate(2026, 3, 30),
        LocalDate(2028, 2, 29),
      ]) {
        final rule = RecurrenceRule(frequency: Frequency.monthly, startDate: d);
        expect(notesFor(rule, d), contains(RuleNote.shortMonthClamp),
            reason: '$d');
      }
    });

    test('monthly on the 28th or earlier has no clamp note', () {
      final rule = RecurrenceRule(
        frequency: Frequency.monthly,
        startDate: LocalDate(2026, 3, 28),
      );
      expect(notesFor(rule, LocalDate(2026, 3, 1)),
          isNot(contains(RuleNote.shortMonthClamp)));
      expect(clampExample(rule, rule.preview(14)), isNull);
    });

    test('last day of month, weekday from a weekend, never ends, ended', () {
      expect(
        notesFor(
          RecurrenceRule(
            frequency: Frequency.lastDayOfMonth,
            startDate: start,
          ),
          start,
        ),
        containsAll([RuleNote.lastDay, RuleNote.neverEnds]),
      );
      // 2026-11-07 is a Saturday.
      expect(
        notesFor(
          RecurrenceRule(
            frequency: Frequency.weekdays,
            startDate: LocalDate(2026, 11, 7),
          ),
          start,
        ),
        contains(RuleNote.weekdayStartsLater),
      );
      expect(
        notesFor(
          RecurrenceRule(
            frequency: Frequency.daily,
            startDate: LocalDate(2026, 1, 1),
            end: RecurrenceEnd.afterOccurrences(3),
          ),
          start,
        ),
        contains(RuleNote.alreadyEnded),
      );
    });
  });

  group('preview equals the domain', () {
    final cases = <String, RecurrenceRule>{
      'monthly 31st': RecurrenceRule(
        frequency: Frequency.monthly,
        startDate: LocalDate(2026, 1, 31),
      ),
      'leap day': RecurrenceRule(
        frequency: Frequency.monthly,
        startDate: LocalDate(2028, 2, 29),
      ),
      'biweekly': RecurrenceRule(
        frequency: Frequency.biweekly,
        startDate: LocalDate(2026, 11, 2),
      ),
      'end after 3': RecurrenceRule(
        frequency: Frequency.daily,
        startDate: LocalDate(2026, 11, 2),
        end: RecurrenceEnd.afterOccurrences(3),
      ),
      'end on date': RecurrenceRule(
        frequency: Frequency.weekly,
        startDate: LocalDate(2026, 11, 2),
        end: RecurrenceEnd.onDate(LocalDate(2026, 12, 1)),
      ),
      'custom 10 days': RecurrenceRule(
        frequency: Frequency.custom,
        interval: 10,
        startDate: LocalDate(2026, 11, 2),
      ),
    };
    for (final e in cases.entries) {
      test('${e.key}: draft round trip and preview agree with between()', () {
        final rule = e.value;
        final back = checkDraft(RuleDraft.of(rule)).rule;
        expect(back, rule);
        final shown = rule.preview(10);
        final all = rule.between(
          rule.startDate,
          rule.startDate.addDays(900),
        );
        expect(shown, all.take(10).toList());
      });
    }
  });
}
