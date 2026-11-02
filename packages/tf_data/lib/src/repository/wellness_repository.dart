/// Mood, sleep, gratitude and the water and steps counters (P4-T08).
///
/// Every table here is naturally keyed by a date (gratitude by date and slot)
/// and its id is derived from that key (`life_ids.dart`), so logging again
/// EDITS the day's row (SI S-41) and two devices that log the same day offline
/// write one row. Removing a day tombstones the row; logging it again revives
/// it (same id, new clock). A write that changes nothing is not stamped.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'life_ids.dart';
import 'sync_context.dart';
import 'tombstones.dart';

final RegExp _hhmm = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

int _minutesOf(String hhmm) =>
    int.parse(hhmm.substring(0, 2)) * 60 + int.parse(hhmm.substring(3));

/// Minutes slept between a local [bedtime] and [wakeTime], both `HH:mm`.
///
/// A wake time at or before the bedtime means the night crossed midnight
/// (SI S-42): 23:30 to 07:00 is 450 minutes, and the same time twice is a
/// full 24 hours. Floating local time, so a DST change cannot alter it.
int sleepDurationMinutes(String bedtime, String wakeTime) {
  if (!_hhmm.hasMatch(bedtime)) {
    throw ArgumentError.value(bedtime, 'bedtime', 'must be HH:mm');
  }
  if (!_hhmm.hasMatch(wakeTime)) {
    throw ArgumentError.value(wakeTime, 'wakeTime', 'must be HH:mm');
  }
  final bed = _minutesOf(bedtime);
  final wake = _minutesOf(wakeTime);
  return wake > bed ? wake - bed : wake + 1440 - bed;
}

/// One mood per day (1 lowest to 5).
final class MoodRepository {
  MoodRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  /// Logs [level] for [date]. Logging again edits the day's row.
  Future<MoodLogRow> log(LocalDate date, int level, {String? note}) {
    if (level < 1 || level > 5) {
      throw ArgumentError.value(level, 'level', 'must be 1 to 5');
    }
    return _db.transaction(() async {
      final id = moodLogRowId(date);
      final existing = await _any(id);
      if (existing != null &&
          existing.deletedAt == null &&
          existing.level == level &&
          existing.note == note) {
        return existing;
      }
      final stamp = _sync.stamp();
      if (existing == null) {
        await _db.into(_db.moodLogs).insert(
              MoodLogsCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                date: date,
                level: level,
                note: Value(note),
              ),
            );
      } else {
        await (_db.update(_db.moodLogs)..where((m) => m.id.equals(id))).write(
          MoodLogsCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            deletedAt: const Value(null),
            level: Value(level),
            note: Value(note),
          ),
        );
      }
      return (await _any(id))!;
    });
  }

  Future<MoodLogRow?> _any(String id) =>
      (_db.select(_db.moodLogs)..where((m) => m.id.equals(id)))
          .getSingleOrNull();

  Future<MoodLogRow?> onDate(LocalDate date) => (_db.select(_db.moodLogs)
        ..where((m) => m.id.equals(moodLogRowId(date)) & m.deletedAt.isNull()))
      .getSingleOrNull();

  /// Live moods in [from]..[to] (inclusive), oldest first.
  Future<List<MoodLogRow>> between(LocalDate from, LocalDate to) =>
      _range(from, to).get();

  Stream<List<MoodLogRow>> watchBetween(LocalDate from, LocalDate to) =>
      _range(from, to).watch();

  SimpleSelectStatement<$MoodLogsTable, MoodLogRow> _range(
    LocalDate from,
    LocalDate to,
  ) =>
      _db.select(_db.moodLogs)
        ..where((m) =>
            m.deletedAt.isNull() &
            m.date.isBiggerOrEqual(Variable<String>(from.toString())) &
            m.date.isSmallerOrEqual(Variable<String>(to.toString())))
        ..orderBy([(m) => OrderingTerm.asc(m.date)]);

  /// Removes the day's mood (a tombstone). Returns whether there was one.
  Future<bool> clear(LocalDate date) async {
    final id = moodLogRowId(date);
    final existing = await _any(id);
    if (existing == null || existing.deletedAt != null) return false;
    await _tombstones.softDelete('mood_logs', id);
    return true;
  }
}

/// One night of sleep per date (the wake-up day).
final class SleepRepository {
  SleepRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  /// Logs the night ending on [date]. Logging again edits the day's row.
  /// [bedtime] and [wakeTime] are local `HH:mm`; a wake time at or before the
  /// bedtime means the night crossed midnight.
  Future<SleepLogRow> log(
    LocalDate date, {
    required String bedtime,
    required String wakeTime,
    int? quality,
    String? notes,
  }) {
    sleepDurationMinutes(bedtime, wakeTime); // validates both
    if (quality != null && (quality < 1 || quality > 5)) {
      throw ArgumentError.value(quality, 'quality', 'must be 1 to 5');
    }
    return _db.transaction(() async {
      final id = sleepLogRowId(date);
      final existing = await _any(id);
      if (existing != null &&
          existing.deletedAt == null &&
          existing.bedtime == bedtime &&
          existing.wakeTime == wakeTime &&
          existing.quality == quality &&
          existing.notes == notes) {
        return existing;
      }
      final stamp = _sync.stamp();
      if (existing == null) {
        await _db.into(_db.sleepLogs).insert(
              SleepLogsCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                date: date,
                bedtime: bedtime,
                wakeTime: wakeTime,
                quality: Value(quality),
                notes: Value(notes),
              ),
            );
      } else {
        await (_db.update(_db.sleepLogs)..where((s) => s.id.equals(id))).write(
          SleepLogsCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            deletedAt: const Value(null),
            bedtime: Value(bedtime),
            wakeTime: Value(wakeTime),
            quality: Value(quality),
            notes: Value(notes),
          ),
        );
      }
      return (await _any(id))!;
    });
  }

  Future<SleepLogRow?> _any(String id) =>
      (_db.select(_db.sleepLogs)..where((s) => s.id.equals(id)))
          .getSingleOrNull();

  Future<SleepLogRow?> onDate(LocalDate date) => (_db.select(_db.sleepLogs)
        ..where((s) => s.id.equals(sleepLogRowId(date)) & s.deletedAt.isNull()))
      .getSingleOrNull();

  /// Live nights in [from]..[to] (inclusive), oldest first.
  Future<List<SleepLogRow>> between(LocalDate from, LocalDate to) =>
      _range(from, to).get();

  Stream<List<SleepLogRow>> watchBetween(LocalDate from, LocalDate to) =>
      _range(from, to).watch();

  SimpleSelectStatement<$SleepLogsTable, SleepLogRow> _range(
    LocalDate from,
    LocalDate to,
  ) =>
      _db.select(_db.sleepLogs)
        ..where((s) =>
            s.deletedAt.isNull() &
            s.date.isBiggerOrEqual(Variable<String>(from.toString())) &
            s.date.isSmallerOrEqual(Variable<String>(to.toString())))
        ..orderBy([(s) => OrderingTerm.asc(s.date)]);

  /// Removes the night (a tombstone). Returns whether there was one.
  Future<bool> clear(LocalDate date) async {
    final id = sleepLogRowId(date);
    final existing = await _any(id);
    if (existing == null || existing.deletedAt != null) return false;
    await _tombstones.softDelete('sleep_logs', id);
    return true;
  }
}

/// Gratitude lines: a few slots per day.
final class GratitudeRepository {
  GratitudeRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  /// Writes the line at [position] (from 0) of [date]. Writing again edits it;
  /// blank text removes the line. Returns the row, or null when removed.
  Future<GratitudeEntryRow?> setEntry(
    LocalDate date,
    int position,
    String text,
  ) {
    if (position < 0) throw ArgumentError.value(position, 'position', '< 0');
    final body = text.trim();
    return _db.transaction(() async {
      final id = gratitudeEntryId(date, position);
      final existing = await _any(id);
      if (body.isEmpty) {
        if (existing != null && existing.deletedAt == null) {
          await _tombstones.softDelete('gratitude_entries', id);
        }
        return null;
      }
      if (existing != null &&
          existing.deletedAt == null &&
          existing.body == body) {
        return existing;
      }
      final stamp = _sync.stamp();
      if (existing == null) {
        await _db.into(_db.gratitudeEntries).insert(
              GratitudeEntriesCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                date: date,
                position: Value(position),
                body: body,
              ),
            );
      } else {
        await (_db.update(_db.gratitudeEntries)..where((g) => g.id.equals(id)))
            .write(
          GratitudeEntriesCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            deletedAt: const Value(null),
            body: Value(body),
          ),
        );
      }
      return (await _any(id))!;
    });
  }

  Future<GratitudeEntryRow?> _any(String id) =>
      (_db.select(_db.gratitudeEntries)..where((g) => g.id.equals(id)))
          .getSingleOrNull();

  /// The day's lines by slot.
  Future<List<GratitudeEntryRow>> forDate(LocalDate date) =>
      between(date, date);

  /// Live lines in [from]..[to] (inclusive), by date then slot.
  Future<List<GratitudeEntryRow>> between(LocalDate from, LocalDate to) =>
      _range(from, to).get();

  Stream<List<GratitudeEntryRow>> watchBetween(LocalDate from, LocalDate to) =>
      _range(from, to).watch();

  SimpleSelectStatement<$GratitudeEntriesTable, GratitudeEntryRow> _range(
    LocalDate from,
    LocalDate to,
  ) =>
      _db.select(_db.gratitudeEntries)
        ..where((g) =>
            g.deletedAt.isNull() &
            g.date.isBiggerOrEqual(Variable<String>(from.toString())) &
            g.date.isSmallerOrEqual(Variable<String>(to.toString())))
        ..orderBy([
          (g) => OrderingTerm.asc(g.date),
          (g) => OrderingTerm.asc(g.position),
        ]);

  /// Lines whose text contains [query] (case-insensitive), newest day first.
  Future<List<GratitudeEntryRow>> search(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    // Matched in Dart, not with SQL LIKE: SQLite folds the case of ASCII
    // letters only (an "École" line would never match "école"), and `%` and
    // `_` in what the person typed would act as wildcards.
    final rows = await (_db.select(_db.gratitudeEntries)
          ..where((g) => g.deletedAt.isNull())
          ..orderBy([
            (g) => OrderingTerm.desc(g.date),
            (g) => OrderingTerm.asc(g.position),
          ]))
        .get();
    return [
      for (final r in rows)
        if (r.body.toLowerCase().contains(q)) r,
    ];
  }
}

/// Water and steps for a day, as running totals edited in place.
final class WellnessDayRepository {
  WellnessDayRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  Future<WellnessDayRow> setWater(LocalDate date, int count) =>
      _set(date, water: count);

  Future<WellnessDayRow> setSteps(LocalDate date, int steps) =>
      _set(date, steps: steps);

  /// Adds [by] to the day's water, never below 0.
  Future<WellnessDayRow> addWater(LocalDate date, {int by = 1}) =>
      _db.transaction(() async {
        final cur = (await onDate(date))?.waterCount ?? 0;
        return setWater(date, cur + by < 0 ? 0 : cur + by);
      });

  /// Only the given column is written, so water edited on one device and steps
  /// on another merge field by field.
  Future<WellnessDayRow> _set(LocalDate date, {int? water, int? steps}) {
    if ((water ?? 0) < 0 || (steps ?? 0) < 0) {
      throw ArgumentError('a count cannot be negative');
    }
    return _db.transaction(() async {
      final id = wellnessDayId(date);
      final existing = await _any(id);
      if (existing != null &&
          existing.deletedAt == null &&
          (water == null || existing.waterCount == water) &&
          (steps == null || existing.steps == steps)) {
        return existing;
      }
      final stamp = _sync.stamp();
      if (existing == null) {
        await _db.into(_db.wellnessDays).insert(
              WellnessDaysCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                date: date,
                waterCount: Value(water ?? 0),
                steps: Value(steps ?? 0),
              ),
            );
      } else {
        final revived = existing.deletedAt != null;
        await (_db.update(_db.wellnessDays)..where((w) => w.id.equals(id)))
            .write(
          WellnessDaysCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            deletedAt: const Value(null),
            // A revived day starts from zero, not from what it held when it
            // was removed.
            waterCount: water != null
                ? Value(water)
                : (revived ? const Value(0) : const Value.absent()),
            steps: steps != null
                ? Value(steps)
                : (revived ? const Value(0) : const Value.absent()),
          ),
        );
      }
      return (await _any(id))!;
    });
  }

  Future<WellnessDayRow?> _any(String id) =>
      (_db.select(_db.wellnessDays)..where((w) => w.id.equals(id)))
          .getSingleOrNull();

  Future<WellnessDayRow?> onDate(LocalDate date) => (_db
          .select(_db.wellnessDays)
        ..where((w) => w.id.equals(wellnessDayId(date)) & w.deletedAt.isNull()))
      .getSingleOrNull();

  /// Live days in [from]..[to] (inclusive), oldest first.
  Future<List<WellnessDayRow>> between(LocalDate from, LocalDate to) =>
      _range(from, to).get();

  Stream<List<WellnessDayRow>> watchBetween(LocalDate from, LocalDate to) =>
      _range(from, to).watch();

  SimpleSelectStatement<$WellnessDaysTable, WellnessDayRow> _range(
    LocalDate from,
    LocalDate to,
  ) =>
      _db.select(_db.wellnessDays)
        ..where((w) =>
            w.deletedAt.isNull() &
            w.date.isBiggerOrEqual(Variable<String>(from.toString())) &
            w.date.isSmallerOrEqual(Variable<String>(to.toString())))
        ..orderBy([(w) => OrderingTerm.asc(w.date)]);

  /// Removes the day's counters (a tombstone). Returns whether there were any.
  Future<bool> clear(LocalDate date) async {
    final id = wellnessDayId(date);
    final existing = await _any(id);
    if (existing == null || existing.deletedAt != null) return false;
    await _tombstones.softDelete('wellness_days', id);
    return true;
  }
}
