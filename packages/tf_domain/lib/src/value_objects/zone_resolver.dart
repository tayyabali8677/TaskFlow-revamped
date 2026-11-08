/// Turns a floating wall-clock moment into a real instant.
///
/// Rule, independent of platform: a local time that does not exist (the
/// spring-forward gap) resolves to the next valid minute; a local time that
/// happens twice (the fall-back overlap) resolves to its first occurrence.
/// The resolved wall time is returned too, so a notification's displayed
/// fire time is the one that actually happens.
library;

import 'local_moment.dart';

/// A wall-clock moment after zone resolution.
typedef ResolvedMoment = ({LocalMoment local, DateTime utc});

abstract interface class ZoneResolver {
  ResolvedMoment resolve(LocalMoment wall);
}

/// Uses the device's zone through `DateTime`, then enforces the rule above.
final class PlatformZoneResolver implements ZoneResolver {
  const PlatformZoneResolver();

  static bool _same(DateTime t, LocalMoment m) =>
      t.year == m.date.year &&
      t.month == m.date.month &&
      t.day == m.date.day &&
      t.hour * 60 + t.minute == m.minute;

  static DateTime _at(LocalMoment m) => DateTime(
    m.date.year,
    m.date.month,
    m.date.day,
    m.minute ~/ 60,
    m.minute % 60,
  );

  @override
  ResolvedMoment resolve(LocalMoment wall) {
    // Gap: DateTime shifts forward by the gap size, so walk minute by minute
    // to the first wall time that exists. Gaps are at most a few hours.
    var local = wall;
    var instant = _at(local);
    for (var k = 1; !_same(instant, local) && k <= 360; k++) {
      local = wall.plusMinutes(k);
      instant = _at(local);
    }

    // Overlap: the same wall time may map to an earlier instant. Take the
    // earliest instant (up to 3 hours back) that shows this wall time.
    for (final back in const [180, 120, 90, 60, 30]) {
      final earlier = instant.subtract(Duration(minutes: back));
      if (_same(earlier, local)) {
        instant = earlier;
        break;
      }
    }
    return (local: local, utc: instant.toUtc());
  }
}

/// The default resolver.
const ZoneResolver platformZone = PlatformZoneResolver();
