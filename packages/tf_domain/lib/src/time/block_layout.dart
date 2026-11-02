/// Column packing for overlapping blocks on a day grid.
library;

import '../value_objects/local_moment.dart' show minutesPerDay;
import 'schedule_entry.dart';

/// Shortest height a block is drawn at, in minutes. A 5-minute task would
/// otherwise be a sliver nobody can hit with a finger.
const int defaultMinVisualMinutes = 15;

/// A timed entry with its place on the grid.
final class PlacedBlock {
  const PlacedBlock({
    required this.entry,
    required this.column,
    required this.columnCount,
    required this.columnSpan,
    required this.visualStartMinute,
    required this.visualEndMinute,
  });

  final ScheduleEntry entry;

  /// Zero-based column inside its cluster of overlapping blocks.
  final int column;

  /// Columns in the cluster this block belongs to. Width is `1 / columnCount`
  /// per column.
  final int columnCount;

  /// How many columns to the right this block may widen into without
  /// touching another block (at least 1).
  final int columnSpan;

  final int visualStartMinute;

  /// The end used for layout: the real end, lengthened to the minimum visual
  /// height and clipped to the day.
  final int visualEndMinute;

  /// Left edge as a fraction of the grid width, 0 to 1.
  double get left => column / columnCount;

  /// Width as a fraction of the grid width.
  double get width => columnSpan / columnCount;

  @override
  String toString() =>
      'PlacedBlock(${entry.id} col $column/$columnCount span $columnSpan '
      '$visualStartMinute-$visualEndMinute)';
}

/// The result of laying out one day.
final class DayLayout {
  const DayLayout({
    required this.allDay,
    required this.blocks,
    required this.maxColumns,
  });

  /// Entries with no start time, ordered by id.
  final List<ScheduleEntry> allDay;

  /// Timed entries ordered by start, then longer first, then id.
  final List<PlacedBlock> blocks;

  /// The widest cluster; 0 when there are no timed blocks.
  final int maxColumns;
}

/// Splits [entries] into all-day and timed, and packs the timed ones into
/// columns so that overlapping blocks sit side by side.
///
/// Blocks that overlap, directly or through a chain, form a cluster and share
/// its column count. Inside a cluster each block takes the first column whose
/// previous block has ended. The ordering is total (start, longer first, id),
/// so the same input always yields the same layout, whatever order it was
/// given in.
DayLayout layoutDay(
  Iterable<ScheduleEntry> entries, {
  int minVisualMinutes = defaultMinVisualMinutes,
}) {
  final allDay = <ScheduleEntry>[];
  final timed = <ScheduleEntry>[];
  for (final e in entries) {
    (e.isAllDay ? allDay : timed).add(e);
  }
  allDay.sort((a, b) => a.id.compareTo(b.id));

  int visualEnd(ScheduleEntry e) {
    final wanted = e.startMinute! + e.durationMinutes;
    final floor = e.startMinute! + minVisualMinutes;
    final end = wanted > floor ? wanted : floor;
    return end > minutesPerDay ? minutesPerDay : end;
  }

  timed.sort((a, b) {
    final s = a.startMinute!.compareTo(b.startMinute!);
    if (s != 0) return s;
    final d = visualEnd(b) - visualEnd(a);
    if (d != 0) return d;
    return a.id.compareTo(b.id);
  });

  final blocks = <PlacedBlock>[];
  var maxColumns = 0;
  var i = 0;
  while (i < timed.length) {
    // Collect one cluster: blocks chained by overlap.
    var clusterEnd = visualEnd(timed[i]);
    var j = i + 1;
    while (j < timed.length && timed[j].startMinute! < clusterEnd) {
      final e = visualEnd(timed[j]);
      if (e > clusterEnd) clusterEnd = e;
      j++;
    }
    final cluster = timed.sublist(i, j);

    final columnEnds = <int>[];
    final columnOf = <int>[];
    for (final e in cluster) {
      var col = columnEnds.indexWhere((end) => end <= e.startMinute!);
      if (col == -1) {
        col = columnEnds.length;
        columnEnds.add(0);
      }
      columnEnds[col] = visualEnd(e);
      columnOf.add(col);
    }
    final count = columnEnds.length;
    if (count > maxColumns) maxColumns = count;

    for (var k = 0; k < cluster.length; k++) {
      final e = cluster[k];
      final col = columnOf[k];
      var span = 1;
      // Widen right while no block in the next column overlaps this one.
      var next = col + 1;
      while (next < count) {
        var blocked = false;
        for (var m = 0; m < cluster.length; m++) {
          if (columnOf[m] != next) continue;
          final other = cluster[m];
          if (other.startMinute! < visualEnd(e) &&
              e.startMinute! < visualEnd(other)) {
            blocked = true;
            break;
          }
        }
        if (blocked) break;
        span++;
        next++;
      }
      blocks.add(
        PlacedBlock(
          entry: e,
          column: col,
          columnCount: count,
          columnSpan: span,
          visualStartMinute: e.startMinute!,
          visualEndMinute: visualEnd(e),
        ),
      );
    }
    i = j;
  }
  return DayLayout(allDay: allDay, blocks: blocks, maxColumns: maxColumns);
}
