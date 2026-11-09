/// Habits, their completions, skips and challenges (P4-T01).
///
/// Same pattern as `AreaRepository`: every write is stamped by [SyncContext]
/// inside this file, every read filters tombstones, and a delete is a soft
/// delete through `TombstoneService`, which walks the habit's subtree
/// (completions, skips, challenges) in one transaction.
///
/// **Streaks are never stored.** Callers derive them from [completionsBetween]
/// and [skipsBetween] with `StreakCalculator` / `HabitHistory`.
///
/// Completions and skips are naturally keyed by (habit, date): their id is
/// `habitCompletionId` / `habitSkipId`, so two devices that log the same day
/// offline write the same row and merge. Un-completing tombstones that row and
/// completing again REVIVES it (same id, new clock), so a re-toggle never meets
/// the unique index and a toggle on one device against a toggle on the other is
/// an ordinary last-writer-wins on `deleted_at`.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'listener_guard.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// A habit as the Today list needs it.
final class HabitToday {
  const HabitToday({
    required this.habit,
    required this.scheduledToday,
    required this.completedToday,
    required this.skippedToday,
    required this.stackAfterHabitId,
  });

  final HabitRow habit;

  /// Whether today is one of the habit's scheduled weekdays.
  final bool scheduledToday;
  final bool completedToday;
  final bool skippedToday;

  /// The habit this one follows, or null when it follows none OR the habit it
  /// pointed at has been deleted (a stack to a deleted habit reads as no
  /// stack; nothing is written when the target is deleted).
  final String? stackAfterHabitId;
}

/// Reads and writes `habits`, `habit_completions`, `habit_skips` and
/// `habit_challenges`.
final class HabitRepository {
  HabitRepository(
    this._db,
    this._sync,
    this._tombstones, {
    this.progress,
    ListenerGuard? guard,
  }) : _guard = guard ?? ListenerGuard(_db);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  /// Told about every new tick and every tick taken back, inside the write,
  /// through [_guard] (a failing award never undoes the tick).
  final ProgressListener? progress;
  final ListenerGuard _guard;

  static final RegExp _time = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');
  static final RegExp _days = RegExp(r'^[1-7]+$');

  static const _challengeStatuses = {
    'active',
    'completed',
    'failed',
    'abandoned',
  };

  // ── habits ──────────────────────────────────────────────────────────────

  /// Creates a habit. [scheduleDays] is the sorted ISO weekday digits
  /// (`1234567` daily, `135` Monday, Wednesday, Friday).
  Future<HabitRow> create({
    required String name,
    required LocalDate startDate,
    String scheduleDays = '1234567',
    String? colour,
    String? icon,
    String? description,
    int shieldsAvailable = 0,
    String? reminderTime,
    String? stackAfterHabitId,
    int? position,
  }) async {
    _checkName(name);
    _checkDays(scheduleDays);
    _checkTime(reminderTime);
    if (shieldsAvailable < 0) {
      throw ArgumentError.value(shieldsAvailable, 'shieldsAvailable', '< 0');
    }
    return _db.transaction(() async {
      if (stackAfterHabitId != null) {
        await _checkStack(null, stackAfterHabitId);
      }
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.habits).insert(
            HabitsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              name: name,
              scheduleDays: scheduleDays,
              startDate: startDate,
              colour: Value(colour),
              icon: Value(icon),
              description: Value(description),
              shieldsAvailable: Value(shieldsAvailable),
              reminderTime: Value(reminderTime),
              stackAfterHabitId: Value(stackAfterHabitId),
              position: Value(position ?? await _nextPosition()),
            ),
          );
      return (await find(id))!;
    });
  }

  Future<int> _nextPosition() async {
    final row = await _db.customSelect(
      'SELECT COALESCE(MAX(position), -1) + 1 AS p FROM habits '
      'WHERE deleted_at IS NULL',
      readsFrom: {_db.habits},
    ).getSingle();
    return row.read<int>('p');
  }

  /// The live habit, archived or not.
  Future<HabitRow?> find(String id) => (_db.select(_db.habits)
        ..where((h) => h.id.equals(id) & h.deletedAt.isNull()))
      .getSingleOrNull();

  /// Live habits by position; archived ones only with [includeArchived].
  Future<List<HabitRow>> list({bool includeArchived = false}) {
    final query = _db.select(_db.habits)
      ..where((h) =>
          h.deletedAt.isNull() &
          (includeArchived ? const Constant(true) : h.archived.equals(false)))
      ..orderBy([
        (h) => OrderingTerm.asc(h.position),
        (h) => OrderingTerm.asc(h.name),
        (h) => OrderingTerm.asc(h.id),
      ]);
    return query.get();
  }

  Stream<List<HabitRow>> watchAll({bool includeArchived = false}) {
    final query = _db.select(_db.habits)
      ..where((h) =>
          h.deletedAt.isNull() &
          (includeArchived ? const Constant(true) : h.archived.equals(false)))
      ..orderBy([
        (h) => OrderingTerm.asc(h.position),
        (h) => OrderingTerm.asc(h.name),
        (h) => OrderingTerm.asc(h.id),
      ]);
    return query.watch();
  }

  /// Edits the given fields. A change that alters nothing is not stamped.
  Future<HabitRow> update(
    String id, {
    Value<String> name = const Value.absent(),
    Value<String?> colour = const Value.absent(),
    Value<String?> icon = const Value.absent(),
    Value<String?> description = const Value.absent(),
    Value<String> scheduleDays = const Value.absent(),
    Value<LocalDate> startDate = const Value.absent(),
    Value<int> shieldsAvailable = const Value.absent(),
    Value<String?> reminderTime = const Value.absent(),
    Value<String?> stackAfterHabitId = const Value.absent(),
  }) async {
    if (name.present) _checkName(name.value);
    if (scheduleDays.present) _checkDays(scheduleDays.value);
    if (reminderTime.present) _checkTime(reminderTime.value);
    if (shieldsAvailable.present && shieldsAvailable.value < 0) {
      throw ArgumentError.value(shieldsAvailable.value, 'shieldsAvailable');
    }
    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Habit $id does not exist or is deleted.');
      }
      if (stackAfterHabitId.present && stackAfterHabitId.value != null) {
        await _checkStack(id, stackAfterHabitId.value!);
      }
      final changed = (name.present && name.value != existing.name) ||
          (colour.present && colour.value != existing.colour) ||
          (icon.present && icon.value != existing.icon) ||
          (description.present && description.value != existing.description) ||
          (scheduleDays.present &&
              scheduleDays.value != existing.scheduleDays) ||
          (startDate.present && startDate.value != existing.startDate) ||
          (shieldsAvailable.present &&
              shieldsAvailable.value != existing.shieldsAvailable) ||
          (reminderTime.present &&
              reminderTime.value != existing.reminderTime) ||
          (stackAfterHabitId.present &&
              stackAfterHabitId.value != existing.stackAfterHabitId);
      if (!changed) return existing;
      final stamp = _sync.stamp();
      await (_db.update(_db.habits)..where((h) => h.id.equals(id))).write(
        HabitsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          name: name,
          colour: colour,
          icon: icon,
          description: description,
          scheduleDays: scheduleDays,
          startDate: startDate,
          shieldsAvailable: shieldsAvailable,
          reminderTime: reminderTime,
          stackAfterHabitId: stackAfterHabitId,
        ),
      );
      return (await find(id))!;
    });
  }

  /// Hides the habit from the Today list. History is kept.
  Future<HabitRow> archive(String id) => _setArchived(id, true);

  Future<HabitRow> unarchive(String id) => _setArchived(id, false);

  Future<HabitRow> _setArchived(String id, bool archived) async {
    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Habit $id does not exist or is deleted.');
      }
      if (existing.archived == archived) return existing;
      final stamp = _sync.stamp();
      await (_db.update(_db.habits)..where((h) => h.id.equals(id))).write(
        HabitsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          archived: Value(archived),
        ),
      );
      return (await find(id))!;
    });
  }

  /// Gives the habits in [orderedIds] the positions 0..n-1 in that order, in
  /// one transaction with one clock reading. Habits already at their position
  /// are not rewritten; habits not listed keep theirs. Throws [ArgumentError]
  /// on a duplicate or a non-live id.
  Future<void> reorder(List<String> orderedIds) async {
    if (orderedIds.toSet().length != orderedIds.length) {
      throw ArgumentError.value(orderedIds, 'orderedIds', 'has duplicates');
    }
    return _db.transaction(() async {
      final rows = await (_db.select(_db.habits)
            ..where((h) => h.id.isIn(orderedIds) & h.deletedAt.isNull()))
          .get();
      final byId = {for (final r in rows) r.id: r};
      final missing = orderedIds.where((id) => !byId.containsKey(id)).toList();
      if (missing.isNotEmpty) {
        throw ArgumentError.value(missing, 'orderedIds', 'are not live habits');
      }
      final stamp = _sync.stamp();
      for (var i = 0; i < orderedIds.length; i++) {
        if (byId[orderedIds[i]]!.position == i) continue;
        await (_db.update(_db.habits)..where((h) => h.id.equals(orderedIds[i])))
            .write(
          HabitsCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            position: Value(i),
          ),
        );
      }
    });
  }

  /// Makes [habitId] follow [afterId] ("habit stacking"), or follow nothing
  /// when [afterId] is null. Refused with [ArgumentError] if it would close a
  /// cycle (including following itself) or [afterId] is not a live habit.
  Future<HabitRow> setStack(String habitId, String? afterId) =>
      update(habitId, stackAfterHabitId: Value(afterId));

  Future<void> _checkStack(String? habitId, String afterId) async {
    if (habitId != null && habitId == afterId) {
      throw ArgumentError.value(afterId, 'stackAfterHabitId', 'is itself');
    }
    if (await find(afterId) == null) {
      throw ArgumentError.value(
          afterId, 'stackAfterHabitId', 'is not a live habit');
    }
    if (habitId == null) return; // a new habit cannot be part of a cycle
    final rows = await _db.customSelect(
      'SELECT h.id AS id, h.stack_after_habit_id AS after FROM habits h '
      'JOIN habits a ON a.id = h.stack_after_habit_id AND a.deleted_at IS NULL '
      'WHERE h.deleted_at IS NULL',
      readsFrom: {_db.habits},
    ).get();
    final afterOf = {
      for (final r in rows) r.read<String>('id'): r.read<String>('after'),
    };
    if (wouldCreateStackCycle(afterOf, habitId: habitId, afterId: afterId)) {
      throw ArgumentError.value(
          afterId, 'stackAfterHabitId', 'would close a stacking cycle');
    }
  }

  /// What a delete would tombstone, for the confirm dialog.
  Future<SubtreeCounts> deleteCounts(String id) =>
      _tombstones.subtreeCounts('habits', id);

  /// Soft-deletes the habit with its completions, skips and challenges, in one
  /// transaction. Habits stacked after it are left untouched (they read as
  /// following nothing while it is deleted), so the delete writes nothing
  /// else and its undo has nothing else to put back.
  Future<SubtreeCounts> delete(String id) =>
      _tombstones.softDelete('habits', id);

  /// Undoes [delete]. [expectedHlc] is `SubtreeCounts.deleteHlc`; refused with
  /// `RestoreRefused` if the habit changed since.
  Future<SubtreeCounts> restore(String id, {required String expectedHlc}) =>
      _tombstones.restore('habits', id, expectedHlc: expectedHlc);

  // ── completions ─────────────────────────────────────────────────────────

  /// Marks [habitId] done on [date]. Idempotent: if the day is already done
  /// nothing is written and the stored row comes back. A day that was
  /// un-completed is revived (same id, new clock). Completing a skipped day
  /// clears the skip, since a day is not both.
  ///
  /// Throws [StateError] if the habit does not exist or is deleted.
  Future<HabitCompletionRow> complete(String habitId, LocalDate date) {
    return _db.transaction(() async {
      await _requireLive(habitId);
      final id = habitCompletionId(habitId, date).toString();
      final existing = await _completionAny(id);
      if (existing != null && existing.deletedAt == null) {
        // Still clear a skip a concurrent merge may have left beside it.
        await _clearSkip(habitId, date);
        return existing;
      }
      final stamp = _sync.stamp();
      if (existing == null) {
        await _db.into(_db.habitCompletions).insert(
              HabitCompletionsCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                habitId: habitId,
                date: date,
                recordedAt: _sync.nowMillis,
              ),
            );
      } else {
        await (_db.update(_db.habitCompletions)..where((c) => c.id.equals(id)))
            .write(
          HabitCompletionsCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            deletedAt: const Value(null),
            recordedAt: Value(_sync.nowMillis),
          ),
        );
      }
      await _clearSkip(habitId, date);
      final p = progress;
      if (p != null) {
        await _guard.run(
          'ProgressListener.onHabitCompleted',
          () => p.onHabitCompleted(habitId, date),
        );
      }
      return (await _completionAny(id))!;
    });
  }

  /// Takes the completion of [date] back (a tombstone). Returns whether there
  /// was one to take back.
  Future<bool> uncomplete(String habitId, LocalDate date) {
    return _db.transaction(() async {
      final id = habitCompletionId(habitId, date).toString();
      final existing = await _completionAny(id);
      if (existing == null || existing.deletedAt != null) return false;
      await _tombstones.softDelete('habit_completions', id);
      final p = progress;
      if (p != null) {
        await _guard.run(
          'ProgressListener.onHabitUncompleted',
          () => p.onHabitUncompleted(habitId, date),
        );
      }
      return true;
    });
  }

  Future<HabitCompletionRow?> _completionAny(String id) =>
      (_db.select(_db.habitCompletions)..where((c) => c.id.equals(id)))
          .getSingleOrNull();

  /// Live completions of [habitId] in [from]..[to] (inclusive), oldest first.
  Future<List<HabitCompletionRow>> completionsBetween(
    String habitId,
    LocalDate from,
    LocalDate to,
  ) {
    final query = _db.select(_db.habitCompletions)
      ..where((c) =>
          c.habitId.equals(habitId) &
          c.deletedAt.isNull() &
          c.date.isBiggerOrEqual(Variable<String>(from.toString())) &
          c.date.isSmallerOrEqual(Variable<String>(to.toString())))
      ..orderBy([(c) => OrderingTerm.asc(c.date)]);
    return query.get();
  }

  /// [completionsBetween] as a live stream.
  Stream<List<HabitCompletionRow>> watchCompletionsBetween(
    String habitId,
    LocalDate from,
    LocalDate to,
  ) {
    final query = _db.select(_db.habitCompletions)
      ..where((c) =>
          c.habitId.equals(habitId) &
          c.deletedAt.isNull() &
          c.date.isBiggerOrEqual(Variable<String>(from.toString())) &
          c.date.isSmallerOrEqual(Variable<String>(to.toString())))
      ..orderBy([(c) => OrderingTerm.asc(c.date)]);
    return query.watch();
  }

  // ── skips ───────────────────────────────────────────────────────────────

  /// Skips [date] on purpose, with an optional [reason] (a skip is neither
  /// credit nor penalty in a streak). Idempotent; skipping again with another
  /// reason edits the reason. A tombstoned skip is revived.
  ///
  /// Throws [StateError] if the habit is not live or the day is already done.
  Future<HabitSkipRow> skip(String habitId, LocalDate date, {String? reason}) {
    return _db.transaction(() async {
      await _requireLive(habitId);
      final done = await _completionAny(
        habitCompletionId(habitId, date).toString(),
      );
      if (done != null && done.deletedAt == null) {
        throw StateError('$habitId is already done on $date; undo that first.');
      }
      final id = habitSkipId(habitId, date).toString();
      final existing = await _skipAny(id);
      if (existing != null &&
          existing.deletedAt == null &&
          existing.reason == reason) {
        return existing;
      }
      final stamp = _sync.stamp();
      if (existing == null) {
        await _db.into(_db.habitSkips).insert(
              HabitSkipsCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                habitId: habitId,
                date: date,
                reason: Value(reason),
              ),
            );
      } else {
        await (_db.update(_db.habitSkips)..where((s) => s.id.equals(id))).write(
          HabitSkipsCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            deletedAt: const Value(null),
            reason: Value(reason),
          ),
        );
      }
      return (await _skipAny(id))!;
    });
  }

  /// Takes a skip back. Returns whether there was one.
  Future<bool> unskip(String habitId, LocalDate date) =>
      _db.transaction(() => _clearSkip(habitId, date));

  Future<bool> _clearSkip(String habitId, LocalDate date) async {
    final id = habitSkipId(habitId, date).toString();
    final existing = await _skipAny(id);
    if (existing == null || existing.deletedAt != null) return false;
    await _tombstones.softDelete('habit_skips', id);
    return true;
  }

  Future<HabitSkipRow?> _skipAny(String id) =>
      (_db.select(_db.habitSkips)..where((s) => s.id.equals(id)))
          .getSingleOrNull();

  /// Live skips of [habitId] in [from]..[to] (inclusive), oldest first.
  Future<List<HabitSkipRow>> skipsBetween(
    String habitId,
    LocalDate from,
    LocalDate to,
  ) {
    final query = _db.select(_db.habitSkips)
      ..where((s) =>
          s.habitId.equals(habitId) &
          s.deletedAt.isNull() &
          s.date.isBiggerOrEqual(Variable<String>(from.toString())) &
          s.date.isSmallerOrEqual(Variable<String>(to.toString())))
      ..orderBy([(s) => OrderingTerm.asc(s.date)]);
    return query.get();
  }

  // ── today ───────────────────────────────────────────────────────────────

  /// The non-archived live habits for [today], in order, each with today's
  /// state. Archived habits are not listed (their history is kept).
  Future<List<HabitToday>> listWithToday(LocalDate today) async {
    final habits = await list();
    final done = {
      for (final c
          in await _datesOn(_db.habitCompletions.actualTableName, today))
        c,
    };
    final skipped = {
      for (final c in await _datesOn(_db.habitSkips.actualTableName, today)) c,
    };
    final liveIds = {for (final h in await list(includeArchived: true)) h.id};
    return [
      for (final h in habits)
        HabitToday(
          habit: h,
          scheduledToday: _scheduledOn(h, today),
          completedToday: done.contains(h.id),
          skippedToday: skipped.contains(h.id),
          stackAfterHabitId: liveIds.contains(h.stackAfterHabitId)
              ? h.stackAfterHabitId
              : null,
        ),
    ];
  }

  Future<List<String>> _datesOn(String table, LocalDate day) async {
    final rows = await _db.customSelect(
      'SELECT habit_id FROM $table WHERE date = ? AND deleted_at IS NULL',
      variables: [Variable<String>(day.toString())],
      readsFrom: {
        _db.allTables.firstWhere((t) => t.actualTableName == table),
      },
    ).get();
    return [for (final r in rows) r.read<String>('habit_id')];
  }

  /// [listWithToday] as a live stream.
  Stream<List<HabitToday>> watchWithToday(LocalDate today) {
    return _db
        .customSelect(
          'SELECT 1 AS watch_habits_today',
          readsFrom: {_db.habits, _db.habitCompletions, _db.habitSkips},
        )
        .watch()
        .asyncMap((_) => listWithToday(today));
  }

  /// The domain schedule of [habit].
  static HabitSchedule scheduleOf(HabitRow habit) =>
      habit.scheduleDays == '1234567'
          ? const HabitSchedule.daily()
          : HabitSchedule.onWeekdays({
              for (final c in habit.scheduleDays.split('')) int.parse(c),
            });

  static bool _scheduledOn(HabitRow habit, LocalDate day) =>
      scheduleOf(habit).isScheduledOn(day);

  // ── challenges ──────────────────────────────────────────────────────────

  Future<HabitChallengeRow> createChallenge({
    required String habitId,
    required String title,
    required int targetDays,
    required LocalDate startDate,
    required LocalDate endDate,
  }) {
    _checkName(title);
    if (targetDays < 1) {
      throw ArgumentError.value(targetDays, 'targetDays', 'must be >= 1');
    }
    if (endDate < startDate) {
      throw ArgumentError.value(endDate, 'endDate', 'before startDate');
    }
    return _db.transaction(() async {
      await _requireLive(habitId);
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.habitChallenges).insert(
            HabitChallengesCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              habitId: habitId,
              title: title,
              targetDays: targetDays,
              startDate: startDate,
              endDate: endDate,
            ),
          );
      return (await findChallenge(id))!;
    });
  }

  Future<HabitChallengeRow?> findChallenge(String id) =>
      (_db.select(_db.habitChallenges)
            ..where((c) => c.id.equals(id) & c.deletedAt.isNull()))
          .getSingleOrNull();

  /// Live challenges of [habitId], newest start first.
  Future<List<HabitChallengeRow>> challengesOf(String habitId) {
    final query = _db.select(_db.habitChallenges)
      ..where((c) => c.habitId.equals(habitId) & c.deletedAt.isNull())
      ..orderBy([
        (c) => OrderingTerm.desc(c.startDate),
        (c) => OrderingTerm.asc(c.id),
      ]);
    return query.get();
  }

  Future<HabitChallengeRow> updateChallenge(
    String id, {
    Value<String> title = const Value.absent(),
    Value<int> targetDays = const Value.absent(),
    Value<LocalDate> startDate = const Value.absent(),
    Value<LocalDate> endDate = const Value.absent(),
    Value<String> status = const Value.absent(),
  }) {
    if (title.present) _checkName(title.value);
    if (targetDays.present && targetDays.value < 1) {
      throw ArgumentError.value(targetDays.value, 'targetDays', '< 1');
    }
    if (status.present && !_challengeStatuses.contains(status.value)) {
      throw ArgumentError.value(status.value, 'status', 'unknown');
    }
    return _db.transaction(() async {
      final existing = await findChallenge(id);
      if (existing == null) {
        throw StateError('Challenge $id does not exist or is deleted.');
      }
      final start = startDate.present ? startDate.value : existing.startDate;
      final end = endDate.present ? endDate.value : existing.endDate;
      if (end < start) {
        throw ArgumentError.value(end, 'endDate', 'before startDate');
      }
      final changed = (title.present && title.value != existing.title) ||
          (targetDays.present && targetDays.value != existing.targetDays) ||
          start != existing.startDate ||
          end != existing.endDate ||
          (status.present && status.value != existing.status);
      if (!changed) return existing;
      final stamp = _sync.stamp();
      await (_db.update(_db.habitChallenges)..where((c) => c.id.equals(id)))
          .write(
        HabitChallengesCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          title: title,
          targetDays: targetDays,
          startDate: startDate,
          endDate: endDate,
          status: status,
        ),
      );
      return (await findChallenge(id))!;
    });
  }

  /// Records the user's decision to stop a challenge.
  Future<HabitChallengeRow> abandonChallenge(String id) =>
      updateChallenge(id, status: const Value('abandoned'));

  Future<SubtreeCounts> deleteChallenge(String id) =>
      _tombstones.softDelete('habit_challenges', id);

  Future<SubtreeCounts> restoreChallenge(
    String id, {
    required String expectedHlc,
  }) =>
      _tombstones.restore('habit_challenges', id, expectedHlc: expectedHlc);

  // ── shared ──────────────────────────────────────────────────────────────

  Future<void> _requireLive(String habitId) async {
    if (await find(habitId) == null) {
      throw StateError('Habit $habitId does not exist or is deleted.');
    }
  }

  static void _checkName(String name) {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'cannot be blank');
    }
  }

  static void _checkDays(String days) {
    final sorted = (days.split('').toSet().toList()..sort()).join();
    if (!_days.hasMatch(days) || sorted != days) {
      throw ArgumentError.value(
        days,
        'scheduleDays',
        'must be sorted ISO weekday digits 1-7 without repeats',
      );
    }
  }

  static void _checkTime(String? time) {
    if (time != null && !_time.hasMatch(time)) {
      throw ArgumentError.value(time, 'reminderTime', 'must be HH:mm');
    }
  }
}
