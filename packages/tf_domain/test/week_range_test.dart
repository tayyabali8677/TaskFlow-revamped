import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  group('WeekRange', () {
    test('starts on the ISO Monday and ends on Sunday', () {
      final w = WeekRange.containing(LocalDate(2026, 11, 1)); // a Sunday
      expect(w.start, LocalDate(2026, 10, 26));
      expect(w.end, LocalDate(2026, 11, 1));
      expect(w.days, hasLength(7));
      expect(w.days.first.weekday, 1);
      expect(w.days.last.weekday, 7);
    });

    test('a Monday is its own start', () {
      final w = WeekRange.containing(LocalDate(2026, 11, 2));
      expect(w.start, LocalDate(2026, 11, 2));
    });

    test('crosses a year end', () {
      final w = WeekRange.containing(LocalDate(2027, 1, 1)); // a Friday
      expect(w.start, LocalDate(2026, 12, 28));
      expect(w.end, LocalDate(2027, 1, 3));
    });

    test('previous, next and contains', () {
      final w = WeekRange.containing(LocalDate(2026, 11, 4));
      expect(w.previous.next, w);
      expect(w.next.start, LocalDate(2026, 11, 9));
      expect(w.contains(LocalDate(2026, 11, 2)), isTrue);
      expect(w.contains(LocalDate(2026, 11, 8)), isTrue);
      expect(w.contains(LocalDate(2026, 11, 9)), isFalse);
      expect(w.contains(LocalDate(2026, 11, 1)), isFalse);
    });

    test('a start that is not a Monday is refused', () {
      expect(() => WeekRange(LocalDate(2026, 11, 3)), throwsArgumentError);
    });

    test('isOver is true once the Sunday has passed', () {
      final w = WeekRange.containing(LocalDate(2026, 11, 4));
      expect(w.isOver(LocalDate(2026, 11, 8)), isFalse);
      expect(w.isOver(LocalDate(2026, 11, 9)), isTrue);
    });
  });

  group('percentChange', () {
    test('compares with the previous week', () {
      expect(percentChange(12, 10), 20);
      expect(percentChange(5, 10), -50);
      expect(percentChange(10, 10), 0);
    });

    test('has no figure when there is nothing to compare with', () {
      expect(percentChange(5, null), isNull);
      expect(percentChange(null, 5), isNull);
      expect(percentChange(5, 0), isNull);
    });

    test('rounds to a whole percent', () {
      expect(percentChange(4, 3), 33);
    });
  });

  group('meanOf', () {
    test('is null for nothing, else the mean', () {
      expect(meanOf(const <int>[]), isNull);
      expect(meanOf([1, 2, 4]), closeTo(7 / 3, 1e-9));
    });
  });
}
