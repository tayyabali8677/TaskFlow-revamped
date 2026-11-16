// P16-K6: the weekly blocking schedule. Times are local wall-clock values
// built with DateTime's local constructor, so the results do not depend on
// the zone the tests run in.
import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

// 2026-11-16 is a Monday.
DateTime _mon(int h, [int m = 0]) => DateTime(2026, 11, 16, h, m);

void main() {
  const weekdays = BlockSchedule(enabled: true);

  group('activeAt', () {
    test('off or unusable never blocks', () {
      expect(const BlockSchedule().activeAt(_mon(10)), isFalse);
      expect(
        const BlockSchedule(enabled: true, weekdays: {}).activeAt(_mon(10)),
        isFalse,
      );
      expect(
        const BlockSchedule(enabled: true, startMinute: 600, endMinute: 600)
            .activeAt(_mon(10)),
        isFalse,
      );
    });

    test('a day window: start included, end excluded', () {
      expect(weekdays.activeAt(_mon(8, 59)), isFalse);
      expect(weekdays.activeAt(_mon(9)), isTrue);
      expect(weekdays.activeAt(_mon(16, 59)), isTrue);
      expect(weekdays.activeAt(_mon(17)), isFalse);
    });

    test('only on the chosen days', () {
      final saturday = DateTime(2026, 11, 21, 10);
      expect(saturday.weekday, DateTime.saturday);
      expect(weekdays.activeAt(saturday), isFalse);
      expect(
        weekdays.copyWith(weekdays: {DateTime.saturday}).activeAt(saturday),
        isTrue,
      );
    });

    test('an overnight window belongs to the day it starts', () {
      const night = BlockSchedule(
        enabled: true,
        weekdays: {DateTime.friday},
        startMinute: 22 * 60,
        endMinute: 6 * 60,
      );
      expect(night.overnight, isTrue);
      expect(night.lengthMinutes, 8 * 60);
      expect(night.activeAt(DateTime(2026, 11, 20, 23)), isTrue); // Fri
      expect(night.activeAt(DateTime(2026, 11, 21, 5, 59)), isTrue); // Sat
      expect(night.activeAt(DateTime(2026, 11, 21, 6)), isFalse);
      expect(night.activeAt(DateTime(2026, 11, 21, 23)), isFalse); // Sat
      // Sunday night to Monday morning wraps the week.
      const sunday = BlockSchedule(
        enabled: true,
        weekdays: {DateTime.sunday},
        startMinute: 22 * 60,
        endMinute: 2 * 60,
      );
      expect(sunday.activeAt(_mon(1)), isTrue);
      expect(sunday.activeAt(_mon(23)), isFalse);
    });
  });

  group('nextChange', () {
    test('before a window: its start; inside: its end', () {
      expect(weekdays.nextChange(_mon(7, 30)), _mon(9));
      expect(weekdays.nextChange(_mon(9)), _mon(17));
      expect(weekdays.endOfWindow(_mon(12)), _mon(17));
      expect(weekdays.endOfWindow(_mon(18)), isNull);
    });

    test('Friday evening waits for Monday morning', () {
      final friday = DateTime(2026, 11, 20, 18);
      expect(weekdays.nextChange(friday), DateTime(2026, 11, 23, 9));
    });

    test('overnight: the end is the next morning', () {
      const night = BlockSchedule(
        enabled: true,
        weekdays: {DateTime.monday},
        startMinute: 22 * 60,
        endMinute: 6 * 60,
      );
      expect(night.nextChange(_mon(23)), DateTime(2026, 11, 17, 6));
    });

    test('every day all day but one minute still changes', () {
      const almost = BlockSchedule(
        enabled: true,
        weekdays: {1, 2, 3, 4, 5, 6, 7},
        startMinute: 0,
        endMinute: 1439,
      );
      expect(almost.nextChange(_mon(12)), _mon(23, 59));
    });

    test('off: never', () {
      expect(const BlockSchedule().nextChange(_mon(8)), isNull);
    });
  });

  group('storage', () {
    test('round trip', () {
      const s = BlockSchedule(
        enabled: true,
        weekdays: {DateTime.saturday, DateTime.sunday},
        startMinute: 600,
        endMinute: 120,
      );
      expect(BlockSchedule.decode(s.encode()), s);
    });

    test('damage and gaps read as the default', () {
      const fallback = BlockSchedule();
      expect(BlockSchedule.decode(null), fallback);
      expect(BlockSchedule.decode('not json'), fallback);
      expect(BlockSchedule.decode('[1]'), fallback);
      final odd = BlockSchedule.decode(
          '{"on":true,"days":[0,3,9,"x"],"start":-5,"end":99999}');
      expect(odd.enabled, isTrue);
      expect(odd.weekdays, {3});
      expect(odd.startMinute, fallback.startMinute);
      expect(odd.endMinute, fallback.endMinute);
    });
  });
}
