/// Print outputs (P7-T39): the layout of the task PDF, the weekly print
/// planner, the dashboard export and the standup text, as plain data.
///
/// Pure Dart. A builder turns already-read data and already-localised words
/// into a [PrintDocument], a list of blocks; it knows nothing about PDF.
/// [renderPrintText] writes the same document as plain text, which is what the
/// tests pin ("golden text") and what a person without a PDF viewer could
/// read. A PDF writer elsewhere turns the same blocks into pages.
///
/// **Characters.** The PDF writer draws with the standard Helvetica font,
/// which covers Latin-1 only; the app ships no font files. Anything else
/// (Arabic, Urdu, Chinese, Japanese, Korean, Devanagari, emoji) cannot be
/// drawn. [unsupportedScripts] finds it before the file is built so the screen
/// can say so, and [pdfSafeText] replaces it with `?` so a page never shows
/// a missing-glyph box. The standup text keeps every character.
library;

import '../value_objects/local_date.dart';

// ─── Document model ─────────────────────────────────────────────────────────

sealed class PrintBlock {
  const PrintBlock();
}

/// A heading: level 1 is the page title, level 2 a section.
final class PrintHeading extends PrintBlock {
  const PrintHeading(this.text, {this.level = 2});
  final String text;
  final int level;
}

/// One line of text; [muted] draws it quieter.
final class PrintLine extends PrintBlock {
  const PrintLine(this.text, {this.muted = false});
  final String text;
  final bool muted;
}

final class PrintBullets extends PrintBlock {
  const PrintBullets(this.items);
  final List<String> items;
}

/// A table. [flex] gives the relative width of each column (all equal when
/// empty).
final class PrintTable extends PrintBlock {
  const PrintTable({
    required this.headers,
    required this.rows,
    this.flex = const [],
  });
  final List<String> headers;
  final List<List<String>> rows;
  final List<int> flex;
}

final class PrintDocument {
  const PrintDocument({
    required this.title,
    required this.blocks,
    this.landscape = false,
  });

  final String title;
  final List<PrintBlock> blocks;

  /// Landscape page (the weekly planner).
  final bool landscape;

  /// Every string in the document, for script checks.
  Iterable<String> get allText sync* {
    yield title;
    for (final b in blocks) {
      switch (b) {
        case PrintHeading(:final text):
          yield text;
        case PrintLine(:final text):
          yield text;
        case PrintBullets(:final items):
          yield* items;
        case PrintTable(:final headers, :final rows):
          yield* headers;
          for (final r in rows) {
            yield* r;
          }
      }
    }
  }
}

/// The document as plain text, one block after another, a blank line between
/// blocks. Stable: tests compare it character for character.
String renderPrintText(PrintDocument doc) {
  final out = StringBuffer();
  var first = true;
  void gap() {
    if (!first) out.write('\n');
    first = false;
  }

  for (final b in doc.blocks) {
    gap();
    switch (b) {
      case PrintHeading(:final text, :final level):
        out.writeln('${'#' * level} $text');
      case PrintLine(:final text):
        out.writeln(text);
      case PrintBullets(:final items):
        for (final i in items) {
          out.writeln('- $i');
        }
      case PrintTable(:final headers, :final rows):
        if (headers.isNotEmpty) {
          out.writeln(headers.join(' | '));
          out.writeln(headers
              .map((h) => '-' * (h.length < 3 ? 3 : h.length))
              .join(' | '));
        }
        for (final r in rows) {
          out.writeln(r.join(' | '));
        }
    }
  }
  return out.toString().split('\n').map((l) => l.trimRight()).join('\n');
}

// ─── Characters ─────────────────────────────────────────────────────────────

enum PrintScript { arabic, cjk, other }

bool _drawable(int c) =>
    c == 0x0A || (c >= 0x20 && c <= 0x7E) || (c >= 0xA0 && c <= 0xFF);

PrintScript _scriptOf(int c) {
  if ((c >= 0x0600 && c <= 0x06FF) ||
      (c >= 0x0750 && c <= 0x077F) ||
      (c >= 0xFB50 && c <= 0xFDFF) ||
      (c >= 0xFE70 && c <= 0xFEFF)) {
    return PrintScript.arabic;
  }
  if ((c >= 0x2E80 && c <= 0x9FFF) ||
      (c >= 0xAC00 && c <= 0xD7AF) ||
      (c >= 0xFF00 && c <= 0xFFEF)) {
    return PrintScript.cjk;
  }
  return PrintScript.other;
}

const _punctuation = <int, String>{
  0x2018: "'",
  0x2019: "'",
  0x201C: '"',
  0x201D: '"',
  0x2013: '-',
  0x2014: '-',
  0x2022: '-',
  0x2026: '...',
};

/// The scripts in [texts] that the PDF font cannot draw. Typographic
/// punctuation that [pdfSafeText] can map is not counted.
///
/// [canDraw] says which other code points the PDF's embedded fonts cover (P9-T02);
/// without it only Latin-1 is drawable.
Set<PrintScript> unsupportedScripts(
  Iterable<String> texts, {
  bool Function(int rune)? canDraw,
}) {
  final found = <PrintScript>{};
  for (final t in texts) {
    for (final c in t.runes) {
      if (_drawable(c) || _punctuation.containsKey(c) || c < 0x20) continue;
      if (canDraw != null && canDraw(c))
        continue; // typographic marks returned above
      found.add(_scriptOf(c));
    }
  }
  return found;
}

/// [text] as the PDF font can draw it: typographic punctuation becomes its
/// plain form, control characters a space, and anything else `?`. [canDraw]
/// lists further code points an embedded font covers; they are kept.
String pdfSafeText(String text, {bool Function(int rune)? canDraw}) {
  final out = StringBuffer();
  for (final c in text.runes) {
    if (_drawable(c) ||
        (canDraw != null && !_punctuation.containsKey(c) && canDraw(c))) {
      out.writeCharCode(c);
    } else if (_punctuation[c] case final p?) {
      out.write(p);
    } else if (c < 0x20) {
      out.write(' ');
    } else {
      out.write('?');
    }
  }
  return out.toString();
}

// ─── Words ──────────────────────────────────────────────────────────────────

/// Every word the print layouts print, already in the person's language.
final class PrintLabels {
  const PrintLabels({
    required this.tasksTitle,
    required this.weekTitle,
    required this.dashboardTitle,
    required this.standupTitle,
    required this.generated,
    required this.weekOf,
    required this.inbox,
    required this.columnTask,
    required this.columnDue,
    required this.columnPriority,
    required this.columnStatus,
    required this.columnTime,
    required this.habits,
    required this.tasksSection,
    required this.nothing,
    required this.openTasks,
    required this.dueToday,
    required this.overdue,
    required this.completedToday,
    required this.focusMinutes,
    required this.habitsDone,
    required this.todaysTasks,
    required this.doneYesterday,
    required this.doingToday,
    required this.blockers,
    required this.none,
    required this.doneMark,
    this.weekdays = const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
    this.priorities = const {},
    this.statuses = const {},
  });

  final String tasksTitle;
  final String weekTitle;
  final String dashboardTitle;
  final String standupTitle;
  final String generated;
  final String weekOf;
  final String inbox;
  final String columnTask;
  final String columnDue;
  final String columnPriority;
  final String columnStatus;
  final String columnTime;
  final String habits;
  final String tasksSection;
  final String nothing;
  final String openTasks;
  final String dueToday;
  final String overdue;
  final String completedToday;
  final String focusMinutes;
  final String habitsDone;
  final String todaysTasks;
  final String doneYesterday;
  final String doingToday;
  final String blockers;
  final String none;

  /// What marks a finished item or habit day (kept to plain characters).
  final String doneMark;

  /// Short weekday names, Monday first.
  final List<String> weekdays;

  /// Priority and status words by their stored value (`very_high`,
  /// `in_progress`); a value with no entry prints as stored.
  final Map<String, String> priorities;
  final Map<String, String> statuses;

  /// English, for tests and as the fallback.
  static const PrintLabels english = PrintLabels(
    tasksTitle: 'Tasks',
    weekTitle: 'Weekly planner',
    dashboardTitle: 'Dashboard',
    standupTitle: 'Standup',
    generated: 'Generated',
    weekOf: 'Week of',
    inbox: 'Inbox',
    columnTask: 'Task',
    columnDue: 'Due',
    columnPriority: 'Priority',
    columnStatus: 'Status',
    columnTime: 'Time',
    habits: 'Habits',
    tasksSection: 'Tasks',
    nothing: 'Nothing',
    openTasks: 'Open tasks',
    dueToday: 'Due today',
    overdue: 'Overdue',
    completedToday: 'Completed today',
    focusMinutes: 'Focus minutes',
    habitsDone: 'Habits done',
    todaysTasks: 'Today',
    doneYesterday: 'Done yesterday',
    doingToday: 'Doing today',
    blockers: 'Blockers',
    none: 'None',
    doneMark: 'x',
  );
}

// ─── Inputs ─────────────────────────────────────────────────────────────────

/// One task as the print layouts need it. Words ([priority], [status]) are
/// already localised.
final class PrintTask {
  const PrintTask({
    required this.title,
    this.projectName,
    this.due,
    this.dueTimeMinute,
    this.priority = '',
    this.status = '',
    this.done = false,
  });

  final String title;
  final String? projectName;
  final LocalDate? due;
  final int? dueTimeMinute;
  final String priority;
  final String status;
  final bool done;
}

String _hhmm(int minute) =>
    '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';

String _dueText(PrintTask t) {
  final d = t.due;
  if (d == null) return '';
  final time = t.dueTimeMinute;
  return time == null ? '$d' : '$d ${_hhmm(time)}';
}

// ─── Task PDF ───────────────────────────────────────────────────────────────

/// The task list, grouped by project (the Inbox last), each group sorted by
/// due date (undated last) then title. Tasks without a project are the Inbox.
PrintDocument buildTaskDocument({
  required PrintLabels labels,
  required LocalDate generatedOn,
  required List<PrintTask> tasks,
}) {
  final groups = <String?, List<PrintTask>>{};
  for (final t in tasks) {
    final name = t.projectName?.trim();
    groups
        .putIfAbsent(name == null || name.isEmpty ? null : name, () => [])
        .add(t);
  }
  final names = groups.keys.whereType<String>().toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  final order = <String?>[...names, if (groups.containsKey(null)) null];

  int byDue(PrintTask a, PrintTask b) {
    final da = a.due, db = b.due;
    if (da == null && db != null) return 1;
    if (da != null && db == null) return -1;
    if (da != null && db != null) {
      final c = da.compareTo(db);
      if (c != 0) return c;
    }
    return a.title.toLowerCase().compareTo(b.title.toLowerCase());
  }

  final blocks = <PrintBlock>[
    PrintHeading(labels.tasksTitle, level: 1),
    PrintLine('${labels.generated}: $generatedOn', muted: true),
  ];
  if (tasks.isEmpty) {
    blocks.add(PrintLine(labels.nothing));
  }
  for (final name in order) {
    final list = groups[name]!..sort(byDue);
    blocks
      ..add(PrintHeading(name ?? labels.inbox))
      ..add(PrintTable(
        headers: [
          labels.columnTask,
          labels.columnDue,
          labels.columnPriority,
          labels.columnStatus,
        ],
        flex: const [5, 2, 2, 2],
        rows: [
          for (final t in list) [t.title, _dueText(t), t.priority, t.status],
        ],
      ));
  }
  return PrintDocument(title: labels.tasksTitle, blocks: blocks);
}

// ─── Weekly planner ─────────────────────────────────────────────────────────

final class PlannerItem {
  const PlannerItem({required this.title, this.timeMinute, this.done = false});
  final String title;
  final int? timeMinute;
  final bool done;
}

final class PlannerDay {
  const PlannerDay({
    required this.date,
    required this.name,
    this.items = const [],
  });
  final LocalDate date;

  /// The weekday name in the person's language.
  final String name;
  final List<PlannerItem> items;
}

final class PlannerHabit {
  const PlannerHabit({required this.name, this.doneDays = const {}});
  final String name;

  /// Which of the seven days (0 = first) the habit was done.
  final Set<int> doneDays;
}

/// Seven days in a landscape grid (time, then title, per item), and a habits
/// strip with one column per day. [days] must have seven entries.
PrintDocument buildWeeklyPlanner({
  required PrintLabels labels,
  required LocalDate weekStart,
  required List<PlannerDay> days,
  required List<PlannerHabit> habits,
}) {
  assert(days.length == 7, 'a week has seven days');
  String cell(PlannerItem i) {
    final t = i.timeMinute;
    final mark = i.done ? '[${labels.doneMark}] ' : '';
    return t == null ? '$mark${i.title}' : '$mark${_hhmm(t)} ${i.title}';
  }

  int order(PlannerItem a, PlannerItem b) {
    final ta = a.timeMinute, tb = b.timeMinute;
    if (ta == null && tb != null) return 1;
    if (ta != null && tb == null) return -1;
    if (ta != null && tb != null && ta != tb) return ta.compareTo(tb);
    return a.title.toLowerCase().compareTo(b.title.toLowerCase());
  }

  final rows = <List<String>>[];
  final most =
      days.fold<int>(1, (m, d) => d.items.length > m ? d.items.length : m);
  final sorted = [
    for (final d in days) ([...d.items]..sort(order))
  ];
  for (var r = 0; r < most; r++) {
    rows.add([
      for (final items in sorted) r < items.length ? cell(items[r]) : '',
    ]);
  }
  final blocks = <PrintBlock>[
    PrintHeading(labels.weekTitle, level: 1),
    PrintLine('${labels.weekOf} $weekStart', muted: true),
    PrintHeading(labels.tasksSection),
    PrintTable(
      headers: [for (final d in days) '${d.name} ${d.date.day}'],
      rows: rows,
    ),
    PrintHeading(labels.habits),
  ];
  if (habits.isEmpty) {
    blocks.add(PrintLine(labels.nothing));
  } else {
    blocks.add(PrintTable(
      headers: [labels.habits, for (final d in days) d.name],
      flex: const [4, 1, 1, 1, 1, 1, 1, 1],
      rows: [
        for (final h in habits)
          [
            h.name,
            for (var i = 0; i < 7; i++)
              h.doneDays.contains(i) ? labels.doneMark : '',
          ],
      ],
    ));
  }
  return PrintDocument(
    title: labels.weekTitle,
    blocks: blocks,
    landscape: true,
  );
}

// ─── Dashboard ──────────────────────────────────────────────────────────────

final class DashboardData {
  const DashboardData({
    required this.date,
    required this.openTasks,
    required this.dueToday,
    required this.overdue,
    required this.completedToday,
    required this.focusMinutes,
    required this.habitsDone,
    required this.habitsTotal,
    this.todayTasks = const [],
  });

  final LocalDate date;
  final int openTasks;
  final int dueToday;
  final int overdue;
  final int completedToday;
  final int focusMinutes;
  final int habitsDone;
  final int habitsTotal;
  final List<PrintTask> todayTasks;
}

PrintDocument buildDashboardDocument({
  required PrintLabels labels,
  required DashboardData data,
}) {
  return PrintDocument(
    title: labels.dashboardTitle,
    blocks: [
      PrintHeading(labels.dashboardTitle, level: 1),
      PrintLine('${labels.generated}: ${data.date}', muted: true),
      PrintTable(
        headers: const [],
        flex: const [3, 1],
        rows: [
          [labels.openTasks, '${data.openTasks}'],
          [labels.dueToday, '${data.dueToday}'],
          [labels.overdue, '${data.overdue}'],
          [labels.completedToday, '${data.completedToday}'],
          [labels.focusMinutes, '${data.focusMinutes}'],
          [labels.habitsDone, '${data.habitsDone}/${data.habitsTotal}'],
        ],
      ),
      PrintHeading(labels.todaysTasks),
      if (data.todayTasks.isEmpty)
        PrintLine(labels.nothing)
      else
        PrintBullets([
          for (final t in data.todayTasks)
            t.done ? '[${labels.doneMark}] ${t.title}' : t.title,
        ]),
    ],
  );
}

// ─── Standup ────────────────────────────────────────────────────────────────

final class StandupData {
  const StandupData({
    required this.date,
    this.doneYesterday = const [],
    this.doingToday = const [],
    this.blockers = const [],
  });

  final LocalDate date;
  final List<String> doneYesterday;
  final List<String> doingToday;
  final List<String> blockers;
}

/// The standup as Markdown text: a title with the date, then three lists
/// (an empty list says "None"). Keeps every character, in any script.
String buildStandupText({
  required PrintLabels labels,
  required StandupData data,
}) {
  final out = StringBuffer('${labels.standupTitle} ${data.date}\n');
  void section(String heading, List<String> items) {
    out
      ..writeln()
      ..writeln(heading);
    if (items.isEmpty) {
      out.writeln('- ${labels.none}');
    } else {
      for (final i in items) {
        out.writeln('- $i');
      }
    }
  }

  section(labels.doneYesterday, data.doneYesterday);
  section(labels.doingToday, data.doingToday);
  section(labels.blockers, data.blockers);
  return out.toString();
}
