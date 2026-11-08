import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalMonth m(String s) => LocalMonth.parse(s);

void main() {
  group('construction and parsing', () {
    test('builds and prints YYYY-MM', () {
      expect(LocalMonth(2026, 3).toString(), '2026-03');
      expect(LocalMonth(987, 12).toString(), '0987-12');
      expect(m('2026-03'), LocalMonth(2026, 3));
    });

    test('rejects impossible months and years', () {
      expect(() => LocalMonth(2026, 0), throwsArgumentError);
      expect(() => LocalMonth(2026, 13), throwsArgumentError);
      expect(() => LocalMonth(-1, 1), throwsArgumentError);
      expect(() => LocalMonth(10000, 1), throwsArgumentError);
    });

    test('parse is strict', () {
      for (final bad in [
        '2026-3',
        '26-03',
        '2026/03',
        '2026-13',
        '2026-00',
        '2026-03-01',
        ' 2026-03',
        '',
        'march',
      ]) {
        expect(LocalMonth.tryParse(bad), isNull, reason: bad);
        expect(() => LocalMonth.parse(bad), throwsFormatException);
      }
    });

    test('of a date', () {
      expect(LocalMonth.of(LocalDate(2026, 2, 28)), m('2026-02'));
    });
  });

  group('calendar', () {
    test('start, end and length, including leap February', () {
      expect(m('2026-03').start, LocalDate(2026, 3, 1));
      expect(m('2026-03').end, LocalDate(2026, 3, 31));
      expect(m('2026-02').daysInMonth, 28);
      expect(m('2028-02').daysInMonth, 29);
      expect(m('2028-02').end, LocalDate(2028, 2, 29));
      expect(m('1900-02').daysInMonth, 28);
      expect(m('2000-02').daysInMonth, 29);
    });

    test('contains', () {
      expect(m('2026-03').contains(LocalDate(2026, 3, 31)), isTrue);
      expect(m('2026-03').contains(LocalDate(2026, 4, 1)), isFalse);
      expect(m('2026-03').contains(LocalDate(2025, 3, 15)), isFalse);
    });

    test('arithmetic across year boundaries', () {
      expect(m('2026-12').next, m('2027-01'));
      expect(m('2026-01').previous, m('2025-12'));
      expect(m('2026-03').plusMonths(25), m('2028-04'));
      expect(m('2026-03').plusMonths(-15), m('2024-12'));
      expect(m('2026-03').plusMonths(0), m('2026-03'));
    });

    test('monthsUntil and through', () {
      expect(m('2026-03').monthsUntil(m('2027-01')), 10);
      expect(m('2027-01').monthsUntil(m('2026-03')), -10);
      expect(m('2025-11').through(m('2026-02')), [
        m('2025-11'),
        m('2025-12'),
        m('2026-01'),
        m('2026-02'),
      ]);
      expect(m('2026-03').through(m('2026-03')), [m('2026-03')]);
      expect(m('2026-03').through(m('2026-01')), isEmpty);
    });
  });

  group('ordering and equality', () {
    test('compares by year then month', () {
      expect(m('2025-12') < m('2026-01'), isTrue);
      expect(m('2026-02') > m('2026-01'), isTrue);
      expect(m('2026-02') <= m('2026-02'), isTrue);
      expect(m('2026-02') >= m('2026-03'), isFalse);
      expect([m('2026-02'), m('2025-12'), m('2026-01')]..sort(), [
        m('2025-12'),
        m('2026-01'),
        m('2026-02'),
      ]);
    });

    test('equal months are equal and hash alike', () {
      expect(m('2026-03'), LocalMonth(2026, 3));
      expect({m('2026-03'), LocalMonth(2026, 3)}, hasLength(1));
      expect(m('2026-03') == m('2026-04'), isFalse);
    });

    test('storage form sorts like the months', () {
      final months = [m('2026-11'), m('2026-02'), m('2025-12')];
      final byText = months.map((x) => x.toString()).toList()..sort();
      expect(byText, (months.toList()..sort()).map((x) => '$x').toList());
    });
  });
}
