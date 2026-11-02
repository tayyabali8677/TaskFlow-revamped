/// Times of day: `4pm`, `at 4 PM`, `16:00`, `noon`, `at 5`.
library;

import 'nlp_text.dart';
import 'parsed_token.dart';
import 'parser_vocabulary.dart';

/// Finds one time-of-day token for one vocabulary.
final class TimePhrases {
  TimePhrases(this.vocabulary) {
    final v = vocabulary;
    final at = alt(v.atWord);
    final markers = alt([...v.amMarkers, ...v.pmMarkers]);
    _meridiem = rx(
      '$wordStart(?<at>$at\\s+)?(?<h>\\d{1,2})(?:[:.](?<mi>[0-5]\\d))?'
      '\\s*(?<ap>$markers)$wordEnd',
    );
    _clock = rx(
      '$wordStart(?<at>$at\\s+)?(?<h>\\d{1,2}):(?<mi>[0-5]\\d)'
      '$wordEnd(?!:\\d)',
    );
    _named = rx(
      '$wordStart(?:$at\\s+)?(?<w>${alt([...v.noon, ...v.midnight])})$wordEnd',
    );
    _bare = rx(
      '$wordStart$at\\s+(?<h>\\d{1,2})$wordEnd(?![:.]\\d)(?!\\s*[%/])',
    );
  }

  final ParserVocabulary vocabulary;

  late final RegExp _meridiem;
  late final RegExp _clock;
  late final RegExp _named;
  late final RegExp _bare;

  /// The time token to use, or null. Explicit forms (`4pm`, `16:00`, `noon`)
  /// beat a bare "at 5", and within a form the earliest wins. A bare "at 5"
  /// could be morning or evening, so it is marked ambiguous with a
  /// working-hours guess: 1 to 6 reads as afternoon, 7 to 11 as morning.
  ParsedToken? findTime(String original, String n, Claims claims) {
    ParsedToken make(RegExpMatch m, int minutes, {bool ambiguous = false}) =>
        ParsedToken(
          type: TokenType.time,
          start: m.start,
          end: m.end,
          text: original.substring(m.start, m.end),
          value: minutes,
          ambiguous: ambiguous,
        );

    ParsedToken? claim(ParsedToken? t) {
      if (t != null) claims.add(t.start, t.end);
      return t;
    }

    final v = vocabulary;
    for (final m in _meridiem.allMatches(n)) {
      if (!claims.isFree(m.start, m.end)) continue;
      final hour = int.parse(m.namedGroup('h')!);
      if (hour < 1 || hour > 12) continue;
      final minute = int.parse(m.namedGroup('mi') ?? '0');
      final marker = m.namedGroup('ap')!.toLowerCase();
      final pm = v.pmMarkers.contains(marker);
      return claim(make(m, (hour % 12 + (pm ? 12 : 0)) * 60 + minute));
    }
    for (final m in _clock.allMatches(n)) {
      if (!claims.isFree(m.start, m.end)) continue;
      final hour = int.parse(m.namedGroup('h')!);
      if (hour > 23) continue;
      return claim(make(m, hour * 60 + int.parse(m.namedGroup('mi')!)));
    }
    for (final m in _named.allMatches(n)) {
      if (!claims.isFree(m.start, m.end)) continue;
      final word = m.namedGroup('w')!.toLowerCase();
      return claim(make(m, v.noon.contains(word) ? 12 * 60 : 0));
    }
    for (final m in _bare.allMatches(n)) {
      if (!claims.isFree(m.start, m.end)) continue;
      final hour = int.parse(m.namedGroup('h')!);
      if (hour < 1 || hour > 23) continue;
      if (hour > 12) return claim(make(m, hour * 60));
      final guess = hour == 12 ? 12 : (hour <= 6 ? hour + 12 : hour);
      return claim(make(m, guess * 60, ambiguous: true));
    }
    return null;
  }
}
