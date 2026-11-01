/// Locale-free parsing and formatting of durations ("2h 30m") and times of day
/// ("9:30 pm"), as pure functions over minutes.
///
/// Nothing here reads a locale or the clock. Unit suffixes in the output are
/// parameters so an app can localise them; the parser accepts the English
/// spellings people type.
library;

/// Longest duration the field accepts: 30 days. A longer "estimate" is a typo
/// (or a project), not a task.
const int tfDurationMaxMinutes = 30 * 24 * 60;

/// Maps Arabic-Indic (U+0660-0669) and Persian (U+06F0-06F9) digits to ASCII,
/// the Arabic decimal separator (U+066B) and comma (U+060C) to ".", drops the
/// Arabic thousands separator (U+066C). Unsupported: Arabic unit words for hours and minutes.
String tfNormaliseDigits(String input) {
  final out = StringBuffer();
  for (final r in input.runes) {
    if (r >= 0x0660 && r <= 0x0669) {
      out.writeCharCode(0x30 + r - 0x0660);
    } else if (r >= 0x06F0 && r <= 0x06F9) {
      out.writeCharCode(0x30 + r - 0x06F0);
    } else if (r == 0x066B || r == 0x060C) {
      out.write('.');
    } else if (r == 0x066C) {
      continue;
    } else {
      out.writeCharCode(r);
    }
  }
  return out.toString();
}

final RegExp _clock = RegExp(r'^(\d{1,4}):([0-5]?\d)$');
final RegExp _token = RegExp(
  r'(\d+(?:\.\d+)?)\s*(hours?|hrs?|h|minutes?|mins?|m)?',
);

/// Parses "2h 30m", "2h30", "90", "1.5h", "45m", "1:30", "2 hours".
///
/// Returns minutes, or null when [input] is not a duration. Rules:
///  * a bare number is minutes ("90" is 90 minutes);
///  * hours may be fractional ("1.5h" is 90); minutes may not;
///  * hours come before minutes and each unit appears at most once;
///  * a trailing bare number after hours is minutes ("2h30");
///  * "h:mm" is hours and minutes ("1:30" is 90);
///  * zero is allowed (the caller decides whether that means "no estimate");
///  * more than [tfDurationMaxMinutes] is rejected.
int? parseTfDuration(String input) {
  final text =
      tfNormaliseDigits(input).trim().toLowerCase().replaceAll(',', '.');
  if (text.isEmpty) return null;

  final clock = _clock.firstMatch(text);
  if (clock != null) {
    return _capped(
      int.parse(clock.group(1)!) * 60 + int.parse(clock.group(2)!),
    );
  }

  double? hours;
  int? minutes;
  var pos = 0;
  var tokens = 0;
  while (pos < text.length) {
    final m = _token.matchAsPrefix(text, pos);
    if (m == null) return null;
    tokens++;
    final number = double.parse(m.group(1)!);
    final unit = m.group(2);
    pos = m.end;
    // Tokens are separated by spaces only.
    while (pos < text.length && text[pos] == ' ') {
      pos++;
    }
    if (unit != null && unit.startsWith('h')) {
      if (hours != null || minutes != null) return null;
      hours = number;
      continue;
    }
    // Minutes: written ("45m") or a bare number, which is only allowed as the
    // whole input ("90") or after hours ("2h30"), and must come last.
    if (minutes != null || number != number.truncateToDouble()) return null;
    if (unit == null) {
      if (pos != text.length) return null;
      if (tokens > 1 && hours == null) return null;
    }
    minutes = number.toInt();
  }
  // A fractional hour cannot be followed by minutes ("1.5h 30m" is ambiguous).
  if (hours != null && hours != hours.truncateToDouble() && minutes != null) {
    return null;
  }
  final total = ((hours ?? 0) * 60 + (minutes ?? 0)).round();
  return _capped(total);
}

int? _capped(int minutes) => minutes > tfDurationMaxMinutes ? null : minutes;

/// "2h 30m", "2h", "45m", "0m". [hourUnit] and [minuteUnit] let an app
/// localise the suffixes.
String formatTfDuration(
  int minutes, {
  String hourUnit = 'h',
  String minuteUnit = 'm',
}) {
  assert(minutes >= 0, 'durations are not negative');
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '$m$minuteUnit';
  if (m == 0) return '$h$hourUnit';
  return '$h$hourUnit $m$minuteUnit';
}

/// Minutes in a day; a time of day is 0 to [tfMinutesPerDay] - 1.
const int tfMinutesPerDay = 24 * 60;

final RegExp _time = RegExp(
  r'^(\d{1,4})(?:([:.h])?(\d{1,2}))?\s*(a\.?m?\.?|p\.?m?\.?)?$',
);

/// Parses a time of day: "9", "930", "9:30", "09.30", "9:30pm", "9 p.m.",
/// "21:05". Returns minutes after midnight, or null.
///
/// Bare digits are read as h:mm, so "9" is 09:00 and "1230" is 12:30. With
/// am/pm the hour must be 1 to 12 and 12 am is midnight.
int? parseTfTime(String input) {
  final text = tfNormaliseDigits(input)
      .replaceAll('\u0635', 'am')
      .replaceAll('\u0645', 'pm')
      .trim()
      .toLowerCase();
  if (text.isEmpty) return null;
  final m = _time.firstMatch(text);
  if (m == null) return null;
  final digits = m.group(1)!;
  final separator = m.group(2);
  final tail = m.group(3);
  final suffix = m.group(4);
  int hour;
  int minute;
  if (tail != null) {
    // "9:30": hours before the separator, at most two digits.
    if (digits.length > 2) return null;
    // Without a separator "930" would have matched as bare digits, so a tail
    // here always follows one, except "9" "30" split by backtracking.
    if (separator == null) return null;
    hour = int.parse(digits);
    minute = int.parse(tail);
  } else if (digits.length <= 2) {
    hour = int.parse(digits);
    minute = 0;
  } else if (digits.length == 3) {
    hour = int.parse(digits.substring(0, 1));
    minute = int.parse(digits.substring(1));
  } else {
    hour = int.parse(digits.substring(0, 2));
    minute = int.parse(digits.substring(2));
  }
  if (minute > 59) return null;
  if (suffix != null) {
    if (hour < 1 || hour > 12) return null;
    hour = hour % 12 + (suffix.startsWith('p') ? 12 : 0);
  }
  if (hour > 23) return null;
  return hour * 60 + minute;
}

/// "09:05" (24-hour) or "9:05 AM". The AM/PM words are parameters.
String formatTfTime(
  int minutesAfterMidnight, {
  bool is24Hour = true,
  String amLabel = 'AM',
  String pmLabel = 'PM',
}) {
  final total = minutesAfterMidnight % tfMinutesPerDay;
  final h = total ~/ 60;
  final m = (total % 60).toString().padLeft(2, '0');
  if (is24Hour) return '${h.toString().padLeft(2, '0')}:$m';
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:$m ${h < 12 ? amLabel : pmLabel}';
}
