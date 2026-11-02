/// The pieces a natural-language parse produces.
library;

import '../recurrence/recurrence_rule.dart' show Frequency;

/// What kind of thing a token is.
enum TokenType {
  /// A due date. Value: `LocalDate`.
  date,

  /// A time of day. Value: minutes after midnight (`int`).
  time,

  /// A time estimate. Value: minutes (`int`).
  estimate,

  /// A priority. Value: `Priority`.
  priority,

  /// `#name`, the old app's category. Value: the lower-cased name.
  category,

  /// `@name`. Value: the lower-cased name.
  tag,

  /// `+name` or `+"two words"`. Value: the matched project name, or the typed
  /// name when it matched nothing.
  project,

  /// An "every ..." phrase. Value: [RecurrenceHint].
  recurrence,
}

/// How a project, tag or category name compares with the names that exist.
enum TokenMatch {
  /// The parser was not given a list of names to check against.
  notChecked,

  /// Exactly one existing name matches.
  resolved,

  /// More than one existing name matches; see [ParsedToken.candidates].
  ambiguous,

  /// No existing name matches; the UI offers to create it.
  unknown,
}

/// A recurrence phrase mapped onto the existing rule vocabulary. It carries
/// only what the rule form needs to prefill; it is not a [RecurrenceRule].
final class RecurrenceHint {
  const RecurrenceHint(this.frequency, {this.interval = 1, this.weekday});

  final Frequency frequency;

  /// Days between occurrences for [Frequency.custom]; 1 otherwise.
  final int interval;

  /// ISO weekday (Monday 1 to Sunday 7) for "every monday", else null.
  final int? weekday;

  @override
  bool operator ==(Object other) =>
      other is RecurrenceHint &&
      other.frequency == frequency &&
      other.interval == interval &&
      other.weekday == weekday;

  @override
  int get hashCode => Object.hash(frequency, interval, weekday);

  @override
  String toString() =>
      'RecurrenceHint(${frequency.dbValue}, interval $interval, '
      'weekday $weekday)';
}

/// One recognised piece of the input.
final class ParsedToken {
  const ParsedToken({
    required this.type,
    required this.start,
    required this.end,
    required this.text,
    required this.value,
    this.ambiguous = false,
    this.match = TokenMatch.notChecked,
    this.candidates = const [],
  });

  final TokenType type;

  /// Offsets into the original input, end exclusive (UTF-16 code units).
  final int start;
  final int end;

  /// The exact substring of the input: `input.substring(start, end)`.
  final String text;

  /// See [TokenType] for the type of value per token kind.
  final Object? value;

  /// The reading is a guess the person should confirm: "at 5" (am or pm),
  /// "3/4" (March 4 or 3 April), a project name that matches two projects.
  final bool ambiguous;

  /// For project, tag and category tokens, how the name compares with the
  /// live names.
  final TokenMatch match;

  /// For an ambiguous project, the names it could be.
  final List<String> candidates;

  ({int start, int end}) get span => (start: start, end: end);

  @override
  String toString() => 'ParsedToken(${type.name} "$text" -> $value'
      '${ambiguous ? ' ambiguous' : ''} [$start,$end))';
}

/// The result of parsing one line of input.
final class ParseResult {
  const ParseResult({
    required this.input,
    required this.title,
    required this.tokens,
  });

  /// The text that was parsed, unchanged.
  final String input;

  /// What is left once every token's text is removed, with whitespace tidied.
  /// Empty when the input was only tokens.
  final String title;

  /// Tokens in the order they appear in [input]. Spans never overlap.
  final List<ParsedToken> tokens;

  Iterable<ParsedToken> tokensOf(TokenType type) =>
      tokens.where((t) => t.type == type);

  ParsedToken? firstOf(TokenType type) {
    for (final t in tokens) {
      if (t.type == type) return t;
    }
    return null;
  }

  /// The title as it would read if the [rejected] tokens had been left in as
  /// plain text. This is what rejecting a chip does.
  String titleKeeping(Iterable<ParsedToken> rejected) {
    final rejectedSet = rejected.toSet();
    return buildTitle(
      input,
      tokens.where((t) => !rejectedSet.contains(t)),
    );
  }

  @override
  String toString() => 'ParseResult("$title", $tokens)';
}

/// Removes the spans of [tokens] from [input] and tidies what is left:
/// whitespace collapsed, and stray separators trimmed from both ends.
String buildTitle(String input, Iterable<ParsedToken> tokens) {
  final sorted = tokens.toList()..sort((a, b) => a.start.compareTo(b.start));
  final out = StringBuffer();
  var cursor = 0;
  for (final t in sorted) {
    if (t.start > cursor) out.write(input.substring(cursor, t.start));
    out.write(' ');
    if (t.end > cursor) cursor = t.end;
  }
  if (cursor < input.length) out.write(input.substring(cursor));
  var title = out.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  // A removed phrase often leaves its separator behind: "Buy milk, tomorrow".
  title = title.replaceAll(RegExp(r'^[,;:\s]+|[,;:\s]+$'), '');
  title = title.replaceAll(RegExp(r'\s+([,;:])'), r'$1');
  return title;
}
