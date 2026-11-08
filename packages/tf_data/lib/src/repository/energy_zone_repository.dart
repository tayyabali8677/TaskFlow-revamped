/// The daily energy profile (P3-T03, minimal S-88): bands of the day marked
/// peak, good or low.
///
/// Stored as Class 1 rows so two devices editing different zones (or
/// different fields of one zone) merge per field. The profile is edited as a
/// whole with [EnergyZoneRepository.replaceProfile], which updates rows in
/// place where it can, so an edit that changes one end time writes one field
/// and leaves the rest of the profile alone.
///
/// Overlap is refused on write. A merge of two devices' edits can still
/// produce one (they each saved a different zone for the same hours); reads
/// repair that with `EnergyProfile.normalise` instead of showing it, and the
/// next save writes the repaired shape back.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'sync_context.dart';
import 'time_ids.dart';
import 'tombstones.dart';

/// Thrown when zones overlap, on a write or on a restore.
final class EnergyZoneOverlap implements Exception {
  EnergyZoneOverlap(this.pairs);

  final List<(EnergyZone, EnergyZone)> pairs;

  @override
  String toString() =>
      'EnergyZoneOverlap: ${pairs.map((p) => '${p.$1} / ${p.$2}').join(', ')}';
}

/// Reads and writes `energy_zones`.
final class EnergyZoneRepository {
  EnergyZoneRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  /// The level named by a stored value; [ArgumentError] for an unknown one.
  static EnergyLevel levelFromDb(String value) => EnergyLevel.fromDb(value);

  // ── reads ───────────────────────────────────────────────────────────────

  SimpleSelectStatement<$EnergyZonesTable, EnergyZoneRow> _liveQuery() =>
      _db.select(_db.energyZones)
        ..where((z) => z.deletedAt.isNull())
        ..orderBy([
          (z) => OrderingTerm.asc(z.startMinute),
          (z) => OrderingTerm.asc(z.id),
        ]);

  EnergyZone? _toDomain(EnergyZoneRow r) {
    final level = EnergyLevel.values
        .where((l) => l.dbValue == r.level)
        .cast<EnergyLevel?>()
        .firstOrNull;
    if (level == null) return null; // a remote value this build does not know
    final zone = EnergyZone(
      startMinute: r.startMinute,
      endMinute: r.endMinute,
      level: level,
      id: r.id,
    );
    return zone.isValid ? zone : null;
  }

  List<EnergyZone> _profileOf(List<EnergyZoneRow> rows) =>
      EnergyProfile.normalise([
        for (final r in rows)
          if (_toDomain(r) case final z?) z,
      ]);

  /// The live profile, sorted, never overlapping (a merged overlap is
  /// repaired here, see the library note).
  Future<List<EnergyZone>> profile() async =>
      _profileOf(await _liveQuery().get());

  /// [profile] as a live stream.
  Stream<List<EnergyZone>> watchProfile() =>
      _liveQuery().watch().map(_profileOf);

  // ── writes ──────────────────────────────────────────────────────────────

  /// Writes the default profile (`EnergyProfile.defaults`) if this table has
  /// never held a row. Returns whether it did.
  ///
  /// "Never" includes tombstones: a person who cleared the profile on purpose
  /// keeps an empty one. The default rows have deterministic ids, so two
  /// installs that each seed before their first sync merge into one profile.
  Future<bool> seedDefaultIfEmpty() {
    return _db.transaction(() async {
      final any = await _db.customSelect('SELECT 1 FROM energy_zones LIMIT 1',
          readsFrom: {_db.energyZones}).get();
      if (any.isNotEmpty) return false;
      final stamp = _sync.stamp();
      var position = 0;
      for (final z in EnergyProfile.defaults) {
        await _insert(z, defaultEnergyZoneId(z.startMinute), position++, stamp);
      }
      return true;
    });
  }

  /// Makes the stored profile [zones].
  ///
  /// Throws [ArgumentError] for a zone that is not a valid range and
  /// [EnergyZoneOverlap] for overlapping zones (touching is fine), before
  /// writing anything. One transaction: a failure part-way leaves the old
  /// profile.
  ///
  /// Rows are matched to zones by id first, then by order, and updated in
  /// place (only the fields that differ are written, and an identical zone is
  /// not touched at all). Rows left over are tombstoned; zones left over are
  /// inserted.
  Future<void> replaceProfile(List<EnergyZone> zones) async {
    for (final z in zones) {
      if (!z.isValid) {
        throw ArgumentError.value(
          z,
          'zones',
          'must satisfy 0 <= start < end <= 1440',
        );
      }
    }
    final wanted = [...zones]
      ..sort((a, b) => a.startMinute.compareTo(b.startMinute));
    final overlaps = EnergyProfile.findOverlaps(wanted);
    if (overlaps.isNotEmpty) throw EnergyZoneOverlap(overlaps);
    // Touching zones of one level are one zone to every reader (`profile`
    // merges them). Storing them as one keeps rows and screen the same, so
    // removing the zone that is shown removes all of it, not half.
    final merged = EnergyProfile.normalise(wanted);
    wanted
      ..clear()
      ..addAll(merged);

    await _db.transaction(() async {
      final live = await _liveQuery().get();
      final byId = {for (final r in live) r.id: r};
      final usedRows = <String>{};
      final pairs = <int, EnergyZoneRow>{}; // index in [wanted] -> row

      for (var i = 0; i < wanted.length; i++) {
        final row = byId[wanted[i].id];
        if (row != null && usedRows.add(row.id)) pairs[i] = row;
      }
      final spare = [
        for (final r in live)
          if (!usedRows.contains(r.id)) r,
      ];
      for (var i = 0; i < wanted.length; i++) {
        if (pairs.containsKey(i) || spare.isEmpty) continue;
        final row = spare.removeAt(0);
        usedRows.add(row.id);
        pairs[i] = row;
      }

      final stamp = _sync.stamp();
      for (var i = 0; i < wanted.length; i++) {
        final zone = wanted[i];
        final row = pairs[i];
        if (row == null) {
          await _insert(zone, Uuid.v7().toString(), i, stamp);
          continue;
        }
        final start = zone.startMinute != row.startMinute;
        final end = zone.endMinute != row.endMinute;
        final level = zone.level.dbValue != row.level;
        final position = i != row.position;
        if (!start && !end && !level && !position) continue;
        await (_db.update(_db.energyZones)..where((z) => z.id.equals(row.id)))
            .write(
          EnergyZonesCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            startMinute: start ? Value(zone.startMinute) : const Value.absent(),
            endMinute: end ? Value(zone.endMinute) : const Value.absent(),
            level: level ? Value(zone.level.dbValue) : const Value.absent(),
            position: position ? Value(i) : const Value.absent(),
          ),
        );
      }
      for (final row in spare) {
        await _tombstones.softDelete('energy_zones', row.id);
      }
    });
  }

  Future<void> _insert(EnergyZone z, String id, int position, Stamp stamp) =>
      _db.into(_db.energyZones).insert(
            EnergyZonesCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              startMinute: z.startMinute,
              endMinute: z.endMinute,
              level: z.level.dbValue,
              position: Value(position),
            ),
          );

  /// Deletes one zone (a tombstone). The counts carry the clock for
  /// [restoreZone].
  Future<SubtreeCounts> removeZone(String id) =>
      _tombstones.softDelete('energy_zones', id);

  /// Undoes [removeZone]. Refused with [RestoreRefused] when the zone changed
  /// since, and with [EnergyZoneOverlap] (rolling the restore back) when its
  /// hours were taken in the meantime.
  Future<SubtreeCounts> restoreZone(String id, {required String expectedHlc}) {
    return _tombstones.restore(
      'energy_zones',
      id,
      expectedHlc: expectedHlc,
      inTransaction: () async {
        final live = [
          for (final r in await _liveQuery().get())
            if (_toDomain(r) case final z?) z,
        ];
        final overlaps = EnergyProfile.findOverlaps(live);
        if (overlaps.isNotEmpty) throw EnergyZoneOverlap(overlaps);
      },
    );
  }
}
