/// The focus (pomodoro) timer as an immutable state machine.
///
/// Spec 01 S-46 calls a timer that loses its state a critical failure, so the
/// design rule here is that **no operation depends on how long the process
/// has been alive**:
///
///  * Time is passed in as `nowMs` (epoch milliseconds). Nothing reads a
///    clock, so every behaviour is testable with a fake one.
///  * The remaining time of a running phase is always `phaseEndsAtMs - now`.
///    It is never counted down by ticks, so a missed tick, a suspended laptop
///    or a killed process cannot drift it.
///  * The whole state serialises to a small map ([FocusTimer.toJson]) and
///    [FocusTimer.restore] fast-forwards it through whatever elapsed while
///    the app was away, reporting what happened.
///  * Every operation first settles the phases that ended since the last
///    call, so a late `pause` or `stop` can never lose a completed phase.
///
/// ### Midnight
///
/// A session counts for the date it **started** (decision D11). Records carry
/// that date as [FocusRecord.localDate], resolved through the timer's
/// `dateOf` function (the device's local date by default).
///
/// ### Clock regression
///
/// If the wall clock moves backwards (a manual change, a DST fall-back
/// applied to a naive clock), a running phase is rebased so that the time
/// that was left stays the time that is left. A phase is never extended by a
/// clock going back.
library;

import '../value_objects/local_date.dart';

/// What the timer is counting.
enum FocusPhase {
  work('work'),
  shortBreak('short_break'),
  longBreak('long_break');

  const FocusPhase(this.dbValue);

  final String dbValue;

  bool get isBreak => this != work;

  static FocusPhase? tryFromDb(Object? value) {
    for (final p in values) {
      if (p.dbValue == value) return p;
    }
    return null;
  }
}

/// Where the timer is in its life.
enum FocusStatus {
  idle('idle'),
  running('running'),
  paused('paused'),

  /// A phase ended and auto-advance is off: the timer waits at zero for the
  /// person to start the next phase. [FocusTimer.overrunMs] says for how
  /// long.
  overrun('overrun');

  const FocusStatus(this.dbValue);

  final String dbValue;

  static FocusStatus? tryFromDb(Object? value) {
    for (final s in values) {
      if (s.dbValue == value) return s;
    }
    return null;
  }
}

/// Durations and cycle rules. Ported from the old app: Classic 25/5/15, a
/// long break after every fourth work session.
final class FocusSettings {
  const FocusSettings({
    this.workMinutes = 25,
    this.shortBreakMinutes = 5,
    this.longBreakMinutes = 15,
    this.longBreakEvery = 4,
    this.autoAdvance = true,
  })  : assert(workMinutes >= 1),
        assert(shortBreakMinutes >= 1),
        assert(longBreakMinutes >= 1),
        assert(longBreakEvery >= 1);

  static const FocusSettings classic = FocusSettings();
  static const FocusSettings short = FocusSettings(
    workMinutes: 15,
    shortBreakMinutes: 3,
    longBreakMinutes: 10,
  );
  static const FocusSettings deep = FocusSettings(
    workMinutes: 45,
    shortBreakMinutes: 10,
    longBreakMinutes: 20,
  );
  static const FocusSettings ninety = FocusSettings(
    workMinutes: 90,
    shortBreakMinutes: 20,
    longBreakMinutes: 30,
  );

  final int workMinutes;
  final int shortBreakMinutes;
  final int longBreakMinutes;

  /// A long break follows every Nth completed work session.
  final int longBreakEvery;

  /// Start the next phase on its own when one ends. When false the timer
  /// enters [FocusStatus.overrun] and waits.
  final bool autoAdvance;

  int minutesFor(FocusPhase phase) => switch (phase) {
        FocusPhase.work => workMinutes,
        FocusPhase.shortBreak => shortBreakMinutes,
        FocusPhase.longBreak => longBreakMinutes,
      };

  int durationMsFor(FocusPhase phase) => minutesFor(phase) * 60000;

  FocusSettings copyWith({
    int? workMinutes,
    int? shortBreakMinutes,
    int? longBreakMinutes,
    int? longBreakEvery,
    bool? autoAdvance,
  }) =>
      FocusSettings(
        workMinutes: workMinutes ?? this.workMinutes,
        shortBreakMinutes: shortBreakMinutes ?? this.shortBreakMinutes,
        longBreakMinutes: longBreakMinutes ?? this.longBreakMinutes,
        longBreakEvery: longBreakEvery ?? this.longBreakEvery,
        autoAdvance: autoAdvance ?? this.autoAdvance,
      );

  Map<String, Object?> toJson() => {
        'work_minutes': workMinutes,
        'short_break_minutes': shortBreakMinutes,
        'long_break_minutes': longBreakMinutes,
        'long_break_every': longBreakEvery,
        'auto_advance': autoAdvance,
      };

  /// Reads settings, clamping anything missing or nonsensical to a usable
  /// value rather than failing: a corrupt row must not brick the timer.
  factory FocusSettings.fromJson(Object? json) {
    if (json is! Map) return classic;
    int minutes(String key, int fallback) {
      final v = json[key];
      return v is int && v >= 1 && v <= 24 * 60 ? v : fallback;
    }

    final every = json['long_break_every'];
    final auto = json['auto_advance'];
    return FocusSettings(
      workMinutes: minutes('work_minutes', 25),
      shortBreakMinutes: minutes('short_break_minutes', 5),
      longBreakMinutes: minutes('long_break_minutes', 15),
      longBreakEvery: every is int && every >= 1 && every <= 100 ? every : 4,
      autoAdvance: auto is bool ? auto : true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FocusSettings &&
      other.workMinutes == workMinutes &&
      other.shortBreakMinutes == shortBreakMinutes &&
      other.longBreakMinutes == longBreakMinutes &&
      other.longBreakEvery == longBreakEvery &&
      other.autoAdvance == autoAdvance;

  @override
  int get hashCode => Object.hash(
        workMinutes,
        shortBreakMinutes,
        longBreakMinutes,
        longBreakEvery,
        autoAdvance,
      );
}

/// Why a phase ended.
enum FocusEndReason {
  /// It ran to its end.
  completed,

  /// The person skipped ahead.
  skipped,

  /// The person stopped the timer, or replaced the session.
  stopped,
}

/// One phase, finished: the row the app writes to `focus_sessions`.
final class FocusRecord {
  const FocusRecord({
    required this.id,
    required this.kind,
    required this.taskId,
    required this.taskTitle,
    required this.startedAtMs,
    required this.endedAtMs,
    required this.plannedSeconds,
    required this.actualSeconds,
    required this.completed,
    required this.localDate,
  });

  /// Deterministic: `startedAt|taskId|kind`. Replaying the same restore any
  /// number of times yields the same ids, so inserting by id is idempotent.
  final String id;
  final FocusPhase kind;
  final String? taskId;
  final String? taskTitle;
  final int startedAtMs;
  final int endedAtMs;
  final int plannedSeconds;
  final int actualSeconds;

  /// True only when the phase ran to its end.
  final bool completed;

  /// The date the phase **started** on (decision D11).
  final LocalDate localDate;

  static String idFor(int startedAtMs, String? taskId, FocusPhase kind) =>
      '$startedAtMs|${taskId ?? ''}|${kind.dbValue}';

  @override
  bool operator ==(Object other) =>
      other is FocusRecord &&
      other.id == id &&
      other.endedAtMs == endedAtMs &&
      other.plannedSeconds == plannedSeconds &&
      other.actualSeconds == actualSeconds &&
      other.completed == completed &&
      other.localDate == localDate &&
      other.taskTitle == taskTitle;

  @override
  int get hashCode =>
      Object.hash(id, endedAtMs, actualSeconds, completed, localDate);

  @override
  String toString() =>
      'FocusRecord($id ${completed ? 'done' : 'partial'} ${actualSeconds}s)';
}

/// Something that happened as a result of an operation.
sealed class FocusEvent {
  const FocusEvent();
}

/// A phase ended and should be recorded.
final class FocusPhaseEnded extends FocusEvent {
  const FocusPhaseEnded(this.record, this.reason);

  final FocusRecord record;
  final FocusEndReason reason;

  @override
  String toString() => 'FocusPhaseEnded($record, ${reason.name})';
}

/// A phase began. The app schedules a notification for [endsAtMs].
final class FocusPhaseStarted extends FocusEvent {
  const FocusPhaseStarted(this.phase, this.startedAtMs, this.endsAtMs);

  final FocusPhase phase;
  final int startedAtMs;
  final int endsAtMs;

  @override
  String toString() => 'FocusPhaseStarted(${phase.name} $startedAtMs)';
}

/// A phase ended with auto-advance off; the timer now waits.
final class FocusOverrunStarted extends FocusEvent {
  const FocusOverrunStarted(this.endedPhase, this.sinceMs);

  final FocusPhase endedPhase;
  final int sinceMs;

  @override
  String toString() => 'FocusOverrunStarted(${endedPhase.name} $sinceMs)';
}

/// A new timer plus the events that produced it.
final class FocusStep {
  const FocusStep(this.timer, this.events, {this.hasMore = false});

  final FocusTimer timer;
  final List<FocusEvent> events;

  /// True when settling stopped at [FocusTimer.maxPhasesPerSettle] with more
  /// elapsed phases still to process. Call `tick` again to continue.
  final bool hasMore;

  /// The records of every phase that ended, in order.
  List<FocusRecord> get records => [
        for (final e in events)
          if (e is FocusPhaseEnded) e.record,
      ];
}

/// The outcome of [FocusTimer.restore].
final class FocusRestore {
  const FocusRestore({
    required this.timer,
    required this.events,
    required this.recovered,
    required this.phasesCompleted,
    required this.awayMs,
    required this.hasMore,
  });

  final FocusTimer timer;
  final List<FocusEvent> events;

  /// True when the persisted state was an active session (running, paused or
  /// overrun): the app was restarted mid-session and the UI should say so.
  final bool recovered;

  /// Phases that ran to their end while the app was away.
  final int phasesCompleted;

  /// Wall time between the last time the timer saw a clock and now. Zero when
  /// idle or the clock went backwards.
  final int awayMs;

  /// More elapsed phases remain; call `tick` until this is false.
  final bool hasMore;

  List<FocusRecord> get records => [
        for (final e in events)
          if (e is FocusPhaseEnded) e.record,
      ];
}

/// The local date of an epoch-millisecond instant on this device.
LocalDate deviceLocalDateOf(int epochMs) {
  final t = DateTime.fromMillisecondsSinceEpoch(epochMs);
  return LocalDate(t.year, t.month, t.day);
}

/// Thrown by [FocusTimer.start] when a session is already active and
/// `replace` was not set.
final class FocusAlreadyActive implements Exception {
  const FocusAlreadyActive();

  @override
  String toString() => 'FocusAlreadyActive: a focus session is already active';
}

/// The focus timer. Immutable: every operation returns a [FocusStep] with a
/// new timer.
final class FocusTimer {
  const FocusTimer._({
    required this.settings,
    required this.status,
    required this.phase,
    required this.taskId,
    required this.taskTitle,
    required this.phaseStartedAtMs,
    required this.phaseEndsAtMs,
    required this.phasePlannedMs,
    required this.pausedRemainingMs,
    required this.cycleIndex,
    required this.lastSeenMs,
    required this.dateOf,
  });

  /// An idle timer.
  const FocusTimer.idle({
    this.settings = FocusSettings.classic,
    this.dateOf = deviceLocalDateOf,
  })  : status = FocusStatus.idle,
        phase = FocusPhase.work,
        taskId = null,
        taskTitle = null,
        phaseStartedAtMs = 0,
        phaseEndsAtMs = 0,
        phasePlannedMs = 0,
        pausedRemainingMs = 0,
        cycleIndex = 0,
        lastSeenMs = 0;

  /// Most phases one operation will settle. A guard against a timer left
  /// running for months; [FocusStep.hasMore] reports when it was hit.
  static const int maxPhasesPerSettle = 2000;

  final FocusSettings settings;
  final FocusStatus status;

  /// The running or paused phase; in overrun, the phase that just ended.
  final FocusPhase phase;
  final String? taskId;
  final String? taskTitle;
  final int phaseStartedAtMs;

  /// Absolute end of the running phase. Meaningful when running or overrun.
  final int phaseEndsAtMs;

  /// The length this phase was started with, frozen so a settings change
  /// does not rewrite a phase in flight.
  final int phasePlannedMs;
  final int pausedRemainingMs;

  /// Work sessions completed in the current set.
  final int cycleIndex;

  /// The latest `now` this timer was settled at; used to spot a clock that
  /// went backwards.
  final int lastSeenMs;

  /// Resolves an instant to its local date. Not persisted and not part of
  /// equality.
  final LocalDate Function(int epochMs) dateOf;

  bool get isIdle => status == FocusStatus.idle;
  bool get isActive => !isIdle;

  /// The phase that follows the current one.
  FocusPhase get nextPhase => _phaseAfter(phase, cycleIndex);

  /// Time left in the phase at [nowMs], never negative and never more than
  /// the phase length. Zero when idle or in overrun.
  int remainingMs(int nowMs) {
    switch (status) {
      case FocusStatus.running:
        final left = phaseEndsAtMs - nowMs;
        if (left < 0) return 0;
        return left > phasePlannedMs ? phasePlannedMs : left;
      case FocusStatus.paused:
        return pausedRemainingMs;
      case FocusStatus.idle:
      case FocusStatus.overrun:
        return 0;
    }
  }

  /// Time spent in the phase at [nowMs], excluding paused time.
  int elapsedMs(int nowMs) => isIdle ? 0 : phasePlannedMs - remainingMs(nowMs);

  /// How long an overrun has lasted at [nowMs].
  int overrunMs(int nowMs) {
    if (status != FocusStatus.overrun) return 0;
    final over = nowMs - phaseEndsAtMs;
    return over < 0 ? 0 : over;
  }

  /// 0 to 1 through the current phase.
  double progress(int nowMs) {
    if (isIdle || phasePlannedMs <= 0) return 0;
    return elapsedMs(nowMs) / phasePlannedMs;
  }

  // ---- operations ---------------------------------------------------------

  /// Starts a work phase for [taskId] (or none) at [nowMs].
  ///
  /// If a session is active this throws [FocusAlreadyActive] unless [replace]
  /// is true, in which case the active phase is ended as stopped first and its
  /// record is among the events.
  FocusStep start(
    int nowMs, {
    String? taskId,
    String? taskTitle,
    bool replace = false,
  }) {
    var events = <FocusEvent>[];
    var base = this;
    if (isActive) {
      if (!replace) throw const FocusAlreadyActive();
      final stopped = stop(nowMs);
      events = [...stopped.events];
      base = stopped.timer;
    }
    final length = settings.durationMsFor(FocusPhase.work);
    final timer = FocusTimer._(
      settings: base.settings,
      status: FocusStatus.running,
      phase: FocusPhase.work,
      taskId: taskId,
      taskTitle: taskTitle,
      phaseStartedAtMs: nowMs,
      phaseEndsAtMs: nowMs + length,
      phasePlannedMs: length,
      pausedRemainingMs: 0,
      cycleIndex: 0,
      lastSeenMs: nowMs,
      dateOf: dateOf,
    );
    events.add(FocusPhaseStarted(FocusPhase.work, nowMs, nowMs + length));
    return FocusStep(timer, events);
  }

  /// Advances to [nowMs]: ends every phase that finished, starts the next
  /// when auto-advance is on, enters overrun when it is off.
  FocusStep tick(int nowMs) => _settle(nowMs);

  /// Pauses a running phase.
  FocusStep pause(int nowMs) => _after(nowMs, (t) {
        if (t.status != FocusStatus.running) return FocusStep(t, const []);
        return FocusStep(
          t._copy(
            status: FocusStatus.paused,
            pausedRemainingMs: t.remainingMs(nowMs),
            lastSeenMs: nowMs,
          ),
          const [],
        );
      });

  /// Resumes a paused phase; its end moves to `now + remaining`.
  FocusStep resume(int nowMs) => _after(nowMs, (t) {
        if (t.status != FocusStatus.paused) return FocusStep(t, const []);
        return FocusStep(
          t._copy(
            status: FocusStatus.running,
            phaseEndsAtMs: nowMs + t.pausedRemainingMs,
            pausedRemainingMs: 0,
            lastSeenMs: nowMs,
          ),
          const [],
        );
      });

  /// Ends the current phase early and starts the next one. Skipping a work
  /// phase does not count towards the long-break cycle. From overrun it is
  /// the same as [advance].
  FocusStep skip(int nowMs) => _after(nowMs, (t) {
        switch (t.status) {
          case FocusStatus.idle:
            return FocusStep(t, const []);
          case FocusStatus.overrun:
            return t._advance(nowMs);
          case FocusStatus.running:
          case FocusStatus.paused:
            final events = <FocusEvent>[];
            final record = t._record(
              endedAtMs: nowMs,
              completed: false,
              actualMs: t.elapsedMs(nowMs),
            );
            if (record != null) {
              events.add(FocusPhaseEnded(record, FocusEndReason.skipped));
            }
            final next = _phaseAfter(t.phase, t.cycleIndex);
            final moved = t
                ._copy(
                  cycleIndex:
                      t.phase == FocusPhase.longBreak ? 0 : t.cycleIndex,
                )
                ._begin(next, nowMs);
            events.add(FocusPhaseStarted(next, nowMs, moved.phaseEndsAtMs));
            return FocusStep(moved, events);
        }
      });

  /// Starts the next phase after an overrun.
  FocusStep advance(int nowMs) => _after(nowMs, (t) => t._advance(nowMs));

  /// Stops the timer. A partial phase is recorded as not completed, unless
  /// no whole second was spent in it.
  FocusStep stop(int nowMs) => _after(nowMs, (t) {
        if (t.isIdle) return FocusStep(t, const []);
        final events = <FocusEvent>[];
        if (t.status != FocusStatus.overrun) {
          final record = t._record(
            endedAtMs: nowMs,
            completed: false,
            actualMs: t.elapsedMs(nowMs),
          );
          if (record != null) {
            events.add(FocusPhaseEnded(record, FocusEndReason.stopped));
          }
        }
        return FocusStep(
          FocusTimer.idle(settings: t.settings, dateOf: t.dateOf),
          events,
        );
      });

  /// Replaces the settings used for phases that start from now on.
  FocusTimer withSettings(FocusSettings settings) => _copy(settings: settings);

  // ---- persistence --------------------------------------------------------

  Map<String, Object?> toJson() => {
        'status': status.dbValue,
        'phase': phase.dbValue,
        'task_id': taskId,
        'task_title': taskTitle,
        'phase_started_at': phaseStartedAtMs,
        'phase_ends_at': phaseEndsAtMs,
        'phase_planned_ms': phasePlannedMs,
        'paused_remaining_ms': pausedRemainingMs,
        'cycle_index': cycleIndex,
        'last_seen_at': lastSeenMs,
        'settings': settings.toJson(),
      };

  /// Reads persisted state. Never throws: anything unreadable or
  /// inconsistent yields an idle timer, because a corrupt row must not stop
  /// the app from starting.
  factory FocusTimer.fromJson(
    Object? json, {
    LocalDate Function(int epochMs) dateOf = deviceLocalDateOf,
  }) {
    if (json is! Map) return FocusTimer.idle(dateOf: dateOf);
    final settings = FocusSettings.fromJson(json['settings']);
    final idle = FocusTimer.idle(settings: settings, dateOf: dateOf);
    final status = FocusStatus.tryFromDb(json['status']);
    final phase = FocusPhase.tryFromDb(json['phase']);
    int? integer(String key) {
      final v = json[key];
      return v is int ? v : null;
    }

    final started = integer('phase_started_at');
    final ends = integer('phase_ends_at');
    final planned = integer('phase_planned_ms');
    final paused = integer('paused_remaining_ms');
    final cycle = integer('cycle_index');
    final seen = integer('last_seen_at');
    if (status == null || status == FocusStatus.idle) return idle;
    if (phase == null ||
        started == null ||
        ends == null ||
        planned == null ||
        planned <= 0 ||
        paused == null ||
        cycle == null ||
        cycle < 0 ||
        seen == null) {
      return idle;
    }
    if (status == FocusStatus.paused && (paused < 0 || paused > planned)) {
      return idle;
    }
    final taskId = json['task_id'];
    final taskTitle = json['task_title'];
    return FocusTimer._(
      settings: settings,
      status: status,
      phase: phase,
      taskId: taskId is String ? taskId : null,
      taskTitle: taskTitle is String ? taskTitle : null,
      phaseStartedAtMs: started,
      phaseEndsAtMs: ends,
      phasePlannedMs: planned,
      pausedRemainingMs: paused,
      cycleIndex: cycle,
      lastSeenMs: seen,
      dateOf: dateOf,
    );
  }

  /// Brings a persisted timer up to date after a restart.
  ///
  /// Every phase that ended while the app was away is completed in order and
  /// reported in [FocusRestore.events]; with auto-advance on the timer lands
  /// in the phase that is running now, with it off in overrun. A paused timer
  /// stays paused. Calling this again with the same persisted state and a
  /// later `nowMs` produces the same records for the same phases (the ids are
  /// deterministic), so the caller can insert by id and never duplicate.
  static FocusRestore restore(FocusTimer persisted, int nowMs) {
    final away = persisted.isIdle || nowMs < persisted.lastSeenMs
        ? 0
        : nowMs - persisted.lastSeenMs;
    final step = persisted._settle(nowMs);
    return FocusRestore(
      timer: step.timer,
      events: step.events,
      recovered: persisted.isActive,
      phasesCompleted: step.events
          .whereType<FocusPhaseEnded>()
          .where((e) => e.reason == FocusEndReason.completed)
          .length,
      awayMs: away,
      hasMore: step.hasMore,
    );
  }

  // ---- internals ----------------------------------------------------------

  static FocusPhase _phaseAfterWith(
    FocusSettings settings,
    FocusPhase phase,
    int cycleIndex,
  ) {
    if (phase.isBreak) return FocusPhase.work;
    return cycleIndex > 0 && cycleIndex % settings.longBreakEvery == 0
        ? FocusPhase.longBreak
        : FocusPhase.shortBreak;
  }

  FocusPhase _phaseAfter(FocusPhase from, int cycles) =>
      _phaseAfterWith(settings, from, cycles);

  FocusTimer _copy({
    FocusSettings? settings,
    FocusStatus? status,
    FocusPhase? phase,
    String? taskId,
    String? taskTitle,
    bool clearTask = false,
    int? phaseStartedAtMs,
    int? phaseEndsAtMs,
    int? phasePlannedMs,
    int? pausedRemainingMs,
    int? cycleIndex,
    int? lastSeenMs,
  }) =>
      FocusTimer._(
        settings: settings ?? this.settings,
        status: status ?? this.status,
        phase: phase ?? this.phase,
        taskId: clearTask ? null : (taskId ?? this.taskId),
        taskTitle: clearTask ? null : (taskTitle ?? this.taskTitle),
        phaseStartedAtMs: phaseStartedAtMs ?? this.phaseStartedAtMs,
        phaseEndsAtMs: phaseEndsAtMs ?? this.phaseEndsAtMs,
        phasePlannedMs: phasePlannedMs ?? this.phasePlannedMs,
        pausedRemainingMs: pausedRemainingMs ?? this.pausedRemainingMs,
        cycleIndex: cycleIndex ?? this.cycleIndex,
        lastSeenMs: lastSeenMs ?? this.lastSeenMs,
        dateOf: dateOf,
      );

  /// Settles to [nowMs], then applies [op] to the result.
  FocusStep _after(int nowMs, FocusStep Function(FocusTimer) op) {
    final settled = _settle(nowMs);
    final result = op(settled.timer);
    return FocusStep(
      result.timer,
      [...settled.events, ...result.events],
      hasMore: settled.hasMore,
    );
  }

  /// A running phase of kind [next] beginning at [startMs].
  FocusTimer _begin(FocusPhase next, int startMs) {
    final length = settings.durationMsFor(next);
    return _copy(
      status: FocusStatus.running,
      phase: next,
      phaseStartedAtMs: startMs,
      phaseEndsAtMs: startMs + length,
      phasePlannedMs: length,
      pausedRemainingMs: 0,
      lastSeenMs: startMs,
    );
  }

  FocusStep _advance(int nowMs) {
    if (status != FocusStatus.overrun) return FocusStep(this, const []);
    final next = _phaseAfter(phase, cycleIndex);
    final moved = _begin(next, nowMs);
    return FocusStep(moved, [
      FocusPhaseStarted(next, nowMs, moved.phaseEndsAtMs),
    ]);
  }

  FocusRecord? _record({
    required int endedAtMs,
    required bool completed,
    required int actualMs,
  }) {
    final seconds = completed ? phasePlannedMs ~/ 1000 : actualMs ~/ 1000;
    if (!completed && seconds < 1) return null;
    return FocusRecord(
      id: FocusRecord.idFor(phaseStartedAtMs, taskId, phase),
      kind: phase,
      taskId: taskId,
      taskTitle: taskTitle,
      startedAtMs: phaseStartedAtMs,
      // A wall clock set back past the phase's start (the remaining time is
      // kept, see `_settle`) would end it before it began, which the history
      // refuses to store and so would leave the timer unable to stop.
      endedAtMs: endedAtMs < phaseStartedAtMs ? phaseStartedAtMs : endedAtMs,
      plannedSeconds: phasePlannedMs ~/ 1000,
      actualSeconds: seconds,
      completed: completed,
      localDate: dateOf(phaseStartedAtMs),
    );
  }

  FocusStep _settle(int nowMs) {
    if (status != FocusStatus.running) return FocusStep(this, const []);
    var t = this;
    // A clock that went backwards must not stretch the phase: rebase so the
    // time left at the last sighting is still the time left.
    if (nowMs < t.lastSeenMs) {
      final back = t.lastSeenMs - nowMs;
      t = t._copy(phaseEndsAtMs: t.phaseEndsAtMs - back, lastSeenMs: nowMs);
    }
    final events = <FocusEvent>[];
    var count = 0;
    var hasMore = false;
    while (t.status == FocusStatus.running && nowMs >= t.phaseEndsAtMs) {
      if (count >= maxPhasesPerSettle) {
        hasMore = true;
        break;
      }
      count++;
      final endedAt = t.phaseEndsAtMs;
      final record = t._record(
        endedAtMs: endedAt,
        completed: true,
        actualMs: t.phasePlannedMs,
      )!;
      events.add(FocusPhaseEnded(record, FocusEndReason.completed));
      // A completed work session counts towards the long break; finishing
      // the long break starts a new set.
      final cycles = switch (t.phase) {
        FocusPhase.work => t.cycleIndex + 1,
        FocusPhase.longBreak => 0,
        FocusPhase.shortBreak => t.cycleIndex,
      };
      if (t.settings.autoAdvance) {
        final next = _phaseAfterWith(t.settings, t.phase, cycles);
        t = t._copy(cycleIndex: cycles)._begin(next, endedAt);
        events.add(FocusPhaseStarted(next, endedAt, t.phaseEndsAtMs));
      } else {
        t = t._copy(status: FocusStatus.overrun, cycleIndex: cycles);
        events.add(FocusOverrunStarted(t.phase, endedAt));
      }
    }
    if (t.status == FocusStatus.running) t = t._copy(lastSeenMs: nowMs);
    return FocusStep(t, events, hasMore: hasMore);
  }

  @override
  bool operator ==(Object other) =>
      other is FocusTimer &&
      other.settings == settings &&
      other.status == status &&
      other.phase == phase &&
      other.taskId == taskId &&
      other.taskTitle == taskTitle &&
      other.phaseStartedAtMs == phaseStartedAtMs &&
      other.phaseEndsAtMs == phaseEndsAtMs &&
      other.phasePlannedMs == phasePlannedMs &&
      other.pausedRemainingMs == pausedRemainingMs &&
      other.cycleIndex == cycleIndex &&
      other.lastSeenMs == lastSeenMs;

  @override
  int get hashCode => Object.hash(
        settings,
        status,
        phase,
        taskId,
        phaseStartedAtMs,
        phaseEndsAtMs,
        pausedRemainingMs,
        cycleIndex,
        lastSeenMs,
      );

  @override
  String toString() =>
      'FocusTimer(${status.name} ${phase.name} cycle $cycleIndex '
      'ends $phaseEndsAtMs)';
}

/// Whole minutes of completed work per start date: the numbers for "today
/// against the goal". A session counts for the date it started, so one that
/// runs through midnight stays on its first day.
Map<LocalDate, int> focusMinutesByDate(Iterable<FocusRecord> records) {
  final seconds = <LocalDate, int>{};
  for (final r in records) {
    if (r.kind != FocusPhase.work) continue;
    seconds[r.localDate] = (seconds[r.localDate] ?? 0) + r.actualSeconds;
  }
  return {for (final e in seconds.entries) e.key: e.value ~/ 60};
}
