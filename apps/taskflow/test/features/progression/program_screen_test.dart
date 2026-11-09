/// The 66-Day Reset (S-72): start, an idempotent check-in with a note, the
/// 66-cell grid and its states, past notes, the reset that is only ever a
/// typed, confirmed choice, history, the celebration on the 66th day, loading
/// and error states, and the layout at 360 px and 2x text on both platforms.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/rpg_providers.dart';
import 'package:taskflow/src/features/progression/celebration_controller.dart';
import 'package:taskflow/src/features/progression/program_screen.dart';
import 'package:taskflow/src/features/progression/progression_providers.dart';
import 'package:taskflow/src/features/progression/progression_screen.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/pump_app.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// Starts a program [startedDaysAgo] days ago and checks in on [checkedDays]
/// (1-based program days) before the screen opens.
Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 900),
  double textScale = 1,
  List<Override> overrides = const [],
  int? startedDaysAgo,
  List<int> checkedDays = const [],
}) async {
  final h = await pumpApp(
    tester,
    home: const ProgressionScreen(tab: ProgressionTab.program),
    platform: platform,
    size: size,
    textScale: textScale,
    overrides: overrides,
  );
  if (startedDaysAgo != null) {
    await h.write(() async {
      final repo = h.container.read(rpgProgramRepositoryProvider);
      final start = testToday.addDays(-startedDaysAgo);
      final p = await repo.start(startDate: start);
      for (final d in checkedDays) {
        await repo.checkIn(p.id, today: start.addDays(d - 1));
      }
    });
  }
  for (var i = 0; i < 4; i++) {
    await h.settle();
    await tester.pumpAndSettle();
  }
  return h;
}

RpgProgramRepository _repo(AppHarness h) =>
    h.container.read(rpgProgramRepositoryProvider);

Future<int> _rows(AppHarness h, String sql) => h.write(
    () async => (await h.db.customSelect(sql).getSingle()).read<int>('n'));

void main() {
  testWidgets('no program explains the idea and starts one today',
      (tester) async {
    final h = await _open(tester);
    expect(find.text('Build a habit in 66 days'), findsOneWidget);
    await tester.tap(find.text('Start today'));
    await tester.pumpAndSettle();
    await h.settle();
    await tester.pumpAndSettle();
    expect(find.text('Day 1 of 66'), findsOneWidget);
    expect(find.byKey(const ValueKey('rprog-grid')), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('check in with a note; a second check-in is the same day',
      (tester) async {
    final h = await _open(tester, startedDaysAgo: 0);
    await tester.tap(find.byKey(const ValueKey('rprog-checkin')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const ValueKey('rprog-note-field')), 'Felt good');
    await tester.tap(find.byKey(const ValueKey('rprog-checkin-save')));
    await tester.pumpAndSettle();
    await h.settle();
    await tester.pumpAndSettle();
    expect(find.text('1 day checked in'), findsOneWidget);
    expect(find.text('Checked in today'), findsOneWidget);
    // The button is off now, and the repository agrees if asked again.
    final program = (await h.write(() => _repo(h).currentProgram()))!;
    final again =
        await h.write(() => _repo(h).checkIn(program.id, today: testToday));
    expect(again.outcome, CheckInOutcome.alreadyCheckedIn);
    expect(await _rows(h, 'SELECT COUNT(*) n FROM rpg_program_days'), 1);
    await _unmount(tester);
  });

  testWidgets('the grid shows checked, missed, today and future days',
      (tester) async {
    await _open(tester, startedDaysAgo: 4, checkedDays: [1, 2, 4]);
    expect(find.text('Day 5 of 66'), findsOneWidget);
    expect(find.bySemanticsLabel('Day 1, checked in'), findsOneWidget);
    expect(find.bySemanticsLabel('Day 3, missed'), findsOneWidget);
    expect(find.bySemanticsLabel('Day 5, today, not checked in yet'),
        findsOneWidget);
    expect(find.bySemanticsLabel('Day 6, not yet'), findsOneWidget);
    expect(find.text('3 days checked in'), findsOneWidget);
    expect(find.text('1 day missed'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('a past day note can be read and edited', (tester) async {
    final h = await _open(tester, startedDaysAgo: 2, checkedDays: [1]);
    await tester.tap(find.byKey(const ValueKey('rprog-day-1')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const ValueKey('rprog-day-note-field')), 'Looking back');
    await tester.tap(find.byKey(const ValueKey('rprog-note-save')));
    await tester.pumpAndSettle();
    await h.settle();
    final program = (await h.write(() => _repo(h).currentProgram()))!;
    final days = await h.write(() => _repo(h).daysOf(program.id));
    expect(days.single.note, 'Looking back');
    await _unmount(tester);
  });

  testWidgets('missing days offers a reset but never resets by itself',
      (tester) async {
    final h = await _open(tester, startedDaysAgo: 6, checkedDays: [1]);
    expect(find.byKey(const ValueKey('rprog-nudge')), findsOneWidget);
    expect(await h.write(() => _repo(h).currentProgram()), isNotNull);
    await _unmount(tester);
  });

  testWidgets('one missed day does not even suggest a reset', (tester) async {
    await _open(tester, startedDaysAgo: 2, checkedDays: [1]);
    expect(find.byKey(const ValueKey('rprog-nudge')), findsNothing);
    await _unmount(tester);
  });

  testWidgets('reset needs the word typed, archives the program and keeps XP',
      (tester) async {
    final h = await _open(tester, startedDaysAgo: 2, checkedDays: [1, 2]);
    final xpBefore = await _rows(
        h, "SELECT COUNT(*) n FROM xp_events WHERE kind = 'program_check_in'");
    await tester.tap(find.byKey(const ValueKey('rprog-reset')));
    await tester.pumpAndSettle();
    expect(find.text('Reset the 66-day program?'), findsOneWidget);
    // The confirm button stays off until the word is typed.
    await tester.tap(find.text('Reset').last);
    await tester.pumpAndSettle();
    expect(find.text('Reset the 66-day program?'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).last, 'reset');
    await tester.pump();
    await tester.tap(find.text('Reset').last);
    await tester.pumpAndSettle();
    await h.settle();
    await tester.pumpAndSettle();
    expect(find.text('Build a habit in 66 days'), findsOneWidget);
    expect(find.text('Earlier programs'), findsOneWidget);
    expect(find.text('Reset'), findsWidgets);
    expect(
      await _rows(h,
          "SELECT COUNT(*) n FROM xp_events WHERE kind = 'program_check_in'"),
      xpBefore,
    );
    await _unmount(tester);
  });

  testWidgets('cancelling the reset changes nothing', (tester) async {
    final h = await _open(tester, startedDaysAgo: 1, checkedDays: [1]);
    await tester.tap(find.byKey(const ValueKey('rprog-reset')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await h.write(() => _repo(h).currentProgram()), isNotNull);
    await _unmount(tester);
  });

  testWidgets('the 66th check-in raises a celebration', (tester) async {
    final h = await _open(
      tester,
      startedDaysAgo: 65,
      checkedDays: [for (var d = 1; d <= 65; d++) d],
      overrides: [
        celebrationClockProvider.overrideWithValue(() => testNow),
      ],
    );
    expect(find.text('Day 66 of 66'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('rprog-checkin')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('rprog-checkin-save')));
    await tester.pumpAndSettle();
    await h.settle();
    await tester.pumpAndSettle();
    final program = (await h.write(() => _repo(h).currentProgram()))!;
    final queue = h.container.read(celebrationControllerProvider);
    final keys = [...queue.visible, ...queue.pending].map((e) => e.key);
    expect(keys, contains(programCompleteKey(program.id)));
    expect(find.text('All 66 days are checked in. Well done.'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('a failed read shows the error', (tester) async {
    await _open(tester, overrides: [
      programBoardProvider.overrideWith((ref) => Stream.error('boom')),
    ]);
    expect(find.text('Your progress could not be loaded'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('loading shows a skeleton', (tester) async {
    final h = await pumpApp(
      tester,
      home: const ProgressionScreen(tab: ProgressionTab.program),
      overrides: [
        programBoardProvider.overrideWith((ref) => const Stream.empty()),
      ],
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.bySemanticsLabel('Loading your progress'), findsWidgets);
    await h.dispose();
  });

  for (final platform in TfPlatformKind.values) {
    testWidgets('360 px wide at 2x text on ${platform.name}: the grid fits',
        (tester) async {
      await _open(
        tester,
        platform: platform,
        size: const Size(360, 780),
        textScale: 2,
        startedDaysAgo: 8,
        checkedDays: [1, 2, 3],
      );
      expect(tester.takeException(), isNull);
      final grid = tester.getSize(find.byKey(const ValueKey('rprog-grid')));
      expect(grid.width, lessThanOrEqualTo(360));
      await _unmount(tester);
    });
  }
}
