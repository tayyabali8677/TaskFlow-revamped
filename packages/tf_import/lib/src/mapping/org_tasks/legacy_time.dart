/// How legacy date and datetime strings become `LocalDate` and epoch millis.
///
/// **Decisions** (recorded in `docs/handoff/DECISIONS.md`):
///
/// * Legacy dates are `YYYY-MM-DD` strings. They stay calendar dates and are
///   never run through a time zone.
/// * Legacy datetimes (`createdAt`, `updatedAt`, `scheduledFor`, `reminderAt`)
///   are written by the old app with `new Date().toISOString()`, so they end in
///   `Z`. Older rows and the CSV importers may differ, so offsets
///   (`+05:00`, `+0500`) are honoured when present.
/// * A datetime with NO offset is read as UTC, never as the machine's local
///   time. The importer must give the same answer on every device and in every
///   test zone (two devices importing one file must produce identical rows).
/// * `scheduledFor` becomes `scheduledDate` by taking the date part AS WRITTEN,
///   with no conversion ([legacyDatePart]). The old app's own day filters do
///   the same (`scheduledFor.startsWith(date)`), so the day an item appeared
///   under in the old app is the day it lands on here. The time of day has no
///   column and is dropped (counted in the report).
/// * Epoch millis (`updatedAt` for the display-only `updated_at`, and the
///   `completedAt` quirk) come from [parseLegacyInstantMillis].
/// * **HLC is never derived from a legacy time.** A hybrid clock must be
///   monotonic per device and a skewed or future legacy timestamp would poison
///   it. Imported rows are stamped with the importing device's clock
///   (`SyncContext.importStamp`); only the display-only `updated_at` carries
///   the legacy time.
library;

import 'package:tf_domain/tf_domain.dart';

// date, optional time (hh:mm[:ss[.fff...]]), optional zone.
final RegExp _datetime = RegExp(
  r'^(\d{4}-\d{2}-\d{2})'
  r'(?:[T ](\d{2}):(\d{2})(?::(\d{2})(?:\.(\d{1,9}))?)?'
  r'(Z|[+-]\d{2}(?::?\d{2})?)?)?$',
);

/// The calendar date of [text] as written, or null when [text] is blank or not
/// `YYYY-MM-DD` optionally followed by a time. No zone is applied.
LocalDate? legacyDatePart(String? text) {
  final m = _match(text);
  if (m == null) return null;
  return LocalDate.tryParse(m.group(1)!);
}

/// True when [text] carries a time of day after the date.
bool legacyHasTimePart(String? text) => _match(text)?.group(2) != null;

/// Epoch milliseconds for [text], or null when it is not a valid date or
/// datetime. See the library comment for the zone rules.
int? parseLegacyInstantMillis(String? text) {
  final m = _match(text);
  if (m == null) return null;
  final date = LocalDate.tryParse(m.group(1)!);
  if (date == null) return null;

  final hour = int.tryParse(m.group(2) ?? '0')!;
  final minute = int.tryParse(m.group(3) ?? '0')!;
  final second = int.tryParse(m.group(4) ?? '0')!;
  if (hour > 23 || minute > 59 || second > 59) return null;

  var millis = 0;
  final frac = m.group(5);
  if (frac != null) {
    millis = int.parse(frac.padRight(3, '0').substring(0, 3));
  }

  var offsetMinutes = 0;
  final zone = m.group(6);
  if (zone != null && zone != 'Z') {
    final sign = zone.startsWith('-') ? -1 : 1;
    final digits = zone.substring(1).replaceAll(':', '');
    final oh = int.parse(digits.substring(0, 2));
    final om = digits.length > 2 ? int.parse(digits.substring(2)) : 0;
    if (oh > 23 || om > 59) return null;
    offsetMinutes = sign * (oh * 60 + om);
  }

  final utcMillis = DateTime.utc(
    date.year,
    date.month,
    date.day,
    hour,
    minute,
    second,
    millis,
  ).millisecondsSinceEpoch;
  return utcMillis - offsetMinutes * 60000;
}

RegExpMatch? _match(String? text) {
  if (text == null) return null;
  final t = text.trim();
  if (t.isEmpty) return null;
  return _datetime.firstMatch(t);
}
