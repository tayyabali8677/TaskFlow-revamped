/// Due-date phrases: `tomorrow`, `next friday`, `in 3 days`, `jan 15`,
/// `2026-03-01`, `3/14`, `end of month`.
///
/// The phrase list and the weekday and month arithmetic are ported from the
/// old app's `parseTask.ts` (its weekday quirks included, because its tests
/// are the golden table); the changes are listed in `docs/handoff`:
///
///  * "next month" and "next year" clamp the day (31 Jan + 1 month is the end
///    of February, not 3 March);
///  * a calendar date ("apr 25", "3/14") beats a bare weekday name, so
///    "sat apr 25" reads as the 25th, not the next Saturday;
///  * 29 February with no year means the next 29 February that exists;
///  * a date that does not exist ("feb 30") is not a date and stays text.
library;

import '../value_objects/local_date.dart';
import 'nlp_text.dart';
import 'parsed_token.dart';
import 'parser_vocabulary.dart';

typedef _Build = ({LocalDate date, bool ambiguous})? Function(RegExpMatch m);

final class _Rule {
  const _Rule(this.regex, this.build);

  final RegExp regex;
  final _Build build;
}

/// Finds one date token for one vocabulary.
final class DatePhrases {
  DatePhrases(this.vocabulary) {
    final v = vocabulary;
    final names = alt(v.weekdays.keys);
    final months = alt(v.months.keys);
    final on = '(?:${alt(v.onWord)}\\s+)?';
    final next = alt([v.next]);
    final thisW = alt([v.thisWord]);

    _iso = rx('$wordStart(\\d{4})-(\\d{2})-(\\d{2})$wordEnd');
    _in = rx(
      '$wordStart${alt(v.inWord)}\\s+(?<n>\\d{1,4})\\s+'
      '(?<u>${alt([
            ...v.weekUnits,
            ...v.dayUnits,
            ...v.monthUnits,
            ...v.yearUnits
          ])})'
      '$wordEnd',
    );
    _nextYear = rx('$wordStart$next\\s+${alt(v.yearUnits)}$wordEnd');
    _nextMonth = rx('$wordStart$next\\s+${alt(v.monthUnits)}$wordEnd');
    _nextWeek = rx('$wordStart$next\\s+${alt(v.weekUnits)}$wordEnd');
    _endOfMonth = rx('$wordStart${alt(v.endOfMonth)}$wordEnd');
    _endOfWeek = rx('$wordStart${alt(v.endOfWeek)}$wordEnd');
    _dayAfter = rx('$wordStart${alt(v.dayAfterTomorrow)}$wordEnd');
    _tomorrow = rx('$wordStart${alt(v.tomorrow)}$wordEnd');
    _tonight = rx('$wordStart${alt(v.tonight)}$wordEnd');
    _today = rx('$wordStart${alt(v.today)}$wordEnd');
    _nextDay = rx('$wordStart$next\\s+(?<d>$names)$wordEnd');
    _thisDay = rx('$wordStart$thisW\\s+(?<d>$names)$wordEnd');
    _bareDay = rx('$wordStart$on(?<d>$names)$wordEnd');
    const ordinal = r'(?:st|nd|rd|th)?';
    const year = r'(?:,?\s+(?<y>\d{4}))?';
    _monthDay = rx(
      '$wordStart$on(?<mo>$months)\\.?\\s+(?<d>\\d{1,2})$ordinal$year$wordEnd',
    );
    _dayMonth = rx(
      '$wordStart$on(?<d>\\d{1,2})$ordinal\\s+(?:${alt(v.ofWord)}\\s+)?'
      '(?<mo>$months)\\.?$year$wordEnd',
    );
    _slash = rx(
      r'(?<![\p{L}\p{N}_/.])(?<m>\d{1,2})/(?<d>\d{1,2})'
      r'(?:/(?<y>\d{4}|\d{2}))?(?![\p{L}\p{N}_/])',
    );
  }

  final ParserVocabulary vocabulary;

  late final RegExp _iso;
  late final RegExp _in;
  late final RegExp _nextYear;
  late final RegExp _nextMonth;
  late final RegExp _nextWeek;
  late final RegExp _endOfMonth;
  late final RegExp _endOfWeek;
  late final RegExp _dayAfter;
  late final RegExp _tomorrow;
  late final RegExp _tonight;
  late final RegExp _today;
  late final RegExp _nextDay;
  late final RegExp _thisDay;
  late final RegExp _bareDay;
  late final RegExp _monthDay;
  late final RegExp _dayMonth;
  late final RegExp _slash;

  /// The date token to use, or null. Phrases are tried in a fixed order and
  /// the first that matches free text and is a real date wins; the rest of
  /// the input is left for the other parsers (and the title).
  ParsedToken? findDate(
    String original,
    String n,
    Claims claims,
    LocalDate today,
  ) {
    final v = vocabulary;
    // JavaScript numbering (Sunday 0), kept so the weekday rules read the
    // same as the code they were ported from.
    final currentJs = today.weekday % 7;
    int targetJs(RegExpMatch m) =>
        v.weekdays[m.namedGroup('d')!.toLowerCase()]! % 7;

    ({LocalDate date, bool ambiguous}) plain(LocalDate d) =>
        (date: d, ambiguous: false);

    final rules = <_Rule>[
      _Rule(_iso, (m) {
        final d = LocalDate.tryParse(m.group(0)!);
        return d == null ? null : plain(d);
      }),
      _Rule(_in, (m) {
        final count = int.parse(m.namedGroup('n')!);
        final unit = m.namedGroup('u')!.toLowerCase();
        final LocalDate date;
        if (v.weekUnits.contains(unit)) {
          date = today.addDays(count * 7);
        } else if (v.dayUnits.contains(unit)) {
          date = today.addDays(count);
        } else if (v.monthUnits.contains(unit)) {
          date = today.addMonths(count);
        } else {
          date = today.addYears(count);
        }
        // A year past 9999 prints as five digits, which the storage format
        // (and `LocalDate.parse`) refuses: not a date, so it stays text.
        return date.year > 9999 ? null : plain(date);
      }),
      _Rule(_nextYear, (m) => plain(today.addYears(1))),
      _Rule(_nextMonth, (m) => plain(today.addMonths(1))),
      _Rule(_nextWeek, (m) => plain(today.addDays(7))),
      _Rule(_endOfMonth, (m) => plain(today.endOfMonth)),
      _Rule(
        _endOfWeek,
        // The coming Sunday; today if it is Sunday.
        (m) => plain(today.addDays(currentJs == 0 ? 0 : 7 - currentJs)),
      ),
      _Rule(_dayAfter, (m) => plain(today.addDays(2))),
      _Rule(_tomorrow, (m) => plain(today.addDays(1))),
      _Rule(_tonight, (m) => plain(today)),
      _Rule(_today, (m) => plain(today)),
      _Rule(_nextDay, (m) {
        // The weekday in the week after its next occurrence: always at least
        // seven days away.
        var diff = targetJs(m) - currentJs;
        if (diff <= 0) diff += 7;
        if (diff < 7) diff += 7;
        return plain(today.addDays(diff));
      }),
      _Rule(_thisDay, (m) {
        var diff = targetJs(m) - currentJs;
        if (diff < 0) diff += 7;
        return plain(today.addDays(diff));
      }),
      _Rule(_monthDay, (m) {
        final month = v.months[m.namedGroup('mo')!.toLowerCase()]!;
        final d = _monthAndDay(
          month,
          int.parse(m.namedGroup('d')!),
          m.namedGroup('y'),
          today,
        );
        return d == null ? null : plain(d);
      }),
      _Rule(_dayMonth, (m) {
        final month = v.months[m.namedGroup('mo')!.toLowerCase()]!;
        final d = _monthAndDay(
          month,
          int.parse(m.namedGroup('d')!),
          m.namedGroup('y'),
          today,
        );
        return d == null ? null : plain(d);
      }),
      _Rule(_slash, (m) {
        final month = int.parse(m.namedGroup('m')!);
        final day = int.parse(m.namedGroup('d')!);
        var year = m.namedGroup('y');
        if (year != null && year.length == 2) year = '20$year';
        final d = _monthAndDay(month, day, year, today);
        if (d == null) return null;
        // 3/4 is March 4 in this vocabulary, but plenty of people mean
        // 3 April: flag every reading that the other order could also make.
        return (date: d, ambiguous: month <= 12 && day <= 12 && month != day);
      }),
      _Rule(_bareDay, (m) {
        var diff = targetJs(m) - currentJs;
        if (diff <= 0) diff += 7;
        return plain(today.addDays(diff));
      }),
    ];

    for (final rule in rules) {
      for (final m in rule.regex.allMatches(n)) {
        if (!claims.isFree(m.start, m.end)) continue;
        final built = rule.build(m);
        if (built == null) continue;
        claims.add(m.start, m.end);
        return ParsedToken(
          type: TokenType.date,
          start: m.start,
          end: m.end,
          text: original.substring(m.start, m.end),
          value: built.date,
          ambiguous: built.ambiguous,
        );
      }
    }
    return null;
  }

  /// A month and day with an optional explicit year. Without a year it is
  /// the next such date that is not before [today]; 29 February skips ahead
  /// to a leap year. Null when no such date exists.
  static LocalDate? _monthAndDay(
    int month,
    int day,
    String? year,
    LocalDate today,
  ) {
    if (month < 1 || month > 12 || day < 1) return null;
    if (year != null) {
      final y = int.parse(year);
      if (day > LocalDate.daysInMonth(y, month)) return null;
      return LocalDate(y, month, day);
    }
    for (var y = today.year; y <= today.year + 8; y++) {
      if (day > LocalDate.daysInMonth(y, month)) continue;
      final candidate = LocalDate(y, month, day);
      if (candidate >= today) return candidate;
    }
    return null;
  }
}
