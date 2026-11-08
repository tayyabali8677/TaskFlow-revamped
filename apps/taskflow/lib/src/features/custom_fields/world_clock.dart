/// The clock a world clock field shows: the time in another IANA zone now and
/// how far it is from this device.
///
/// The zone data is bundled with the `timezone` package (no network). It is
/// loaded the first time a clock is read. A zone this build does not know (a
/// value written by a newer version) reads as null and the field shows its
/// label without a time instead of failing.
library;

import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The zones offered by the picker: the old app's list of common ones, with a
/// few added for the owner's regions.
const List<String> commonTimeZones = [
  'UTC',
  'Asia/Karachi',
  'Asia/Shanghai',
  'Asia/Kolkata',
  'Asia/Dubai',
  'Asia/Dhaka',
  'Asia/Tokyo',
  'Asia/Seoul',
  'Asia/Singapore',
  'Asia/Hong_Kong',
  'Asia/Riyadh',
  'Asia/Tehran',
  'Asia/Kathmandu',
  'Europe/London',
  'Europe/Paris',
  'Europe/Berlin',
  'Europe/Madrid',
  'Europe/Istanbul',
  'Europe/Moscow',
  'Africa/Cairo',
  'Africa/Lagos',
  'Africa/Johannesburg',
  'America/New_York',
  'America/Chicago',
  'America/Denver',
  'America/Los_Angeles',
  'America/Sao_Paulo',
  'America/Mexico_City',
  'Australia/Sydney',
  'Pacific/Auckland',
];

bool _loaded = false;

tz.Location? _location(String zone) {
  if (!_loaded) {
    tzdata.initializeTimeZones();
    _loaded = true;
  }
  if (zone == 'UTC') return tz.UTC;
  try {
    return tz.getLocation(zone);
  } on Object {
    return null;
  }
}

/// Whether [zone] is a zone this build knows.
bool isKnownZone(String zone) => _location(zone) != null;

/// A readable name for a zone id: `America/New_York` is `New York`.
String zoneCity(String zone) =>
    zone.split('/').last.replaceAll('_', ' ').trim();

/// The wall-clock reading of [instant] in a zone.
final class ZoneReading {
  const ZoneReading({
    required this.local,
    required this.offsetFromDevice,
  });

  /// The date and time on that zone's wall clock, as plain components (the
  /// `DateTime` carries no zone of its own).
  final DateTime local;

  /// How far ahead of the device that zone is (negative: behind).
  final Duration offsetFromDevice;
}

/// What time it is in [zone] at [instant]; null for an unknown zone.
///
/// [deviceOffset] is the device's own UTC offset at [instant]; it is a
/// parameter so a test is the same in every time zone.
ZoneReading? readZone(
  String zone,
  DateTime instant, {
  required Duration deviceOffset,
}) {
  final location = _location(zone);
  if (location == null) return null;
  final there = tz.TZDateTime.from(instant.toUtc(), location);
  return ZoneReading(
    local: DateTime(
      there.year,
      there.month,
      there.day,
      there.hour,
      there.minute,
    ),
    offsetFromDevice: there.timeZoneOffset - deviceOffset,
  );
}
