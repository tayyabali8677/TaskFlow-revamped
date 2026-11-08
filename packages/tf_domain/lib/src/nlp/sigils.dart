/// Tokens that announce themselves: `#category`, `@tag`, `+project`, `p1` to
/// `p5`, `!high`, `~30m` estimates and `every ...` recurrence phrases.
library;

import '../enums/priority.dart';
import '../recurrence/recurrence_rule.dart' show Frequency;
import 'nlp_text.dart';
import 'parsed_token.dart';
import 'parser_vocabulary.dart';

/// Longest estimate accepted: 30 days, as in the duration field.
const int maxEstimateMinutes = 30 * 24 * 60;

const String _nameChars = r'[\p{L}\p{N}\p{M}_-]';
const String _before = r'(?<=^|[\s(\[{\x22\x27])';

/// Finds the self-announcing tokens for one vocabulary.
final class SigilParser {
  SigilParser(this.vocabulary) {
    final v = vocabulary;
    final weekdayNames = alt(v.weekdays.keys);
    final every = alt(v.every);

    _category = rx('$_before#($_nameChars+)');
    _tag = rx('$_before@($_nameChars+)');
    _project = rx('$_before\\+(?:\\x22([^\\x22]+)\\x22|($_nameChars+))');

    _pLevel = rx('${wordStart}p([1-5])$wordEnd');
    _bang = rx(
      r'(?<![\p{L}\p{N}_!])!'
      '${alt(v.bangPriorities.keys)}$wordEnd',
    );
    _urgent = rx('(?<![@#+])$wordStart${alt(v.urgentWords)}$wordEnd');
    _important = rx('(?<![@#+])$wordStart${alt(v.importantWords)}$wordEnd');
    _lowPhrase = rx('$wordStart${alt(v.lowPriorityPhrases)}$wordEnd');
    _highPhrase = rx('$wordStart${alt(v.highPriorityPhrases)}$wordEnd');

    final hour = alt(v.hourUnits);
    final minuteUnit = '(?:m|\\s*${alt(v.minuteWords)})';
    final hoursBody =
        '(?<h>\\d+(?:\\.\\d+)?)\\s*$hour'
        '(?:\\s*(?<hm>\\d{1,2})$minuteUnit|(?<hb>\\d{1,2}))?';
    const notInNumber = r'(?<![\p{L}\p{N}_.,])';
    _estimateTilde = rx(
      '~\\s*(?:$hoursBody|(?<tm>\\d+)(?:$minuteUnit)?)$wordEnd',
    );
    _estimateHours = rx('$notInNumber$hoursBody$wordEnd');
    _estimateMinutes = rx('$notInNumber(?<bm>\\d+)$minuteUnit$wordEnd');

    final other = alt(v.other);
    _everyOther = rx(
      '$wordStart$every\\s+$other\\s+'
      '(?<u>${alt([...v.weekUnits, ...v.dayUnits, ...v.weekdays.keys])})'
      '$wordEnd',
    );
    _everyN = rx(
      '$wordStart$every\\s+(?<n>\\d+)\\s+'
      '(?<u>${alt([...v.dayUnits, ...v.weekUnits])})$wordEnd',
    );
    _everyWeekday = rx('$wordStart$every\\s+${alt(v.weekdayWords)}$wordEnd');
    _everyLastDay = rx('$wordStart$every\\s+${alt(v.lastDayOfMonth)}$wordEnd');
    _everyUnit = rx(
      '$wordStart$every\\s+'
      '(?<u>${alt([...v.dayUnits, ...v.weekUnits, ...v.monthUnits])})$wordEnd',
    );
    _everyDay = rx('$wordStart$every\\s+(?<d>$weekdayNames)$wordEnd');
  }

  final ParserVocabulary vocabulary;

  late final RegExp _category;
  late final RegExp _tag;
  late final RegExp _project;
  late final RegExp _pLevel;
  late final RegExp _bang;
  late final RegExp _urgent;
  late final RegExp _important;
  late final RegExp _lowPhrase;
  late final RegExp _highPhrase;
  late final RegExp _estimateTilde;
  late final RegExp _estimateHours;
  late final RegExp _estimateMinutes;
  late final RegExp _everyOther;
  late final RegExp _everyN;
  late final RegExp _everyWeekday;
  late final RegExp _everyLastDay;
  late final RegExp _everyUnit;
  late final RegExp _everyDay;

  // ---- names --------------------------------------------------------------

  /// `#category` (the first one only, as in the old app), every `@tag`, and
  /// the first `+project`. Name lists are the live names to compare with; a
  /// null list means "do not check".
  List<ParsedToken> findNames(
    String original,
    String n,
    Claims claims, {
    Iterable<String>? projectNames,
    Iterable<String>? knownTags,
    Iterable<String>? knownCategories,
  }) {
    final tokens = <ParsedToken>[];

    for (final m in _project.allMatches(n)) {
      if (!claims.isFree(m.start, m.end)) continue;
      final typed = (m.group(1) ?? m.group(2))!;
      final result = _matchName(typed, projectNames);
      tokens.add(
        ParsedToken(
          type: TokenType.project,
          start: m.start,
          end: m.end,
          text: original.substring(m.start, m.end),
          value: result.value,
          ambiguous: result.match == TokenMatch.ambiguous,
          match: result.match,
          candidates: result.candidates,
        ),
      );
      claims.add(m.start, m.end);
      break;
    }

    for (final m in _category.allMatches(n)) {
      if (!claims.isFree(m.start, m.end)) continue;
      final name = m.group(1)!.toLowerCase();
      final result = _matchName(name, knownCategories, lowerCase: true);
      tokens.add(
        ParsedToken(
          type: TokenType.category,
          start: m.start,
          end: m.end,
          text: original.substring(m.start, m.end),
          value: name,
          match: result.match == TokenMatch.ambiguous
              ? TokenMatch.resolved
              : result.match,
        ),
      );
      claims.add(m.start, m.end);
      break;
    }

    for (final m in _tag.allMatches(n)) {
      if (!claims.isFree(m.start, m.end)) continue;
      final name = m.group(1)!.toLowerCase();
      final result = _matchName(name, knownTags, lowerCase: true);
      tokens.add(
        ParsedToken(
          type: TokenType.tag,
          start: m.start,
          end: m.end,
          text: original.substring(m.start, m.end),
          value: name,
          match: result.match == TokenMatch.ambiguous
              ? TokenMatch.resolved
              : result.match,
        ),
      );
      claims.add(m.start, m.end);
    }
    return tokens;
  }

  static String _fold(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[-_\s]+'), ' ').trim();

  /// Compares a typed name with the existing ones. An exact match (ignoring
  /// case, hyphens, underscores and spacing) wins; otherwise a prefix that
  /// fits exactly one name resolves to it, several is ambiguous, none is
  /// unknown.
  static ({Object value, TokenMatch match, List<String> candidates}) _matchName(
    String typed,
    Iterable<String>? names, {
    bool lowerCase = false,
  }) {
    if (names == null) {
      return (
        value: lowerCase ? typed.toLowerCase() : typed,
        match: TokenMatch.notChecked,
        candidates: const [],
      );
    }
    final folded = _fold(typed);
    final all = names.toList();
    final exact = all.where((name) => _fold(name) == folded).toList();
    if (exact.length == 1) {
      return (
        value: exact.single,
        match: TokenMatch.resolved,
        candidates: exact,
      );
    }
    if (exact.length > 1) {
      return (value: typed, match: TokenMatch.ambiguous, candidates: exact);
    }
    final prefix = all
        .where((name) => _fold(name).startsWith(folded))
        .toSet()
        .toList();
    if (prefix.length == 1) {
      return (
        value: prefix.single,
        match: TokenMatch.resolved,
        candidates: prefix,
      );
    }
    if (prefix.length > 1) {
      return (value: typed, match: TokenMatch.ambiguous, candidates: prefix);
    }
    return (
      value: lowerCase ? typed.toLowerCase() : typed,
      match: TokenMatch.unknown,
      candidates: const [],
    );
  }

  // ---- priority -----------------------------------------------------------

  /// One priority token. `p1`..`p5` beat `!word`, which beats plain words
  /// ("urgent", "asap", "important", "low priority"); within a kind the
  /// earliest wins. The words are ignored inside `@tag` and `#category`.
  ParsedToken? findPriority(String original, String n, Claims claims) {
    ParsedToken make(RegExpMatch m, Priority p) => ParsedToken(
      type: TokenType.priority,
      start: m.start,
      end: m.end,
      text: original.substring(m.start, m.end),
      value: p,
    );

    for (final m in _pLevel.allMatches(n)) {
      if (!claims.isFree(m.start, m.end)) continue;
      final p = _byDigit[m.group(1)]!;
      return _claim(make(m, p), claims);
    }
    for (final m in _bang.allMatches(n)) {
      if (!claims.isFree(m.start, m.end)) continue;
      final key = n.substring(m.start + 1, m.end).toLowerCase();
      final p = vocabulary.bangPriorities[key];
      if (p == null) continue;
      return _claim(make(m, p), claims);
    }
    final words = <(RegExpMatch, Priority)>[];
    for (final m in _urgent.allMatches(n)) {
      words.add((m, Priority.veryHigh));
    }
    for (final m in _important.allMatches(n)) {
      words.add((m, Priority.high));
    }
    for (final m in _highPhrase.allMatches(n)) {
      words.add((m, Priority.high));
    }
    for (final m in _lowPhrase.allMatches(n)) {
      words.add((m, Priority.low));
    }
    words.sort((a, b) => a.$1.start.compareTo(b.$1.start));
    for (final (m, p) in words) {
      if (!claims.isFree(m.start, m.end)) continue;
      return _claim(make(m, p), claims);
    }
    return null;
  }

  static const Map<String, Priority> _byDigit = {
    '1': Priority.veryHigh,
    '2': Priority.high,
    '3': Priority.medium,
    '4': Priority.low,
    '5': Priority.veryLow,
  };

  // ---- estimate -----------------------------------------------------------

  /// One time estimate: `~30m`, `~2h`, `~1.5h`, `~2h30m`, `~90`, or without
  /// the tilde when a unit makes it unmistakable: `45min`, `2h`, `1h 30m`.
  /// "in 2 hours" is a point in time, not an estimate, and is left alone.
  ParsedToken? findEstimate(String original, String n, Claims claims) {
    final candidates = <(RegExpMatch, int?)>[];
    for (final m in _estimateTilde.allMatches(n)) {
      candidates.add((m, _minutes(m)));
    }
    for (final m in _estimateHours.allMatches(n)) {
      if (_followsIn(n, m.start)) continue;
      candidates.add((m, _minutes(m)));
    }
    for (final m in _estimateMinutes.allMatches(n)) {
      if (_followsIn(n, m.start)) continue;
      candidates.add((m, _minutes(m)));
    }
    candidates.sort((a, b) {
      // A tilde estimate is explicit, so it outranks a bare one.
      final aTilde = n.codeUnitAt(a.$1.start) == 0x7E;
      final bTilde = n.codeUnitAt(b.$1.start) == 0x7E;
      if (aTilde != bTilde) return aTilde ? -1 : 1;
      return a.$1.start.compareTo(b.$1.start);
    });
    for (final (m, minutes) in candidates) {
      if (minutes == null || !claims.isFree(m.start, m.end)) continue;
      return _claim(
        ParsedToken(
          type: TokenType.estimate,
          start: m.start,
          end: m.end,
          text: original.substring(m.start, m.end),
          value: minutes,
        ),
        claims,
      );
    }
    return null;
  }

  static final RegExp _inBefore = RegExp(
    r'(?:^|[^\p{L}])in\s+$',
    unicode: true,
  );

  bool _followsIn(String n, int start) =>
      _inBefore.hasMatch(n.substring(0, start).toLowerCase());

  static int? _minutes(RegExpMatch m) {
    int? cap(num minutes) {
      final whole = minutes.round();
      return whole >= 1 && whole <= maxEstimateMinutes ? whole : null;
    }

    String? group(String name) =>
        m.groupNames.contains(name) ? m.namedGroup(name) : null;

    final h = group('h');
    if (h != null) {
      final hours = double.parse(h);
      final tail = group('hm') ?? group('hb');
      if (tail == null) return cap(hours * 60);
      final extra = int.parse(tail);
      if (extra > 59 || hours != hours.truncateToDouble()) return null;
      return cap(hours * 60 + extra);
    }
    final minutes = group('tm') ?? group('bm');
    return minutes == null ? null : cap(int.parse(minutes));
  }

  // ---- recurrence ---------------------------------------------------------

  /// One "every ..." phrase mapped onto the existing [Frequency] values.
  /// Bare words such as "weekly" are left alone because "Weekly report" is a
  /// title, not a schedule.
  ParsedToken? findRecurrence(String original, String n, Claims claims) {
    final v = vocabulary;
    int? weekdayOf(String? name) => name == null ? null : v.weekdays[name];
    bool isUnit(String u, List<String> units) => units.contains(u);

    RecurrenceHint? hint;
    RegExpMatch? hit;

    bool tryPattern(RegExp re, RecurrenceHint? Function(RegExpMatch) build) {
      for (final m in re.allMatches(n)) {
        if (!claims.isFree(m.start, m.end)) continue;
        final h = build(m);
        if (h == null) continue;
        hit = m;
        hint = h;
        return true;
      }
      return false;
    }

    final found =
        tryPattern(_everyOther, (m) {
          final u = m.namedGroup('u')!.toLowerCase();
          if (isUnit(u, v.dayUnits)) {
            return const RecurrenceHint(Frequency.custom, interval: 2);
          }
          final wd = weekdayOf(u);
          return RecurrenceHint(Frequency.biweekly, weekday: wd);
        }) ||
        tryPattern(_everyN, (m) {
          final count = int.parse(m.namedGroup('n')!);
          if (count < 1 || count > 365) return null;
          final u = m.namedGroup('u')!.toLowerCase();
          final days = isUnit(u, v.weekUnits) ? count * 7 : count;
          return switch (days) {
            1 => const RecurrenceHint(Frequency.daily),
            7 => const RecurrenceHint(Frequency.weekly),
            14 => const RecurrenceHint(Frequency.biweekly),
            _ => RecurrenceHint(Frequency.custom, interval: days),
          };
        }) ||
        tryPattern(
          _everyWeekday,
          (m) => const RecurrenceHint(Frequency.weekdays),
        ) ||
        tryPattern(
          _everyLastDay,
          (m) => const RecurrenceHint(Frequency.lastDayOfMonth),
        ) ||
        tryPattern(_everyUnit, (m) {
          final u = m.namedGroup('u')!.toLowerCase();
          if (isUnit(u, v.dayUnits))
            return const RecurrenceHint(Frequency.daily);
          if (isUnit(u, v.weekUnits))
            return const RecurrenceHint(Frequency.weekly);
          return const RecurrenceHint(Frequency.monthly);
        }) ||
        tryPattern(
          _everyDay,
          (m) => RecurrenceHint(
            Frequency.weekly,
            weekday: weekdayOf(m.namedGroup('d')!.toLowerCase()),
          ),
        );
    if (!found) return null;
    final m = hit!;
    return _claim(
      ParsedToken(
        type: TokenType.recurrence,
        start: m.start,
        end: m.end,
        text: original.substring(m.start, m.end),
        value: hint,
      ),
      claims,
    );
  }

  ParsedToken _claim(ParsedToken token, Claims claims) {
    claims.add(token.start, token.end);
    return token;
  }
}
