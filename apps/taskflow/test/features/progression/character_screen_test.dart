/// The character screen (S-70) on real data: the beginning state, level and
/// attributes, the stat sheet, hard mode with its confirm, recent XP, the
/// celebrations switch, loading and error states, keyboard operation, and the
/// layout at 360 px and 2x text on both platforms.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/rpg_providers.dart';
import 'package:taskflow/src/features/progression/progression_providers.dart';
import 'package:taskflow/src/features/progression/progression_screen.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/pump_app.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 900),
  double textScale = 1,
  List<Override> overrides = const [],
  Future<void> Function(AppHarness h)? seed,
}) async {
  final h = await pumpApp(
    tester,
    home: const ProgressionScreen(tab: ProgressionTab.character),
    platform: platform,
    size: size,
    textScale: textScale,
    overrides: overrides,
  );
  if (seed != null) {
    await seed(h);
    await h.settle();
  }
  for (var i = 0; i < 4; i++) {
    await h.settle();
    await tester.pumpAndSettle();
  }
  return h;
}

Future<void> _earn(AppHarness h, int tasks) async {
  for (var i = 0; i < tasks; i++) {
    final t = await h.write(() => h.tasks.create(title: 'Task $i'));
    await h.write(() => h.tasks.setStatus(t.id, TaskStatus.completed));
  }
}

void main() {
  testWidgets('a new character is a beginning, not an empty screen',
      (tester) async {
    await _open(tester);
    expect(find.byKey(const ValueKey('rpg-beginning')), findsOneWidget);
    expect(find.text('Level 1'), findsOneWidget);
    expect(find.text('Your story starts here'), findsOneWidget);
    for (final stat in ['Strength', 'Intelligence', 'Discipline', 'Wisdom']) {
      expect(find.text(stat), findsOneWidget);
    }
    expect(find.text('Focus'), findsWidgets);
    expect(find.text('Level 1 · 0 XP'), findsNWidgets(5));
    await _unmount(tester);
  });

  testWidgets('earned XP shows the level, totals and recent awards',
      (tester) async {
    final h = await _open(tester);
    await _earn(h, 2);
    expect(find.byKey(const ValueKey('rpg-beginning')), findsNothing);
    // Task XP plus whatever badge and card XP those completions unlocked.
    final ledger = await h.write(
      () => h.container.read(rpgAwardRepositoryProvider).ledger(),
    );
    expect(ledger.totalXp, greaterThanOrEqualTo(20));
    expect(find.text('${ledger.totalXp} XP in total'), findsOneWidget);
    expect(find.text('Task completed'), findsNWidgets(2));
    await _unmount(tester);
  });

  testWidgets('a stat opens a sheet that says what trains it', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const ValueKey('rpg-stat-focus')));
    await tester.pumpAndSettle();
    expect(find.text('What earns it'), findsOneWidget);
    expect(find.textContaining('one point for every five minutes'),
        findsOneWidget);
    await tester.tap(find.text('Close').last);
    await tester.pumpAndSettle();
    expect(find.text('What earns it'), findsNothing);
    await _unmount(tester);
  });

  testWidgets('hard mode asks first, then shows lives from the events',
      (tester) async {
    final h = await _open(tester);
    expect(find.byKey(const ValueKey('rpg-lives')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('rpg-hard-switch')));
    await tester.pumpAndSettle();
    expect(find.text('Turn on hard mode?'), findsOneWidget);
    // Cancel changes nothing.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('rpg-lives')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('rpg-hard-switch')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Turn on'));
    await tester.pumpAndSettle();
    await h.settle();
    await tester.pumpAndSettle();
    expect(find.text('3 lives left'), findsOneWidget);
    expect(find.text('0 clean days in a row'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('rpg-hard-switch')));
    await tester.pumpAndSettle();
    expect(find.text('Turn off hard mode?'), findsOneWidget);
    await tester.tap(find.text('Turn off'));
    await tester.pumpAndSettle();
    await h.settle();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('rpg-lives')), findsNothing);
    await _unmount(tester);
  });

  testWidgets('a failed hard mode change says so and changes nothing',
      (tester) async {
    final h = await _open(tester);
    await h.write(() => h.db.close());
    await tester.tap(find.byKey(const ValueKey('rpg-hard-switch')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Turn on'));
    await tester.pumpAndSettle();
    expect(find.text('Hard mode could not be changed. Nothing was changed.'),
        findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('the celebrations switch is a device preference', (tester) async {
    final h = await _open(tester);
    expect(h.container.read(celebrationsEnabledProvider).value, isTrue);
    await tester.tap(find.byKey(const ValueKey('rpg-celebrations-switch')));
    await tester.pumpAndSettle();
    await h.settle();
    expect(h.container.read(celebrationsEnabledProvider).value, isFalse);
    expect(
      await h.write(() => h.container
          .read(localPreferencesProvider)
          .get('celebrations.enabled')),
      'false',
    );
    await _unmount(tester);
  });

  testWidgets(
      'the summary counts what is owned and says the first season has not begun',
      (tester) async {
    await _open(tester);
    expect(find.text('0 of ${cardCatalogue.length} cards'), findsOneWidget);
    expect(find.text('0 of ${badgeCatalogue.length} badges'), findsOneWidget);
    expect(find.byKey(const ValueKey('rpg-season-none')), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('a section that fails shows its own error and the rest stays',
      (tester) async {
    await _open(tester, overrides: [
      recentAwardsProvider.overrideWith((ref) => Stream.error('boom')),
    ]);
    expect(find.text('Your progress could not be loaded'), findsOneWidget);
    expect(find.byKey(const ValueKey('rpg-identity')), findsOneWidget);
    expect(find.byKey(const ValueKey('rpg-stats')), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('loading shows skeletons, not a blank screen', (tester) async {
    final h = await pumpApp(
      tester,
      home: const ProgressionScreen(tab: ProgressionTab.character),
      overrides: [
        characterProvider.overrideWith((ref) => const Stream.empty()),
      ],
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.bySemanticsLabel('Loading your progress'), findsWidgets);
    await h.dispose();
  });

  testWidgets('keyboard: Tab reaches a stat and Enter opens its sheet',
      (tester) async {
    await _open(tester);
    bool onStrength() {
      final focused = FocusManager.instance.primaryFocus?.context;
      if (focused == null) return false;
      var found = false;
      focused.visitAncestorElements((e) {
        if (e.widget.key == const ValueKey('rpg-stat-strength')) found = true;
        return !found;
      });
      return found || focused.widget.key == const ValueKey('rpg-stat-strength');
    }

    var guard = 0;
    while (!onStrength() && guard++ < 60) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(onStrength(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('What earns it'), findsOneWidget);
    await _unmount(tester);
  });

  for (final platform in TfPlatformKind.values) {
    testWidgets(
        '360 px wide at 2x text on ${platform.name}: no overflow and '
        'the level and attributes come first', (tester) async {
      await _open(
        tester,
        platform: platform,
        size: const Size(360, 780),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      final level = tester.getTopLeft(find.byKey(const ValueKey('rpg-level')));
      final stats = tester.getTopLeft(find.byKey(const ValueKey('rpg-stats')));
      final hard =
          tester.getTopLeft(find.byKey(const ValueKey('rpg-hard-mode')));
      expect(level.dy, lessThan(stats.dy));
      expect(stats.dy, lessThan(hard.dy));
      await _unmount(tester);
    });
  }
}
