/// P16-K1: the Today schedule's now line moves once a minute (and not under
/// reduced motion), planned blocks offer a focus session and the running one
/// shows on the timeline, and the mini calendar's days open in Calendar by
/// pointer, keyboard and screen reader.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/di/time_providers.dart';
import 'package:taskflow/src/features/dashboard/dashboard_model.dart';
import 'package:taskflow/src/features/dashboard/today_board_providers.dart';
import 'package:taskflow/src/features/focus/focus_controller.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';
import 'package:taskflow/src/features/onboarding/onboarding_providers.dart';
import 'package:taskflow/src/features/today/today_screen.dart';
import 'package:taskflow/src/router/app_router.dart';

import '../../support/pump_app.dart';
import '../../support/seed.dart';

/// A timer the test fires by hand; it records how long it was asked to wait.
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
  final List<_HandTimer> made = [];

  Timer call(Duration wait, void Function() fire) {
    final t = _HandTimer(wait, fire);
    made.add(t);
    return t;
  }

  _HandTimer get last => made.last;
  int get active => made.where((t) => t.isActive).length;
}

class _Hidden extends ModuleSelectionNotifier {
  _Hidden(this.off);

  final Set<AppModule> off;

  @override
  Future<ModuleSelection> build() async {
    var s = ModuleSelection.all;
    for (final m in off) {
      s = s.withEnabled(m, false);
    }
    return s;
  }
}

Finder key(String k) => find.byKey(ValueKey(k));

/// Text with any narrow or no-break space read as a plain space.
Finder plain(String text) => find.byWidgetPredicate(
      (w) => w is Text && w.data?.replaceAll(RegExp('[  ]'), ' ') == text,
    );

Future<void> _block(Seeder s, String title, int startMinute,
    {int estimate = 60}) async {
  final c = s.container;
  final task = await c
      .read(taskRepositoryProvider)
      .create(title: title, estimateMinutes: estimate);
  await c
      .read(schedulingRepositoryProvider)
      .scheduleBlock(task.id, date: testToday, startMinute: startMinute);
}

Future<AppHarness> _open(
  WidgetTester t, {
  required DateTime Function() clock,
  _Timers? timers,
  TodayLayout layout = TodayLayout.balanced,
  Future<void> Function(Seeder s)? seed,
  List<Override> overrides = const [],
  bool useApp = false,
}) async {
  final app = await pumpApp(
    t,
    home: useApp ? null : const TodayScreen(),
    useApp: useApp,
    size: const Size(1440, 2600),
    clock: clock,
    now: DateTime(2026, 11, 1, 11, 10),
    overrides: [
      // A moving clock, but the day pinned: the real day provider's
      // midnight timer would outlive the test.
      todayProvider.overrideWithValue(testToday),
      if (timers != null) minuteTimerProvider.overrideWithValue(timers.call),
      ...overrides,
    ],
    seed: (s) async {
      final store = await s.container.read(preferenceStoreProvider.future);
      await store.set(todayLayoutPreferenceKey, layout.name);
      await seed?.call(s);
    },
  );
  if (useApp) {
    app.container.read(appRouterProvider).go('/today');
  }
  await app.settle();
  await t.pumpAndSettle();
  return app;
}

/// Stops the session, so the timer's second ticker does not outlive the test.
Future<void> _stopFocus(WidgetTester t, AppHarness app) async {
  await app
      .write(() => app.container.read(focusControllerProvider.notifier).stop());
  await t.pumpAndSettle();
}

void tw(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      await body(t);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 12));
    });

void main() {
  test('the wait runs to the next whole minute, never zero', () {
    expect(untilNextMinute(DateTime(2026, 11, 1, 11, 10, 30)),
        const Duration(seconds: 30));
    expect(untilNextMinute(DateTime(2026, 11, 1, 11, 10, 59, 999)),
        const Duration(milliseconds: 1));
    expect(untilNextMinute(DateTime(2026, 11, 1, 11, 10)),
        const Duration(minutes: 1));
  });

  group('now line', () {
    tw('moves at each new minute, one timer at a time', (t) async {
      var now = DateTime(2026, 11, 1, 11, 10, 30);
      final timers = _Timers();
      await _open(
        t,
        clock: () => now,
        timers: timers,
        seed: (s) => _block(s, 'Plan sprint', 9 * 60),
      );
      expect(plain('Now, 11:10 AM'), findsOneWidget);
      expect(timers.active, 1);
      expect(timers.last.wait, const Duration(seconds: 30));

      now = DateTime(2026, 11, 1, 11, 11);
      timers.last.fire();
      await t.pump();
      expect(plain('Now, 11:11 AM'), findsOneWidget);
      expect(plain('Now, 11:10 AM'), findsNothing);
      // Re-armed for the next whole minute; the fired one is spent.
      expect(timers.last.wait, const Duration(minutes: 1));
      expect(timers.made.length, 2);
    });

    tw('passes an entry when its start goes by', (t) async {
      var now = DateTime(2026, 11, 1, 11, 59, 30);
      final timers = _Timers();
      await _open(
        t,
        clock: () => now,
        timers: timers,
        seed: (s) => _block(s, 'Lunch walk', 12 * 60, estimate: 30),
      );
      final block = find.text('Lunch walk');
      expect(t.getTopLeft(key('today-now-line')).dy,
          lessThan(t.getTopLeft(block).dy));
      now = DateTime(2026, 11, 1, 12, 1);
      timers.last.fire();
      await t.pump();
      expect(t.getTopLeft(key('today-now-line')).dy,
          greaterThan(t.getTopLeft(block).dy));
    });

    tw('stays still under reduced motion: no timer at all', (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final timers = _Timers();
      await _open(
        t,
        clock: () => DateTime(2026, 11, 1, 11, 10, 30),
        timers: timers,
        seed: (s) => _block(s, 'Plan sprint', 9 * 60),
      );
      expect(plain('Now, 11:10 AM'), findsOneWidget);
      expect(timers.made, isEmpty);
    });

    tw('the timer ends with the panel', (t) async {
      final timers = _Timers();
      await _open(
        t,
        clock: () => DateTime(2026, 11, 1, 11, 10, 30),
        timers: timers,
        seed: (s) => _block(s, 'Plan sprint', 9 * 60),
      );
      expect(timers.active, 1);
      await t.pumpWidget(const SizedBox());
      expect(timers.active, 0);
    });
  });

  group('planned focus', () {
    tw('a block that has not ended offers Focus; it starts the session',
        (t) async {
      final handle = t.ensureSemantics();
      final app = await _open(
        t,
        clock: () => DateTime(2026, 11, 1, 11, 10),
        timers: _Timers(),
        seed: (s) async {
          await _block(s, 'Done earlier', 8 * 60, estimate: 30);
          await _block(s, 'Write report', 14 * 60);
        },
      );
      // The 8:00 block has ended: no button there.
      expect(
          find.bySemanticsLabel('Start focus on Done earlier'), findsNothing);
      final button = find.bySemanticsLabel('Start focus on Write report');
      expect(button, findsOneWidget);
      await t.tap(button);
      await app.settle();
      await t.pumpAndSettle();
      final timer = app.container.read(focusControllerProvider).value!.timer;
      expect(timer.isActive, isTrue);
      expect(timer.taskTitle, 'Write report');
      // The session is on the timeline now, until its planned end (25 min).
      expect(key('today-schedule-live-focus'), findsOneWidget);
      expect(plain('Focus until 11:35 AM'), findsOneWidget);
      // Its block no longer offers a second session.
      expect(
          find.bySemanticsLabel('Start focus on Write report'), findsNothing);
      await _stopFocus(t, app);
      handle.dispose();
    });

    tw('a running session shows even on an otherwise empty day', (t) async {
      final app = await _open(
        t,
        clock: () => DateTime(2026, 11, 1, 11, 10),
        timers: _Timers(),
      );
      expect(
          find.text('Nothing is planned at a set time today.'), findsOneWidget);
      await app.write(() => app.container
          .read(focusControllerProvider.notifier)
          .start(taskTitle: 'Inbox zero'));
      await app.settle();
      await t.pumpAndSettle();
      expect(key('today-schedule-live-focus'), findsOneWidget);
      expect(find.text('Inbox zero'), findsOneWidget);
      expect(
          find.text('Nothing is planned at a set time today.'), findsNothing);
      await _stopFocus(t, app);
    });

    tw('with Focus switched off there is no Focus button', (t) async {
      final handle = t.ensureSemantics();
      await _open(
        t,
        clock: () => DateTime(2026, 11, 1, 11, 10),
        timers: _Timers(),
        overrides: [
          moduleSelectionProvider
              .overrideWith(() => _Hidden({AppModule.focus})),
        ],
        seed: (s) => _block(s, 'Write report', 14 * 60),
      );
      expect(find.text('Write report'), findsOneWidget);
      expect(
          find.bySemanticsLabel('Start focus on Write report'), findsNothing);
      handle.dispose();
    });
  });

  group('mini calendar', () {
    String location(AppHarness app) =>
        app.container.read(appRouterProvider).state.uri.toString();

    tw('a tap on a day opens that day in Calendar', (t) async {
      final app = await _open(
        t,
        clock: () => DateTime(2026, 11, 1, 11, 10),
        timers: _Timers(),
        layout: TodayLayout.full,
        useApp: true,
      );
      final day = key('today-mini-day-2026-11-18');
      await t.ensureVisible(day);
      await t.pumpAndSettle();
      await t.tap(day);
      await app.settle();
      await t.pumpAndSettle();
      expect(location(app), '/calendar?view=week&date=2026-11-18');
    });

    tw('keyboard: arrows choose a day, Enter opens it', (t) async {
      final app = await _open(
        t,
        clock: () => DateTime(2026, 11, 1, 11, 10),
        timers: _Timers(),
        layout: TodayLayout.full,
        useApp: true,
      );
      final frame = key('today-mini-month-frame');
      await t.ensureVisible(frame);
      await t.pumpAndSettle();
      Focus.of(t.element(key('today-mini-month'))).requestFocus();
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown); // Nov 8
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight); // Nov 9
      await t.sendKeyEvent(LogicalKeyboardKey.arrowUp); // Nov 2
      await t.sendKeyEvent(LogicalKeyboardKey.arrowUp); // outside: stays
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await app.settle();
      await t.pumpAndSettle();
      expect(location(app), '/calendar?view=week&date=2026-11-02');
    });

    tw('End goes to the last day; Space opens it', (t) async {
      final app = await _open(
        t,
        clock: () => DateTime(2026, 11, 1, 11, 10),
        timers: _Timers(),
        layout: TodayLayout.full,
        useApp: true,
      );
      await t.ensureVisible(key('today-mini-month-frame'));
      await t.pumpAndSettle();
      Focus.of(t.element(key('today-mini-month'))).requestFocus();
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.end);
      await t.sendKeyEvent(LogicalKeyboardKey.space);
      await app.settle();
      await t.pumpAndSettle();
      expect(location(app), '/calendar?view=week&date=2026-11-30');
    });

    tw('screen reader: one control that names the chosen day, steps and opens',
        (t) async {
      final handle = t.ensureSemantics();
      final app = await _open(
        t,
        clock: () => DateTime(2026, 11, 1, 11, 10),
        timers: _Timers(),
        layout: TodayLayout.full,
        useApp: true,
      );
      final grid = find.bySemanticsLabel(
        RegExp(r'^Days of this month\. Chosen day: .*November 1, today'),
      );
      expect(grid, findsOneWidget);
      final data = t.getSemantics(grid).getSemanticsData();
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      expect(data.hasAction(SemanticsAction.increase), isTrue);
      // The first of the month cannot step back into October.
      expect(data.hasAction(SemanticsAction.decrease), isFalse);
      t.semantics
          .increase(find.semantics.byLabel(RegExp(r'^Days of this month')));
      await t.pump();
      expect(
        find.bySemanticsLabel(
            RegExp(r'^Days of this month\. Chosen day: .*November 2,')),
        findsOneWidget,
      );
      t.semantics.tap(find.semantics.byLabel(RegExp(r'^Days of this month')));
      await app.settle();
      await t.pumpAndSettle();
      expect(location(app), '/calendar?view=week&date=2026-11-02');
      handle.dispose();
    });

    tw('the days carry no tap action of their own', (t) async {
      final handle = t.ensureSemantics();
      await _open(
        t,
        clock: () => DateTime(2026, 11, 1, 11, 10),
        timers: _Timers(),
        layout: TodayLayout.full,
      );
      final day = t.getSemantics(
          find.bySemanticsLabel(RegExp(r'November 18, nothing planned')));
      expect(day.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
      handle.dispose();
    });
  });
}
