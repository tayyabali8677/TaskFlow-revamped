import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  group('construction', () {
    test('rejects impossible dates instead of rolling over', () {
      // DateTime(2026, 2, 31) silently becomes 3 March. That silent rollover
      // is how a recurrence rule quietly generates the wrong day.
      expect(() => LocalDate(2026, 2, 31), throwsArgumentError);
      expect(() => LocalDate(2026, 13, 1), throwsArgumentError);
      expect(() => LocalDate(2026, 4, 31), throwsArgumentError);
      expect(() => LocalDate(2026, 0, 1), throwsArgumentError);
      expect(() => LocalDate(2026, 1, 0), throwsArgumentError);
    });

    test('accepts 29 February only in a leap year', () {
      expect(LocalDate(2024, 2, 29).day, 29);
      expect(() => LocalDate(2026, 2, 29), throwsArgumentError);
      expect(LocalDate(2000, 2, 29).day, 29, reason: '2000 is a leap year');
      expect(
        () => LocalDate(1900, 2, 29),
        throwsArgumentError,
        reason: '1900 is divisible by 100 but not 400',
      );
    });
  });

  group('parsing and formatting', () {
    test('round trips', () {
      for (final iso in [
        '2026-01-01',
        '1999-12-31',
        '2024-02-29',
        '0001-01-01',
      ]) {
        expect(LocalDate.parse(iso).toString(), iso);
      }
    });

    test('is strict about shape', () {
      for (final bad in [
        '2026-1-1', // not padded
        '2026/01/01', // wrong separator
        '20260101', // no separators
        '2026-01-01T00:00:00Z', // an instant, not a date
        '2026-13-01', // impossible month
        '2026-02-30', // impossible day
        'not-a-date',
        '',
      ]) {
        expect(LocalDate.tryParse(bad), isNull, reason: 'should reject "$bad"');
        expect(() => LocalDate.parse(bad), throwsFormatException);
      }
    });

    test('sorts lexicographically in chronological order', () {
      // This is why YYYY-MM-DD is also the storage format.
      final dates = [
        LocalDate(2026, 12, 31),
        LocalDate(2025, 1, 1),
        LocalDate(2026, 1, 2),
        LocalDate(2026, 1, 10),
      ];
      final byString = [...dates.map((d) => d.toString())]..sort();
      final byValue = [...dates]..sort();
      expect(byValue.map((d) => d.toString()).toList(), byString);
    });
  });

  group('epoch day', () {
    test('anchors on the Unix epoch', () {
      expect(LocalDate(1970, 1, 1).epochDay, 0);
      expect(LocalDate(1970, 1, 2).epochDay, 1);
      expect(LocalDate(1969, 12, 31).epochDay, -1);
    });

    test('round trips across a wide range', () {
      for (var day = -50000; day <= 50000; day += 97) {
        expect(LocalDate.fromEpochDay(day).epochDay, day);
      }
    });
  });

  group('arithmetic', () {
    test('adds days across month and year boundaries', () {
      expect(LocalDate(2026, 1, 31).addDays(1).toString(), '2026-02-01');
      expect(LocalDate(2026, 12, 31).addDays(1).toString(), '2027-01-01');
      expect(LocalDate(2026, 1, 1).addDays(-1).toString(), '2025-12-31');
      expect(LocalDate(2024, 2, 28).addDays(1).toString(), '2024-02-29');
      expect(LocalDate(2026, 2, 28).addDays(1).toString(), '2026-03-01');
    });

    test('adding a day is always exactly one calendar day', () {
      // The DST case. On a spring-forward day a DateTime + 24h can land back
      // on the same calendar date. Walking a full year one day at a time must
      // produce 365 distinct consecutive dates, whatever the device timezone.
      var date = LocalDate(2026, 1, 1);
      final seen = <String>{};
      for (var i = 0; i < 365; i++) {
        seen.add(date.toString());
        final next = date.addDays(1);
        expect(next.epochDay - date.epochDay, 1);
        date = next;
      }
      expect(seen.length, 365);
      expect(date.toString(), '2027-01-01');
    });

    test('addMonths clamps to the end of a short month', () {
      // Needed by the "monthly on the 31st" recurrence rule. The behaviour is
      // specified rather than incidental: clamp, never overflow into March.
      expect(LocalDate(2026, 1, 31).addMonths(1).toString(), '2026-02-28');
      expect(LocalDate(2024, 1, 31).addMonths(1).toString(), '2024-02-29');
      expect(LocalDate(2026, 1, 31).addMonths(3).toString(), '2026-04-30');
      expect(LocalDate(2026, 3, 31).addMonths(-1).toString(), '2026-02-28');
    });

    test('addMonths crosses years in both directions', () {
      expect(LocalDate(2026, 11, 15).addMonths(3).toString(), '2027-02-15');
      expect(LocalDate(2026, 2, 15).addMonths(-3).toString(), '2025-11-15');
      expect(LocalDate(2026, 6, 15).addMonths(-18).toString(), '2024-12-15');
    });

    test('addYears clamps 29 February in a common year', () {
      expect(LocalDate(2024, 2, 29).addYears(1).toString(), '2025-02-28');
      expect(LocalDate(2024, 2, 29).addYears(4).toString(), '2028-02-29');
    });

    test('month boundaries', () {
      expect(LocalDate(2026, 2, 10).endOfMonth.toString(), '2026-02-28');
      expect(LocalDate(2024, 2, 10).endOfMonth.toString(), '2024-02-29');
      expect(LocalDate(2026, 7, 22).startOfMonth.toString(), '2026-07-01');
    });

    test('daysUntil is signed and symmetric', () {
      final a = LocalDate(2026, 1, 1);
      final b = LocalDate(2026, 3, 1);
      expect(a.daysUntil(b), 59);
      expect(b.daysUntil(a), -59);
      expect(a.daysUntil(a), 0);
    });
  });

  group('weekday', () {
    test('uses ISO numbering, Monday is 1', () {
      expect(LocalDate(1970, 1, 1).weekday, 4, reason: 'a Thursday');
      expect(LocalDate(2026, 9, 14).weekday, 1, reason: 'a Monday');
      expect(LocalDate(2026, 9, 20).weekday, 7, reason: 'a Sunday');
    });

    test('agrees with DateTime for present-day dates', () {
      var date = LocalDate(2020, 1, 1);
      for (var i = 0; i < 400; i++) {
        final dt = DateTime(date.year, date.month, date.day);
        expect(date.weekday, dt.weekday, reason: '$date');
        date = date.addDays(1);
      }
    });

    test('is never out of range, including before the epoch', () {
      for (var day = -3000; day <= 3000; day += 13) {
        expect(LocalDate.fromEpochDay(day).weekday, inInclusiveRange(1, 7));
      }
    });
  });

  group('comparison', () {
    test('orders and compares by value', () {
      final early = LocalDate(2026, 1, 1);
      final late = LocalDate(2026, 6, 1);

      expect(early < late, isTrue);
      expect(late > early, isTrue);
      expect(early <= LocalDate(2026, 1, 1), isTrue);
      expect(early >= LocalDate(2026, 1, 1), isTrue);
      expect(early.isBefore(late), isTrue);
      expect(late.isAfter(early), isTrue);
    });

    test('equality is by value, so it works as a map key', () {
      expect(LocalDate(2026, 5, 4), LocalDate(2026, 5, 4));
      expect(LocalDate(2026, 5, 4).hashCode, LocalDate(2026, 5, 4).hashCode);

      final byDate = <LocalDate, String>{LocalDate(2026, 5, 4): 'logged'};
      expect(byDate[LocalDate(2026, 5, 4)], 'logged');
    });

    test('isBetween is inclusive at both ends', () {
      final start = LocalDate(2026, 1, 1);
      final end = LocalDate(2026, 1, 31);

      expect(start.isBetween(start, end), isTrue);
      expect(end.isBetween(start, end), isTrue);
      expect(LocalDate(2026, 1, 15).isBetween(start, end), isTrue);
      expect(LocalDate(2025, 12, 31).isBetween(start, end), isFalse);
      expect(LocalDate(2026, 2, 1).isBetween(start, end), isFalse);
    });
  });

  group('today', () {
    test('reads the local wall clock, not UTC', () {
      // The original bug, pinned. At 01:30 local on the 15th in a zone ahead
      // of UTC, the UTC date is still the 14th. "Today" must be the 15th.
      final localMidnightish = DateTime(2026, 9, 15, 1, 30);
      final today = LocalDate.today(clock: () => localMidnightish);

      expect(today.toString(), '2026-09-15');
      expect(today.day, localMidnightish.day);
    });

    test('is stable just before midnight', () {
      final justBefore = DateTime(2026, 9, 15, 23, 59, 59);
      expect(LocalDate.today(clock: () => justBefore).toString(), '2026-09-15');
    });
  });

  group('leap years', () {
    test('follows the Gregorian rule', () {
      expect(LocalDate.isLeapYear(2024), isTrue);
      expect(LocalDate.isLeapYear(2026), isFalse);
      expect(LocalDate.isLeapYear(1900), isFalse, reason: 'divisible by 100');
      expect(LocalDate.isLeapYear(2000), isTrue, reason: 'divisible by 400');
    });

    test('February length tracks it', () {
      expect(LocalDate.daysInMonth(2024, 2), 29);
      expect(LocalDate.daysInMonth(2026, 2), 28);
      expect(LocalDate.daysInMonth(2026, 1), 31);
      expect(LocalDate.daysInMonth(2026, 4), 30);
    });
  });
}
