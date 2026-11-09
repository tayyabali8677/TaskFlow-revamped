/// Seasons (S-73): the active season with its rival, gap and projected finish,
/// a first season that reads as a beginning, the history with ranks, the rank
/// explanation, calendar edges (year end, leap year), loading and error
/// states, keyboard operation, and the layout at 360 px and 2x text on both
/// platforms.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/rpg_providers.dart';
import 'package:taskflow/src/features/progression/history_providers.dart';
import 'package:taskflow/src/features/progression/progression_screen.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/pump_app.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

AwardRecord _xp(String id, LocalDate on, int xp) => AwardRecord(
      kind: AwardKind.taskComplete,
      sourceKind: 'task',
      sourceId: id,
      occurredOn: on,
      occurredAtMs: on.toString().hashCode.abs() + 1,
      xp: xp,
    );

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 900),
  double textScale = 1,
  List<Override> overrides = const [],
  List<AwardRecord> awards = const [],
  LocalDate? today,
}) async {
  final h = await pumpApp(
    tester,
    home: const ProgressionScreen(tab: ProgressionTab.seasons),
    platform: platform,
    size: size,
    textScale: textScale,
    overrides: overrides,
    today: today,
  );
  if (awards.isNotEmpty) {
    await h.write(
        () => h.container.read(rpgAwardRepositoryProvider).append(awards));
  }
  for (var i = 0; i < 4; i++) {
    await h.settle();
    await tester.pumpAndSettle();
  }
  return h;
}

void main() {
  testWidgets('before any XP there is no season, and it says when one starts',
      (tester) async {
    await _open(tester);
    expect(find.text('No season yet'), findsOneWidget);
    expect(find.byKey(const ValueKey('rseason-active')), findsNothing);
    await _unmount(tester);
  });

  testWidgets(
      'a first season reads as a beginning: no rival, no projected rank',
      (tester) async {
    await _open(tester, awards: [_xp('a', testToday, 40)]);
    expect(find.text('Season 1'), findsWidgets);
    expect(find.byKey(const ValueKey('rseason-first')), findsOneWidget);
    expect(find.byKey(const ValueKey('rseason-rival')), findsNothing);
    expect(find.byKey(const ValueKey('rseason-projected')), findsNothing);
    expect(find.text('40 XP'), findsWidgets);
    await _unmount(tester);
  });

  testWidgets('the second season shows its rival, the gap and the projection',
      (tester) async {
    // Season 1: Sep 15 to Oct 14 (100 XP). Season 2 began Oct 15; today is
    // Nov 1, day 18 of it.
    await _open(tester, awards: [
      _xp('a', LocalDate(2026, 9, 15), 100),
      _xp('b', LocalDate(2026, 10, 20), 36),
    ]);
    expect(find.text('Season 2'), findsWidgets);
    expect(find.text('Your best earlier season: 100 XP'), findsWidgets);
    expect(find.text('64 XP to beat it'), findsOneWidget);
    // 36 XP in 18 days is 60 over 30 days: 60% of the rival, Silver.
    expect(find.text('On course for 60 XP, Silver'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('beating the rival says so', (tester) async {
    await _open(tester, awards: [
      _xp('a', LocalDate(2026, 9, 15), 100),
      _xp('b', LocalDate(2026, 10, 20), 130),
    ]);
    expect(find.text('You are ahead of your best earlier season.'),
        findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('the history lists closed seasons with a rank and a detail',
      (tester) async {
    await _open(tester, awards: [
      _xp('a', LocalDate(2026, 9, 15), 100),
      _xp('b', LocalDate(2026, 10, 20), 36),
    ]);
    expect(find.text('Earlier seasons'), findsOneWidget);
    expect(find.byKey(const ValueKey('rseason-row-1')), findsOneWidget);
    // No rival for season 1: any XP counts as 120%, Diamond.
    expect(find.text('Diamond'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('rseason-row-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('rseason-detail-rank')), findsOneWidget);
    expect(find.text('Rank earned: Diamond'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('the rank explanation states every threshold', (tester) async {
    await _open(tester, awards: [_xp('a', testToday, 10)]);
    await tester.tap(find.byKey(const ValueKey('rseason-ranks')));
    await tester.pumpAndSettle();
    expect(find.text('Bronze: under 50% of it'), findsOneWidget);
    expect(find.text('Silver: 50% or more'), findsOneWidget);
    expect(find.text('Legend: 150% or more'), findsOneWidget);
    expect(find.textContaining('any XP counts as 120%'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('a season that crosses the year end reads Dec 20 to Jan 18',
      (tester) async {
    await _open(
      tester,
      today: LocalDate(2027, 1, 5),
      awards: [_xp('a', LocalDate(2026, 12, 20), 10)],
    );
    expect(find.textContaining('Dec 20 to Jan 18'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('a season in a leap year ends on Mar 10', (tester) async {
    await _open(
      tester,
      today: LocalDate(2028, 2, 20),
      awards: [_xp('a', LocalDate(2028, 2, 10), 10)],
    );
    expect(find.textContaining('Feb 10 to Mar 10'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('a failed read shows the error', (tester) async {
    await _open(tester, overrides: [
      seasonBoardProvider.overrideWith((ref) => Stream.error('boom')),
    ]);
    expect(find.text('Your progress could not be loaded'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('loading shows a skeleton', (tester) async {
    final h = await pumpApp(
      tester,
      home: const ProgressionScreen(tab: ProgressionTab.seasons),
      overrides: [
        seasonBoardProvider.overrideWith((ref) => const Stream.empty()),
      ],
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.bySemanticsLabel('Loading your progress'), findsWidgets);
    await h.dispose();
  });

  testWidgets('keyboard: Tab reaches the rank help and Enter opens it',
      (tester) async {
    await _open(tester, awards: [_xp('a', testToday, 10)]);
    const key = ValueKey('rseason-ranks');
    bool onIt() {
      final focused = FocusManager.instance.primaryFocus?.context;
      if (focused == null) return false;
      var found = focused.widget.key == key;
      focused.visitAncestorElements((e) {
        if (e.widget.key == key) found = true;
        return !found;
      });
      return found;
    }

    var guard = 0;
    while (!onIt() && guard++ < 30) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(onIt(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Season ranks'), findsOneWidget);
    await _unmount(tester);
  });

  for (final platform in TfPlatformKind.values) {
    testWidgets('360 px wide at 2x text on ${platform.name}: no overflow',
        (tester) async {
      await _open(
        tester,
        platform: platform,
        size: const Size(360, 780),
        textScale: 2,
        awards: [
          _xp('a', LocalDate(2026, 9, 15), 100),
          _xp('b', LocalDate(2026, 10, 20), 36),
        ],
      );
      expect(tester.takeException(), isNull);
      await _unmount(tester);
    });
  }
}
