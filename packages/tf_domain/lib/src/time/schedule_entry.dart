/// A task placed on a day's time grid.
library;

import '../value_objects/local_moment.dart' show minutesPerDay;

/// Default length of a block with no estimate, in minutes.
const int defaultBlockMinutes = 30;

/// One item for a single day's plan.
///
/// A task with a date but no [startMinute] is all-day: it sits above the grid
/// and takes no time. A block that would run past midnight is clipped to the
/// end of its day, so [endMinute] never exceeds 1440.
final class ScheduleEntry {
  ScheduleEntry({
    required this.id,
    this.startMinute,
    int? durationMinutes,
  }) : durationMinutes = (durationMinutes == null || durationMinutes <= 0)
            ? defaultBlockMinutes
            : durationMinutes {
    final s = startMinute;
    if (s != null && (s < 0 || s >= minutesPerDay)) {
      throw ArgumentError.value(s, 'startMinute', 'must be 0..1439');
    }
  }

  final String id;

  /// Minutes after midnight, or null for an all-day entry.
  final int? startMinute;

  /// The estimate, defaulted to [defaultBlockMinutes] when absent or not
  /// positive.
  final int durationMinutes;

  bool get isAllDay => startMinute == null;

  /// Exclusive end, clipped to the day. Null for all-day entries.
  int? get endMinute {
    final s = startMinute;
    if (s == null) return null;
    final e = s + durationMinutes;
    return e > minutesPerDay ? minutesPerDay : e;
  }

  /// Minutes of this entry inside its day.
  int get scheduledMinutes => isAllDay ? 0 : endMinute! - startMinute!;

  bool overlaps(ScheduleEntry other) {
    if (isAllDay || other.isAllDay) return false;
    return startMinute! < other.endMinute! && other.startMinute! < endMinute!;
  }

  @override
  String toString() => 'ScheduleEntry($id @$startMinute +$durationMinutes)';
}
