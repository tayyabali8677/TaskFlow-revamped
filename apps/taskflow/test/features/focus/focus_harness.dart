/// Shared fixtures for the focus tests: a wall clock that follows the test's
/// fake time, a fake notification scheduler that is moved with it, and helpers
/// that wait for the controller's queued database work.
///
/// The clock is derived from `tester.binding.clock`, so `tester.pump(d)` moves
/// the controller's clock and its timers together, as one fake time. Anything
/// that must be exact is asserted relative to the timer's own fields (its start
/// and end), never to an absolute time, because settling database work pumps a
/// few frames.
library;

import 'package:drift/drift.dart' show OrderingTerm;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/time_providers.dart';
import 'package:taskflow/src/features/focus/focus_controller.dart';
import 'package:taskflow/src/notifications/fake_focus_presence.dart';
import 'package:taskflow/src/notifications/fake_notification_scheduler.dart';
import 'package:taskflow/src/notifications/notification_providers.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/pump_app.dart';
import '../../support/seed.dart';

/// 09:00 on Monday 2 November 2026, local time.
final DateTime focusBase = DateTime(2026, 11, 2, 9);

/// A wall clock that moves with the test's fake time.
final class TestWallClock {
  TestWallClock(this.tester) : _origin = tester.binding.clock.now();

  final WidgetTester tester;
  final DateTime _origin;

  DateTime call() =>
      focusBase.add(tester.binding.clock.now().difference(_origin));

  int get ms => call().millisecondsSinceEpoch;
}

/// Everything a focus test needs.
final class FocusEnv {
  FocusEnv(this.tester, this.h, this.clock, this.scheduler, this.presence);

  final WidgetTester tester;
  final AppHarness h;
  final TestWallClock clock;
  final FakeNotificationScheduler scheduler;

  /// The fake foreground service (Android presence).
  final FakeFocusPresence presence;

  FocusController get controller =>
      h.container.read(focusControllerProvider.notifier);

  FocusState get state => h.container.read(focusControllerProvider).value!;

  FocusTimer get timer => state.timer;

  FocusTimerStateStore get store =>
      h.container.read(focusTimerStateStoreProvider);

  /// Waits for the controller to finish what it has queued (its database
  /// work runs on the real event loop, its continuations on the fake one).
  Future<void> settle() async {
    var done = false;
    final idle = controller.whenIdle().then((_) => done = true);
    for (var i = 0; i < 60 && !done; i++) {
      await h.settle();
    }
    await idle;
    // A settle can itself schedule more (a phase timer firing), so look once
    // more.
    done = false;
    final again = controller.whenIdle().then((_) => done = true);
    for (var i = 0; i < 60 && !done; i++) {
      await h.settle();
    }
    await again;
    _moveScheduler();
  }

  /// Moves fake time by [by], fires what is due, then waits for the work that
  /// firing queued.
  Future<void> elapse(Duration by) async {
    await tester.pump(by);
    _moveScheduler();
    await settle();
  }

  /// Keeps the scheduler's own clock level with the test clock, so what it
  /// holds as due is shown.
  void _moveScheduler() {
    final behind = clock().difference(scheduler.now);
    if (!behind.isNegative && behind > Duration.zero) {
      scheduler.advance(behind);
    }
  }

  /// All rows of `focus_sessions`, oldest first, deleted ones excluded.
  Future<List<FocusSessionRow>> sessions() => h.write(() async {
        final rows = await (h.db.select(h.db.focusSessions)
              ..orderBy([(s) => OrderingTerm.asc(s.startedAt)]))
            .get();
        return [
          for (final r in rows)
            if (r.deletedAt == null) r,
        ];
      });

  /// Releases the controller, its timers and the mounted tree.
  Future<void> dispose() => h.dispose();
}

/// Mounts `home` (nothing by default) with a controllable clock and a fake
/// scheduler, and returns once the controller has loaded.
///
/// Pass [db] and [scheduler] from an earlier [FocusEnv] to model a restart:
/// same database, same OS notifications and same foreground service, new
/// process.
Future<FocusEnv> openFocus(
  WidgetTester tester, {
  Widget? home,
  GoRouter? router,
  TaskFlowDatabase? db,
  FakeNotificationScheduler? scheduler,
  FakeFocusPresence? presence,
  TestWallClock? clock,
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  List<Override> overrides = const [],
  Future<void> Function(Seeder seed)? seed,
  bool load = true,
}) async {
  final wall = clock ?? TestWallClock(tester);
  final fakePresence = presence ?? FakeFocusPresence();
  final fake =
      scheduler ?? (FakeNotificationScheduler(now: wall())..initialized = true);
  // The test owns the database, so a "restart" can drop the first container
  // and open a second over the same file.
  final database = db ?? TaskFlowDatabase(NativeDatabase.memory());
  if (db == null) addTearDown(() => tester.runAsync(database.close));
  final h = await pumpApp(
    tester,
    home: router == null ? (home ?? const SizedBox.shrink()) : null,
    router: router,
    db: database,
    now: focusBase,
    seed: seed,
    clock: wall.call,
    scheduler: fake,
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    overrides: [
      focusPresenceProvider.overrideWithValue(fakePresence),
      ...overrides,
    ],
  );
  final env = FocusEnv(tester, h, wall, fake, fakePresence);
  if (load) {
    // Reading starts the controller; wait for its first value.
    h.container.read(focusControllerProvider);
    for (var i = 0;
        i < 60 && h.container.read(focusControllerProvider).value == null;
        i++) {
      await h.settle();
    }
    await env.settle();
  }
  return env;
}
