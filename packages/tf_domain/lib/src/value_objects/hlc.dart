/// Hybrid logical clock.
///
/// Implements the contract in `docs/specs/04-SYNC-READINESS.md` section 5.1.
/// Nothing reads these values in v1. They are written and maintained from
/// schema v1 so cross-device sync can be added later without backfilling
/// identity and ordering across forty tables.
///
/// ### Why not just `updated_at`
///
/// Device clocks disagree. A phone can sit minutes off a laptop, and a user
/// can change a device clock by hand. Ordering edits by wall clock therefore
/// gives wrong answers: an older edit wins because that device ran fast.
///
/// A hybrid logical clock pairs a physical component with a logical counter
/// and a device discriminator. It advances monotonically on each device
/// regardless of clock adjustments, absorbs the highest clock it has seen so
/// causality survives across devices, stays close to real time so it remains
/// readable, and breaks ties deterministically so every device independently
/// reaches the same answer.
///
/// **The rule: `hlc` orders, `updatedAt` displays. They are never swapped.**
library;

/// A point in causal time: physical millis, a counter, and a device id.
final class Hlc implements Comparable<Hlc> {
  const Hlc({
    required this.millis,
    required this.counter,
    required this.deviceId,
  });

  /// Milliseconds since the Unix epoch. 48 bits, valid to the year 10889.
  final int millis;

  /// Events within the same millisecond on the same device. 16 bits.
  final int counter;

  /// Lower 64 bits of the device UUID, as 16 lowercase hex characters.
  ///
  /// Tie-break only. It never implies ordering between devices beyond making
  /// the comparison total and identical everywhere.
  final String deviceId;

  /// Width of the canonical string form. Checking this is the cheapest
  /// possible validation.
  static const int encodedLength = 34;

  static const int _maxMillis = 0xFFFFFFFFFFFF; // 48 bits
  static const int _maxCounter = 0xFFFF; //        16 bits

  /// The zero clock for [deviceId]. Sorts before every real value.
  factory Hlc.zero(String deviceId) =>
      Hlc(millis: 0, counter: 0, deviceId: _requireDeviceId(deviceId));

  /// Parses the canonical form `tttttttttttt-cccc-dddddddddddddddd`.
  ///
  /// Deliberately strict. Uppercase hex is **rejected rather than normalised**,
  /// because `'A'` (0x41) sorts before `'a'` (0x61): a single uppercase writer
  /// would silently corrupt ordering for everyone. Failing at the boundary
  /// catches it at the one place it is cheap to catch.
  factory Hlc.parse(String value) {
    final parsed = tryParse(value);
    if (parsed == null) {
      throw FormatException(
        'Not a canonical HLC. Expected $encodedLength characters as '
        'tttttttttttt-cccc-dddddddddddddddd in lowercase hex.',
        value,
      );
    }
    return parsed;
  }

  /// Like [Hlc.parse] but returns null instead of throwing.
  static Hlc? tryParse(String value) {
    if (value.length != encodedLength) return null;
    if (value.codeUnitAt(12) != _dash || value.codeUnitAt(17) != _dash) {
      return null;
    }

    final millis = _hex(value, 0, 12);
    final counter = _hex(value, 13, 17);
    if (millis == null || counter == null) return null;
    if (!_isLowerHex(value, 18, 34)) return null;

    return Hlc(
      millis: millis,
      counter: counter,
      deviceId: value.substring(18, 34),
    );
  }

  /// Issues the next clock for a local event.
  ///
  /// Takes the later of the wall clock and this clock's physical component.
  /// If the wall clock went backwards, or two events land in the same
  /// millisecond, the counter advances instead so the result is still strictly
  /// greater than [this].
  Hlc tick({required int wallMillis}) {
    if (wallMillis > millis) {
      return Hlc(millis: wallMillis, counter: 0, deviceId: deviceId);
    }
    return _withCounter(millis, counter + 1);
  }

  /// Merges a clock received from another device.
  ///
  /// Takes the highest physical component any party has seen, then advances
  /// the counter enough to stay strictly after both inputs. This is what
  /// preserves happens-before across devices.
  Hlc merge(Hlc remote, {required int wallMillis}) {
    _requireDeviceId(remote.deviceId);
    final highest = [
      millis,
      remote.millis,
      wallMillis,
    ].reduce((a, b) => a > b ? a : b);

    if (highest > millis && highest > remote.millis) {
      // The wall clock leads both; a fresh millisecond needs no counter.
      return Hlc(millis: highest, counter: 0, deviceId: deviceId);
    }
    if (millis == remote.millis) {
      final next = (counter > remote.counter ? counter : remote.counter) + 1;
      return _withCounter(highest, next);
    }
    if (highest == millis) {
      return _withCounter(highest, counter + 1);
    }
    return _withCounter(highest, remote.counter + 1);
  }

  /// Handles counter saturation by borrowing a millisecond.
  ///
  /// Unreachable in practice: it needs more than 65,536 events inside one
  /// millisecond on one device. Specified anyway, because an undefined
  /// overflow is a silent corruption rather than a loud failure. The clock
  /// stays monotonic and drifts very slightly ahead of real time, which is
  /// exactly what an HLC is permitted to do.
  Hlc _withCounter(int atMillis, int nextCounter) {
    if (nextCounter <= _maxCounter) {
      return Hlc(millis: atMillis, counter: nextCounter, deviceId: deviceId);
    }
    return Hlc(millis: atMillis + 1, counter: 0, deviceId: deviceId);
  }

  /// The canonical 34-character form.
  ///
  /// Fixed width and lowercase hex, so **byte order equals causal order**.
  /// Variable width would break it outright: `"9"` sorts after `"10"`.
  @override
  String toString() {
    _assertInRange();
    final t = millis.toRadixString(16).padLeft(12, '0');
    final c = counter.toRadixString(16).padLeft(4, '0');
    return '$t-$c-$deviceId';
  }

  /// Compares causally. Agrees exactly with comparing [toString] values.
  @override
  int compareTo(Hlc other) {
    if (millis != other.millis) return millis.compareTo(other.millis);
    if (counter != other.counter) return counter.compareTo(other.counter);
    return deviceId.compareTo(other.deviceId);
  }

  bool operator <(Hlc other) => compareTo(other) < 0;
  bool operator <=(Hlc other) => compareTo(other) <= 0;
  bool operator >(Hlc other) => compareTo(other) > 0;
  bool operator >=(Hlc other) => compareTo(other) >= 0;

  /// True when this clock happened after [other] in causal order.
  bool happenedAfter(Hlc other) => this > other;

  @override
  bool operator ==(Object other) =>
      other is Hlc &&
      other.millis == millis &&
      other.counter == counter &&
      other.deviceId == deviceId;

  @override
  int get hashCode => Object.hash(millis, counter, deviceId);

  void _assertInRange() {
    if (millis < 0 || millis > _maxMillis) {
      throw StateError('HLC millis out of 48-bit range: $millis');
    }
    if (counter < 0 || counter > _maxCounter) {
      throw StateError('HLC counter out of 16-bit range: $counter');
    }
  }

  static const int _dash = 0x2D;

  static String _requireDeviceId(String id) {
    if (id.length != 16 || !_isLowerHex(id, 0, 16)) {
      throw ArgumentError.value(
        id,
        'deviceId',
        'must be exactly 16 lowercase hex characters',
      );
    }
    return id;
  }

  static bool _isLowerHex(String s, int start, int end) {
    for (var i = start; i < end; i++) {
      final c = s.codeUnitAt(i);
      final isDigit = c >= 0x30 && c <= 0x39;
      final isLower = c >= 0x61 && c <= 0x66;
      if (!isDigit && !isLower) return false;
    }
    return true;
  }

  static int? _hex(String s, int start, int end) {
    if (!_isLowerHex(s, start, end)) return null;
    var value = 0;
    for (var i = start; i < end; i++) {
      final c = s.codeUnitAt(i);
      value = value * 16 + (c <= 0x39 ? c - 0x30 : c - 0x61 + 10);
    }
    return value;
  }
}

/// Issues clocks for one device, holding the last value handed out.
///
/// The repository layer owns one of these and stamps every write. Feature code
/// never touches it. If stamping were a feature author's job it would be
/// forgotten at one call site, and one forgotten site is enough to corrupt a
/// merge.
final class HlcClock {
  HlcClock({required String deviceId, int Function()? wallClock, Hlc? last})
    : _wallClock = wallClock ?? _systemWallClock,
      _last = last ?? Hlc.zero(deviceId);

  final int Function() _wallClock;
  Hlc _last;

  /// The most recent clock issued or observed.
  Hlc get last => _last;

  /// Issues the next clock for a local write.
  Hlc issue() {
    _last = _last.tick(wallMillis: _wallClock());
    return _last;
  }

  /// Observes a clock from another device and returns the merged result.
  Hlc observe(Hlc remote) {
    _last = _last.merge(remote, wallMillis: _wallClock());
    return _last;
  }

  static int _systemWallClock() => DateTime.now().millisecondsSinceEpoch;
}
