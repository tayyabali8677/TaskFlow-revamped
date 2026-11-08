import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

/// "Today" for the golden table: Wednesday 4 November 2026.
final DateTime today = DateTime(2026, 11, 4, 9, 30);

TaskParser parserAt(DateTime now) => TaskParser(clock: () => now);

/// One compact string per token: `type=value`, with `?` when ambiguous.
String describe(ParsedToken t) {
  final value = switch (t.value) {
    final LocalDate d => d.toString(),
    final Priority p => p.dbValue,
    final RecurrenceHint r =>
      '${r.frequency.dbValue}${r.interval != 1 ? '/${r.interval}' : ''}'
          '${r.weekday != null ? '@${r.weekday}' : ''}',
    final Object? other => '$other',
  };
  return '${t.type.name}=$value${t.ambiguous ? '?' : ''}';
}

List<String> summary(ParseResult r) => r.tokens.map(describe).toList();

class Row {
  const Row(this.input, this.title, [this.tokens = const []]);

  final String input;
  final String title;
  final List<String> tokens;
}

/// Phrase -> expected title and tokens. The first block is the old app's
/// `parseTask.ts` cases; the rest are the extensions.
const List<Row> golden = [
  // ---- priority (old app) -------------------------------------------------
  Row('Fix bug p1', 'Fix bug', ['priority=very_high']),
  Row('Fix bug p2', 'Fix bug', ['priority=high']),
  Row('Fix bug p3', 'Fix bug', ['priority=medium']),
  Row('Fix bug p4', 'Fix bug', ['priority=low']),
  Row('Fix bug p5', 'Fix bug', ['priority=very_low']),
  Row('P1 fix bug', 'fix bug', ['priority=very_high']),
  Row('Fix urgent bug', 'Fix bug', ['priority=very_high']),
  Row('Ship it ASAP', 'Ship it', ['priority=very_high']),
  Row('important: call bank', 'call bank', ['priority=high']),
  Row('Clean desk low priority', 'Clean desk', ['priority=low']),
  Row('Prepare high priority report', 'Prepare report', ['priority=high']),
  Row('Do p1 first and urgent later', 'Do first and urgent later', [
    'priority=very_high',
  ]),
  Row('Fix bug p6', 'Fix bug p6'),
  Row('Fix bug p10', 'Fix bug p10'),
  Row('Fix bug p0', 'Fix bug p0'),
  // ---- priority extensions ------------------------------------------------
  Row('Fix bug !high', 'Fix bug', ['priority=high']),
  Row('Fix bug !urgent', 'Fix bug', ['priority=very_high']),
  Row('Fix bug !medium', 'Fix bug', ['priority=medium']),
  Row('Fix bug !low', 'Fix bug', ['priority=low']),
  Row('Fix bug !lowest', 'Fix bug', ['priority=very_low']),
  Row('Fix bug !1', 'Fix bug', ['priority=very_high']),
  Row('Fix bug !5', 'Fix bug', ['priority=very_low']),
  Row('Fix bug !whatever', 'Fix bug !whatever'),
  Row('Wow!high', 'Wow!high'),
  // "high" without a sigil is just a word.
  Row('Raise the high score', 'Raise the high score'),
  Row('Set low expectations', 'Set low expectations'),
  // ---- category and tags (old app) ----------------------------------------
  Row('Plan #work', 'Plan', ['category=work']),
  Row('Plan #Work-Stuff', 'Plan', ['category=work-stuff']),
  Row('Plan @home', 'Plan', ['tag=home']),
  Row('Plan @home @phone', 'Plan', ['tag=home', 'tag=phone']),
  Row('Plan #work @home', 'Plan', ['category=work', 'tag=home']),
  Row('Plan #a #b', 'Plan #b', ['category=a']),
  Row('@urgent call', 'call', ['tag=urgent']),
  Row('#important call', 'call', ['category=important']),
  Row('@monday sync', 'sync', ['tag=monday']),
  Row('Mail me@example.com', 'Mail me@example.com'),
  Row('Tidy # 5', 'Tidy # 5'),
  // ---- project ------------------------------------------------------------
  Row('Draft copy +Website', 'Draft copy', ['project=Website']),
  Row('Draft copy +"Big Launch"', 'Draft copy', ['project=Big Launch']),
  Row('Learn C++ today', 'Learn C++', ['date=2026-11-04']),
  Row('Add 1 + 2', 'Add 1 + 2'),
  // ---- dates (old app) ----------------------------------------------------
  Row('Pay rent 2026-12-01', 'Pay rent', ['date=2026-12-01']),
  Row('Pay rent 2026-02-30', 'Pay rent 2026-02-30'),
  Row('Review in 3 days', 'Review', ['date=2026-11-07']),
  Row('Review in 1 day', 'Review', ['date=2026-11-05']),
  Row('Review in 2 weeks', 'Review', ['date=2026-11-18']),
  Row('Review in 1 week', 'Review', ['date=2026-11-11']),
  Row('Review next week', 'Review', ['date=2026-11-11']),
  Row('Review next month', 'Review', ['date=2026-12-04']),
  Row('Review next year', 'Review', ['date=2027-11-04']),
  Row('Review end of month', 'Review', ['date=2026-11-30']),
  Row('Review end of week', 'Review', ['date=2026-11-08']),
  Row('Review tomorrow', 'Review', ['date=2026-11-05']),
  Row('Review today', 'Review', ['date=2026-11-04']),
  Row('Tomorrow review', 'review', ['date=2026-11-05']),
  Row('Review friday', 'Review', ['date=2026-11-06']),
  Row('Review Fri', 'Review', ['date=2026-11-06']),
  Row('Review monday', 'Review', ['date=2026-11-09']),
  Row('Review wednesday', 'Review', ['date=2026-11-11']),
  Row('Review sunday', 'Review', ['date=2026-11-08']),
  Row('Review this friday', 'Review', ['date=2026-11-06']),
  Row('Review this monday', 'Review', ['date=2026-11-09']),
  Row('Review this wednesday', 'Review', ['date=2026-11-04']),
  Row('Review next friday', 'Review', ['date=2026-11-13']),
  Row('Review next monday', 'Review', ['date=2026-11-16']),
  Row('Review next wednesday', 'Review', ['date=2026-11-11']),
  Row('Review next sunday', 'Review', ['date=2026-11-15']),
  Row('Review jan 15', 'Review', ['date=2027-01-15']),
  Row('Review Nov 20', 'Review', ['date=2026-11-20']),
  Row('Review nov 4', 'Review', ['date=2026-11-04']),
  Row('Review nov 3', 'Review', ['date=2027-11-03']),
  Row('Review december 25', 'Review', ['date=2026-12-25']),
  // Old precedence: tomorrow beats a weekday name.
  Row('Call tomorrow about monday report', 'Call about monday report', [
    'date=2026-11-05',
  ]),
  // ---- dates (extensions) -------------------------------------------------
  Row('Review tonight', 'Review', ['date=2026-11-04']),
  Row('Review day after tomorrow', 'Review', ['date=2026-11-06']),
  Row('Review in 1 month', 'Review', ['date=2026-12-04']),
  Row('Review in 2 years', 'Review', ['date=2028-11-04']),
  Row('Review on friday', 'Review', ['date=2026-11-06']),
  Row('Review on Apr 25', 'Review', ['date=2027-04-25']),
  Row('Review Apr 25th', 'Review', ['date=2027-04-25']),
  Row('Review apr. 25', 'Review', ['date=2027-04-25']),
  Row('Review 25 apr', 'Review', ['date=2027-04-25']),
  Row('Review 25th of April', 'Review', ['date=2027-04-25']),
  Row('Review jan 15 2028', 'Review', ['date=2028-01-15']),
  Row('Review jan 15, 2028', 'Review', ['date=2028-01-15']),
  Row('Review the end of the month', 'Review the', ['date=2026-11-30']),
  Row('Review eom', 'Review', ['date=2026-11-30']),
  Row('Review 3/14', 'Review', ['date=2027-03-14']),
  Row('Review 12/25', 'Review', ['date=2026-12-25']),
  Row('Review 3/4', 'Review', ['date=2027-03-04?']),
  Row('Review 5/5', 'Review', ['date=2027-05-05']),
  Row('Review 3/14/2028', 'Review', ['date=2028-03-14']),
  Row('Review 3/14/28', 'Review', ['date=2028-03-14']),
  Row('Review 13/45', 'Review 13/45'),
  Row('Add 1/2 cup sugar', 'Add cup sugar', ['date=2027-01-02?']),
  Row('Review feb 29', 'Review', ['date=2028-02-29']),
  Row('Review feb 29 2028', 'Review', ['date=2028-02-29']),
  Row('Review feb 29 2027', 'Review feb 29 2027'),
  Row('Review feb 30', 'Review feb 30'),
  Row('Review apr 31', 'Review apr 31'),
  // A calendar date beats a bare weekday name.
  Row('Review sat apr 25', 'Review sat', ['date=2027-04-25']),
  // ---- times --------------------------------------------------------------
  Row('Call at 4pm', 'Call', ['time=960']),
  Row('Call at 4 PM', 'Call', ['time=960']),
  Row('Call 4pm', 'Call', ['time=960']),
  Row('Call 4:30pm', 'Call', ['time=990']),
  Row('Call 4.30pm', 'Call', ['time=990']),
  Row('Call 16:00', 'Call', ['time=960']),
  Row('Call at 16:00', 'Call', ['time=960']),
  Row('Call 9:05 am', 'Call', ['time=545']),
  Row('Call 9:05 a.m.', 'Call', ['time=545']),
  Row('Call 12am', 'Call', ['time=0']),
  Row('Call 12pm', 'Call', ['time=720']),
  Row('Call at noon', 'Call', ['time=720']),
  Row('Call noon', 'Call', ['time=720']),
  Row('Call midnight', 'Call', ['time=0']),
  Row('Call 23:59', 'Call', ['time=1439']),
  Row('Call 0:00', 'Call', ['time=0']),
  Row('Call 24:00', 'Call 24:00'),
  Row('Call 13pm', 'Call 13pm'),
  Row('Call 4:75pm', 'Call 4:75pm'),
  Row('Call tomorrow at 4pm', 'Call', ['date=2026-11-05', 'time=960']),
  Row('Call friday 9:30', 'Call', ['date=2026-11-06', 'time=570']),
  // A bare hour could be morning or evening.
  Row('meet at 5', 'meet', ['time=1020?']),
  Row('meet at 9', 'meet', ['time=540?']),
  Row('meet at 12', 'meet', ['time=720?']),
  Row('meet at 17', 'meet', ['time=1020']),
  Row('meet at 0', 'meet at 0'),
  Row('meet at 25', 'meet at 25'),
  Row('Ratio at 5:1', 'Ratio at 5:1'),
  Row('Meeting 10:30-11:30', 'Meeting -11:30', ['time=630']),
  Row('Call 10:30:15', 'Call 10:30:15'),
  // ---- estimates ----------------------------------------------------------
  Row('Write ~30m', 'Write', ['estimate=30']),
  Row('Write ~2h', 'Write', ['estimate=120']),
  Row('Write ~1.5h', 'Write', ['estimate=90']),
  Row('Write ~2h30m', 'Write', ['estimate=150']),
  Row('Write ~2h30', 'Write', ['estimate=150']),
  Row('Write ~2h 30m', 'Write', ['estimate=150']),
  Row('Write ~90', 'Write', ['estimate=90']),
  Row('Write ~45min', 'Write', ['estimate=45']),
  Row('Write ~2 hours', 'Write', ['estimate=120']),
  Row('Write ~ 20m', 'Write', ['estimate=20']),
  Row('Write 2h', 'Write', ['estimate=120']),
  Row('Write 45min', 'Write', ['estimate=45']),
  Row('Write 1h 30m', 'Write', ['estimate=90']),
  Row('Write 30 minutes', 'Write', ['estimate=30']),
  Row('Write for 2 hours', 'Write for', ['estimate=120']),
  Row('Write ~0m', 'Write ~0m'),
  Row('Write ~99999', 'Write ~99999'),
  Row('Write ~721h', 'Write ~721h'),
  Row('Write in 2 hours', 'Write in 2 hours'),
  Row('Write 5 m', 'Write 5 m'),
  Row('Version 2.5m release', 'Version 2.5m release'),
  // ---- recurrence ---------------------------------------------------------
  Row('Water plants every day', 'Water plants', ['recurrence=daily']),
  Row('Water plants each day', 'Water plants', ['recurrence=daily']),
  Row('Standup every weekday', 'Standup', ['recurrence=weekdays']),
  Row('Report every week', 'Report', ['recurrence=weekly']),
  Row('Rent every month', 'Rent', ['recurrence=monthly']),
  Row('Sweep every other week', 'Sweep', ['recurrence=biweekly']),
  Row('Sweep every 2 weeks', 'Sweep', ['recurrence=biweekly']),
  Row('Sweep every 3 days', 'Sweep', ['recurrence=custom/3']),
  Row('Sweep every 1 day', 'Sweep', ['recurrence=daily']),
  Row('Sweep every 7 days', 'Sweep', ['recurrence=weekly']),
  Row('Sweep every 14 days', 'Sweep', ['recurrence=biweekly']),
  Row('Sweep every 3 weeks', 'Sweep', ['recurrence=custom/21']),
  Row('Sweep every other day', 'Sweep', ['recurrence=custom/2']),
  Row('Gym every monday', 'Gym', ['recurrence=weekly@1']),
  Row('Gym every Tue', 'Gym', ['recurrence=weekly@2']),
  Row('Gym every other friday', 'Gym', ['recurrence=biweekly@5']),
  Row('Close books every last day of the month', 'Close books', [
    'recurrence=last_day_of_month',
  ]),
  Row('Close books every month end', 'Close books', [
    'recurrence=last_day_of_month',
  ]),
  Row('Gym every monday at 6am', 'Gym', ['recurrence=weekly@1', 'time=360']),
  Row('Weekly report', 'Weekly report'),
  Row('Daily standup', 'Daily standup'),
  Row('Every thing counts', 'Every thing counts'),
  Row('Sweep every 400 days', 'Sweep every 400 days'),
  // ---- everything together ------------------------------------------------
  Row('Call Sam tomorrow at 4pm p2 #work @phone ~30m +Website', 'Call Sam', [
    'date=2026-11-05',
    'time=960',
    'priority=high',
    'category=work',
    'tag=phone',
    'estimate=30',
    'project=Website',
  ]),
  Row('Buy milk, tomorrow', 'Buy milk', ['date=2026-11-05']),
  Row('  spaced   out   tomorrow  ', 'spaced out', ['date=2026-11-05']),
  // ---- adversarial: words that look like syntax ---------------------------
  Row('I may go', 'I may go'),
  Row('May I help', 'May I help'),
  Row('may 5', '', ['date=2027-05-05']),
  Row('Mar 5 march', 'march', ['date=2027-03-05']),
  Row('Read chapter 5 on Monday', 'Read chapter 5', ['date=2026-11-09']),
  Row('Call 555-1234', 'Call 555-1234'),
  Row('Ate 2 apples', 'Ate 2 apples'),
  Row('Version 2.0 release', 'Version 2.0 release'),
  Row('Pay the 5th bill', 'Pay the 5th bill'),
  Row('this is urgent', 'this is', ['priority=very_high']),
  Row('Monday', '', ['date=2026-11-09']),
  Row('', ''),
  Row('   ', ''),
  Row('Just a plain task', 'Just a plain task'),
  Row('Unicode café ☕ tomorrow', 'Unicode café ☕', ['date=2026-11-05']),
  Row('Sunday school', 'school', ['date=2026-11-08']),
  Row('Write 12h notes', 'Write notes', ['estimate=720']),
  // ---- Arabic-Indic and Persian digits ------------------------------------
  Row('Review in ٣ days', 'Review', ['date=2026-11-07']),
  Row('Review jan ١٥', 'Review', ['date=2027-01-15']),
  Row('Review ٢٠٢٦-١٢-٠١', 'Review', ['date=2026-12-01']),
  Row('Review ۲۰۲۶-۱۲-۰۱', 'Review', ['date=2026-12-01']),
  Row('Call ٤ pm', 'Call', ['time=960']),
  Row('Call ٤ م', 'Call', ['time=960']),
  Row('Call ٩ ص', 'Call', ['time=540']),
  Row('Call ١٦:٣٠', 'Call', ['time=990']),
  Row('Call ۱۶:۳۰', 'Call', ['time=990']),
  Row('Call at ٥', 'Call', ['time=1020?']),
  Row('Write ~٣٠m', 'Write', ['estimate=30']),
  Row('Write ~۱.۵h', 'Write', ['estimate=90']),
  Row('Write ~١٫٥h', 'Write', ['estimate=90']),
  Row('Fix bug p٣', 'Fix bug', ['priority=medium']),
  Row('Review ٣/١٤', 'Review', ['date=2027-03-14']),
  Row('Sweep every ٣ days', 'Sweep', ['recurrence=custom/3']),
];

void main() {
  final parser = parserAt(today);

  group('golden table', () {
    test('has at least 80 cases', () {
      expect(golden.length, greaterThanOrEqualTo(80));
    });

    for (final row in golden) {
      test('"${row.input}"', () {
        final r = parser.parse(row.input);
        expect(r.title, row.title);
        expect(summary(r), row.tokens);
      });
    }
  });

  group('structural guarantees over the golden table', () {
    test('spans index the original text exactly and never overlap', () {
      for (final row in golden) {
        final r = parser.parse(row.input);
        var cursor = 0;
        for (final t in r.tokens) {
          expect(t.start, greaterThanOrEqualTo(cursor), reason: row.input);
          expect(t.end, greaterThan(t.start), reason: row.input);
          expect(t.end, lessThanOrEqualTo(row.input.length));
          expect(row.input.substring(t.start, t.end), t.text);
          expect(t.span, (start: t.start, end: t.end));
          cursor = t.end;
        }
      }
    });

    test('the title is the input with the token spans cut out', () {
      for (final row in golden) {
        final r = parser.parse(row.input);
        var rest = row.input;
        for (final t in r.tokens.reversed) {
          rest = '${rest.substring(0, t.start)} ${rest.substring(t.end)}';
        }
        expect(r.title, buildTitle(row.input, r.tokens), reason: row.input);
        expect(
          rest
              .replaceAll(RegExp(r'\s+'), ' ')
              .trim()
              .replaceAll(RegExp(r'^[,;:\s]+|[,;:\s]+$'), ''),
          r.title.replaceAll(RegExp(r'\s+([,;:])'), r'$1'),
          reason: row.input,
        );
      }
    });

    test('parsing a title again finds nothing new', () {
      // Removing one token can expose another ("p1 and urgent"), so only
      // titles that were fully consumed once are expected to be stable.
      const unstable = {
        'Do p1 first and urgent later',
        'Meeting 10:30-11:30',
        'Plan #a #b',
        'Add 1/2 cup sugar',
        'Mar 5 march',
        'Review sat apr 25',
        'Review the end of the month',
        'Write for 2 hours',
        'Call tomorrow about monday report',
      };
      for (final row in golden) {
        if (unstable.contains(row.input)) continue;
        final first = parser.parse(row.input);
        final second = parser.parse(first.title);
        // Titles that still hold unparsed syntax (p6, feb 30, ...) have no
        // tokens the first time either, so they are stable too.
        expect(second.title, first.title, reason: row.input);
        expect(second.tokens, isEmpty, reason: row.input);
      }
    });

    test('digits in Arabic-Indic or Persian form parse like ASCII ones', () {
      String convert(String s, int zero) => String.fromCharCodes(
        s.runes.map((r) => r >= 0x30 && r <= 0x39 ? zero + r - 0x30 : r),
      );
      for (final row in golden) {
        final ascii = parser.parse(row.input);
        for (final zero in const [0x0660, 0x06F0]) {
          final other = parser.parse(convert(row.input, zero));
          expect(
            summary(other),
            summary(ascii),
            reason: '${row.input} with digits at U+${zero.toRadixString(16)}',
          );
          expect(
            [for (final t in other.tokens) t.span],
            [for (final t in ascii.tokens) t.span],
          );
        }
      }
    });

    test('no input throws and every token is well formed (fuzz)', () {
      const pieces = [
        'tomorrow',
        'today',
        'monday',
        'next',
        'this',
        'in',
        '3',
        'days',
        'weeks',
        'at',
        '4pm',
        '16:00',
        'noon',
        'p1',
        'p9',
        '#work',
        '@home',
        '+proj',
        '+"a b"',
        '~30m',
        '~',
        '2h',
        'every',
        'other',
        'day',
        'week',
        'jan',
        '15',
        '3/4',
        '2026-01-01',
        'may',
        'urgent',
        '!high',
        '!',
        '#',
        '@',
        '+',
        '٣',
        '۱۶:۳۰',
        'م',
        ':',
        '/',
        '-',
        ',',
        '.',
        'é',
        '☕',
        '\n',
        '\t',
        '  ',
        'end',
        'of',
        'month',
        'x',
      ];
      for (var seed = 1; seed <= 600; seed++) {
        final rng = Random(seed);
        final input = [
          for (var i = 0; i < rng.nextInt(14); i++)
            pieces[rng.nextInt(pieces.length)],
        ].join(rng.nextBool() ? ' ' : '');
        final r = parser.parse(input);
        var cursor = 0;
        for (final t in r.tokens) {
          expect(t.start, greaterThanOrEqualTo(cursor), reason: input);
          expect(t.end, lessThanOrEqualTo(input.length), reason: input);
          expect(input.substring(t.start, t.end), t.text, reason: input);
          cursor = t.end;
          if (t.type == TokenType.time) {
            expect(t.value as int, inInclusiveRange(0, 1439), reason: input);
          }
          if (t.type == TokenType.estimate) {
            expect(t.value as int, inInclusiveRange(1, 43200), reason: input);
          }
        }
        expect(r.title, isNot(startsWith(' ')));
        expect(r.title, isNot(endsWith(' ')));
        expect(r.title, isNot(contains('  ')));
        // At most one of each single-valued token.
        for (final type in const [
          TokenType.date,
          TokenType.time,
          TokenType.estimate,
          TokenType.priority,
          TokenType.category,
          TokenType.project,
          TokenType.recurrence,
        ]) {
          expect(
            r.tokensOf(type).length,
            lessThanOrEqualTo(1),
            reason: '$type in "$input"',
          );
        }
      }
    });
  });

  group('calendar edges', () {
    test('year boundary', () {
      final p = parserAt(DateTime(2026, 12, 30));
      expect(
        p.parse('x in 3 days').firstOf(TokenType.date)!.value,
        LocalDate(2027, 1, 2),
      );
      expect(
        p.parse('x jan 1').firstOf(TokenType.date)!.value,
        LocalDate(2027, 1, 1),
      );
      expect(
        p.parse('x dec 30').firstOf(TokenType.date)!.value,
        LocalDate(2026, 12, 30),
      );
      expect(
        p.parse('x dec 29').firstOf(TokenType.date)!.value,
        LocalDate(2027, 12, 29),
      );
      expect(
        p.parse('x end of month').firstOf(TokenType.date)!.value,
        LocalDate(2026, 12, 31),
      );
      expect(
        p.parse('x next year').firstOf(TokenType.date)!.value,
        LocalDate(2027, 12, 30),
      );
    });

    test('month end and leap days', () {
      final jan31 = parserAt(DateTime(2027, 1, 31));
      expect(
        jan31.parse('x next month').firstOf(TokenType.date)!.value,
        LocalDate(2027, 2, 28),
      );
      expect(
        jan31.parse('x in 1 month').firstOf(TokenType.date)!.value,
        LocalDate(2027, 2, 28),
      );
      final leapJan31 = parserAt(DateTime(2028, 1, 31));
      expect(
        leapJan31.parse('x next month').firstOf(TokenType.date)!.value,
        LocalDate(2028, 2, 29),
      );
      final feb28 = parserAt(DateTime(2028, 2, 28));
      expect(
        feb28.parse('x tomorrow').firstOf(TokenType.date)!.value,
        LocalDate(2028, 2, 29),
      );
      expect(
        feb28.parse('x end of month').firstOf(TokenType.date)!.value,
        LocalDate(2028, 2, 29),
      );
      final feb29 = parserAt(DateTime(2028, 2, 29));
      expect(
        feb29.parse('x next year').firstOf(TokenType.date)!.value,
        LocalDate(2029, 2, 28),
      );
      expect(
        feb29.parse('x feb 29').firstOf(TokenType.date)!.value,
        LocalDate(2028, 2, 29),
      );
      final mar2028 = parserAt(DateTime(2028, 3, 1));
      expect(
        mar2028.parse('x feb 29').firstOf(TokenType.date)!.value,
        LocalDate(2032, 2, 29),
      );
    });

    test('on a Sunday', () {
      final sunday = parserAt(DateTime(2026, 11, 8));
      LocalDate d(String s) =>
          sunday.parse(s).firstOf(TokenType.date)!.value! as LocalDate;
      expect(d('x end of week'), LocalDate(2026, 11, 8));
      expect(d('x this sunday'), LocalDate(2026, 11, 8));
      expect(d('x sunday'), LocalDate(2026, 11, 15));
      expect(d('x next sunday'), LocalDate(2026, 11, 15));
      expect(d('x monday'), LocalDate(2026, 11, 9));
      expect(d('x next monday'), LocalDate(2026, 11, 16));
      expect(d('x saturday'), LocalDate(2026, 11, 14));
    });

    test('the clock is read on every parse', () {
      var now = DateTime(2026, 11, 4);
      final p = TaskParser(clock: () => now);
      expect(
        p.parse('x tomorrow').firstOf(TokenType.date)!.value,
        LocalDate(2026, 11, 5),
      );
      now = DateTime(2026, 11, 30, 23, 59);
      expect(
        p.parse('x tomorrow').firstOf(TokenType.date)!.value,
        LocalDate(2026, 12, 1),
      );
    });

    test('late evening is still today (local date, not UTC)', () {
      final p = parserAt(DateTime(2026, 11, 4, 23, 59));
      expect(
        p.parse('x today').firstOf(TokenType.date)!.value,
        LocalDate(2026, 11, 4),
      );
    });
  });

  group('project, tag and category names', () {
    const projects = ['Website', 'Work Stuff', 'Home', 'Homework'];

    ParsedToken project(String text, {Iterable<String>? names = projects}) =>
        parser.parse(text, projectNames: names).firstOf(TokenType.project)!;

    test('a unique prefix resolves to the full name', () {
      final t = project('x +web');
      expect(t.value, 'Website');
      expect(t.match, TokenMatch.resolved);
      expect(t.ambiguous, isFalse);
    });

    test('an exact name beats a longer name sharing its prefix', () {
      final t = project('x +home');
      expect(t.value, 'Home');
      expect(t.match, TokenMatch.resolved);
    });

    test('a prefix that fits two names is ambiguous and lists them', () {
      final t = project('x +hom');
      expect(t.match, TokenMatch.ambiguous);
      expect(t.ambiguous, isTrue);
      expect(t.candidates, unorderedEquals(['Home', 'Homework']));
    });

    test('a name that matches nothing is unknown, keeping what was typed', () {
      final t = project('x +Nowhere');
      expect(t.match, TokenMatch.unknown);
      expect(t.value, 'Nowhere');
      expect(t.ambiguous, isFalse);
    });

    test('hyphens, underscores and quotes find multi-word names', () {
      expect(project('x +work-stuff').value, 'Work Stuff');
      expect(project('x +work_stuff').value, 'Work Stuff');
      expect(project('x +"work stuff"').value, 'Work Stuff');
      expect(project('x +Work').value, 'Work Stuff');
    });

    test('matching ignores case', () {
      expect(project('x +WEBSITE').value, 'Website');
    });

    test('without a name list nothing is checked', () {
      final t = project('x +anything', names: null);
      expect(t.match, TokenMatch.notChecked);
      expect(t.value, 'anything');
    });

    test('an empty list means every project is unknown', () {
      expect(project('x +anything', names: const []).match, TokenMatch.unknown);
    });

    test('duplicate names that fold together are ambiguous', () {
      final t = project('x +home', names: const ['Home', 'home']);
      expect(t.match, TokenMatch.ambiguous);
    });

    test('tags compare against the known tags, ignoring case', () {
      final r = parser.parse('x @Phone @mail', knownTags: ['phone']);
      final tags = r.tokensOf(TokenType.tag).toList();
      expect(tags[0].value, 'phone');
      expect(tags[0].match, TokenMatch.resolved);
      expect(tags[1].value, 'mail');
      expect(tags[1].match, TokenMatch.unknown);
      expect(
        parser.parse('x @a').firstOf(TokenType.tag)!.match,
        TokenMatch.notChecked,
      );
    });

    test('categories compare against the known categories', () {
      final r = parser.parse('x #Work', knownCategories: ['work', 'home']);
      expect(r.firstOf(TokenType.category)!.match, TokenMatch.resolved);
      final u = parser.parse('x #play', knownCategories: ['work']);
      expect(u.firstOf(TokenType.category)!.match, TokenMatch.unknown);
    });
  });

  group('rejecting a token keeps its text', () {
    test('titleKeeping puts the rejected phrase back', () {
      final r = parser.parse('Call Sam tomorrow at 4pm p2');
      expect(r.title, 'Call Sam');
      final date = r.firstOf(TokenType.date)!;
      expect(r.titleKeeping([date]), 'Call Sam tomorrow');
      final time = r.firstOf(TokenType.time)!;
      expect(r.titleKeeping([date, time]), 'Call Sam tomorrow at 4pm');
      expect(r.titleKeeping(const []), 'Call Sam');
      expect(r.titleKeeping(r.tokens), 'Call Sam tomorrow at 4pm p2');
    });

    test('result helpers', () {
      final r = parser.parse('x @a @b p1');
      expect(r.tokensOf(TokenType.tag).length, 2);
      expect(r.firstOf(TokenType.priority)!.value, Priority.veryHigh);
      expect(r.firstOf(TokenType.date), isNull);
      expect(r.input, 'x @a @b p1');
      expect(r.toString(), contains('x'));
      expect(r.tokens.first.toString(), contains('tag'));
    });
  });

  group('recurrence hints', () {
    test('equality and toString', () {
      expect(
        const RecurrenceHint(Frequency.weekly, weekday: 1),
        const RecurrenceHint(Frequency.weekly, weekday: 1),
      );
      expect(
        const RecurrenceHint(Frequency.weekly),
        isNot(const RecurrenceHint(Frequency.daily)),
      );
      expect(
        const RecurrenceHint(Frequency.custom, interval: 3).toString(),
        contains('custom'),
      );
      expect(
        const RecurrenceHint(Frequency.daily).hashCode,
        const RecurrenceHint(Frequency.daily).hashCode,
      );
    });

    test('every weekday leaves the date alone', () {
      final r = parser.parse('Standup every weekday');
      expect(r.firstOf(TokenType.date), isNull);
    });

    test('"every monday" is a recurrence, not a date', () {
      final r = parser.parse('Gym every monday');
      expect(r.firstOf(TokenType.date), isNull);
      expect(
        (r.firstOf(TokenType.recurrence)!.value as RecurrenceHint).weekday,
        1,
      );
    });
  });

  group('vocabulary', () {
    test('the English vocabulary is the default and covers the basics', () {
      expect(englishVocabulary.weekdays['monday'], 1);
      expect(englishVocabulary.weekdays['sun'], 7);
      expect(englishVocabulary.months['sept'], 9);
      expect(englishVocabulary.bangPriorities['high'], Priority.high);
    });

    test('a custom vocabulary can replace the words', () {
      final p = TaskParser(clock: () => today, vocabulary: const _Shouty());
      expect(
        p.parse('x MORGEN').firstOf(TokenType.date)!.value,
        LocalDate(2026, 11, 5),
      );
      expect(p.parse('x tomorrow').firstOf(TokenType.date), isNull);
    });
  });
}

/// English with "morgen" for tomorrow, to prove the words are swappable.
final class _Shouty extends EnglishVocabulary {
  const _Shouty();

  @override
  List<String> get tomorrow => const ['morgen'];
}
