/// Energy zones: when in the day a person has peak, good or low energy.
///
/// Zones are half-open minute ranges `[startMinute, endMinute)` over a single
/// day. The old app hard-coded three zones; here the list is editable, so the
/// rules for overlap and normalisation live in one tested place.
library;

import '../value_objects/local_moment.dart' show minutesPerDay;

/// How much energy a zone represents.
enum EnergyLevel {
  peak('peak'),
  good('good'),
  low('low');

  const EnergyLevel(this.dbValue);

  final String dbValue;

  static EnergyLevel fromDb(String value) => values.firstWhere(
        (l) => l.dbValue == value,
        orElse: () =>
            throw ArgumentError.value(value, 'value', 'unknown level'),
      );
}

/// One zone: a level over `[startMinute, endMinute)`.
final class EnergyZone {
  const EnergyZone({
    required this.startMinute,
    required this.endMinute,
    required this.level,
    this.id,
  });

  final int startMinute;

  /// Exclusive. 1440 means the end of the day.
  final int endMinute;
  final EnergyLevel level;

  /// The persisted row id, when the zone has one. Normalising keeps it.
  final String? id;

  int get lengthMinutes => endMinute - startMinute;

  /// Whether the zone is a real range inside the day.
  bool get isValid =>
      startMinute >= 0 && endMinute <= minutesPerDay && startMinute < endMinute;

  bool contains(int minute) => minute >= startMinute && minute < endMinute;

  bool overlaps(EnergyZone other) =>
      startMinute < other.endMinute && other.startMinute < endMinute;

  EnergyZone copyWith({
    int? startMinute,
    int? endMinute,
    EnergyLevel? level,
  }) =>
      EnergyZone(
        startMinute: startMinute ?? this.startMinute,
        endMinute: endMinute ?? this.endMinute,
        level: level ?? this.level,
        id: id,
      );

  @override
  bool operator ==(Object other) =>
      other is EnergyZone &&
      other.startMinute == startMinute &&
      other.endMinute == endMinute &&
      other.level == level &&
      other.id == id;

  @override
  int get hashCode => Object.hash(startMinute, endMinute, level, id);

  @override
  String toString() => 'EnergyZone($startMinute-$endMinute ${level.dbValue})';
}

/// Operations on a list of [EnergyZone]s.
abstract final class EnergyProfile {
  /// The profile a new user starts with, ported from the old app:
  /// morning 06:00-12:00 peak, afternoon 12:00-17:00 low, evening
  /// 17:00-22:00 good.
  static const List<EnergyZone> defaults = [
    EnergyZone(startMinute: 360, endMinute: 720, level: EnergyLevel.peak),
    EnergyZone(startMinute: 720, endMinute: 1020, level: EnergyLevel.low),
    EnergyZone(startMinute: 1020, endMinute: 1320, level: EnergyLevel.good),
  ];

  /// Pairs of zones that overlap, each pair earlier-starting first. Invalid
  /// zones are ignored. Empty means the profile is clean.
  static List<(EnergyZone, EnergyZone)> findOverlaps(
    Iterable<EnergyZone> zones,
  ) {
    final sorted = _sorted(zones.where((z) => z.isValid));
    final pairs = <(EnergyZone, EnergyZone)>[];
    for (var i = 0; i < sorted.length; i++) {
      for (var j = i + 1; j < sorted.length; j++) {
        if (sorted[j].startMinute >= sorted[i].endMinute) break;
        pairs.add((sorted[i], sorted[j]));
      }
    }
    return pairs;
  }

  static bool hasOverlap(Iterable<EnergyZone> zones) =>
      findOverlaps(zones).isNotEmpty;

  /// Returns a clean profile: sorted, clamped to the day, free of overlaps.
  ///
  /// Rules, applied in this order:
  ///  1. zones are clamped to 00:00-24:00 and dropped if nothing is left;
  ///  2. zones are sorted by start, then by end, then by level;
  ///  3. where two zones overlap, the earlier-starting zone keeps the
  ///     overlap and the later one is trimmed to start where the earlier
  ///     ends (dropped when nothing is left);
  ///  4. touching zones of the same level are merged.
  ///
  /// The result is idempotent: normalising a clean list returns it equal.
  static List<EnergyZone> normalise(Iterable<EnergyZone> zones) {
    final clamped = <EnergyZone>[];
    for (final z in zones) {
      final start = z.startMinute < 0 ? 0 : z.startMinute;
      final end = z.endMinute > minutesPerDay ? minutesPerDay : z.endMinute;
      if (start >= end) continue;
      clamped.add(
        EnergyZone(
          startMinute: start,
          endMinute: end,
          level: z.level,
          id: z.id,
        ),
      );
    }
    final out = <EnergyZone>[];
    for (final z in _sorted(clamped)) {
      var current = z;
      if (out.isNotEmpty && current.startMinute < out.last.endMinute) {
        if (current.endMinute <= out.last.endMinute) continue;
        current = current.copyWith(startMinute: out.last.endMinute);
      }
      if (out.isNotEmpty &&
          out.last.endMinute == current.startMinute &&
          out.last.level == current.level) {
        out[out.length - 1] = out.last.copyWith(endMinute: current.endMinute);
      } else {
        out.add(current);
      }
    }
    return out;
  }

  /// Puts [zone] into [zones], cutting whatever it overlaps. The new zone
  /// wins; existing zones are trimmed, split or removed around it. This is the
  /// explicit resolution for a drag edit on the timeline.
  static List<EnergyZone> place(Iterable<EnergyZone> zones, EnergyZone zone) {
    if (!zone.isValid) return normalise(zones);
    final out = <EnergyZone>[];
    for (final z in normalise(zones)) {
      if (!z.overlaps(zone)) {
        out.add(z);
        continue;
      }
      if (z.startMinute < zone.startMinute) {
        out.add(z.copyWith(endMinute: zone.startMinute));
      }
      if (z.endMinute > zone.endMinute) {
        out.add(
          EnergyZone(
            startMinute: zone.endMinute,
            endMinute: z.endMinute,
            level: z.level,
          ),
        );
      }
    }
    out.add(zone);
    return normalise(out);
  }

  /// The zone covering [minute], or null in a gap.
  static EnergyZone? zoneAt(Iterable<EnergyZone> zones, int minute) {
    for (final z in zones) {
      if (z.contains(minute)) return z;
    }
    return null;
  }

  /// The level at [minute]. A gap counts as [EnergyLevel.low], as in the old
  /// app.
  static EnergyLevel levelAt(Iterable<EnergyZone> zones, int minute) =>
      zoneAt(zones, minute)?.level ?? EnergyLevel.low;

  /// How many minutes of `[startMinute, endMinute)` fall in each level; gaps
  /// count as low. Always sums to the length of the (clamped) range.
  static Map<EnergyLevel, int> minutesByLevel(
    Iterable<EnergyZone> zones,
    int startMinute,
    int endMinute,
  ) {
    final result = {for (final l in EnergyLevel.values) l: 0};
    final start = startMinute < 0 ? 0 : startMinute;
    final end = endMinute > minutesPerDay ? minutesPerDay : endMinute;
    if (start >= end) return result;
    var covered = 0;
    for (final z in normalise(zones)) {
      final from = z.startMinute > start ? z.startMinute : start;
      final to = z.endMinute < end ? z.endMinute : end;
      if (to > from) {
        result[z.level] = result[z.level]! + (to - from);
        covered += to - from;
      }
    }
    result[EnergyLevel.low] =
        result[EnergyLevel.low]! + (end - start - covered);
    return result;
  }

  static List<EnergyZone> _sorted(Iterable<EnergyZone> zones) {
    final list = zones.toList();
    list.sort((a, b) {
      final s = a.startMinute.compareTo(b.startMinute);
      if (s != 0) return s;
      final e = a.endMinute.compareTo(b.endMinute);
      if (e != 0) return e;
      return a.level.index.compareTo(b.level.index);
    });
    return list;
  }
}
