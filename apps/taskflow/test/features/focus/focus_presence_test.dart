/// P3-T14, Dart side: the focus timer's Android foreground service, against a
/// fake. What the notification says for each timer state, that the controller
/// starts it on a session start, updates it on pause and resume, stops it on
/// stop, shows it again after a restart, and that a refused service start
/// never touches the timer. The native service itself is owner-checked.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/l10n/gen/app_localizations.dart';
import 'package:taskflow/src/features/focus/focus_presence_sync.dart';
import 'package:taskflow/src/notifications/fake_focus_presence.dart';
import 'package:taskflow/src/notifications/focus_presence.dart';
import 'package:taskflow/src/notifications/notification_activation_listener.dart';
import 'package:taskflow/src/notifications/notification_providers.dart';
import 'package:taskflow/src/notifications/fake_notification_scheduler.dart';
import 'package:tf_domain/tf_domain.dart';

import 'focus_harness.dart';

Duration _m(int n) => Duration(minutes: n);

Future<void> _run(FocusEnv e, Future<Object?> Function() op) async {
  final done = op();
  await e.settle();
  await done;
}

final _l10n = lookupAppLocalizations(const Locale('en'));

FocusTimer _running({String? title}) => const FocusTimer.idle()
    .start(1000, taskId: title == null ? null : 't', taskTitle: title)
    .timer;

void main() {
  group('what the notification shows', () {
    test('idle has no notification', () {
      expect(focusPresenceView(_l10n, const FocusTimer.idle(), 0), isNull);
    });

    test('running counts down to the phase end with Pause and End', () {
      final t = _running(title: 'Write the report');
      final v = focusPresenceView(_l10n, t, 5000)!;
      expect(v.kind, FocusPresenceKind.running);
      expect(v.title, 'Focus');
      expect(v.body, 'Write the report');
      expect(v.phaseEndsAtMs, t.phaseEndsAtMs);
      expect([for (final a in v.actions) a.id],
          [focusActionPause, focusActionEnd]);
      expect([for (final a in v.actions) a.label], ['Pause', 'End session']);
    });

    test('a free session says so', () {
      expect(focusPresenceView(_l10n, _running(), 0)!.body, 'Free session');
    });

    test('paused freezes the remaining time and offers Resume', () {
      final t = _running(title: 'A').pause(1000 + 10 * 60000).timer;
      final v = focusPresenceView(_l10n, t, 1000 + 40 * 60000)!;
      expect(v.kind, FocusPresenceKind.paused);
      expect(v.phaseEndsAtMs, isNull);
      expect(v.title, 'Focus, paused');
      // 25 minutes minus the 10 that ran, however long it has been paused.
      expect(v.body, '15:00 left · A');
      expect([for (final a in v.actions) a.id],
          [focusActionResume, focusActionEnd]);
    });

    test('a finished phase with auto-advance off waits and offers End only',
        () {
      final settings = const FocusSettings().copyWith(autoAdvance: false);
      final start = FocusTimer.idle(settings: settings).start(0).timer;
      final over = start.tick(start.phaseEndsAtMs + 1000).timer;
      expect(over.status, FocusStatus.overrun);
      final v = focusPresenceView(_l10n, over, over.phaseEndsAtMs + 1000)!;
      expect(v.kind, FocusPresenceKind.waiting);
      expect(v.phaseEndsAtMs, isNull);
      expect([for (final a in v.actions) a.id], [focusActionEnd]);
    });

    test('button ids are recognised and nothing else is', () {
      expect(isFocusPresenceAction(focusActionPause), isTrue);
      expect(isFocusPresenceAction(focusActionResume), isTrue);
      expect(isFocusPresenceAction(focusActionEnd), isTrue);
      expect(isFocusPresenceAction('done'), isFalse);
      expect(isFocusPresenceAction(null), isFalse);
    });
  });

  group('FocusPresenceSync', () {
    FocusPresenceSync make(FakeFocusPresence p) => FocusPresenceSync(
          presence: p,
          now: () => 0,
          l10n: () => _l10n,
        );

    test('an unchanged timer does not touch the service again', () async {
      final p = FakeFocusPresence();
      final sync = make(p);
      final t = _running(title: 'A');
      expect(await sync.sync(t), isTrue);
      expect(await sync.sync(t), isTrue);
      expect(p.showCalls, 1);
      await sync.sync(t, force: true);
      expect(p.showCalls, 2);
    });

    test('idle stops only what was shown, unless forced', () async {
      final p = FakeFocusPresence();
      final sync = make(p);
      await sync.sync(const FocusTimer.idle());
      expect(p.stopCalls, 0);
      await sync.sync(const FocusTimer.idle(), force: true);
      expect(p.stopCalls, 1);
      await sync.sync(_running());
      await sync.sync(const FocusTimer.idle());
      expect(p.stopCalls, 2);
      expect(p.isRunning, isFalse);
    });

    test('a refused start is reported, then retried on the next sync',
        () async {
      final p = FakeFocusPresence()..failShow = StateError('not allowed');
      final sync = make(p);
      final t = _running();
      expect(await sync.sync(t), isFalse);
      expect(p.isRunning, isFalse);
      p.failShow = null;
      expect(await sync.sync(t), isTrue);
      expect(p.isRunning, isTrue);
    });

    test('a platform without a presence is never called', () async {
      final sync = FocusPresenceSync(
        presence: const NoFocusPresence(),
        now: () => 0,
        l10n: () => _l10n,
      );
      expect(await sync.sync(_running()), isTrue);
      expect(sync.shown, isNull);
    });
  });

  group('the controller drives the service', () {
    testWidgets(
        'start shows it, pause freezes it, resume counts again, '
        'stop removes it', (tester) async {
      final e = await openFocus(tester);
      expect(e.presence.isRunning, isFalse);

      await _run(e, () => e.controller.start(taskId: 'a', taskTitle: 'A'));
      var v = e.presence.current!;
      expect(v.kind, FocusPresenceKind.running);
      expect(v.phaseEndsAtMs, e.timer.phaseEndsAtMs);
      expect(v.body, 'A');

      await e.elapse(_m(10));
      await _run(e, e.controller.pause);
      v = e.presence.current!;
      expect(v.kind, FocusPresenceKind.paused);
      expect(v.body, startsWith('15:0'));

      await e.elapse(_m(30));
      expect(e.presence.current!.kind, FocusPresenceKind.paused);

      await _run(e, e.controller.resume);
      v = e.presence.current!;
      expect(v.kind, FocusPresenceKind.running);
      expect(v.phaseEndsAtMs, e.timer.phaseEndsAtMs);

      await _run(e, e.controller.stop);
      expect(e.presence.isRunning, isFalse);
      expect(e.presence.stopCalls, greaterThan(0));
      await e.dispose();
    });

    testWidgets('a phase change updates the service on its own',
        (tester) async {
      final e = await openFocus(tester);
      await _run(e, () => e.controller.start());
      final first = e.presence.current!;
      await e.elapse(_m(26));
      expect(e.timer.phase, FocusPhase.shortBreak);
      final v = e.presence.current!;
      expect(v.title, 'Short break');
      expect(v.phaseEndsAtMs, isNot(first.phaseEndsAtMs));
      expect(v.phaseEndsAtMs, e.timer.phaseEndsAtMs);
      await e.dispose();
    });

    testWidgets('a restart while running shows the service again',
        (tester) async {
      final first = await openFocus(tester);
      await _run(first, () => first.controller.start(taskTitle: 'A'));
      final db = first.h.db;
      final scheduler = first.scheduler;
      final presence = first.presence;
      final clock = first.clock;
      await first.dispose();
      presence.current = null; // the process died and took the service

      final second = await openFocus(
        tester,
        db: db,
        scheduler: scheduler,
        presence: presence,
        clock: clock,
      );
      expect(second.timer.status, FocusStatus.running);
      expect(presence.isRunning, isTrue);
      expect(presence.current!.phaseEndsAtMs, second.timer.phaseEndsAtMs);
      await second.dispose();
    });

    testWidgets('a restart after the session ended stops a stray service',
        (tester) async {
      final first = await openFocus(tester);
      final db = first.h.db;
      final scheduler = first.scheduler;
      final presence = first.presence;
      final clock = first.clock;
      await first.dispose();
      // A service orphaned by a crash while no session exists.
      await presence.show(focusPresenceView(_l10n, _running(), 0)!);
      expect(presence.isRunning, isTrue);

      final second = await openFocus(
        tester,
        db: db,
        scheduler: scheduler,
        presence: presence,
        clock: clock,
      );
      expect(second.timer.isIdle, isTrue);
      expect(presence.isRunning, isFalse);
      await second.dispose();
    });

    testWidgets('a refused service start never stops the timer',
        (tester) async {
      final presence = FakeFocusPresence()..failShow = StateError('denied');
      final e = await openFocus(tester, presence: presence);
      await _run(e, () => e.controller.start(taskTitle: 'A'));
      expect(e.timer.status, FocusStatus.running);
      expect(presence.isRunning, isFalse);
      // The phase-end alert is independent of the service.
      expect(e.scheduler.pendingReminders, hasLength(1));
      await _run(e, e.controller.pause);
      expect(e.timer.status, FocusStatus.paused);
      await e.dispose();
    });
  });

  group('the notification buttons', () {
    testWidgets('Pause, Resume and End reach the controller', (tester) async {
      final router = GoRouter(
        routes: [GoRoute(path: '/', builder: (_, __) => const SizedBox())],
      );
      addTearDown(router.dispose);
      final e = await openFocus(
        tester,
        home: NotificationActivationListener(
          router: router,
          child: const SizedBox(),
        ),
      );
      final scheduler = e.h.container.read(notificationSchedulerProvider)
          as FakeNotificationScheduler;
      await _run(e, () => e.controller.start(taskTitle: 'A'));

      Future<void> tap(String id) async {
        scheduler.tap(actionId: id, payload: 'taskflow://focus');
        await e.settle();
      }

      await tap(focusActionPause);
      expect(e.timer.status, FocusStatus.paused);
      expect(e.presence.current!.kind, FocusPresenceKind.paused);

      // A second Pause (a double tap) changes nothing.
      await tap(focusActionPause);
      expect(e.timer.status, FocusStatus.paused);

      await tap(focusActionResume);
      expect(e.timer.status, FocusStatus.running);

      await tap(focusActionEnd);
      expect(e.timer.isIdle, isTrue);
      expect(e.presence.isRunning, isFalse);
      await e.dispose();
    });
  });

  test('the default presence is the no-op off Android', () {
    // The test binding reports Android; Windows has no foreground service.
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(focusPresenceProvider).isAvailable, isFalse);
  });
}
