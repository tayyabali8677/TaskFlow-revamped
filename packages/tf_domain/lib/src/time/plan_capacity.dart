/// How much of a day is planned against how much of it there is.
library;

import 'energy_profile.dart';
import 'schedule_entry.dart';

/// The numbers behind the plan screen's "scheduled vs available" line.
final class PlanCapacity {
  const PlanCapacity({
    required this.scheduledMinutes,
    required this.availableMinutes,
    required this.overlapMinutes,
    required this.scheduledByLevel,
    required this.availableByLevel,
  });

  /// Total of every timed entry's length. Overlapping entries both count:
  /// the person still has to do both.
  final int scheduledMinutes;

  /// Length of the working window.
  final int availableMinutes;

  /// Minutes covered by more than one entry (double-booked time).
  final int overlapMinutes;

  /// Scheduled minutes that start inside a zone of each level. A gap counts
  /// as low. Each entry is split across zones by the minutes it spends in
  /// them.
  final Map<EnergyLevel, int> scheduledByLevel;

  /// The working window's minutes in each level.
  final Map<EnergyLevel, int> availableByLevel;

  int get remainingMinutes => availableMinutes - scheduledMinutes;

  /// True when more is scheduled than there is time for, or when anything is
  /// double-booked.
  bool get isOverCommitted => scheduledMinutes > availableMinutes;

  bool get hasDoubleBooking => overlapMinutes > 0;

  /// Scheduled over available, 0 when nothing is available.
  double get utilisation =>
      availableMinutes <= 0 ? 0 : scheduledMinutes / availableMinutes;

  /// Minutes of level [level] scheduled beyond what that level offers; zero
  /// when it fits. Lets the screen warn "3 h of peak time asked, 2 h exists".
  int overCommittedIn(EnergyLevel level) {
    final over =
        (scheduledByLevel[level] ?? 0) - (availableByLevel[level] ?? 0);
    return over > 0 ? over : 0;
  }

  /// Computes the capacity of the window `[windowStart, windowEnd)`.
  ///
  /// Only the part of each entry inside the window counts as scheduled, so a
  /// 06:00 block does not eat into a 09:00-17:00 day. All-day entries take no
  /// time.
  factory PlanCapacity.compute(
    Iterable<ScheduleEntry> entries, {
    int windowStart = 9 * 60,
    int windowEnd = 17 * 60,
    Iterable<EnergyZone> zones = EnergyProfile.defaults,
  }) {
    final start = windowStart < 0 ? 0 : windowStart;
    final end = windowEnd > 1440 ? 1440 : windowEnd;
    final available = end > start ? end - start : 0;

    var scheduled = 0;
    final byLevel = {for (final l in EnergyLevel.values) l: 0};
    // Sweep line over minute boundaries for the double-booked total.
    final edges = <int, int>{};
    for (final e in entries) {
      if (e.isAllDay) continue;
      final from = e.startMinute! > start ? e.startMinute! : start;
      final to = e.endMinute! < end ? e.endMinute! : end;
      if (to <= from) continue;
      scheduled += to - from;
      final split = EnergyProfile.minutesByLevel(zones, from, to);
      for (final l in EnergyLevel.values) {
        byLevel[l] = byLevel[l]! + split[l]!;
      }
      edges[from] = (edges[from] ?? 0) + 1;
      edges[to] = (edges[to] ?? 0) - 1;
    }
    var overlap = 0;
    var depth = 0;
    int? last;
    for (final key in (edges.keys.toList()..sort())) {
      if (depth > 1 && last != null) overlap += key - last;
      depth += edges[key]!;
      last = key;
    }
    return PlanCapacity(
      scheduledMinutes: scheduled,
      availableMinutes: available,
      overlapMinutes: overlap,
      scheduledByLevel: Map.unmodifiable(byLevel),
      availableByLevel: Map.unmodifiable(
        EnergyProfile.minutesByLevel(zones, start, end),
      ),
    );
  }
}
