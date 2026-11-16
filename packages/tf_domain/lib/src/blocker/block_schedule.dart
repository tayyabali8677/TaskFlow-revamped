/// A weekly blocking schedule (P16-K6): the distraction blocker also runs on
/// chosen weekdays between two clock times, without a focus session.
///
/// Pure: the times are floating local wall-clock minutes, evaluated against
/// the device's local time, so "9:00 to 17:00" means that on the wall clock
/// wherever the device is. A window whose end is not after its start runs
/// past midnight: "22:00 to 6:00" on Friday covers Friday night and the early
/// hours of Saturday (the weekday is the day the window starts).
library;

import 'dart:convert';

final class BlockSchedule {
  const BlockSchedule({
    this.enabled = false,
    this.weekdays = const {
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
      DateTime.friday,
    },
    this.startMinute = 9 * 60,
    this.endMinute = 17 * 60,
  });

  /// Whether the schedule is used at all. Off until the person turns it on.
  final bool enabled;

  /// `DateTime.monday` (1) to `DateTime.sunday` (7): the days a window
  /// starts on.
  final Set<int> weekdays;

  /// Minutes after local midnight, 0..1439.
  final int startMinute;

  /// Minutes after local midnight, 0..1439; not after [startMinute] means
  /// the window ends on the next day.
  final int endMinute;

  static const int _day = 24 * 60;

  /// Whether a window exists at all: at least one day, and a start and an
  /// end that differ.
  bool get isUsable => weekdays.isNotEmpty && startMinute != endMinute;

  bool get overnight => endMinute <= startMinute;

  /// Minutes the window lasts.
  int get lengthMinutes =>
      overnight ? _day - startMinute + endMinute : endMinute - startMinute;

  /// Whether the schedule blocks at [local] (a local wall-clock time).
  bool activeAt(DateTime local) {
    if (!enabled || !isUsable) return false;
    final minute = local.hour * 60 + local.minute;
    final day = local.weekday;
    if (!overnight) {
      return weekdays.contains(day) &&
          minute >= startMinute &&
          minute < endMinute;
    }
    final yesterday = day == DateTime.monday ? DateTime.sunday : day - 1;
    return (weekdays.contains(day) && minute >= startMinute) ||
        (weekdays.contains(yesterday) && minute < endMinute);
  }

  /// The next moment after [local] at which [activeAt] changes, or null when
  /// it never does (off, or unusable). Looked for over the next eight days,
  /// which holds every start and end of a weekly schedule.
  DateTime? nextChange(DateTime local) {
    if (!enabled || !isUsable) return null;
    final now = activeAt(local);
    final candidates = <DateTime>[];
    for (var i = -1; i <= 8; i++) {
      for (final m in [startMinute, endMinute]) {
        candidates.add(DateTime(
          local.year,
          local.month,
          local.day + i,
          m ~/ 60,
          m % 60,
        ));
      }
    }
    candidates.sort();
    for (final c in candidates) {
      if (!c.isAfter(local)) continue;
      if (activeAt(c) != now) return c;
    }
    return null;
  }

  /// When the window that holds [local] ends; null when none holds it.
  DateTime? endOfWindow(DateTime local) =>
      activeAt(local) ? nextChange(local) : null;

  BlockSchedule copyWith({
    bool? enabled,
    Set<int>? weekdays,
    int? startMinute,
    int? endMinute,
  }) =>
      BlockSchedule(
        enabled: enabled ?? this.enabled,
        weekdays: weekdays ?? this.weekdays,
        startMinute: startMinute ?? this.startMinute,
        endMinute: endMinute ?? this.endMinute,
      );

  /// `{"v":1,"on":true,"days":[1,2,3,4,5],"start":540,"end":1020}`.
  String encode() => jsonEncode({
        'v': 1,
        'on': enabled,
        'days': (weekdays.toList()..sort()),
        'start': startMinute,
        'end': endMinute,
      });

  /// Reads [encode]'s text leniently: anything missing or out of range takes
  /// the default, and damage reads as the default (off).
  static BlockSchedule decode(String? text) {
    const fallback = BlockSchedule();
    if (text == null || text.isEmpty) return fallback;
    Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return fallback;
    }
    if (json is! Map) return fallback;
    int minute(Object? v, int d) => v is int && v >= 0 && v < _day ? v : d;
    final days = json['days'];
    return BlockSchedule(
      enabled: json['on'] == true,
      weekdays: days is List
          ? {
              for (final d in days)
                if (d is int && d >= 1 && d <= 7) d,
            }
          : fallback.weekdays,
      startMinute: minute(json['start'], fallback.startMinute),
      endMinute: minute(json['end'], fallback.endMinute),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is BlockSchedule &&
      other.enabled == enabled &&
      other.startMinute == startMinute &&
      other.endMinute == endMinute &&
      other.weekdays.length == weekdays.length &&
      other.weekdays.containsAll(weekdays);

  @override
  int get hashCode => Object.hash(
        enabled,
        startMinute,
        endMinute,
        Object.hashAllUnordered(weekdays),
      );
}
