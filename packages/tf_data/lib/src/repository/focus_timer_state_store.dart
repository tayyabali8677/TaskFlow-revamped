/// The persisted focus timer (P3-T03).
///
/// 01 S-46: a timer that loses its state is a critical failure; 03 section
/// 7.2: it must survive process death. So the timer is never only in memory.
/// This store keeps the single row of `focus_timer_state` in step with the
/// domain `FocusTimer`, and does it in the same transaction that records the
/// finished phases a transition produced: either both land or neither does,
/// and a phase is never recorded without the state having moved past it.
///
/// Remaining time is always derived from the absolute `phase_ends_at`, so a
/// restart (or a launch an hour later) computes the right answer from what is
/// stored, not from ticks that were lost.
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../backup/preference_store.dart';
import '../database.dart';
import 'focus_session_repository.dart';

/// Reads, writes and recovers the one persisted timer of this install.
final class FocusTimerStateStore {
  FocusTimerStateStore(
    this._db,
    this._sessions, {
    LocalDate Function(int epochMs) dateOf = deviceLocalDateOf,
  }) : _dateOf = dateOf;

  final TaskFlowDatabase _db;
  final FocusSessionRepository _sessions;
  final LocalDate Function(int epochMs) _dateOf;

  /// The primary key of the one row.
  static const String rowId = 'singleton';

  /// The stored timer, or an idle one when there is none or it is unreadable.
  /// Never throws for bad content: a corrupt row must not stop the app from
  /// starting.
  Future<FocusTimer> read() async {
    final row = await (_db.select(_db.focusTimerStates)
          ..where((s) => s.id.equals(rowId)))
        .getSingleOrNull();
    if (row == null) return FocusTimer.idle(dateOf: _dateOf);
    Object? settings;
    try {
      settings = jsonDecode(row.settingsJson);
    } on FormatException {
      settings = null;
    }
    return FocusTimer.fromJson(
      {
        'status': row.status,
        'phase': row.phase,
        'task_id': row.taskId,
        'task_title': row.taskTitle,
        'phase_started_at': row.phaseStartedAt,
        'phase_ends_at': row.phaseEndsAt,
        'phase_planned_ms': row.phasePlannedMs,
        'paused_remaining_ms': row.pausedRemainingMs,
        'cycle_index': row.cycleIndex,
        'last_seen_at': row.lastSeenAt,
        'settings': settings,
      },
      dateOf: _dateOf,
    );
  }

  Future<void> _write(FocusTimer timer) async {
    final j = timer.toJson();
    await _db.into(_db.focusTimerStates).insertOnConflictUpdate(
          FocusTimerStatesCompanion.insert(
            id: rowId,
            status: j['status']! as String,
            phase: j['phase']! as String,
            taskId: Value(j['task_id'] as String?),
            taskTitle: Value(j['task_title'] as String?),
            phaseStartedAt: j['phase_started_at']! as int,
            phaseEndsAt: j['phase_ends_at']! as int,
            phasePlannedMs: j['phase_planned_ms']! as int,
            pausedRemainingMs: j['paused_remaining_ms']! as int,
            cycleIndex: j['cycle_index']! as int,
            lastSeenAt: j['last_seen_at']! as int,
            settingsJson: jsonEncode(j['settings']),
          ),
        );
  }

  /// Saves the timer of [step] and records the phases it ended, atomically.
  /// Returns the session rows (already-recorded phases come back as stored).
  Future<List<FocusSessionRow>> commit(FocusStep step) {
    return _db.transaction(() async {
      final rows = await _sessions.appendAll(step.records);
      await _write(step.timer);
      return rows;
    });
  }

  /// Runs one transition against the stored timer and persists the result in
  /// the same transaction: read, apply [op], record, save. If [op] throws (a
  /// second start without `replace`, say) nothing changes.
  Future<FocusStep> transition(FocusStep Function(FocusTimer timer) op) {
    return _db.transaction(() async {
      final step = op(await read());
      await commit(step);
      return step;
    });
  }

  /// Brings the stored timer up to [nowMs] after a launch.
  ///
  /// Every phase that ended while the app was away is recorded (once: ids are
  /// deterministic, so recovering again, or after a crash between recording
  /// and saving, adds nothing), the timer lands in the phase that is running
  /// now (or in overrun, with auto-advance off), and the result says what
  /// happened so the UI can show "recovered". All of it is one transaction.
  Future<FocusRestore> recover(int nowMs) {
    return _db.transaction(() async {
      final first = FocusTimer.restore(await read(), nowMs);
      var timer = first.timer;
      final events = [...first.events];
      var completed = first.phasesCompleted;
      await _sessions.appendAll(first.records);
      await _write(timer);

      var more = first.hasMore;
      while (more) {
        final step = timer.tick(nowMs);
        timer = step.timer;
        events.addAll(step.events);
        completed += step.events
            .whereType<FocusPhaseEnded>()
            .where((e) => e.reason == FocusEndReason.completed)
            .length;
        await _sessions.appendAll(step.records);
        await _write(timer);
        more = step.hasMore;
      }
      return FocusRestore(
        timer: timer,
        events: List.unmodifiable(events),
        recovered: first.recovered,
        phasesCompleted: completed,
        awayMs: first.awayMs,
        hasMore: false,
      );
    });
  }

  /// Forgets the stored timer (it reads as idle afterwards).
  Future<void> clear() =>
      (_db.delete(_db.focusTimerStates)..where((s) => s.id.equals(rowId))).go();
}

/// Focus presets and the daily goal, kept in the per-install preferences
/// (`device_preferences`): they follow the person's habits on this device, not
/// the data, and never replicate.
final class FocusSettingsStore {
  FocusSettingsStore(this._prefs);

  final PreferenceStore _prefs;

  static const String settingsKey = 'focus.settings';
  static const String goalKey = 'focus.daily_goal_minutes';

  /// The old app's default: 120 minutes a day.
  static const int defaultGoalMinutes = 120;

  /// The saved durations and cycle rules; Classic 25/5/15 when none are saved
  /// or the saved value is unreadable.
  Future<FocusSettings> load() async {
    final raw = await _prefs.get(settingsKey);
    if (raw == null) return FocusSettings.classic;
    try {
      return FocusSettings.fromJson(jsonDecode(raw));
    } on FormatException {
      return FocusSettings.classic;
    }
  }

  Future<void> save(FocusSettings settings) =>
      _prefs.set(settingsKey, jsonEncode(settings.toJson()));

  Future<int> dailyGoalMinutes() async {
    final n = int.tryParse(await _prefs.get(goalKey) ?? '');
    return n != null && n > 0 ? n : defaultGoalMinutes;
  }

  Future<void> setDailyGoalMinutes(int minutes) async {
    if (minutes <= 0) {
      throw ArgumentError.value(minutes, 'minutes', 'must be positive');
    }
    await _prefs.set(goalKey, '$minutes');
  }
}
