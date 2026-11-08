/// The 66-day reset program (S-72, P7-T18).
///
/// A program is a Class 1 row with a start date; each checked-in day is a Class
/// 1 row with the deterministic id `programDayId(program, day)`, so two devices
/// that check in the same day write ONE row and a note edited on one merges
/// with a check-in on the other. Whether a program is running, completed or
/// ended, the streak and the missed days are derived from the start date and
/// the day rows (`ProgramProgress`), never stored. The only stored decision is
/// the person's own reset: `archived_at` (the program and its days stay as
/// history).
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart' hide checkIn;
import 'package:tf_domain/tf_domain.dart' as domain show checkIn;

import '../database.dart';
import 'rpg_awarder.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// A program with its checked days.
final class ProgramView {
  const ProgramView({required this.program, required this.days});

  final RpgProgramRow program;
  final List<RpgProgramDayRow> days;

  ProgramPlan get plan => ProgramPlan(
        programId: program.id,
        startDate: program.startDate,
        title: program.title,
      );

  /// Where the program stands on [today], derived from its days.
  ProgramProgress progress(LocalDate today) => ProgramProgress.of(
        plan,
        [
          for (final d in days)
            ProgramDay(day: d.day, date: d.date, note: d.note),
        ],
        today: today,
      );
}

/// Reads and writes `rpg_programs` and `rpg_program_days`.
final class RpgProgramRepository {
  RpgProgramRepository(
    this._db,
    this._sync,
    this._tombstones, {
    this.awarder,
  });

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  /// Paid in the same transaction as a check-in (null: no XP).
  final RpgAwarder? awarder;

  /// Starts a program on [startDate]. A program that is still current is
  /// archived first (there is one current program at a time).
  Future<RpgProgramRow> start({
    required LocalDate startDate,
    String title = 'The 66-Day Reset',
  }) {
    return _db.transaction(() async {
      final current = await currentProgram();
      if (current != null) await reset(current.id);
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.rpgPrograms).insert(
            RpgProgramsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              title: Value(title),
              startDate: startDate,
            ),
          );
      return (await find(id))!;
    });
  }

  Future<RpgProgramRow?> find(String id) => (_db.select(_db.rpgPrograms)
        ..where((p) => p.id.equals(id) & p.deletedAt.isNull()))
      .getSingleOrNull();

  /// The program that is not archived (the newest if two devices each started
  /// one), or null.
  Future<RpgProgramRow?> currentProgram() async {
    final rows = await (_db.select(_db.rpgPrograms)
          ..where((p) => p.deletedAt.isNull() & p.archivedAt.isNull())
          ..orderBy([
            (p) => OrderingTerm.desc(p.hlc),
            (p) => OrderingTerm.asc(p.id),
          ]))
        .get();
    return rows.isEmpty ? null : rows.first;
  }

  /// Every program, newest start first (the history).
  Future<List<RpgProgramRow>> history() => (_db.select(_db.rpgPrograms)
        ..where((p) => p.deletedAt.isNull())
        ..orderBy([
          (p) => OrderingTerm.desc(p.startDate),
          (p) => OrderingTerm.asc(p.id),
        ]))
      .get();

  /// The checked days of [programId], by day.
  Future<List<RpgProgramDayRow>> daysOf(String programId) =>
      (_db.select(_db.rpgProgramDays)
            ..where((d) => d.programId.equals(programId) & d.deletedAt.isNull())
            ..orderBy([(d) => OrderingTerm.asc(d.day)]))
          .get();

  Future<ProgramView?> viewOf(String programId) async {
    final program = await find(programId);
    if (program == null) return null;
    return ProgramView(program: program, days: await daysOf(programId));
  }

  /// Checks in for [today] (idempotent: a second call the same day writes
  /// nothing). Returns the domain's outcome; the day row is written, and the
  /// XP paid, only for `recorded`.
  Future<CheckInResult> checkIn(
    String programId, {
    required LocalDate today,
    String? note,
  }) {
    return _db.transaction(() async {
      final view = await viewOf(programId);
      if (view == null) {
        throw StateError('Program $programId does not exist or is deleted.');
      }
      if (view.program.archivedAt != null) {
        throw StateError('Program $programId was reset; start a new one.');
      }
      final result = checkInDomain(view, today, note);
      final day = result.day;
      if (!result.recorded || day == null) return result;
      final id = programDayId(programId, day.day).toString();
      final existing = await (_db.select(_db.rpgProgramDays)
            ..where((d) => d.id.equals(id)))
          .getSingleOrNull();
      final stamp = _sync.stamp();
      if (existing == null) {
        await _db.into(_db.rpgProgramDays).insert(
              RpgProgramDaysCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                programId: programId,
                day: day.day,
                date: day.date,
                note: Value(day.note),
              ),
            );
      } else {
        await (_db.update(_db.rpgProgramDays)..where((d) => d.id.equals(id)))
            .write(
          RpgProgramDaysCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            date: Value(day.date),
            note: Value(day.note),
            deletedAt: const Value(null),
          ),
        );
      }
      await awarder?.programCheckedIn(programId, day.day);
      return result;
    });
  }

  /// The domain rule, over the stored days.
  static CheckInResult checkInDomain(
    ProgramView view,
    LocalDate today,
    String? note,
  ) =>
      domain.checkIn(
        view.plan,
        [
          for (final d in view.days)
            ProgramDay(day: d.day, date: d.date, note: d.note),
        ],
        today: today,
        note: note,
      );

  /// Edits the note of a checked day (null or blank clears it). Writes only
  /// when it differs. Returns false when the day is not checked in.
  Future<bool> setNote(String programId, int day, String? note) {
    return _db.transaction(() async {
      final id = programDayId(programId, day).toString();
      final row = await (_db.select(_db.rpgProgramDays)
            ..where((d) => d.id.equals(id) & d.deletedAt.isNull()))
          .getSingleOrNull();
      if (row == null) return false;
      final trimmed = note?.trim();
      final next = trimmed == null || trimmed.isEmpty ? null : trimmed;
      if (next == row.note) return true;
      final stamp = _sync.stamp();
      await (_db.update(_db.rpgProgramDays)..where((d) => d.id.equals(id)))
          .write(
        RpgProgramDaysCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          note: Value(next),
        ),
      );
      return true;
    });
  }

  /// Resets (archives) the program: it and its days stay as history. Returns
  /// false when it was already archived.
  Future<bool> reset(String programId) {
    return _db.transaction(() async {
      final p = await find(programId);
      if (p == null || p.archivedAt != null) return false;
      final stamp = _sync.stamp();
      await (_db.update(_db.rpgPrograms)..where((r) => r.id.equals(programId)))
          .write(
        RpgProgramsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          archivedAt: Value(_sync.nowMillis),
        ),
      );
      return true;
    });
  }

  /// Deletes a program and its days (a tombstone of the subtree).
  Future<SubtreeCounts> delete(String programId) =>
      _tombstones.softDelete('rpg_programs', programId);

  Future<SubtreeCounts> restore(String programId,
          {required String expectedHlc}) =>
      _tombstones.restore('rpg_programs', programId, expectedHlc: expectedHlc);
}
