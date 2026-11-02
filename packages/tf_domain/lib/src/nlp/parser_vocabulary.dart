/// The words the parser recognises, kept apart from the parsing rules so a
/// later phase can add a language by supplying another vocabulary.
library;

import '../enums/priority.dart';

/// Everything language-specific the parser needs.
///
/// Phrases are lower-case; a space inside a phrase matches any run of
/// whitespace. Digits are not part of the vocabulary: the parser normalises
/// Arabic-Indic and Persian digits to ASCII itself.
abstract interface class ParserVocabulary {
  /// Weekday names and abbreviations to ISO weekday (Monday 1, Sunday 7).
  Map<String, int> get weekdays;

  /// Month names and abbreviations to month number 1 to 12.
  Map<String, int> get months;

  List<String> get today;
  List<String> get tomorrow;
  List<String> get tonight;
  List<String> get dayAfterTomorrow;
  List<String> get endOfMonth;
  List<String> get endOfWeek;

  String get next;
  String get thisWord;
  List<String> get inWord;
  List<String> get onWord;
  List<String> get atWord;

  /// "of", as in "15th of March".
  List<String> get ofWord;

  /// "every", "each".
  List<String> get every;

  /// "other", as in "every other week".
  List<String> get other;

  List<String> get dayUnits;
  List<String> get weekUnits;
  List<String> get monthUnits;
  List<String> get yearUnits;

  /// "weekday", "weekdays".
  List<String> get weekdayWords;

  /// Phrases for the last day of the month, after "every".
  List<String> get lastDayOfMonth;

  /// Hour units for estimates: "h", "hr", "hours".
  List<String> get hourUnits;

  /// Spelled-out minute units for estimates: "min", "minutes". The attached
  /// single letter ("30m") is always accepted.
  List<String> get minuteWords;

  List<String> get noon;
  List<String> get midnight;

  /// Markers after a time: `am`, `a.m.`.
  List<String> get amMarkers;
  List<String> get pmMarkers;

  /// Words that set the highest priority when standing alone.
  List<String> get urgentWords;

  /// Words that set high priority when standing alone.
  List<String> get importantWords;

  /// Phrases that set low priority: "low priority".
  List<String> get lowPriorityPhrases;

  /// Phrases that set high priority: "high priority".
  List<String> get highPriorityPhrases;

  /// The word after `!`: `!high`, `!urgent`.
  Map<String, Priority> get bangPriorities;
}

/// English.
class EnglishVocabulary implements ParserVocabulary {
  const EnglishVocabulary();

  @override
  Map<String, int> get weekdays => const {
        'monday': 1,
        'mon': 1,
        'tuesday': 2,
        'tue': 2,
        'tues': 2,
        'wednesday': 3,
        'wed': 3,
        'thursday': 4,
        'thu': 4,
        'thur': 4,
        'thurs': 4,
        'friday': 5,
        'fri': 5,
        'saturday': 6,
        'sat': 6,
        'sunday': 7,
        'sun': 7,
      };

  @override
  Map<String, int> get months => const {
        'january': 1,
        'jan': 1,
        'february': 2,
        'feb': 2,
        'march': 3,
        'mar': 3,
        'april': 4,
        'apr': 4,
        'may': 5,
        'june': 6,
        'jun': 6,
        'july': 7,
        'jul': 7,
        'august': 8,
        'aug': 8,
        'september': 9,
        'sept': 9,
        'sep': 9,
        'october': 10,
        'oct': 10,
        'november': 11,
        'nov': 11,
        'december': 12,
        'dec': 12,
      };

  @override
  List<String> get today => const ['today'];
  @override
  List<String> get tomorrow => const ['tomorrow', 'tmrw', 'tmr'];
  @override
  List<String> get tonight => const ['tonight'];
  @override
  List<String> get dayAfterTomorrow => const ['day after tomorrow'];
  @override
  List<String> get endOfMonth =>
      const ['end of month', 'end of the month', 'eom'];
  @override
  List<String> get endOfWeek => const ['end of week', 'end of the week'];

  @override
  String get next => 'next';
  @override
  String get thisWord => 'this';
  @override
  List<String> get inWord => const ['in'];
  @override
  List<String> get onWord => const ['on'];
  @override
  List<String> get atWord => const ['at'];
  @override
  List<String> get ofWord => const ['of'];
  @override
  List<String> get every => const ['every', 'each'];
  @override
  List<String> get other => const ['other'];

  @override
  List<String> get dayUnits => const ['day', 'days'];
  @override
  List<String> get weekUnits => const ['week', 'weeks'];
  @override
  List<String> get monthUnits => const ['month', 'months'];
  @override
  List<String> get yearUnits => const ['year', 'years'];
  @override
  List<String> get weekdayWords => const ['weekday', 'weekdays'];
  @override
  List<String> get lastDayOfMonth =>
      const ['last day of the month', 'last day of month', 'month end'];

  @override
  List<String> get hourUnits => const ['h', 'hr', 'hrs', 'hour', 'hours'];
  @override
  List<String> get minuteWords => const ['min', 'mins', 'minute', 'minutes'];

  @override
  List<String> get noon => const ['noon'];
  @override
  List<String> get midnight => const ['midnight'];
  @override
  List<String> get amMarkers => const ['am', 'a.m.', 'a.m', 'ص'];
  @override
  List<String> get pmMarkers => const ['pm', 'p.m.', 'p.m', 'م'];

  @override
  List<String> get urgentWords => const ['urgent', 'asap'];
  @override
  List<String> get importantWords => const ['important'];
  @override
  List<String> get lowPriorityPhrases => const ['low priority'];
  @override
  List<String> get highPriorityPhrases => const ['high priority'];

  @override
  Map<String, Priority> get bangPriorities => const {
        'urgent': Priority.veryHigh,
        'critical': Priority.veryHigh,
        'highest': Priority.veryHigh,
        'veryhigh': Priority.veryHigh,
        'high': Priority.high,
        'medium': Priority.medium,
        'med': Priority.medium,
        'normal': Priority.medium,
        'low': Priority.low,
        'lowest': Priority.veryLow,
        'verylow': Priority.veryLow,
        '1': Priority.veryHigh,
        '2': Priority.high,
        '3': Priority.medium,
        '4': Priority.low,
        '5': Priority.veryLow,
      };
}

/// The vocabulary used when none is given.
const ParserVocabulary englishVocabulary = EnglishVocabulary();
