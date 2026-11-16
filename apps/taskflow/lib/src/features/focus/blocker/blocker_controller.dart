/// What the distraction blocker is doing, and the only code that drives the
/// platform seam (P7-T33, S-50).
///
/// **Never breaks the focus timer.** Every platform call is wrapped: a platform
/// that cannot start becomes a notice and "not blocking", and nothing here
/// touches the timer.
///
/// **Bound to the focus session.** Blocking is on only while a focus session
/// exists (the session's own pause is not a gap: a person who pauses to check
/// a feed is exactly who the blocker is for), and only when the build can
/// enforce, the permissions are granted, the switch is on and an enabled block
/// entry exists. When the session ends the override ends with it.
///
/// **Stores on this device.** The list, the switches and the override log are
/// device preferences (`blocker.*`), not synced rows: what can be blocked is a
/// fact about one device's apps (decision P7-B2).
///
/// **Honest by construction.** Whether anything is blocked is
/// [BlockerState.enforcing], set only when the platform says enforcement
/// started. The unavailable platform never says so.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../di/blocker_providers.dart';
import '../../../di/data_providers.dart' show preferenceStoreProvider;
import '../../../di/providers.dart' show clockProvider;
import '../../../platform/blocker/blocker_platform.dart';
import '../focus_controller.dart';
import 'blocker_labels.dart';

const String _kList = 'blocker.list';
const String _kEnabled = 'blocker.enabled';
const String _kStrict = 'blocker.strict';
const String _kFocusLock = 'blocker.focusLock';
const String _kLog = 'blocker.log';
const String _kSchedule = 'blocker.schedule';

/// Something that went wrong and was not the person's doing.
enum BlockerProblem {
  /// A change could not be stored; nothing was changed.
  saveFailed,

  /// The platform could not start enforcing.
  startFailed,
}

final class BlockerState {
  const BlockerState({
    this.loaded = false,
    this.caps = BlockerCapabilities.unavailable,
    this.list = const Blocklist(),
    this.enabled = false,
    this.strict = false,
    this.focusLock = true,
    this.sessionActive = false,
    this.override,
    this.log = const [],
    this.enforcing = false,
    this.problem,
    this.schedule = const BlockSchedule(),
    this.scheduleActive = false,
  });

  /// Whether the stored choices have been read.
  final bool loaded;
  final BlockerCapabilities caps;
  final Blocklist list;

  /// The master switch. Off until the person turns it on.
  final bool enabled;
  final bool strict;

  /// Ask before leaving a running focus session (the parity floor). On unless
  /// the person turns it off.
  final bool focusLock;
  final bool sessionActive;
  final BlockerOverride? override;
  final List<OverrideLogEntry> log;

  /// Whether the platform reported that enforcement is running.
  final bool enforcing;
  final BlockerProblem? problem;

  /// The weekly blocking schedule (P16-K6). Off until the person turns it on.
  final BlockSchedule schedule;

  /// Whether the schedule holds now (read from the clock, kept current by
  /// one timer to its next start or end).
  final bool scheduleActive;

  /// A blocking period: a focus session, or a scheduled window.
  bool get periodActive => sessionActive || scheduleActive;

  bool get permissionsMissing => caps.needsPermission.isNotEmpty;

  /// Whether blocking should be running now.
  bool get blockingOn =>
      caps.canEnforce &&
      !permissionsMissing &&
      BlockerRules.isBlockingOn(
        enabled: enabled,
        sessionActive: periodActive,
        list: list,
      );

  bool get canEditList => BlockerRules.canEditBlocklist(
        strict: strict,
        sessionActive: periodActive,
      );

  bool get canOverride => BlockerRules.canOverride(
        strict: strict,
        sessionActive: periodActive,
        blockingOn: blockingOn && enforcing,
      );

  BlockerState copyWith({
    bool? loaded,
    BlockerCapabilities? caps,
    Blocklist? list,
    bool? enabled,
    bool? strict,
    bool? focusLock,
    bool? sessionActive,
    BlockerOverride? override,
    bool clearOverride = false,
    List<OverrideLogEntry>? log,
    bool? enforcing,
    BlockerProblem? problem,
    bool clearProblem = false,
    BlockSchedule? schedule,
    bool? scheduleActive,
  }) =>
      BlockerState(
        loaded: loaded ?? this.loaded,
        caps: caps ?? this.caps,
        list: list ?? this.list,
        enabled: enabled ?? this.enabled,
        strict: strict ?? this.strict,
        focusLock: focusLock ?? this.focusLock,
        sessionActive: sessionActive ?? this.sessionActive,
        override: clearOverride ? null : override ?? this.override,
        log: log ?? this.log,
        enforcing: enforcing ?? this.enforcing,
        problem: clearProblem ? null : problem ?? this.problem,
        schedule: schedule ?? this.schedule,
        scheduleActive: scheduleActive ?? this.scheduleActive,
      );
}

/// Whether a focus session exists (running, paused or waiting).
final blockerSessionActiveProvider = Provider<bool>(
  (ref) => ref.watch(
    focusControllerProvider.select((s) => s.value?.timer.isActive ?? false),
  ),
);

final blockerControllerProvider =
    NotifierProvider<BlockerController, BlockerState>(BlockerController.new);

class BlockerController extends Notifier<BlockerState> {
  late BlockerPlatform _platform;

  /// Set once the person changes anything, so a slow read of the stored
  /// choices never overwrites what they just did.
  bool _touched = false;

  /// The list the platform is enforcing now, to notice a change.
  Blocklist? _enforcedList;

  /// Wakes at the schedule's next start or end.
  Timer? _scheduleTimer;

  @override
  BlockerState build() {
    final platform = _platform = ref.read(blockerPlatformProvider);
    ref.listen<bool>(blockerSessionActiveProvider, (_, active) {
      state = state.copyWith(
        sessionActive: active,
        // An override ends with the blocking period, not with the session
        // while a scheduled window still holds.
        clearOverride: !active && !state.scheduleActive,
      );
      unawaited(_apply());
    });
    ref.onDispose(() {
      _scheduleTimer?.cancel();
      unawaited(_quiet(platform.stopEnforcing));
    });
    unawaited(_restore());
    return BlockerState(sessionActive: ref.read(blockerSessionActiveProvider));
  }

  // ─── Storage ──────────────────────────────────────────────────────────

  Future<void> _restore() async {
    BlockerCapabilities caps = BlockerCapabilities.unavailable;
    try {
      caps = await _platform.capabilities();
    } on Object {
      // A platform that cannot answer is a platform that cannot block.
    }
    try {
      final prefs = await ref.read(preferenceStoreProvider.future);
      final list = Blocklist.decode(await prefs.get(_kList));
      final enabled = (await prefs.get(_kEnabled)) == 'true';
      final strict = (await prefs.get(_kStrict)) == 'true';
      final lock = (await prefs.get(_kFocusLock)) != 'false';
      final log = OverrideLogEntry.decode(await prefs.get(_kLog));
      final schedule = BlockSchedule.decode(await prefs.get(_kSchedule));
      if (!ref.mounted) return;
      if (_touched) {
        state = state.copyWith(loaded: true, caps: caps);
      } else {
        state = state.copyWith(
          loaded: true,
          caps: caps,
          list: list,
          enabled: enabled,
          strict: strict,
          focusLock: lock,
          log: log,
          schedule: schedule,
        );
      }
    } on Object {
      if (!ref.mounted) return;
      state = state.copyWith(loaded: true, caps: caps);
    }
    await _evaluateSchedule();
  }

  // ─── Schedule (P16-K6) ────────────────────────────────────────────────

  /// Reads whether the schedule holds now, arms one timer for its next
  /// change, and starts or stops enforcement to match.
  Future<void> _evaluateSchedule() async {
    if (!ref.mounted) return;
    _scheduleTimer?.cancel();
    _scheduleTimer = null;
    final now = ref.read(clockProvider)();
    final schedule = state.schedule;
    final active = schedule.activeAt(now);
    final ended = state.scheduleActive && !active;
    state = state.copyWith(
      scheduleActive: active,
      clearOverride: ended && !state.sessionActive,
    );
    final next = schedule.nextChange(now);
    if (next != null) {
      var wait = next.difference(now);
      if (wait < const Duration(seconds: 1)) wait = const Duration(seconds: 1);
      _scheduleTimer = ref.read(blockerScheduleTimerProvider)(
        wait,
        () => unawaited(_evaluateSchedule()),
      );
    }
    await _apply();
  }

  /// Stores a new schedule. Refused while strict mode holds the list (a
  /// blocking period with strict on).
  Future<void> setSchedule(BlockSchedule schedule) async {
    if (!state.canEditList) return;
    _touched = true;
    if (await _save(_kSchedule, schedule.encode())) {
      state = state.copyWith(schedule: schedule, clearProblem: true);
      await _evaluateSchedule();
    }
  }

  /// Stores one value. False (and a notice) when it could not be stored.
  Future<bool> _save(String key, String value) async {
    try {
      final prefs = await ref.read(preferenceStoreProvider.future);
      await prefs.set(key, value);
      return true;
    } on Object {
      if (ref.mounted) {
        state = state.copyWith(problem: BlockerProblem.saveFailed);
      }
      return false;
    }
  }

  // ─── Choices ──────────────────────────────────────────────────────────

  /// Adds an entry. Null on success, else why it was refused. Refused while
  /// strict mode holds the list.
  Future<BlockAddProblem?> add(
    String input, {
    required BlockTarget kind,
    BlockMode mode = BlockMode.block,
  }) async {
    if (!state.canEditList) return null;
    _touched = true;
    final id = Uuid.v7(at: ref.read(clockProvider)()).toString();
    final result = state.list.add(input, kind: kind, id: id, mode: mode);
    final list = result.list;
    if (list == null) return result.problem;
    if (await _save(_kList, list.encode())) {
      state = state.copyWith(list: list, clearProblem: true);
      await _apply();
    }
    return null;
  }

  Future<void> remove(String id) async {
    if (!state.canEditList) return;
    _touched = true;
    final list = state.list.remove(id);
    if (await _save(_kList, list.encode())) {
      state = state.copyWith(list: list, clearProblem: true);
      await _apply();
    }
  }

  Future<void> toggleItem(String id, bool on) async {
    if (!state.canEditList) return;
    _touched = true;
    final list = state.list.toggle(id, on);
    if (await _save(_kList, list.encode())) {
      state = state.copyWith(list: list, clearProblem: true);
      await _apply();
    }
  }

  Future<void> setEnabled(bool on) async {
    if (!state.canEditList) return;
    _touched = true;
    if (await _save(_kEnabled, '$on')) {
      state = state.copyWith(enabled: on, clearProblem: true);
      await _apply();
    }
  }

  /// Strict mode locks the list during a session. Turning it off during a
  /// session is refused: that is the point of it.
  Future<void> setStrict(bool on) async {
    if (!state.caps.strictMode) return;
    if (!on && state.strict && state.periodActive) return;
    _touched = true;
    if (await _save(_kStrict, '$on')) {
      state = state.copyWith(strict: on, clearProblem: true);
    }
  }

  Future<void> setFocusLock(bool on) async {
    _touched = true;
    if (await _save(_kFocusLock, '$on')) {
      state = state.copyWith(focusLock: on, clearProblem: true);
    }
  }

  /// Lets blocked things through for a while. Logged. Refused outside a
  /// blocking period (a session or a scheduled window), when nothing is being blocked, and in strict mode.
  Future<bool> grantOverride(OverrideChoice choice) async {
    if (!state.canOverride) return false;
    final now = ref.read(clockProvider)();
    final granted = BlockerOverride(choice: choice, grantedAt: now);
    final log = [OverrideLogEntry(at: now, choice: choice), ...state.log];
    state = state.copyWith(override: granted, log: log.take(50).toList());
    await _quiet(() => _platform.setOverride(granted));
    unawaited(_save(_kLog, OverrideLogEntry.encode(state.log)));
    return true;
  }

  void dismissProblem() => state = state.copyWith(clearProblem: true);

  // ─── Platform ─────────────────────────────────────────────────────────

  /// Asks the platform what it can do now (after a permission was granted).
  Future<void> refreshCapabilities() async {
    try {
      final caps = await _platform.capabilities();
      if (!ref.mounted) return;
      state = state.copyWith(caps: caps);
    } on Object {
      // Keep what was known.
    }
    // The app may have slept through a start or an end of the schedule.
    await _evaluateSchedule();
  }

  /// Opens the system page for [p]. False when no page could be opened.
  Future<bool> openPermissionSettings(BlockerPermission p) async {
    try {
      return await _platform.openPermissionSettings(p);
    } on Object {
      return false;
    }
  }

  /// Starts, restarts or stops enforcement so that it matches the state.
  Future<void> _apply() async {
    if (!ref.mounted) return;
    final want = state.blockingOn;
    if (!want) {
      if (state.enforcing || _enforcedList != null) {
        _enforcedList = null;
        await _quiet(_platform.stopEnforcing);
        await _quiet(() => _platform.setOverride(null));
      }
      if (ref.mounted && state.enforcing) {
        state = state.copyWith(enforcing: false);
      }
      return;
    }
    if (state.enforcing && _enforcedList == state.list) return;
    final list = state.list;
    try {
      final ok = await _platform.startEnforcing(
        list,
        words: ref.read(blockScreenWordsProvider),
      );
      if (!ref.mounted) return;
      _enforcedList = ok ? list : null;
      state = state.copyWith(
        enforcing: ok,
        problem: ok ? null : BlockerProblem.startFailed,
        clearProblem: ok,
      );
    } on Object {
      if (!ref.mounted) return;
      _enforcedList = null;
      state = state.copyWith(
        enforcing: false,
        problem: BlockerProblem.startFailed,
      );
    }
  }

  Future<void> _quiet(Future<Object?> Function() call) async {
    try {
      await call();
    } on Object {
      // A platform failure never reaches the timer or the caller.
    }
  }
}
