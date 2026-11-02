/// The focus timer's controller (P3-T13): Riverpod glue around the pure
/// `FocusTimer` state machine.
///
/// 01 S-46 calls a timer that loses its state a critical failure, so this file
/// holds the rules that keep it:
///
///  * **The clock is injected** (`clockProvider`). The domain timer never
///    reads one, and neither does this controller; tests move a fake clock.
///  * **Every transition is persisted** before the screen changes:
///    `FocusTimerStateStore.transition` reads the stored timer, applies the
///    operation, records the phases it finished and saves the new state in one
///    transaction. A crash lands either before or after it, never between.
///  * **Remaining time is never counted.** It is `phaseEndsAt - now`, so a
///    missed tick, a suspended laptop or a killed process cannot drift it.
///  * **Launch recovers.** `build` fast-forwards the stored timer through what
///    elapsed while the app was away. Phases are recorded once (deterministic
///    ids), a "recovered" notice is kept only when at least one phase was
///    completed meanwhile, and an absence long enough to credit many sessions
///    is not credited silently: the person is asked ([FocusReplayPrompt]).
///  * **One phase-end timer, one UI ticker.** The controller keeps a single
///    one-shot timer for the end of the running phase; the digits are driven
///    by [focusNowProvider], which wakes on each whole-second boundary of the
///    absolute end (not every 1000 ms from some start, which drifts) and only
///    while a widget watches it.
///  * **Phase-end notifications** are scheduled while running and cancelled
///    otherwise ([FocusNotifications]).
///  * **The Android foreground service** shows the running session in the
///    background and is started, updated and stopped by the same transitions
///    ([FocusPresenceSync]).
library;

import 'dart:async';
import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../core/errors/error_reporter.dart';
import '../../di/providers.dart';
import '../../di/time_providers.dart';
import '../../l10n/l10n.dart';
import '../../notifications/notification_providers.dart';
import 'focus_model.dart';
import 'focus_notifications.dart';
import 'focus_presence_sync.dart';

/// What the screens read: the timer, plus the two notices that follow a
/// recovery.
final class FocusState {
  const FocusState({required this.timer, this.recovery, this.replayPrompt});

  final FocusTimer timer;

  /// Set when phases were completed while the app was away and recorded.
  /// Dismissed by the person, or cleared when the session ends.
  final FocusRecovery? recovery;

  /// Set instead of recording, when the app was away long enough that
  /// crediting it needs the person's say. While set the timer is the stored
  /// one, untouched, and no operation runs.
  final FocusReplayPrompt? replayPrompt;

  /// A session exists (running, paused or waiting at zero).
  bool get isActive => timer.isActive;

  /// The person must answer [replayPrompt] before anything else.
  bool get needsReview => replayPrompt != null;

  FocusState copyWith({
    FocusTimer? timer,
    FocusRecovery? recovery,
    bool clearRecovery = false,
  }) =>
      FocusState(
        timer: timer ?? this.timer,
        recovery: clearRecovery ? null : (recovery ?? this.recovery),
        replayPrompt: replayPrompt,
      );
}

/// More focus sessions than this recovered in one go are not credited without
/// asking. Four is about two hours of auto-advancing cycles: a closed laptop
/// lid over lunch is credited, an overnight absence is asked about.
const int focusAutoCreditLimit = 4;

/// The controller. `keepAlive`: the session must outlive every screen, and the
/// floating widget on the shell keeps it mounted from launch.
final focusControllerProvider =
    AsyncNotifierProvider<FocusController, FocusState>(FocusController.new);

/// The wall clock in epoch milliseconds, re-published whenever the digits
/// change. Watch it only where digits are drawn. Auto-disposed: with no widget
/// watching, no timer runs.
final focusNowProvider =
    NotifierProvider.autoDispose<FocusNowNotifier, int>(FocusNowNotifier.new);

AppLocalizations _l10n() {
  try {
    return lookupAppLocalizations(PlatformDispatcher.instance.locale);
  } on Object {
    return lookupAppLocalizations(const Locale('en'));
  }
}

/// The one scheduled phase-end notification.
final focusNotificationsProvider = Provider<FocusNotifications>(
  (ref) => FocusNotifications(
    scheduler: ref.watch(notificationSchedulerProvider),
    now: ref.watch(clockProvider),
    l10n: _l10n,
  ),
);

/// The Android foreground service that keeps a running session visible and
/// alive in the background (P3-T14). Does nothing on other platforms.
final focusPresenceSyncProvider = Provider<FocusPresenceSync>((ref) {
  final clock = ref.watch(clockProvider);
  return FocusPresenceSync(
    presence: ref.watch(focusPresenceProvider),
    now: () => clock().millisecondsSinceEpoch,
    l10n: _l10n,
  );
});

final class FocusController extends AsyncNotifier<FocusState> {
  Timer? _phaseTimer;
  Future<void> _tail = Future<void>.value();
  bool _disposed = false;

  FocusNotifications get _notifications => ref.read(focusNotificationsProvider);
  FocusPresenceSync get _presence => ref.read(focusPresenceSyncProvider);

  /// Brings everything outside the window in line with [timer]: the
  /// phase-end alert (both platforms) and the Android foreground service.
  /// Each is best effort and independent; neither can stop the timer.
  Future<void> _syncOutside(FocusTimer timer, {bool force = false}) async {
    await _notifications.sync(timer, force: force);
    await _presence.sync(timer, force: force);
  }

  int _now() => ref.read(clockProvider)().millisecondsSinceEpoch;

  @override
  Future<FocusState> build() async {
    ref.onDispose(() {
      _disposed = true;
      _phaseTimer?.cancel();
      _phaseTimer = null;
    });
    // The store reads the opened database synchronously.
    await ref.watch(databaseProvider.future);
    await ref.watch(syncContextProvider.future);
    return _enqueue(_load);
  }

  // ── operations the screens call ─────────────────────────────────────────

  /// Starts a focus session, on [taskId] or free. Throws [FocusAlreadyActive]
  /// when one exists and [replace] is false: ask the person first (the old
  /// session's finished work is recorded when it is replaced).
  Future<FocusStep> start({
    String? taskId,
    String? taskTitle,
    bool replace = false,
  }) =>
      _op(
        (t, now) => t.start(
          now,
          taskId: taskId,
          taskTitle: taskTitle,
          replace: replace,
        ),
      );

  Future<FocusStep> pause() => _op((t, now) => t.pause(now));

  Future<FocusStep> resume() => _op((t, now) => t.resume(now));

  /// Ends the current phase early and starts the next one (or, at zero with
  /// auto-advance off, starts the next one).
  Future<FocusStep> skip() => _op((t, now) => t.skip(now));

  /// Ends the session. The work done so far is recorded as a partial session.
  Future<FocusStep> stop() => _op((t, now) => t.stop(now));

  /// Settles whatever ended since the last look (the phase-end timer, and any
  /// caller that suspects it missed one).
  Future<FocusStep> settle() => _op((t, now) => t.tick(now));

  /// Saves new durations and cycle rules. They apply to phases that start
  /// after this; the running phase keeps its length.
  Future<void> applySettings(FocusSettings settings) => _enqueue(() async {
        final store = await ref.read(focusSettingsStoreProvider.future);
        await store.save(settings);
        final current = state.value;
        if (current == null || current.needsReview) return;
        if (current.timer.isActive) {
          final step = await ref
              .read(focusTimerStateStoreProvider)
              .transition((t) => FocusStep(t.withSettings(settings), const []));
          await _adopt(step.timer);
        } else {
          await _adopt(current.timer.withSettings(settings));
        }
      });

  /// Hides the "recovered" notice.
  void dismissRecovery() {
    final current = state.value;
    if (current == null || current.recovery == null) return;
    state = AsyncData(current.copyWith(clearRecovery: true));
  }

  /// Answers a [FocusReplayPrompt]. [credit] true records every session that
  /// finished while the app was away; false ends the session without
  /// recording any of them.
  Future<void> resolveReplay({required bool credit}) => _enqueue(() async {
        final current = state.value;
        if (current == null || !current.needsReview) return;
        final store = ref.read(focusTimerStateStoreProvider);
        if (credit) {
          final restored = await store.recover(_now());
          state = AsyncData(
            FocusState(
              timer: restored.timer,
              recovery: restored.phasesCompleted > 0
                  ? FocusRecovery(
                      phasesCompleted: restored.phasesCompleted,
                      awayMs: restored.awayMs,
                    )
                  : null,
            ),
          );
          _arm(restored.timer);
          await _syncOutside(restored.timer, force: true);
        } else {
          final idle = FocusTimer.idle(settings: current.timer.settings);
          await store.commit(FocusStep(idle, const []));
          state = AsyncData(FocusState(timer: idle));
          _arm(idle);
          await _syncOutside(idle, force: true);
        }
      });

  /// Looks again at the stored timer, as at launch. For the app coming back
  /// to the foreground, where timers may have been held back.
  Future<void> resync() => _enqueue(() async {
        final current = state.value;
        if (current == null || current.needsReview) return;
        final next = await _load();
        state = AsyncData(
          next.recovery == null && current.recovery != null && !next.needsReview
              ? FocusState(timer: next.timer, recovery: current.recovery)
              : next,
        );
      });

  /// Completes when every operation queued so far has finished. For tests and
  /// for callers that must not read the stored timer mid-write.
  Future<void> whenIdle() => _tail;

  // ── internals ───────────────────────────────────────────────────────────

  /// Runs [action] after every earlier one, so a phase-end settle and a tap
  /// can never interleave their read-modify-write of the stored timer.
  Future<T> _enqueue<T>(Future<T> Function() action) {
    final run = _tail.then((_) => action());
    _tail = run.then((_) {}, onError: (Object _) {});
    return run;
  }

  Future<FocusStep> _op(FocusStep Function(FocusTimer t, int now) f) {
    return _enqueue(() async {
      final current = state.value;
      if (current != null && current.needsReview) {
        throw StateError('a long absence is waiting for the person to decide');
      }
      final now = _now();
      // An idle timer takes the saved durations; an active one keeps its own.
      final settings = current?.timer.settings;
      final step = await ref.read(focusTimerStateStoreProvider).transition(
            (t) => f(
              t.isIdle && settings != null ? t.withSettings(settings) : t,
              now,
            ),
          );
      await _adopt(step.timer);
      if (step.hasMore) {
        // More phases ended than one pass settles (the app slept for days).
        final next = await _load();
        state = AsyncData(next);
      }
      return step;
    });
  }

  /// Publishes [timer], re-arms the phase-end timer and brings the
  /// notification in line. Keeps the recovery notice until the session ends.
  Future<void> _adopt(FocusTimer timer) async {
    final previous = state.value;
    state = AsyncData(
      FocusState(
        timer: timer,
        recovery: timer.isIdle ? null : previous?.recovery,
      ),
    );
    _arm(timer);
    await _syncOutside(timer);
  }

  /// Reads the stored timer, fast-forwards it through the absence and
  /// returns the state to show. Records finished phases (once) unless the
  /// absence is long enough to ask about.
  Future<FocusState> _load() async {
    final now = _now();
    final settingsStore = await ref.read(focusSettingsStoreProvider.future);
    final saved = await settingsStore.load();
    final store = ref.read(focusTimerStateStoreProvider);

    final stored = await store.read();
    final preview = FocusTimer.restore(stored, now);
    final works = preview.records.where((r) => r.kind == FocusPhase.work);
    if (works.length > focusAutoCreditLimit || preview.hasMore) {
      // Waiting for review: no phase-end timer and no notification for a
      // session the person has not looked at yet.
      final waiting = FocusTimer.idle(settings: stored.settings);
      _arm(waiting);
      await _syncOutside(waiting, force: true);
      return FocusState(
        timer: stored,
        replayPrompt: FocusReplayPrompt(
          workSessions: works.length,
          phases: preview.phasesCompleted,
          awayMs: preview.awayMs,
        ),
      );
    }

    final restored = await store.recover(now);
    var timer = restored.timer;
    if (timer.isIdle) timer = timer.withSettings(saved);
    _arm(timer);
    await _syncOutside(timer, force: true);
    return FocusState(
      timer: timer,
      // Only when something was completed meanwhile. A session that was just
      // running or paused when the app closed resumes without comment.
      recovery: restored.phasesCompleted > 0
          ? FocusRecovery(
              phasesCompleted: restored.phasesCompleted,
              awayMs: restored.awayMs,
            )
          : null,
    );
  }

  /// One-shot timer for the end of the running phase; nothing otherwise.
  void _arm(FocusTimer timer) {
    _phaseTimer?.cancel();
    _phaseTimer = null;
    if (_disposed || timer.status != FocusStatus.running) return;
    final left = timer.remainingMs(_now());
    _phaseTimer = Timer(
      Duration(milliseconds: left < 1 ? 1 : left),
      _onPhaseEnd,
    );
  }

  void _onPhaseEnd() {
    _phaseTimer = null;
    if (_disposed) return;
    unawaited(() async {
      try {
        await settle();
      } on Object catch (error, stack) {
        if (_disposed) return;
        ref
            .read(errorReporterProvider)
            .report(error, stack, where: 'focus.phaseEnd');
      }
    }());
  }
}

/// Publishes "now" at every instant the digits change.
final class FocusNowNotifier extends Notifier<int> {
  Timer? _timer;
  FocusTimer? _timerState;

  int _now() => ref.read(clockProvider)().millisecondsSinceEpoch;

  @override
  int build() {
    ref.onDispose(() => _timer?.cancel());
    _timerState = ref.watch(
      focusControllerProvider.select((s) => s.value?.timer),
    );
    final now = _now();
    _schedule(now);
    return now;
  }

  void _schedule(int now) {
    _timer?.cancel();
    _timer = null;
    final timer = _timerState;
    if (timer == null) return;
    final wait = msUntilDigitsChange(timer, now);
    if (wait == null) return;
    _timer = Timer(Duration(milliseconds: wait), _tick);
  }

  void _tick() {
    final now = _now();
    state = now;
    _schedule(now);
  }
}
