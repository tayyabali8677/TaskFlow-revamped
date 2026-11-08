import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

/// A small, strict iCalendar reader used as the parser fixture: it unfolds,
/// splits properties and undoes TEXT escaping. If the writer and this reader
/// agree on every awkward value, a calendar program will too.
final class _Prop {
  _Prop(this.name, this.params, this.value);
  final String name;
  final String params;
  final String value;

  String get text => unescapeText(value);
}

String unescapeText(String v) {
  final out = StringBuffer();
  for (var i = 0; i < v.length; i++) {
    final c = v[i];
    if (c == r'\' && i + 1 < v.length) {
      final n = v[++i];
      out.write(n == 'n' || n == 'N' ? '\n' : n);
    } else {
      out.write(c);
    }
  }
  return out.toString();
}

/// Each element is the list of properties of one component, with the
/// component name first as `BEGIN`.
List<List<_Prop>> parseIcs(String text) {
  expect(text.endsWith('\r\n'), isTrue, reason: 'ends with CRLF');
  final physical = text.substring(0, text.length - 2).split('\r\n');
  final logical = <String>[];
  for (final line in physical) {
    expect(
      utf8.encode(line).length,
      lessThanOrEqualTo(75),
      reason: 'physical line too long: $line',
    );
    expect(line.contains('\n') || line.contains('\r'), isFalse);
    if (line.startsWith(' ')) {
      logical[logical.length - 1] += line.substring(1);
    } else {
      logical.add(line);
    }
  }
  final comps = <List<_Prop>>[];
  List<_Prop>? current;
  for (final line in logical) {
    final colon = line.indexOf(':');
    expect(colon, greaterThan(0), reason: line);
    final head = line.substring(0, colon);
    final semi = head.indexOf(';');
    final name = semi < 0 ? head : head.substring(0, semi);
    final params = semi < 0 ? '' : head.substring(semi + 1);
    final prop = _Prop(name, params, line.substring(colon + 1));
    if (name == 'BEGIN') {
      current = [prop];
      comps.add(current);
    } else {
      current!.add(prop);
    }
  }
  return comps;
}

String? prop(List<_Prop> comp, String name) {
  for (final p in comp) {
    if (p.name == name) return p.value;
  }
  return null;
}

void main() {
  final stamp = DateTime.utc(2026, 11, 8, 12, 0, 5);

  group('escaping', () {
    test('backslash, semicolon, comma and line breaks', () {
      expect(escapeIcsText(r'a\b'), r'a\\b');
      expect(escapeIcsText('a;b'), r'a\;b');
      expect(escapeIcsText('a,b'), r'a\,b');
      expect(escapeIcsText('a\nb'), r'a\nb');
      expect(escapeIcsText('a\r\nb'), r'a\nb');
      expect(escapeIcsText('a\rb'), r'a\nb');
    });

    test('control characters are dropped, tab and unicode kept', () {
      expect(escapeIcsText('a\u0000b\u0007c\u007Fd'), 'abcd');
      expect(escapeIcsText('a\tb'), 'a\tb');
      expect(escapeIcsText('café \u{1F600}'), 'café \u{1F600}');
    });

    test('text round-trips through escape and unescape', () {
      const samples = [
        'plain',
        r'back\slash; semi, comma',
        'two\nlines\nthree',
        r'\n is not a newline here',
        'trailing backslash \\',
        ';;,,\\\\',
      ];
      for (final s in samples) {
        expect(unescapeText(escapeIcsText(s)), s);
      }
    });
  });

  group('folding', () {
    test('a short line is untouched', () {
      expect(foldIcsLine('SUMMARY:short'), ['SUMMARY:short']);
      final exactly75 = 'X' * 75;
      expect(foldIcsLine(exactly75), [exactly75]);
    });

    test('75 octets per physical line, continuation starts with a space', () {
      final folded = foldIcsLine('SUMMARY:${'a' * 200}');
      expect(folded.length, greaterThan(2));
      for (var i = 0; i < folded.length; i++) {
        expect(utf8.encode(folded[i]).length, lessThanOrEqualTo(75));
        if (i > 0) expect(folded[i].startsWith(' '), isTrue);
      }
      final joined =
          folded.first + folded.skip(1).map((l) => l.substring(1)).join();
      expect(joined, 'SUMMARY:${'a' * 200}');
      expect(utf8.encode(folded.first).length, 75);
    });

    test('a multi-byte character is never cut in half', () {
      // 3-byte characters: 8 + 3*n crosses the limit at an awkward place.
      final line = 'SUMMARY:${'中' * 60}';
      final folded = foldIcsLine(line);
      for (final l in folded) {
        expect(utf8.encode(l).length, lessThanOrEqualTo(75));
        // Valid UTF-8 and no replacement characters.
        expect(utf8.decode(utf8.encode(l)), l);
        expect(l.contains('�'), isFalse);
      }
      final joined =
          folded.first + folded.skip(1).map((l) => l.substring(1)).join();
      expect(joined, line);
    });

    test('a 4-byte emoji at the boundary moves whole to the next line', () {
      final line = 'SUMMARY:${'x' * 65}\u{1F600}\u{1F600}';
      final folded = foldIcsLine(line);
      final joined =
          folded.first + folded.skip(1).map((l) => l.substring(1)).join();
      expect(joined, line);
      for (final l in folded) {
        expect(utf8.encode(l).length, lessThanOrEqualTo(75));
      }
    });
  });

  group('time rules', () {
    test('floating, date and UTC forms', () {
      expect(
        IcsTime.floating(LocalDate(2026, 11, 9), 9 * 60 + 5).value,
        ':20261109T090500',
      );
      expect(IcsTime.date(LocalDate(2026, 1, 2)).value, ';VALUE=DATE:20260102');
      expect(
        IcsTime.utc(DateTime.utc(2026, 11, 8, 1, 2, 3)).value,
        ':20261108T010203Z',
      );
      // A local instant is converted to UTC.
      expect(
        IcsTime.utc(DateTime.utc(2026, 11, 8, 23, 59)).value,
        ':20261108T235900Z',
      );
    });

    test('a calendar stamps DTSTAMP in UTC and task times are floating', () {
      final cal = icsCalendarForTasks([
        IcsTaskInput(
          id: 't1',
          title: 'Write',
          status: TaskStatus.pending,
          scheduledDate: LocalDate(2026, 11, 9),
          scheduledStartMinute: 9 * 60,
          estimateMinutes: 90,
        ),
      ]);
      final text = cal.build(stamp);
      expect(text, contains('DTSTAMP:20261108T120005Z\r\n'));
      expect(text, contains('DTSTART:20261109T090000\r\n'));
      expect(text, contains('DTEND:20261109T103000\r\n'));
      expect(text, isNot(contains('TZID')));
      // The only Z times are the stamp (and last-modified when given).
      final zLines = text
          .split('\r\n')
          .where((l) => RegExp(r'T\d{6}Z$').hasMatch(l));
      expect(zLines.toList(), ['DTSTAMP:20261108T120005Z']);
    });
  });

  group('tasks to events', () {
    IcsEvent? ev(IcsTaskInput t) => icsEventForTask(t);

    test('scheduled with a start: floating, estimate or 30 minutes', () {
      final e = ev(
        IcsTaskInput(
          id: 'a',
          title: 'Block',
          status: TaskStatus.pending,
          scheduledDate: LocalDate(2026, 11, 9),
          scheduledStartMinute: 600,
        ),
      )!;
      expect(e.start.value, ':20261109T100000');
      expect(e.end!.value, ':20261109T103000');
      expect(e.uid, 'task-a@taskflow.app');
    });

    test('a block that would pass midnight ends at the next midnight', () {
      final e = ev(
        IcsTaskInput(
          id: 'a',
          title: 'Late',
          status: TaskStatus.pending,
          scheduledDate: LocalDate(2026, 12, 31),
          scheduledStartMinute: 23 * 60 + 30,
          estimateMinutes: 120,
        ),
      )!;
      expect(e.start.value, ':20261231T233000');
      expect(e.end!.value, ':20270101T000000');
    });

    test('scheduled without a start is an all-day event ending next day', () {
      final e = ev(
        IcsTaskInput(
          id: 'a',
          title: 'Day',
          status: TaskStatus.pending,
          scheduledDate: LocalDate(2026, 2, 28),
        ),
      )!;
      expect(e.start.value, ';VALUE=DATE:20260228');
      expect(e.end!.value, ';VALUE=DATE:20260301');
    });

    test('only a due date: all-day, Due category, due time in the text', () {
      final e = icsEventForTask(
        IcsTaskInput(
          id: 'd',
          title: 'Report',
          status: TaskStatus.pending,
          dueDate: LocalDate(2026, 11, 20),
          dueTimeMinute: 17 * 60,
          notes: 'Q3',
          projectName: 'Work',
        ),
        dueLabel: 'Fällig',
      )!;
      expect(e.start.value, ';VALUE=DATE:20261120');
      expect(e.categories, ['Fällig', 'Work']);
      expect(e.description, 'Fällig 17:00\nQ3');
      expect(e.uid, 'due-d@taskflow.app');
    });

    test('a scheduled task with a due date is one event, not two', () {
      final events = icsCalendarForTasks([
        IcsTaskInput(
          id: 'a',
          title: 'Both',
          status: TaskStatus.pending,
          dueDate: LocalDate(2026, 11, 20),
          scheduledDate: LocalDate(2026, 11, 9),
        ),
      ]).events;
      expect(events, hasLength(1));
      expect(events.single.start.value, ';VALUE=DATE:20261109');
    });

    test('no date, no event; cancelled is CANCELLED', () {
      expect(
        ev(const IcsTaskInput(id: 'a', title: 'x', status: TaskStatus.pending)),
        isNull,
      );
      final e = ev(
        IcsTaskInput(
          id: 'a',
          title: 'x',
          status: TaskStatus.cancelled,
          dueDate: LocalDate(2026, 11, 1),
        ),
      )!;
      expect(e.status, IcsStatus.cancelled);
    });

    test('events are ordered by start then uid, whatever the input order', () {
      final inputs = [
        IcsTaskInput(
          id: 'b',
          title: 'B',
          status: TaskStatus.pending,
          scheduledDate: LocalDate(2026, 11, 10),
        ),
        IcsTaskInput(
          id: 'z',
          title: 'Z',
          status: TaskStatus.pending,
          scheduledDate: LocalDate(2026, 11, 9),
          scheduledStartMinute: 600,
        ),
        IcsTaskInput(
          id: 'a',
          title: 'A',
          status: TaskStatus.pending,
          scheduledDate: LocalDate(2026, 11, 9),
        ),
      ];
      final fwd = icsCalendarForTasks(inputs).build(stamp);
      final rev = icsCalendarForTasks(inputs.reversed).build(stamp);
      expect(rev, fwd);
      final summaries = parseIcs(fwd)
          .where((c) => c.first.value == 'VEVENT')
          .map((c) => prop(c, 'SUMMARY'))
          .toList();
      expect(summaries, ['A', 'Z', 'B']);
    });
  });

  group('whole calendar', () {
    test('structure, required properties and CRLF', () {
      final text = icsCalendarForTasks([
        IcsTaskInput(
          id: 't',
          title: 'Hello',
          status: TaskStatus.pending,
          scheduledDate: LocalDate(2026, 11, 9),
          updatedAt: DateTime.utc(2026, 11, 1, 8),
        ),
      ], name: 'My, plan').build(stamp);
      final comps = parseIcs(text);
      expect(comps.first.first.value, 'VCALENDAR');
      expect(prop(comps.first, 'VERSION'), '2.0');
      expect(prop(comps.first, 'PRODID'), isNotEmpty);
      expect(prop(comps.first, 'X-WR-CALNAME'), r'My\, plan');
      final vevent = comps.firstWhere((c) => c.first.value == 'VEVENT');
      for (final k in ['UID', 'DTSTAMP', 'DTSTART', 'SUMMARY']) {
        expect(prop(vevent, k), isNotNull, reason: k);
      }
      expect(prop(vevent, 'LAST-MODIFIED'), '20261101T080000Z');
      expect(text.split('\r\n').first, 'BEGIN:VCALENDAR');
      expect(text.split('\r\n').reversed.skip(1).first, 'END:VCALENDAR');
      expect(text.replaceAll('\r\n', '').contains('\n'), isFalse);
    });

    test('awkward titles and notes round-trip through the parser', () {
      final titles = [
        r'Back\slash; semi, comma',
        'Line one\nline two',
        'Emoji \u{1F600} and café',
        'Very long ${'title ' * 60}end',
        '中文' * 40,
        'End with backslash \\',
      ];
      final inputs = [
        for (var i = 0; i < titles.length; i++)
          IcsTaskInput(
            id: 't$i',
            title: titles[i],
            notes: 'notes for $i: ${titles[(i + 1) % titles.length]}',
            status: TaskStatus.pending,
            scheduledDate: LocalDate(2026, 11, 9 + i),
          ),
      ];
      final comps = parseIcs(icsCalendarForTasks(inputs).build(stamp))
          .where((c) => c.first.value == 'VEVENT')
          .toList();
      expect(comps, hasLength(titles.length));
      for (var i = 0; i < titles.length; i++) {
        final c = comps[i];
        final summary = c.firstWhere((p) => p.name == 'SUMMARY').text;
        final desc = c.firstWhere((p) => p.name == 'DESCRIPTION').text;
        expect(summary, titles[i]);
        expect(desc, 'notes for $i: ${titles[(i + 1) % titles.length]}');
      }
    });

    test('categories keep their separating commas, escape the text', () {
      final cal = IcsCalendar(
        prodId: '-//T//T//EN',
        events: [
          IcsEvent(
            uid: 'u',
            summary: 's',
            start: IcsTime.date(LocalDate(2026, 1, 1)),
            categories: const ['Home, away', 'Work'],
          ),
        ],
      );
      final vevent = parseIcs(cal.build(stamp))
          .firstWhere((c) => c.first.value == 'VEVENT');
      expect(prop(vevent, 'CATEGORIES'), r'Home\, away,Work');
    });

    test('an end that is not after the start is left out', () {
      final cal = IcsCalendar(
        prodId: '-//T//T//EN',
        events: [
          IcsEvent(
            uid: 'u',
            summary: 's',
            start: IcsTime.floating(LocalDate(2026, 1, 1), 600),
            end: IcsTime.floating(LocalDate(2026, 1, 1), 600),
          ),
        ],
      );
      expect(cal.build(stamp), isNot(contains('DTEND')));
    });

    test('no events is still a valid calendar', () {
      final comps = parseIcs(icsCalendarForTasks(const []).build(stamp));
      expect(comps, hasLength(1));
    });

    test('golden: a fixed week of tasks', () {
      final inputs = [
        IcsTaskInput(
          id: '0001',
          title: 'Plan the week',
          status: TaskStatus.pending,
          scheduledDate: LocalDate(2026, 11, 9),
          scheduledStartMinute: 8 * 60 + 30,
          estimateMinutes: 45,
          projectName: 'Work',
          notes: 'Goals, priorities;\nreview calendar',
          updatedAt: DateTime.utc(2026, 11, 7, 18, 0),
        ),
        IcsTaskInput(
          id: '0002',
          title: 'Pay rent',
          status: TaskStatus.pending,
          dueDate: LocalDate(2026, 11, 10),
          dueTimeMinute: 12 * 60,
        ),
        IcsTaskInput(
          id: '0003',
          title:
              'Call the bank about the very long and detailed matter '
              'of the 中文 account',
          status: TaskStatus.inProgress,
          scheduledDate: LocalDate(2026, 11, 11),
        ),
        IcsTaskInput(
          id: '0004',
          title: 'Late night writing',
          status: TaskStatus.cancelled,
          scheduledDate: LocalDate(2026, 11, 12),
          scheduledStartMinute: 22 * 60,
          estimateMinutes: 180,
        ),
      ];
      final text = icsCalendarForTasks(
        inputs,
        name: 'TaskFlow',
      ).build(DateTime.utc(2026, 11, 8, 12));
      final file = File('test/golden/export_schedule.ics');
      // The golden is stored with LF (`.gitattributes`: golden files are
      // `eol=lf`), the calendar itself is CRLF by RFC 5545; compare the two
      // after putting the stored one back to CRLF.
      if (Platform.environment['UPDATE_GOLDENS'] == '1') {
        file.writeAsStringSync(text.replaceAll('\r\n', '\n'));
      }
      final stored = file
          .readAsStringSync()
          .replaceAll('\r\n', '\n')
          .replaceAll('\n', '\r\n');
      expect(text, stored);
    });
  });
}
