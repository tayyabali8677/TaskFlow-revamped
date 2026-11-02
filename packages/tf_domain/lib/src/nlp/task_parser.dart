/// Natural-language parsing for quick capture.
///
/// Typing "Call Sam tomorrow at 4pm p2 #work @phone ~30m +Website" yields the
/// title "Call Sam" plus a date, a time, a priority, a category, a tag, an
/// estimate and a project, each with the exact span of text it came from so
/// the UI can show them as chips and let the person reject any one.
///
/// Rules that hold for every input:
///  * parsing is pure and instant: no I/O, no clock beyond the injected one;
///  * it never throws and never reports an error: whatever is not understood
///    stays in the title (an unparseable date is just words);
///  * token spans index the original text, never overlap, and removing them
///    yields the title;
///  * Arabic-Indic and Persian digits are read as digits ("٤:٣٠ م", "~٣٠m").
library;

import '../value_objects/local_date.dart';
import 'date_phrases.dart';
import 'nlp_text.dart';
import 'parsed_token.dart';
import 'parser_vocabulary.dart';
import 'sigils.dart';
import 'time_phrases.dart';

/// Parses one line of quick-capture text.
final class TaskParser {
  TaskParser({
    DateTime Function()? clock,
    this.vocabulary = englishVocabulary,
  })  : _clock = clock ?? DateTime.now,
        _sigils = SigilParser(vocabulary),
        _dates = DatePhrases(vocabulary),
        _times = TimePhrases(vocabulary);

  final DateTime Function() _clock;
  final ParserVocabulary vocabulary;
  final SigilParser _sigils;
  final DatePhrases _dates;
  final TimePhrases _times;

  /// Parses [input].
  ///
  /// [projectNames], [knownTags] and [knownCategories] are the names that
  /// exist right now. With them, a `+project` token is resolved to the
  /// matching project, flagged ambiguous when several fit, or flagged unknown
  /// so the UI can offer to create it. Leave one null to skip that check.
  ParseResult parse(
    String input, {
    Iterable<String>? projectNames,
    Iterable<String>? knownTags,
    Iterable<String>? knownCategories,
  }) {
    final n = normaliseDigitsKeepLength(input);
    final claims = Claims();
    final today = LocalDate.today(clock: _clock);
    final tokens = <ParsedToken>[];

    // Order matters: tokens that announce themselves claim their text first,
    // so "@monday" is a tag, not a date, and "every monday" is a recurrence,
    // not "monday".
    tokens.addAll(
      _sigils.findNames(
        input,
        n,
        claims,
        projectNames: projectNames,
        knownTags: knownTags,
        knownCategories: knownCategories,
      ),
    );
    final recurrence = _sigils.findRecurrence(input, n, claims);
    if (recurrence != null) tokens.add(recurrence);
    final estimate = _sigils.findEstimate(input, n, claims);
    if (estimate != null) tokens.add(estimate);
    final time = _times.findTime(input, n, claims);
    if (time != null) tokens.add(time);
    final priority = _sigils.findPriority(input, n, claims);
    if (priority != null) tokens.add(priority);
    final date = _dates.findDate(input, n, claims, today);
    if (date != null) tokens.add(date);

    tokens.sort((a, b) => a.start.compareTo(b.start));
    return ParseResult(
      input: input,
      title: buildTitle(input, tokens),
      tokens: List.unmodifiable(tokens),
    );
  }
}
