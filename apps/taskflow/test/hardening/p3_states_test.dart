/// P3-T18: loading and error states exist on every P3 screen, at 360 px and 2x
/// text on both platform kinds. A failed load says what could not be loaded,
/// offers "Try again", and never leaks the exception text; a pending load is
/// never read as an empty state (no false zero); a retry that succeeds
/// replaces the error with the data.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/time_providers.dart';
import 'package:taskflow/src/features/calendar/calendar_providers.dart';
import 'package:taskflow/src/features/focus/focus_stats_providers.dart';
import 'package:taskflow/src/features/plan/energy_providers.dart';
import 'package:taskflow/src/features/plan/plan_providers.dart';
import 'package:taskflow/src/features/tasks/tasks_providers.dart';
import 'package:tf_data/tf_data.dart' show TaskRow;
import 'package:tf_ui/tf_ui.dart';

import '../features/focus/focus_harness.dart';
import 'hardening_support.dart';

const _secret = 'secret detail 4711';

Stream<Never> _fail() => Stream.error(StateError(_secret));

class _Case {
  const _Case(
    this.name,
    this.location,
    this.overrides, {
    this.emptyTexts = const [],
    this.preferences = const {},
    this.size = const Size(360, 1600),
  });

  final String name;
  final String location;

  /// Overrides that make the screen's data fail (or never arrive).
  final List<Override> Function(Stream<Never> Function() stream) overrides;

  /// Text of the screen's empty state, which must NOT show while loading.
  final List<String> emptyTexts;

  /// Written before the app starts.
  final Map<String, String> preferences;

  final Size size;
}

final _cases = <_Case>[
  _Case(
    'calendar week',
    '/calendar?view=week',
    (s) => [calendarTasksProvider.overrideWith((ref, w) => s())],
    emptyTexts: const [
      'Nothing is planned in this view. Tap a time to add a block.',
    ],
  ),
  _Case(
    'calendar month',
    '/calendar?view=month',
    (s) => [calendarTasksProvider.overrideWith((ref, w) => s())],
    emptyTexts: const [
      'Nothing is planned this month. Select a day to add a task.',
    ],
  ),
  _Case(
    'daily plan',
    '/plan?date=2026-11-02',
    (s) => [calendarTasksProvider.overrideWith((ref, w) => s())],
    emptyTexts: const [
      'Nothing is scheduled yet. Open the list, choose a task, then tap a '
          'time.',
    ],
  ),
  _Case(
    'daily plan list',
    '/plan?date=2026-11-02',
    (s) => [unscheduledProvider.overrideWith((ref, d) => s())],
    emptyTexts: const ['Nothing left to schedule for this day.'],
    // Wide enough for the list to sit beside the grid.
    size: const Size(1280, 900),
  ),
  _Case(
    'energy zones',
    '/plan/energy',
    (s) => [energyProfileProvider.overrideWith((ref) => s())],
    emptyTexts: const ['No energy zones yet'],
  ),
  _Case(
    'tasks board',
    '/tasks',
    (s) => [smartViewTasksProvider.overrideWith((ref, args) => s())],
    emptyTexts: const ['Nothing here yet.'],
    preferences: const {'view.tasks.mode': 'board'},
  ),
  _Case(
    'tasks table',
    '/tasks',
    (s) => [smartViewTasksProvider.overrideWith((ref, args) => s())],
    preferences: const {'view.tasks.mode': 'table'},
  ),
  _Case(
    'focus history',
    '/focus/history',
    (s) => [focusRangeRowsProvider.overrideWith((ref, r) => s())],
    emptyTexts: const ['No focus sessions yet', 'Nothing in this range'],
  ),
];

Future<FocusEnv> _open(
  WidgetTester tester,
  _Case c,
  Stream<Never> Function() stream,
  TfPlatformKind platform,
) async {
  final e = await openScreen(
    tester,
    c.location,
    platform: platform,
    size: c.size,
    withData: false,
    overrides: c.overrides(stream),
    preferences: c.preferences,
  );
  await tester.pump(const Duration(milliseconds: 300));
  return e;
}

void main() {
  for (final platform in TfPlatformKind.values) {
    for (final c in _cases) {
      testWidgets('${c.name}: a failed load offers a retry (${platform.name})',
          (tester) async {
        final e = await _open(tester, c, _fail, platform);
        expect(tester.takeException(), isNull);
        expect(find.text('Try again'), findsWidgets,
            reason: '${c.name} shows no retry');
        expect(find.textContaining(_secret), findsNothing,
            reason: '${c.name} leaks the exception text');
        expect(find.byType(TfErrorState), findsWidgets);
        await closeScreen(tester, e);
      });

      testWidgets(
          '${c.name}: a pending load is not an error or an empty state '
          '(${platform.name})', (tester) async {
        final never = StreamController<Never>.broadcast();
        addTearDown(never.close);
        final e = await _open(tester, c, () => never.stream, platform);
        expect(tester.takeException(), isNull);
        expect(find.text('Try again'), findsNothing);
        expect(find.byType(TfErrorState), findsNothing);
        for (final text in c.emptyTexts) {
          expect(find.text(text), findsNothing,
              reason: '${c.name} reads loading as "$text"');
        }
        await closeScreen(tester, e);
      });
    }
  }

  testWidgets('focus hub: a failed load offers a retry, never the exception',
      (tester) async {
    final e = await openScreen(
      tester,
      '/focus',
      size: const Size(360, 1600),
      withData: false,
      overrides: [
        focusSettingsStoreProvider.overrideWith(
          (ref) async => throw StateError(_secret),
        ),
      ],
    );
    expect(tester.takeException(), isNull);
    expect(find.text('The timer could not be loaded'), findsOneWidget);
    expect(find.text('Try again'), findsWidgets);
    expect(find.textContaining(_secret), findsNothing);
    await closeScreen(tester, e);
  });

  testWidgets('mini bar: a failed timer load shows nothing, not the error',
      (tester) async {
    final e = await openScreen(
      tester,
      '/tasks',
      size: const Size(360, 740),
      withData: false,
      overrides: [
        focusSettingsStoreProvider.overrideWith(
          (ref) async => throw StateError(_secret),
        ),
      ],
    );
    expect(tester.takeException(), isNull);
    expect(find.textContaining(_secret), findsNothing);
    expect(find.text('Focus timer'), findsNothing);
    await closeScreen(tester, e);
  });

  for (final platform in TfPlatformKind.values) {
    testWidgets('calendar week: Try again loads the data (${platform.name})',
        (tester) async {
      var fail = true;
      final e = await openScreen(
        tester,
        '/calendar?view=week',
        platform: platform,
        size: const Size(360, 1600),
        withData: false,
        overrides: [
          calendarTasksProvider.overrideWith(
            (ref, w) => fail
                ? Stream<List<TaskRow>>.error(StateError(_secret))
                : Stream<List<TaskRow>>.value(const <TaskRow>[]),
          ),
        ],
      );
      expect(find.text('Try again'), findsOneWidget);
      fail = false;
      await tester.tap(find.text('Try again'));
      await settleScreen(tester, e);
      expect(find.text('Try again'), findsNothing);
      expect(find.byType(TfErrorState), findsNothing);
      expect(tester.takeException(), isNull);
      await closeScreen(tester, e);
    });
  }
}
