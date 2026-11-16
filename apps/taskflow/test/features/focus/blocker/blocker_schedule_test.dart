/// Schedule-linked blocking (P16-K6): the blocker also runs on chosen
/// weekdays and hours without a focus session, through the same platform
/// seam (the fake here), with one timer to the schedule's next start or end.
/// Times are local wall-clock values, so nothing depends on the test zone.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/blocker_providers.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/focus/blocker/blocker_controller.dart';
import 'package:taskflow/src/features/focus/blocker/blocker_screen.dart';
import 'package:taskflow/src/platform/blocker/fake_blocker_platform.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../support/pump_app.dart';

const _ready = BlockerCapabilities(
  appBlocking: true,
  strictMode: true,
  reason: BlockerReason.ready,
);

final class _HandTimer implements Timer {
  _HandTimer(this.wait, this.fire);
  final Duration wait;
  final void Function() fire;
  bool _active = true;
  @override
  bool get isActive => _active;
  @override
  int get tick => 0;
  @override
  void cancel() => _active = false;
}

final class _Timers {
  final made = <_HandTimer>[];
  Timer call(Duration wait, void Function() fire) {
    final t = _HandTimer(wait, fire);
    made.add(t);
    return t;
  }

  _HandTimer get live => made.lastWhere((t) => t.isActive);
}

class _Session extends Notifier<bool> {
  @override
  bool build() => false;
  void set(bool v) => state = v;
}

final _sessionProvider = NotifierProvider<_Session, bool>(_Session.new);

/// Monday 2026-11-16, local wall clock.
DateTime _mon(int h, [int m = 0]) => DateTime(2026, 11, 16, h, m);

const _workdays = BlockSchedule(enabled: true); // Mon-Fri 9:00-17:00

MemoryPreferenceStore _prefs({
  bool enabled = true,
  bool strict = false,
  BlockSchedule? schedule = _workdays,
}) =>
    MemoryPreferenceStore()
      ..values['blocker.enabled'] = '$enabled'
      ..values['blocker.strict'] = '$strict'
      ..values['blocker.list'] = const Blocklist()
          .add('com.instagram.android', kind: BlockTarget.app, id: 'a')
          .list!
          .encode()
      ..values.addAll({
        if (schedule != null) 'blocker.schedule': schedule.encode(),
      });

Future<void> _drain() async {
  for (var i = 0; i < 12; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

typedef _Rig = ({
  ProviderContainer c,
  FakeBlockerPlatform fake,
  _Timers timers,
  void Function(DateTime) setNow,
});

Future<_Rig> _rig({
  required DateTime at,
  MemoryPreferenceStore? prefs,
  BlockerCapabilities caps = _ready,
}) async {
  var now = at;
  final fake = FakeBlockerPlatform(caps: caps);
  final timers = _Timers();
  final c = ProviderContainer(overrides: [
    preferenceStoreProvider.overrideWith((ref) async => prefs ?? _prefs()),
    blockerPlatformProvider.overrideWithValue(fake),
    blockerSessionActiveProvider
        .overrideWith((ref) => ref.watch(_sessionProvider)),
    clockProvider.overrideWithValue(() => now),
    blockerScheduleTimerProvider.overrideWithValue(timers.call),
  ]);
  addTearDown(c.dispose);
  c.listen(blockerControllerProvider, (_, __) {});
  await _drain();
  return (c: c, fake: fake, timers: timers, setNow: (DateTime t) => now = t);
}

BlockerState _state(_Rig r) => r.c.read(blockerControllerProvider);

void main() {
  group('the controller', () {
    test('inside a window: blocking without a focus session', () async {
      final r = await _rig(at: _mon(10));
      final s = _state(r);
      expect(s.sessionActive, isFalse);
      expect(s.scheduleActive, isTrue);
      expect(s.blockingOn, isTrue);
      expect(s.enforcing, isTrue);
      expect(r.fake.running, isTrue);
      // One timer, to the end of the window.
      expect(r.timers.live.wait, const Duration(hours: 7));
    });

    test('the timer starts and ends the window', () async {
      final r = await _rig(at: _mon(8, 30));
      expect(_state(r).enforcing, isFalse);
      expect(r.fake.running, isFalse);
      expect(r.timers.live.wait, const Duration(minutes: 30));

      r.setNow(_mon(9));
      r.timers.live.fire();
      await _drain();
      expect(_state(r).enforcing, isTrue);
      expect(r.fake.running, isTrue);
      expect(r.timers.live.wait, const Duration(hours: 8));

      r.setNow(_mon(17));
      r.timers.live.fire();
      await _drain();
      expect(_state(r).scheduleActive, isFalse);
      expect(_state(r).enforcing, isFalse);
      expect(r.fake.running, isFalse);
      // Next: Tuesday 9:00.
      expect(r.timers.live.wait, const Duration(hours: 16));
      expect(r.timers.made.where((t) => t.isActive), hasLength(1));
    });

    test('the master switch still rules: off blocks nothing', () async {
      final r = await _rig(at: _mon(10), prefs: _prefs(enabled: false));
      expect(_state(r).scheduleActive, isTrue);
      expect(_state(r).blockingOn, isFalse);
      expect(r.fake.running, isFalse);
    });

    test('where apps cannot be blocked, a window blocks nothing', () async {
      final r = await _rig(at: _mon(10), caps: BlockerCapabilities.unavailable);
      expect(_state(r).blockingOn, isFalse);
      expect(r.fake.calls.where((c) => c.startsWith('start')), isEmpty);
    });

    test('an override works in a window and ends with it', () async {
      final r = await _rig(at: _mon(16));
      expect(_state(r).canOverride, isTrue);
      expect(
        await r.c
            .read(blockerControllerProvider.notifier)
            .grantOverride(OverrideChoice.fifteenMinutes),
        isTrue,
      );
      expect(_state(r).override, isNotNull);
      r.setNow(_mon(17));
      r.timers.live.fire();
      await _drain();
      expect(_state(r).override, isNull);
    });

    test('a session that ends inside a window keeps blocking', () async {
      final r = await _rig(at: _mon(10));
      r.c.read(_sessionProvider.notifier).set(true);
      await _drain();
      r.c.read(_sessionProvider.notifier).set(false);
      await _drain();
      expect(_state(r).enforcing, isTrue);
    });

    test('strict mode holds the list and the schedule during a window',
        () async {
      final r = await _rig(at: _mon(10), prefs: _prefs(strict: true));
      final s = _state(r);
      expect(s.canEditList, isFalse);
      final controller = r.c.read(blockerControllerProvider.notifier);
      await controller.setSchedule(_workdays.copyWith(enabled: false));
      expect(_state(r).schedule.enabled, isTrue);
      await controller.setStrict(false);
      expect(_state(r).strict, isTrue);
    });

    test('a new schedule is stored and re-arms the one timer', () async {
      final prefs = _prefs(schedule: null);
      final r = await _rig(at: _mon(20), prefs: prefs);
      expect(_state(r).schedule.enabled, isFalse);
      expect(r.timers.made, isEmpty);
      const night = BlockSchedule(
        enabled: true,
        weekdays: {DateTime.monday},
        startMinute: 21 * 60,
        endMinute: 6 * 60,
      );
      await r.c.read(blockerControllerProvider.notifier).setSchedule(night);
      expect(BlockSchedule.decode(prefs.values['blocker.schedule']), night);
      expect(r.timers.live.wait, const Duration(hours: 1));
      r.setNow(_mon(21));
      r.timers.live.fire();
      await _drain();
      expect(_state(r).enforcing, isTrue);
      // Ends Tuesday 6:00.
      expect(r.timers.live.wait, const Duration(hours: 9));
    });
  });

  group('the screen', () {
    Future<AppHarness> open(
      WidgetTester tester, {
      BlockerCapabilities caps = _ready,
      MemoryPreferenceStore? prefs,
      Size size = const Size(420, 2400),
      double textScale = 1,
      TfPlatformKind kind = TfPlatformKind.android,
    }) async {
      final app = await pumpApp(
        tester,
        home: const BlockerScreen(),
        platform: kind,
        size: size,
        textScale: textScale,
        now: _mon(10),
        overrides: [
          preferenceStoreProvider
              .overrideWith((ref) async => prefs ?? _prefs(schedule: null)),
          blockerPlatformProvider
              .overrideWithValue(FakeBlockerPlatform(caps: caps)),
          blockerSessionActiveProvider
              .overrideWith((ref) => ref.watch(_sessionProvider)),
          blockerScheduleTimerProvider.overrideWithValue(_Timers().call),
        ],
      );
      await app.settle();
      return app;
    }

    Future<void> tap(WidgetTester tester, Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    testWidgets('hidden where nothing can be blocked', (tester) async {
      final app = await open(
        tester,
        caps: BlockerCapabilities.unavailable,
        kind: TfPlatformKind.desktop,
      );
      expect(find.byKey(const ValueKey('blocker-schedule')), findsNothing);
      await app.dispose();
    });

    testWidgets(
        'off by default, with the honest limit; on shows days and times',
        (tester) async {
      final app = await open(tester);
      expect(find.byKey(const ValueKey('blocker-schedule')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('blocker-schedule-limit')), findsOneWidget);
      expect(find.textContaining('Android may close it'), findsOneWidget);
      expect(
          find.byKey(const ValueKey('blocker-schedule-start')), findsNothing);

      await tap(tester, find.byKey(const ValueKey('blocker-schedule-toggle')));
      await app.settle();
      final s = app.container.read(blockerControllerProvider);
      expect(s.schedule.enabled, isTrue);
      // Monday 10:00 is inside the default window.
      expect(s.scheduleActive, isTrue);
      expect(
          find.byKey(const ValueKey('blocker-schedule-start')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('blocker-schedule-day-${DateTime.saturday}')),
        findsOneWidget,
      );
      expect(
        (tester.widget(find.byKey(const ValueKey('blocker-schedule-line')))
                as Text)
            .data,
        startsWith('The schedule is on now, until 5:00'),
      );

      // Saturday joins the schedule.
      await tap(
          tester,
          find.byKey(
              const ValueKey('blocker-schedule-day-${DateTime.saturday}')));
      await app.settle();
      expect(
        app.container
            .read(blockerControllerProvider)
            .schedule
            .weekdays
            .contains(DateTime.saturday),
        isTrue,
      );
      await app.dispose();
    });

    testWidgets('no days: says so', (tester) async {
      final app = await open(
        tester,
        prefs: _prefs(schedule: _workdays.copyWith(weekdays: {})),
      );
      expect(find.byKey(const ValueKey('blocker-schedule-no-days')),
          findsOneWidget);
      await app.dispose();
    });

    testWidgets('an overnight window says it runs past midnight',
        (tester) async {
      final app = await open(
        tester,
        prefs: _prefs(
          schedule: _workdays.copyWith(startMinute: 22 * 60, endMinute: 360),
        ),
      );
      expect(find.byKey(const ValueKey('blocker-schedule-overnight')),
          findsOneWidget);
      expect(
        (tester.widget(find.byKey(const ValueKey('blocker-schedule-line')))
                as Text)
            .data,
        startsWith('Next scheduled block:'),
      );
      await app.dispose();
    });

    testWidgets('360 px at 2x text: no overflow', (tester) async {
      final app = await open(
        tester,
        prefs: _prefs(),
        size: const Size(360, 3600),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      await tester
          .ensureVisible(find.byKey(const ValueKey('blocker-schedule-limit')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await app.dispose();
    });
  });
}
