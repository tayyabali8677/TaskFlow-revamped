import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);
List<String> iso(List<LocalDate> dates) =>
    dates.map((x) => x.toString()).toList();

void main() {
  group('daily', () {
    final rule = RecurrenceRule(
      frequency: Frequency.daily,
      startDate: d('2026-01-30'),
    );

    test('produces consecutive days across a month boundary', () {
      expect(iso(rule.between(d('2026-01-30'), d('2026-02-02'))), [
        '2026-01-30',
        '2026-01-31',
        '2026-02-01',
        '2026-02-02',
      ]);
    });

    test('indexes directly from the start date', () {
      expect(rule.occurrenceAt(0).toString(), '2026-01-30');
      expect(rule.occurrenceAt(365).toString(), '2027-01-30');
    });
  });

  group('weekdays', () {
    test('skips weekends', () {
      // 2026-01-30 is a Friday.
      final rule = RecurrenceRule(
        frequency: Frequency.weekdays,
        startDate: d('2026-01-30'),
      );
      expect(iso(rule.between(d('2026-01-30'), d('2026-02-04'))), [
        '2026-01-30',
        '2026-02-02',
        '2026-02-03',
        '2026-02-04',
      ]);
    });

    test('a rule created on a weekend starts on the Monday', () {
      final saturday = d('2026-01-31');
      expect(saturday.weekday, 6);

      final rule = RecurrenceRule(
        frequency: Frequency.weekdays,
        startDate: saturday,
      );
      expect(rule.occurrenceAt(0).toString(), '2026-02-02');
      expect(rule.occurrenceAt(0)!.weekday, 1);
    });

    test('never lands on a weekend, over a long run', () {
      final rule = RecurrenceRule(
        frequency: Frequency.weekdays,
        startDate: d('2026-01-01'),
      );
      for (var i = 0; i < 500; i++) {
        expect(
          rule.occurrenceAt(i)!.weekday,
          lessThanOrEqualTo(5),
          reason: 'index $i',
        );
      }
    });

    test('produces exactly five occurrences per week', () {
      final rule = RecurrenceRule(
        frequency: Frequency.weekdays,
        startDate: d('2026-01-05'), // a Monday
      );
      // Ten whole weeks.
      final dates = rule.between(d('2026-01-05'), d('2026-03-15'));
      expect(dates.length, 50);
    });

    test('crosses a year boundary correctly', () {
      // 2026-12-31 is a Thursday, so the run is Thu, Fri, then Mon.
      final rule = RecurrenceRule(
        frequency: Frequency.weekdays,
        startDate: d('2026-12-31'),
      );
      expect(iso(rule.between(d('2026-12-31'), d('2027-01-04'))), [
        '2026-12-31',
        '2027-01-01',
        '2027-01-04',
      ]);
    });
  });

  group('weekly and biweekly', () {
    test('weekly holds the weekday', () {
      final rule = RecurrenceRule(
        frequency: Frequency.weekly,
        startDate: d('2026-03-04'),
      );
      final dates = rule.between(d('2026-03-04'), d('2026-04-01'));
      expect(iso(dates), [
        '2026-03-04',
        '2026-03-11',
        '2026-03-18',
        '2026-03-25',
        '2026-04-01',
      ]);
      for (final date in dates) {
        expect(date.weekday, d('2026-03-04').weekday);
      }
    });

    test('biweekly steps fourteen days', () {
      final rule = RecurrenceRule(
        frequency: Frequency.biweekly,
        startDate: d('2026-03-04'),
      );
      expect(iso(rule.between(d('2026-03-04'), d('2026-04-15'))), [
        '2026-03-04',
        '2026-03-18',
        '2026-04-01',
        '2026-04-15',
      ]);
    });
  });

  group('monthly', () {
    test('clamps a short month and then returns to the anchor day', () {
      // The bug the old engine had. `setMonth(+1)` on 31 January gives
      // 3 March, and because the next step works from there the rule drifts
      // off its day permanently. Anchoring on the start date fixes it.
      final rule = RecurrenceRule(
        frequency: Frequency.monthly,
        startDate: d('2026-01-31'),
      );
      expect(iso(rule.preview(6)), [
        '2026-01-31',
        '2026-02-28', // clamped
        '2026-03-31', // back on the 31st, not 28 March
        '2026-04-30', // clamped
        '2026-05-31',
        '2026-06-30',
      ]);
    });

    test('clamps to 29 February in a leap year', () {
      final rule = RecurrenceRule(
        frequency: Frequency.monthly,
        startDate: d('2024-01-31'),
      );
      expect(iso(rule.preview(3)), ['2024-01-31', '2024-02-29', '2024-03-31']);
    });

    test('a 30th anchor also survives February', () {
      final rule = RecurrenceRule(
        frequency: Frequency.monthly,
        startDate: d('2026-01-30'),
      );
      expect(iso(rule.preview(4)), [
        '2026-01-30',
        '2026-02-28',
        '2026-03-30',
        '2026-04-30',
      ]);
    });

    test('a mid-month anchor never clamps', () {
      final rule = RecurrenceRule(
        frequency: Frequency.monthly,
        startDate: d('2026-01-15'),
      );
      for (final date in rule.preview(24)) {
        expect(date.day, 15);
      }
    });

    test('crosses years', () {
      final rule = RecurrenceRule(
        frequency: Frequency.monthly,
        startDate: d('2026-11-15'),
      );
      expect(iso(rule.preview(4)), [
        '2026-11-15',
        '2026-12-15',
        '2027-01-15',
        '2027-02-15',
      ]);
    });
  });

  group('lastDayOfMonth', () {
    test('tracks each month length, including February', () {
      final rule = RecurrenceRule(
        frequency: Frequency.lastDayOfMonth,
        startDate: d('2026-01-31'),
      );
      expect(iso(rule.preview(6)), [
        '2026-01-31',
        '2026-02-28',
        '2026-03-31',
        '2026-04-30',
        '2026-05-31',
        '2026-06-30',
      ]);
    });

    test('gives 29 February in a leap year', () {
      final rule = RecurrenceRule(
        frequency: Frequency.lastDayOfMonth,
        startDate: d('2024-01-31'),
      );
      expect(iso(rule.preview(3)), ['2024-01-31', '2024-02-29', '2024-03-31']);
    });

    test('works from a mid-month start date', () {
      final rule = RecurrenceRule(
        frequency: Frequency.lastDayOfMonth,
        startDate: d('2026-01-10'),
      );
      expect(iso(rule.preview(3)), ['2026-01-31', '2026-02-28', '2026-03-31']);
    });

    test('every occurrence really is the last day', () {
      final rule = RecurrenceRule(
        frequency: Frequency.lastDayOfMonth,
        startDate: d('2025-01-31'),
      );
      for (final date in rule.preview(36)) {
        expect(
          date.addDays(1).month,
          isNot(date.month),
          reason: '$date should be the final day of its month',
        );
      }
    });
  });

  group('custom interval', () {
    test('steps by N days', () {
      final rule = RecurrenceRule(
        frequency: Frequency.custom,
        interval: 3,
        startDate: d('2026-01-01'),
      );
      expect(iso(rule.between(d('2026-01-01'), d('2026-01-13'))), [
        '2026-01-01',
        '2026-01-04',
        '2026-01-07',
        '2026-01-10',
        '2026-01-13',
      ]);
    });

    test('rejects a non-positive interval instead of coercing it', () {
      // The old engine did `Math.max(1, interval)`, turning a data bug into a
      // wrong schedule that nobody notices.
      expect(
        () => RecurrenceRule(
          frequency: Frequency.custom,
          interval: 0,
          startDate: d('2026-01-01'),
        ),
        throwsArgumentError,
      );
      expect(
        () => RecurrenceRule(
          frequency: Frequency.custom,
          interval: -5,
          startDate: d('2026-01-01'),
        ),
        throwsArgumentError,
      );
    });

    test('handles a very large interval', () {
      final rule = RecurrenceRule(
        frequency: Frequency.custom,
        interval: 1000,
        startDate: d('2026-01-01'),
      );
      expect(iso(rule.preview(3)), ['2026-01-01', '2028-09-27', '2031-06-24']);
    });
  });

  group('end conditions', () {
    test('never ends by default', () {
      final rule = RecurrenceRule(
        frequency: Frequency.daily,
        startDate: d('2026-01-01'),
      );
      expect(rule.lastOccurrence, isNull);
      expect(rule.totalOccurrences, isNull);
      expect(rule.occurrenceAt(100000), isNotNull);
    });

    test('stops on an end date, inclusive', () {
      final rule = RecurrenceRule(
        frequency: Frequency.daily,
        startDate: d('2026-01-01'),
        end: RecurrenceEnd.onDate(d('2026-01-05')),
      );
      expect(iso(rule.between(d('2026-01-01'), d('2026-01-31'))), [
        '2026-01-01',
        '2026-01-02',
        '2026-01-03',
        '2026-01-04',
        '2026-01-05',
      ]);
      expect(rule.lastOccurrence.toString(), '2026-01-05');
      expect(rule.nextAfter(d('2026-01-05')), isNull);
      expect(rule.endDate, d('2026-01-05'));
    });

    test('stops after a count', () {
      final rule = RecurrenceRule(
        frequency: Frequency.weekly,
        startDate: d('2026-01-01'),
        end: RecurrenceEnd.afterOccurrences(3),
      );
      expect(iso(rule.between(d('2026-01-01'), d('2026-12-31'))), [
        '2026-01-01',
        '2026-01-08',
        '2026-01-15',
      ]);
      expect(rule.totalOccurrences, 3);
      expect(rule.occurrenceAt(3), isNull);
      expect(rule.lastOccurrence.toString(), '2026-01-15');
    });

    test('rejects a count below one', () {
      expect(() => RecurrenceEnd.afterOccurrences(0), throwsArgumentError);
      expect(() => RecurrenceEnd.afterOccurrences(-1), throwsArgumentError);
    });

    test('rejects an end date before the start date', () {
      expect(
        () => RecurrenceRule(
          frequency: Frequency.daily,
          startDate: d('2026-06-01'),
          end: RecurrenceEnd.onDate(d('2026-01-01')),
        ),
        throwsArgumentError,
      );
    });
  });

  group('range queries', () {
    final rule = RecurrenceRule(
      frequency: Frequency.daily,
      startDate: d('2020-01-01'),
    );

    test('a range entirely before the start is empty', () {
      expect(rule.between(d('2019-01-01'), d('2019-12-31')), isEmpty);
    });

    test('a range starting before the rule begins at the rule', () {
      expect(iso(rule.between(d('2019-12-30'), d('2020-01-02'))), [
        '2020-01-01',
        '2020-01-02',
      ]);
    });

    test('an inverted range is empty rather than an error', () {
      expect(rule.between(d('2026-05-01'), d('2026-04-01')), isEmpty);
    });

    test('a single-day range works', () {
      expect(iso(rule.between(d('2026-05-01'), d('2026-05-01'))), [
        '2026-05-01',
      ]);
    });

    test('a far-future range does not walk from the start date', () {
      // The old engine iterated from firstDate to the range, so a decade-old
      // daily rule cost thousands of steps on every call. This must be fast
      // and correct at any distance.
      final stopwatch = Stopwatch()..start();
      final dates = rule.between(d('2099-06-01'), d('2099-06-05'));
      stopwatch.stop();

      expect(iso(dates), [
        '2099-06-01',
        '2099-06-02',
        '2099-06-03',
        '2099-06-04',
        '2099-06-05',
      ]);
      expect(stopwatch.elapsedMilliseconds, lessThan(50));
    });
  });

  group('navigation', () {
    final rule = RecurrenceRule(
      frequency: Frequency.weekly,
      startDate: d('2026-03-04'),
    );

    test('includes only real occurrences', () {
      expect(rule.includes(d('2026-03-04')), isTrue);
      expect(rule.includes(d('2026-03-11')), isTrue);
      expect(rule.includes(d('2026-03-05')), isFalse);
      expect(
        rule.includes(d('2026-03-03')),
        isFalse,
        reason: 'before the start date',
      );
    });

    test('nextAfter is strictly after', () {
      expect(rule.nextAfter(d('2026-03-04')).toString(), '2026-03-11');
      expect(rule.nextAfter(d('2026-03-05')).toString(), '2026-03-11');
      expect(rule.nextAfter(d('2026-01-01')).toString(), '2026-03-04');
    });

    test('onOrAfter includes the day itself', () {
      expect(rule.onOrAfter(d('2026-03-04')).toString(), '2026-03-04');
      expect(rule.onOrAfter(d('2026-03-05')).toString(), '2026-03-11');
    });

    test('monthly navigation survives clamping', () {
      final monthly = RecurrenceRule(
        frequency: Frequency.monthly,
        startDate: d('2026-01-31'),
      );
      expect(monthly.includes(d('2026-02-28')), isTrue);
      expect(monthly.includes(d('2026-02-27')), isFalse);
      expect(monthly.nextAfter(d('2026-02-28')).toString(), '2026-03-31');
      expect(monthly.onOrAfter(d('2026-02-01')).toString(), '2026-02-28');
    });
  });

  group('preview', () {
    test('returns the requested count from the start', () {
      final rule = RecurrenceRule(
        frequency: Frequency.monthly,
        startDate: d('2026-01-31'),
      );
      expect(rule.preview(3).length, 3);
    });

    test('can start from a later date', () {
      final rule = RecurrenceRule(
        frequency: Frequency.daily,
        startDate: d('2026-01-01'),
      );
      expect(iso(rule.preview(2, from: d('2026-06-15'))), [
        '2026-06-15',
        '2026-06-16',
      ]);
    });

    test('stops short at the rule end rather than padding', () {
      final rule = RecurrenceRule(
        frequency: Frequency.daily,
        startDate: d('2026-01-01'),
        end: RecurrenceEnd.afterOccurrences(2),
      );
      expect(rule.preview(10).length, 2);
    });

    test('a zero or negative count is empty', () {
      final rule = RecurrenceRule(
        frequency: Frequency.daily,
        startDate: d('2026-01-01'),
      );
      expect(rule.preview(0), isEmpty);
      expect(rule.preview(-1), isEmpty);
    });
  });

  group('consistency across the whole API', () {
    test('between, occurrenceAt and includes all agree', () {
      final rules = [
        RecurrenceRule(frequency: Frequency.daily, startDate: d('2026-01-15')),
        RecurrenceRule(
          frequency: Frequency.weekdays,
          startDate: d('2026-01-17'),
        ),
        RecurrenceRule(frequency: Frequency.weekly, startDate: d('2026-02-03')),
        RecurrenceRule(
          frequency: Frequency.biweekly,
          startDate: d('2026-02-03'),
        ),
        RecurrenceRule(
          frequency: Frequency.monthly,
          startDate: d('2026-01-31'),
        ),
        RecurrenceRule(
          frequency: Frequency.monthly,
          startDate: d('2026-01-15'),
        ),
        RecurrenceRule(
          frequency: Frequency.lastDayOfMonth,
          startDate: d('2026-01-05'),
        ),
        RecurrenceRule(
          frequency: Frequency.custom,
          interval: 5,
          startDate: d('2026-01-01'),
        ),
      ];

      for (final rule in rules) {
        final label = rule.describe();
        final generated = rule.between(d('2026-01-01'), d('2027-06-30'));

        // Every generated date reports as included.
        for (final date in generated) {
          expect(rule.includes(date), isTrue, reason: '$label on $date');
        }

        // Generated dates are strictly increasing and never duplicated.
        for (var i = 1; i < generated.length; i++) {
          expect(
            generated[i] > generated[i - 1],
            isTrue,
            reason: '$label produced ${generated[i]} after ${generated[i - 1]}',
          );
        }

        // nextAfter walks the same sequence.
        for (var i = 0; i < generated.length - 1; i++) {
          expect(
            rule.nextAfter(generated[i]),
            generated[i + 1],
            reason: '$label from ${generated[i]}',
          );
        }

        // Nothing between two occurrences is included.
        for (var i = 0; i < generated.length - 1; i++) {
          var probe = generated[i].addDays(1);
          while (probe < generated[i + 1]) {
            expect(
              rule.includes(probe),
              isFalse,
              reason: '$label should not include $probe',
            );
            probe = probe.addDays(1);
          }
        }
      }
    });
  });

  group('descriptions', () {
    test('read as plain language', () {
      final LocalDate jan31 = d('2026-01-31');
      expect(
        RecurrenceRule(frequency: Frequency.daily, startDate: jan31).describe(),
        'Every day',
      );
      expect(
        RecurrenceRule(
          frequency: Frequency.weekdays,
          startDate: jan31,
        ).describe(),
        'Every weekday',
      );
      expect(
        RecurrenceRule(
          frequency: Frequency.weekly,
          startDate: jan31,
        ).describe(),
        'Every week',
      );
      expect(
        RecurrenceRule(
          frequency: Frequency.biweekly,
          startDate: jan31,
        ).describe(),
        'Every 2 weeks',
      );
      expect(
        RecurrenceRule(
          frequency: Frequency.lastDayOfMonth,
          startDate: jan31,
        ).describe(),
        'Last day of each month',
      );
      expect(
        RecurrenceRule(
          frequency: Frequency.custom,
          interval: 3,
          startDate: jan31,
        ).describe(),
        'Every 3 days',
      );
    });

    test('monthly names its anchor day with the right ordinal', () {
      for (final (day, expected) in [
        (1, '1st'),
        (2, '2nd'),
        (3, '3rd'),
        (4, '4th'),
        (11, '11th'),
        (12, '12th'),
        (13, '13th'),
        (21, '21st'),
        (22, '22nd'),
        (23, '23rd'),
      ]) {
        final rule = RecurrenceRule(
          frequency: Frequency.monthly,
          startDate: LocalDate(2026, 1, day),
        );
        expect(rule.describe(), 'Every month on the $expected');
      }
    });

    test('includes the end condition when there is one', () {
      final start = d('2026-01-05');
      expect(
        RecurrenceRule(
          frequency: Frequency.weekly,
          startDate: start,
          end: RecurrenceEnd.onDate(d('2026-12-31')),
        ).describeFull(),
        'Every week, until 2026-12-31',
      );
      expect(
        RecurrenceRule(
          frequency: Frequency.weekly,
          startDate: start,
          end: RecurrenceEnd.afterOccurrences(5),
        ).describeFull(),
        'Every week, 5 times',
      );
      expect(
        RecurrenceRule(
          frequency: Frequency.weekly,
          startDate: start,
          end: RecurrenceEnd.afterOccurrences(1),
        ).describeFull(),
        'Every week, 1 time',
      );
    });
  });

  group('value semantics', () {
    test('equal rules compare equal', () {
      final a = RecurrenceRule(
        frequency: Frequency.custom,
        interval: 3,
        startDate: d('2026-01-01'),
        end: RecurrenceEnd.afterOccurrences(5),
      );
      final b = RecurrenceRule(
        frequency: Frequency.custom,
        interval: 3,
        startDate: d('2026-01-01'),
        end: RecurrenceEnd.afterOccurrences(5),
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('copyWith changes one field at a time', () {
      final rule = RecurrenceRule(
        frequency: Frequency.daily,
        startDate: d('2026-01-01'),
      );
      expect(
        rule.copyWith(frequency: Frequency.weekly).frequency,
        Frequency.weekly,
      );
      expect(
        rule.copyWith(startDate: d('2026-02-01')).startDate,
        d('2026-02-01'),
      );
      expect(rule.copyWith().hashCode, rule.hashCode);
    });
  });

  group('database round trip', () {
    test('frequency values are stable strings, not Dart identifiers', () {
      // Renaming a Dart enum must never rewrite stored data.
      expect(Frequency.lastDayOfMonth.dbValue, 'last_day_of_month');
      expect(Frequency.weekdays.dbValue, 'weekdays');
      for (final f in Frequency.values) {
        expect(Frequency.fromDb(f.dbValue), f);
      }
    });

    test('unknown values fail loudly', () {
      expect(() => Frequency.fromDb('fortnightly'), throwsArgumentError);
    });
  });
}
