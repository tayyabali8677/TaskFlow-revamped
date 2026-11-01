import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/src/foundation/duration_parse.dart';
import 'package:tf_ui/src/foundation/tf_date.dart';

void main() {
  group('parseTfDuration', () {
    const table = <String, int?>{
      '90': 90,
      '0': 0,
      '1.5h': 90,
      '1,5h': 90,
      '1.25h': 75,
      '1.3h': 78,
      '2h30': 150,
      '2h 30m': 150,
      '2h30m': 150,
      '2 h 30 m': 150,
      '2 hours 30 minutes': 150,
      '2h': 120,
      '45m': 45,
      '45 min': 45,
      '45 mins': 45,
      '  45M  ': 45,
      '1:30': 90,
      '0:45': 45,
      '12:05': 725,
      '720h': 43200,
      // Invalid.
      '': null,
      '   ': null,
      'abc': null,
      'h': null,
      '-5': null,
      '1.5': null,
      '1.5m': null,
      '1.5h 30m': null,
      '30m 2h': null,
      '2h 2h': null,
      '30 5': null,
      '2h 30 5': null,
      '1:99': null,
      '721h': null,
      '99999999': null,
      '2x': null,
      '2hm': null,
    };
    table.forEach((input, expected) {
      test('"$input" -> $expected', () {
        expect(parseTfDuration(input), expected);
      });
    });
  });

  group('non-ASCII digits', () {
    const durations = <String, int?>{
      '٣٠': 30,
      '۳۰': 30,
      '۲h۳۰': 150,
      '١.٥h': 90,
      '١٫٥h': 90,
      '١،٥h': 90,
      '٢h ٣٠m': 150,
      '١:٣٠': 90,
      '٩٩٩٩٩٩٩٩': null,
    };
    durations.forEach((input, expected) {
      test('duration "$input" -> $expected', () {
        expect(parseTfDuration(input), expected);
      });
    });
    const times = <String, int?>{
      '٩:٣٠': 570,
      '۹:۳۰': 570,
      '٩٣٠': 570,
      '٩ م': 1260,
      '٩:٣٠ ص': 570,
      '١٢ ص': 0,
      '٢٥:٠٠': null,
    };
    times.forEach((input, expected) {
      test('time "$input" -> $expected', () {
        expect(parseTfTime(input), expected);
      });
    });
  });

  group('formatTfDuration', () {
    test('forms', () {
      expect(formatTfDuration(0), '0m');
      expect(formatTfDuration(45), '45m');
      expect(formatTfDuration(60), '1h');
      expect(formatTfDuration(90), '1h 30m');
      expect(formatTfDuration(150), '2h 30m');
      expect(formatTfDuration(1500), '25h');
    });

    test('unit suffixes are parameters', () {
      expect(
        formatTfDuration(150, hourUnit: ' hr', minuteUnit: ' min'),
        '2 hr 30 min',
      );
    });

    test('round trips every minute up to a day', () {
      for (var i = 0; i <= 24 * 60; i++) {
        expect(parseTfDuration(formatTfDuration(i)), i);
      }
    });
  });

  group('parseTfTime', () {
    const table = <String, int?>{
      '9': 540,
      '09': 540,
      '930': 570,
      '0930': 570,
      '9:30': 570,
      '9.30': 570,
      '9:5': 545,
      '21:05': 1265,
      '0': 0,
      '0:00': 0,
      '23:59': 1439,
      '9pm': 1260,
      '9 PM': 1260,
      '9:30pm': 1290,
      '9 p.m.': 1260,
      '12am': 0,
      '12pm': 720,
      '12:30 am': 30,
      '11:59p': 1439,
      '1230': 750,
      // Invalid.
      '': null,
      '24:00': null,
      '2400': null,
      '9:60': null,
      '13pm': null,
      '0am': null,
      '95': null,
      'noon': null,
      '9 30': null,
      '12345:1': null,
    };
    table.forEach((input, expected) {
      test('"$input" -> $expected', () {
        expect(parseTfTime(input), expected);
      });
    });
  });

  group('formatTfTime', () {
    test('24 hour and 12 hour', () {
      expect(formatTfTime(0), '00:00');
      expect(formatTfTime(545), '09:05');
      expect(formatTfTime(1439), '23:59');
      expect(formatTfTime(0, is24Hour: false), '12:00 AM');
      expect(formatTfTime(720, is24Hour: false), '12:00 PM');
      expect(formatTfTime(545, is24Hour: false), '9:05 AM');
      expect(formatTfTime(1290, is24Hour: false, pmLabel: 'pm'), '9:30 pm');
    });

    test('round trips every minute in both formats', () {
      for (var i = 0; i < tfMinutesPerDay; i++) {
        expect(parseTfTime(formatTfTime(i)), i);
        expect(parseTfTime(formatTfTime(i, is24Hour: false)), i);
      }
    });
  });

  group('TfDate', () {
    test('leap years', () {
      expect(tfIsLeapYear(2024), isTrue);
      expect(tfIsLeapYear(2100), isFalse);
      expect(tfIsLeapYear(2000), isTrue);
      expect(tfDaysInMonth(2024, 2), 29);
      expect(tfDaysInMonth(2023, 2), 28);
      expect(tfDaysInMonth(2026, 4), 30);
      expect(tfDaysInMonth(2026, 12), 31);
    });

    test('addDays crosses month, year and the leap day', () {
      expect(const TfDate(2024, 2, 28).addDays(1), const TfDate(2024, 2, 29));
      expect(const TfDate(2024, 2, 29).addDays(1), const TfDate(2024, 3, 1));
      expect(const TfDate(2023, 2, 28).addDays(1), const TfDate(2023, 3, 1));
      expect(const TfDate(2026, 12, 31).addDays(1), const TfDate(2027, 1, 1));
      expect(const TfDate(2027, 1, 1).addDays(-1), const TfDate(2026, 12, 31));
    });

    test('addMonths clamps to the last day', () {
      expect(const TfDate(2024, 1, 31).addMonths(1), const TfDate(2024, 2, 29));
      expect(const TfDate(2023, 1, 31).addMonths(1), const TfDate(2023, 2, 28));
      expect(
          const TfDate(2024, 2, 29).addMonths(12), const TfDate(2025, 2, 28));
      expect(
          const TfDate(2026, 1, 15).addMonths(-1), const TfDate(2025, 12, 15));
      expect(
          const TfDate(2026, 11, 30).addMonths(3), const TfDate(2027, 2, 28));
    });

    test('weekday and difference', () {
      // 2026-11-01 is a Sunday.
      expect(const TfDate(2026, 11, 1).weekday, DateTime.sunday);
      expect(const TfDate(2026, 11, 2).weekday, DateTime.monday);
      expect(
        const TfDate(2027, 1, 1).daysFrom(const TfDate(2026, 11, 1)),
        61,
      );
      expect(
        const TfDate(2026, 11, 1).daysFrom(const TfDate(2027, 1, 1)),
        -61,
      );
    });

    test('toString and compare', () {
      expect(const TfDate(2026, 3, 5).toString(), '2026-03-05');
      expect(
          const TfDate(2026, 3, 5).isBefore(const TfDate(2026, 3, 6)), isTrue);
      expect(const TfDate(2026, 3, 5), const TfDate(2026, 3, 5));
      expect(const TfDate(2026, 3, 5).compareTo(const TfDate(2025, 12, 31)), 1);
    });

    test('is immune to the process time zone and DST', () {
      // Spring-forward and fall-back dates in the northern hemisphere.
      expect(const TfDate(2026, 3, 8).addDays(1), const TfDate(2026, 3, 9));
      expect(const TfDate(2026, 11, 1).addDays(1), const TfDate(2026, 11, 2));
      expect(const TfDate(2026, 3, 29).addDays(1), const TfDate(2026, 3, 30));
    });
  });

  group('tfMonthGrid', () {
    test('always 42 dates and contains the whole month', () {
      for (final month in [
        const TfDate(2024, 2, 1),
        const TfDate(2026, 2, 1), // 28 days starting on a Sunday
        const TfDate(2026, 11, 1),
        const TfDate(2026, 12, 1),
      ]) {
        for (final weekStart in [DateTime.monday, DateTime.sunday]) {
          final grid = tfMonthGrid(month, weekStart: weekStart);
          expect(grid, hasLength(42));
          expect(grid.first.weekday, weekStart);
          final inMonth = grid.where((d) => d.month == month.month).length;
          expect(inMonth, tfDaysInMonth(month.year, month.month));
          for (var i = 1; i < grid.length; i++) {
            expect(grid[i].daysFrom(grid[i - 1]), 1);
          }
        }
      }
    });

    test('Monday start: November 2026 begins on Monday 26 Oct', () {
      final grid = tfMonthGrid(const TfDate(2026, 11, 1));
      expect(grid.first, const TfDate(2026, 10, 26));
      expect(grid[6], const TfDate(2026, 11, 1));
    });

    test('Sunday start: November 2026 begins on Sunday 1 Nov', () {
      final grid = tfMonthGrid(
        const TfDate(2026, 11, 1),
        weekStart: DateTime.sunday,
      );
      expect(grid.first, const TfDate(2026, 11, 1));
    });

    test('Saturday start works too', () {
      final grid = tfMonthGrid(
        const TfDate(2026, 11, 1),
        weekStart: DateTime.saturday,
      );
      expect(grid.first, const TfDate(2026, 10, 31));
    });

    test('leap day sits in the February 2024 grid', () {
      final grid = tfMonthGrid(const TfDate(2024, 2, 1));
      expect(grid, contains(const TfDate(2024, 2, 29)));
      expect(grid.first, const TfDate(2024, 1, 29));
    });
  });

  group('tfQuickPicks', () {
    test('mid-week', () {
      // Wednesday 4 Nov 2026.
      final q = tfQuickPicks(const TfDate(2026, 11, 4));
      expect(q.today, const TfDate(2026, 11, 4));
      expect(q.tomorrow, const TfDate(2026, 11, 5));
      expect(q.nextWeek, const TfDate(2026, 11, 9)); // Monday
      expect(q.weekend, const TfDate(2026, 11, 7)); // Saturday
    });

    test('Saturday: the weekend is today', () {
      final q = tfQuickPicks(const TfDate(2026, 11, 7));
      expect(q.weekend, const TfDate(2026, 11, 7));
      expect(q.nextWeek, const TfDate(2026, 11, 9));
    });

    test('Sunday: the weekend is next Saturday, next week is tomorrow', () {
      final q = tfQuickPicks(const TfDate(2026, 11, 1));
      expect(q.weekend, const TfDate(2026, 11, 7));
      expect(q.nextWeek, const TfDate(2026, 11, 2));
    });

    test('Monday: next week is a full week away', () {
      final q = tfQuickPicks(const TfDate(2026, 11, 2));
      expect(q.nextWeek, const TfDate(2026, 11, 9));
    });

    test('Sunday-start weeks move next week to Sunday', () {
      final q = tfQuickPicks(
        const TfDate(2026, 11, 4),
        weekStart: DateTime.sunday,
      );
      expect(q.nextWeek, const TfDate(2026, 11, 8));
    });

    test('year end and leap day', () {
      final q = tfQuickPicks(const TfDate(2026, 12, 30)); // Wednesday
      expect(q.nextWeek, const TfDate(2027, 1, 4));
      final leap = tfQuickPicks(const TfDate(2024, 2, 28));
      expect(leap.tomorrow, const TfDate(2024, 2, 29));
    });
  });
}
