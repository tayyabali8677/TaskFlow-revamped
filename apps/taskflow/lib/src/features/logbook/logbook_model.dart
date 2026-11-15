/// The logbook (S-14) as plain data: completed tasks grouped by the local day
/// they were completed on.
///
/// `tasks.completed_at` is a UTC instant in epoch milliseconds. Which calendar
/// day it belongs to depends on the device's zone, so the conversion is one
/// function ([localDayOfMillis]) that tests replace with a fixed-offset one to
/// prove the grouping in other zones.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// Maps a completion instant to the calendar day it falls on.
typedef DayOfMillis = LocalDate Function(int epochMillis);

/// The local calendar day of [epochMillis] in the device's zone.
LocalDate localDayOfMillis(int epochMillis) {
  final t = DateTime.fromMillisecondsSinceEpoch(epochMillis);
  return LocalDate(t.year, t.month, t.day);
}

/// One line of the flattened list: a day header or a completed task.
sealed class LogbookEntry {
  const LogbookEntry();
}

final class LogbookDayHeader extends LogbookEntry {
  const LogbookDayHeader(this.day, this.count);

  final LocalDate day;

  /// Tasks of this day that are loaded (see the provider's "more" rule).
  final int count;
}

final class LogbookTaskEntry extends LogbookEntry {
  const LogbookTaskEntry(this.task, this.day);

  final TaskRow task;
  final LocalDate day;

  /// When it was completed, as the local time of day.
  DateTime get completedAt =>
      DateTime.fromMillisecondsSinceEpoch(task.completedAt!);
}

/// The logbook's flat list, headers and rows in display order.
final class LogbookData {
  const LogbookData(this.entries, {required this.taskCount});

  final List<LogbookEntry> entries;
  final int taskCount;

  bool get isEmpty => entries.isEmpty;

  static const LogbookData none = LogbookData(<LogbookEntry>[], taskCount: 0);
}

/// Groups [rows] under local-day headers, newest completion first. A row with
/// no completion time, or one that is not completed, is skipped: the logbook
/// never guesses a day.
LogbookData buildLogbook(
  List<TaskRow> rows, {
  DayOfMillis dayOf = localDayOfMillis,
}) {
  final sorted = [
    for (final r in rows)
      if (r.completedAt != null && r.status == TaskStatus.completed) r,
  ]..sort((a, b) {
      final byTime = b.completedAt!.compareTo(a.completedAt!);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });
  final entries = <LogbookEntry>[];
  LocalDate? current;
  var headerAt = -1;
  var count = 0;
  for (final r in sorted) {
    final day = dayOf(r.completedAt!);
    if (day != current) {
      if (headerAt >= 0) {
        entries[headerAt] = LogbookDayHeader(current!, count);
      }
      current = day;
      headerAt = entries.length;
      count = 0;
      entries.add(LogbookDayHeader(day, 0));
    }
    count++;
    entries.add(LogbookTaskEntry(r, day));
  }
  if (headerAt >= 0) entries[headerAt] = LogbookDayHeader(current!, count);
  return LogbookData(entries, taskCount: sorted.length);
}
