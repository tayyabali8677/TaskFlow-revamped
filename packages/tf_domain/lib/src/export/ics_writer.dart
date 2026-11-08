/// iCalendar (RFC 5545) text for a set of events, and the rules for turning
/// tasks and time blocks into events.
///
/// Four rules that calendars are picky about:
///
/// * **Escaping.** In a TEXT value a backslash, a semicolon and a comma are
///   written `\\`, `\;` and `\,`, and a line break is the two characters
///   `\n`. Control characters other than tab are not allowed at all and are
///   dropped.
/// * **Folding.** A content line is at most 75 octets (not characters): a
///   longer line is cut and the rest continues on the next line after one
///   space. A cut never falls inside a UTF-8 sequence.
/// * **Time.** A task's time is wall-clock time ("09:00 wherever I am"), so
///   it is written **floating**: `DTSTART:20261109T090000`, no `Z`, no
///   `TZID`. A day with no time is a date, `DTSTART;VALUE=DATE:20261109`,
///   whose `DTEND` is the day after (exclusive). Only real instants, the
///   `DTSTAMP` and `LAST-MODIFIED`, are UTC with the `Z`.
/// * **Line endings** are CRLF, also on the last line.
library;

import 'dart:convert';

import '../enums/task_status.dart';
import '../value_objects/local_date.dart';
import '../value_objects/local_moment.dart' show minutesPerDay;

/// A point in time on an event, in one of the three forms iCalendar has.
sealed class IcsTime {
  const IcsTime();

  /// A calendar day with no time: `;VALUE=DATE:20261109`.
  const factory IcsTime.date(LocalDate date) = IcsDate;

  /// Wall-clock time with no zone: `:20261109T090000`.
  const factory IcsTime.floating(LocalDate date, int minuteOfDay) = IcsFloating;

  /// An instant, written in UTC with a `Z`.
  factory IcsTime.utc(DateTime instant) = IcsUtc;

  /// The property line suffix, including the leading `;` or `:`.
  String get value;
}

final class IcsDate extends IcsTime {
  const IcsDate(this.date);
  final LocalDate date;

  @override
  String get value => ';VALUE=DATE:${_ymd(date)}';
}

final class IcsFloating extends IcsTime {
  const IcsFloating(this.date, this.minuteOfDay)
    : assert(minuteOfDay >= 0 && minuteOfDay < minutesPerDay);

  final LocalDate date;

  /// Minutes after local midnight, 0..1439.
  final int minuteOfDay;

  @override
  String get value => ':${_ymd(date)}T${_hms(minuteOfDay)}';
}

final class IcsUtc extends IcsTime {
  IcsUtc(DateTime instant) : instant = instant.toUtc();
  final DateTime instant;

  @override
  String get value => ':${_utcStamp(instant)}';
}

enum IcsStatus {
  confirmed('CONFIRMED'),
  tentative('TENTATIVE'),
  cancelled('CANCELLED');

  const IcsStatus(this.text);
  final String text;
}

/// One VEVENT.
final class IcsEvent {
  const IcsEvent({
    required this.uid,
    required this.summary,
    required this.start,
    this.end,
    this.description,
    this.location,
    this.categories = const [],
    this.status = IcsStatus.confirmed,
    this.lastModified,
  });

  /// Stable across exports so a calendar updates the event instead of
  /// duplicating it.
  final String uid;
  final String summary;
  final IcsTime start;

  /// Exclusive. Omitted when null, or when it is not after [start].
  final IcsTime? end;
  final String? description;
  final String? location;
  final List<String> categories;
  final IcsStatus status;

  /// When the underlying item last changed, as an instant.
  final DateTime? lastModified;
}

/// The text of a TEXT value: backslash, semicolon and comma escaped, line
/// breaks as `\n`, control characters dropped.
String escapeIcsText(String text) {
  final out = StringBuffer();
  final units = text.runes.toList();
  for (var i = 0; i < units.length; i++) {
    final r = units[i];
    if (r == 0x5C) {
      out.write(r'\\');
    } else if (r == 0x3B) {
      out.write(r'\;');
    } else if (r == 0x2C) {
      out.write(r'\,');
    } else if (r == 0x0D) {
      if (i + 1 < units.length && units[i + 1] == 0x0A) i++;
      out.write(r'\n');
    } else if (r == 0x0A) {
      out.write(r'\n');
    } else if (r == 0x09 || (r >= 0x20 && r != 0x7F)) {
      out.writeCharCode(r);
    }
    // Other control characters are not allowed in a value.
  }
  return out.toString();
}

/// Cuts [line] into physical lines of at most 75 octets. Continuation lines
/// start with one space, which counts toward their 75.
List<String> foldIcsLine(String line) {
  if (utf8.encode(line).length <= 75) return [line];
  final out = <String>[];
  var current = StringBuffer();
  var octets = 0;
  var limit = 75;
  for (final rune in line.runes) {
    final ch = String.fromCharCode(rune);
    final n = utf8.encode(ch).length;
    if (octets + n > limit) {
      out.add(current.toString());
      current = StringBuffer(' ');
      octets = 1;
      limit = 75;
    }
    current.write(ch);
    octets += n;
  }
  out.add(current.toString());
  return out;
}

/// A calendar: a header and its events, as the text of an `.ics` file.
final class IcsCalendar {
  const IcsCalendar({required this.prodId, required this.events, this.name});

  /// `-//Company//Product//EN`.
  final String prodId;
  final String? name;
  final List<IcsEvent> events;

  /// The file content. [stamp] is the export instant, written as every
  /// event's `DTSTAMP`.
  String build(DateTime stamp) {
    final lines = <String>[
      'BEGIN:VCALENDAR',
      'VERSION:2.0',
      'PRODID:${escapeIcsText(prodId)}',
      'CALSCALE:GREGORIAN',
      if (name != null) 'X-WR-CALNAME:${escapeIcsText(name!)}',
    ];
    final dtstamp = _utcStamp(stamp.toUtc());
    for (final e in events) {
      lines
        ..add('BEGIN:VEVENT')
        ..add('UID:${escapeIcsText(e.uid)}')
        ..add('DTSTAMP:$dtstamp')
        ..add('DTSTART${e.start.value}');
      final end = e.end;
      if (end != null && _isAfter(end, e.start)) lines.add('DTEND${end.value}');
      lines.add('SUMMARY:${escapeIcsText(e.summary)}');
      final d = e.description;
      if (d != null && d.isNotEmpty) {
        lines.add('DESCRIPTION:${escapeIcsText(d)}');
      }
      final l = e.location;
      if (l != null && l.isNotEmpty) lines.add('LOCATION:${escapeIcsText(l)}');
      if (e.categories.isNotEmpty) {
        // The commas between categories separate values; only the text of
        // each one is escaped.
        lines.add('CATEGORIES:${e.categories.map(escapeIcsText).join(',')}');
      }
      lines.add('STATUS:${e.status.text}');
      final m = e.lastModified;
      if (m != null) lines.add('LAST-MODIFIED:${_utcStamp(m.toUtc())}');
      lines.add('END:VEVENT');
    }
    lines.add('END:VCALENDAR');
    final out = StringBuffer();
    for (final line in lines) {
      for (final physical in foldIcsLine(line)) {
        out
          ..write(physical)
          ..write('\r\n');
      }
    }
    return out.toString();
  }
}

bool _isAfter(IcsTime a, IcsTime b) {
  // Same kind in practice; compare by the rendered stamp, which sorts
  // chronologically because it is fixed width.
  return a.value.compareTo(b.value) > 0;
}

String _p2(int n) => n.toString().padLeft(2, '0');
String _ymd(LocalDate d) =>
    '${d.year.toString().padLeft(4, '0')}${_p2(d.month)}${_p2(d.day)}';
String _hms(int minuteOfDay) =>
    '${_p2(minuteOfDay ~/ 60)}${_p2(minuteOfDay % 60)}00';
String _utcStamp(DateTime utc) =>
    '${utc.year.toString().padLeft(4, '0')}${_p2(utc.month)}${_p2(utc.day)}'
    'T${_p2(utc.hour)}${_p2(utc.minute)}${_p2(utc.second)}Z';

// ── Tasks to events ────────────────────────────────────────────────────────

/// The slice of a task the calendar export needs.
final class IcsTaskInput {
  const IcsTaskInput({
    required this.id,
    required this.title,
    required this.status,
    this.notes,
    this.projectName,
    this.dueDate,
    this.dueTimeMinute,
    this.scheduledDate,
    this.scheduledStartMinute,
    this.estimateMinutes,
    this.updatedAt,
  });

  final String id;
  final String title;
  final TaskStatus status;
  final String? notes;
  final String? projectName;
  final LocalDate? dueDate;
  final int? dueTimeMinute;
  final LocalDate? scheduledDate;
  final int? scheduledStartMinute;
  final int? estimateMinutes;
  final DateTime? updatedAt;
}

/// Default length of a block with no estimate, in minutes.
const int icsDefaultBlockMinutes = 30;

/// The event for one task, or null when it has no date to place it on.
///
/// * **Scheduled with a start time**: a timed event from the start for the
///   estimate (30 minutes when there is none), cut at midnight like the day
///   plan does, so `DTEND` is at most the next midnight.
/// * **Scheduled without a start**: an all-day event on the scheduled day.
/// * **Only a due date**: an all-day event on the due day, in the category
///   [dueLabel] (the caller's word for "Due"), with the due time (if any) in the description.
///
/// A scheduled task wins over its due date: it is one event, not two.
IcsEvent? icsEventForTask(IcsTaskInput t, {String dueLabel = 'Due'}) {
  final scheduled = t.scheduledDate;
  final due = t.dueDate;
  final status = t.status == TaskStatus.cancelled
      ? IcsStatus.cancelled
      : IcsStatus.confirmed;
  final categories = [if (t.projectName != null) t.projectName!];

  if (scheduled != null) {
    final startMinute = t.scheduledStartMinute;
    if (startMinute == null) {
      return IcsEvent(
        uid: 'task-${t.id}@taskflow.app',
        summary: t.title,
        start: IcsTime.date(scheduled),
        end: IcsTime.date(scheduled.addDays(1)),
        description: t.notes,
        categories: categories,
        status: status,
        lastModified: t.updatedAt,
      );
    }
    final length = (t.estimateMinutes == null || t.estimateMinutes! <= 0)
        ? icsDefaultBlockMinutes
        : t.estimateMinutes!;
    final endMinute = startMinute + length;
    final IcsTime end = endMinute >= minutesPerDay
        ? IcsTime.floating(scheduled.addDays(1), 0)
        : IcsTime.floating(scheduled, endMinute);
    return IcsEvent(
      uid: 'task-${t.id}@taskflow.app',
      summary: t.title,
      start: IcsTime.floating(scheduled, startMinute),
      end: end,
      description: t.notes,
      categories: categories,
      status: status,
      lastModified: t.updatedAt,
    );
  }
  if (due != null) {
    final time = t.dueTimeMinute;
    final dueText = time == null ? null : '$dueLabel ${_hhmm(time)}';
    final description = [
      if (dueText != null) dueText,
      if (t.notes != null && t.notes!.isNotEmpty) t.notes!,
    ].join('\n');
    return IcsEvent(
      uid: 'due-${t.id}@taskflow.app',
      summary: t.title,
      start: IcsTime.date(due),
      end: IcsTime.date(due.addDays(1)),
      description: description.isEmpty ? null : description,
      categories: [dueLabel, ...categories],
      status: status,
      lastModified: t.updatedAt,
    );
  }
  return null;
}

String _hhmm(int minuteOfDay) =>
    '${_p2(minuteOfDay ~/ 60)}:${_p2(minuteOfDay % 60)}';

/// The calendar for [tasks]: one event per dated task, in start order with
/// the uid as the tie-break, so the same data always gives the same file.
IcsCalendar icsCalendarForTasks(
  Iterable<IcsTaskInput> tasks, {
  String prodId = '-//TaskFlow//TaskFlow//EN',
  String? name,
  String dueLabel = 'Due',
}) {
  final events =
      <IcsEvent>[
        for (final t in tasks)
          if (icsEventForTask(t, dueLabel: dueLabel) case final e?) e,
      ]..sort((a, b) {
        final byStart = a.start.value
            .replaceFirst(';VALUE=DATE', '')
            .compareTo(b.start.value.replaceFirst(';VALUE=DATE', ''));
        return byStart != 0 ? byStart : a.uid.compareTo(b.uid);
      });
  return IcsCalendar(prodId: prodId, name: name, events: events);
}
