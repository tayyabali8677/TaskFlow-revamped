// These literals must hold in EVERY time zone. CI runs this file under
// TZ=UTC, TZ=Pacific/Kiritimati (UTC+14) and TZ=America/Los_Angeles; a parse
// that touches the machine's zone fails at least one of them.
import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_import/src/mapping/org_tasks/legacy_time.dart';

void main() {
  group('parseInstantMillis', () {
    test('Z is UTC', () {
      expect(
          parseLegacyInstantMillis('2026-10-20T10:00:00.000Z'), 1792490400000);
    });

    test('an explicit offset is honoured (+05:00 is 5 hours earlier in UTC)',
        () {
      expect(parseLegacyInstantMillis('2026-10-20T10:00:00.000+05:00'),
          1792472400000);
      expect(
          parseLegacyInstantMillis('2026-10-20T10:00:00+0500'), 1792472400000);
    });

    test('a negative offset', () {
      expect(parseLegacyInstantMillis('2026-10-20T23:30:00.000-08:00'),
          1792567800000);
    });

    test('no offset means UTC, never the machine zone', () {
      expect(
          parseLegacyInstantMillis('2026-10-20T10:00:00.000'), 1792490400000);
      expect(parseLegacyInstantMillis('2026-10-20T10:00'), 1792490400000);
      expect(parseLegacyInstantMillis('2026-10-20 10:00:00'), 1792490400000);
    });

    test('a bare date is midnight UTC', () {
      expect(parseLegacyInstantMillis('2026-10-20'), 1792454400000);
    });

    test('fractional seconds are kept to the millisecond', () {
      expect(
          parseLegacyInstantMillis('2026-10-20T10:00:00.123Z'), 1792490400123);
    });

    test('garbage and impossible values are null, not exceptions', () {
      for (final bad in [
        null,
        '',
        '   ',
        'yesterday',
        '2026-13-01T00:00:00Z',
        '2026-02-30T00:00:00Z',
        '2026-10-20T25:00:00Z',
        '2026-10-20T10:61:00Z',
        '20/10/2026',
        '1792490400000',
      ]) {
        expect(parseLegacyInstantMillis(bad), isNull, reason: '$bad');
      }
    });
  });

  group('legacyDatePart', () {
    test('a plain date', () {
      expect(legacyDatePart('2026-11-10'), LocalDate(2026, 11, 10));
    });

    test('a datetime keeps the date AS WRITTEN, with no zone conversion', () {
      // 23:30 at -08:00 is already the 21st in UTC; the writer meant the 20th.
      expect(legacyDatePart('2026-10-20T23:30:00.000-08:00'),
          LocalDate(2026, 10, 20));
      // 02:00 at +14:00 is the 19th in UTC.
      expect(
          legacyDatePart('2026-10-20T02:00:00+14:00'), LocalDate(2026, 10, 20));
      expect(
          legacyDatePart('2026-11-03T09:30:00.000Z'), LocalDate(2026, 11, 3));
    });

    test('blank, null and malformed are null', () {
      for (final bad in [
        null,
        '',
        ' ',
        '10/11/2026',
        '2026-11-1',
        '2026-02-30',
        '2026-11-10x',
        '2026-11-10T',
      ]) {
        expect(legacyDatePart(bad), isNull, reason: '$bad');
      }
    });

    test('hasTimePart tells a datetime from a date', () {
      expect(legacyHasTimePart('2026-11-10'), isFalse);
      expect(legacyHasTimePart('2026-11-10T09:00:00Z'), isTrue);
    });
  });
}
