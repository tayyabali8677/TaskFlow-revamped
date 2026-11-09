/// Achievements (S-74): every badge rendered, earned or not, with progress,
/// tier words and shapes, filters, the detail with the exact condition,
/// loading and error states, keyboard operation, and the layout at 360 px and
/// 2x text on both platforms.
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
  List<String> owned = const [],
}) async {
  final h = await pumpApp(
    tester,
    home: const ProgressionScreen(tab: ProgressionTab.achievements),
    platform: platform,
    size: size,
    textScale: textScale,
    overrides: overrides,
  );
  if (owned.isNotEmpty) {
    await h.write(() async {
      final awards = h.container.read(rpgAwardRepositoryProvider);
      for (final key in owned) {
        await awards.recordBadge(key, on: testToday, at: testNow);
      }
    });
  }
  for (var i = 0; i < 4; i++) {
    await h.settle();
    await tester.pumpAndSettle();
  }
  return h;
}

void main() {
  final first = badgeCatalogue.first;

  testWidgets('nothing earned: every badge still renders, with its progress',
      (tester) async {
    await _open(tester);
    expect(find.text('0 of ${badgeCatalogue.length} earned, 0% complete'),
        findsWidgets);
    for (final b in badgeCatalogue) {
      expect(find.byKey(ValueKey('rbadge-${b.key}'), skipOffstage: false),
          findsOneWidget);
    }
    expect(find.textContaining(' of ${first.target}'), findsWidgets);
    await _unmount(tester);
  });

  testWidgets('an earned badge shows its date and counts in the summary',
      (tester) async {
    await _open(tester, owned: [first.key]);
    final total = badgeCatalogue.length;
    final pct = 100 ~/ total;
    expect(find.text('1 of $total earned, $pct% complete'), findsWidgets);
    expect(find.textContaining('Earned'), findsWidgets);
    await _unmount(tester);
  });

  testWidgets('tiers are words and shapes, with counts by tier',
      (tester) async {
    await _open(tester, owned: [first.key]);
    final inTier = badgeCatalogue.where((b) => b.tier == first.tier).length;
    expect(find.text('Bronze: 1 of $inTier'), findsOneWidget);
    expect(find.byIcon(Icons.circle_outlined), findsWidgets);
    expect(find.byIcon(Icons.diamond_outlined), findsWidgets);
    await _unmount(tester);
  });

  testWidgets('the detail states the exact condition', (tester) async {
    await _open(tester);
    await tester.ensureVisible(find.byKey(ValueKey('rbadge-${first.key}')));
    await tester.tap(find.byKey(ValueKey('rbadge-${first.key}')));
    await tester.pumpAndSettle();
    expect(find.text('What it takes'), findsOneWidget);
    expect(
      find.text('${first.description} Needs ${first.target}.'),
      findsOneWidget,
    );
    expect(
        find.byKey(const ValueKey('rbadge-detail-progress')), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('filters by tier and by earned state; empty result recovers',
      (tester) async {
    await _open(tester, owned: [first.key]);
    await tester.tap(find.byKey(const ValueKey('rbadge-state-earned')));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('rbadge-${first.key}')), findsOneWidget);
    final other = badgeCatalogue.firstWhere((b) => b.key != first.key);
    expect(find.byKey(ValueKey('rbadge-${other.key}')), findsNothing);

    final otherTier = BadgeTier.values.firstWhere((t) => t != first.tier);
    await tester.tap(find.byKey(ValueKey('rbadge-tier-${otherTier.wire}')));
    await tester.pumpAndSettle();
    expect(find.text('No badges match'), findsOneWidget);
    await tester.tap(find.text('Show all badges'));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('rbadge-${other.key}')), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('measured facts show progress toward a badge', (tester) async {
    await _open(tester, overrides: [
      badgeBoardProvider.overrideWith(
        (ref) => Stream.value(
          const BadgeBoard(
            owned: {},
            facts: BadgeFacts(tasksCompleted: 1),
          ),
        ),
      ),
    ]);
    final def = badgeCatalogue
        .firstWhere((b) => b.measure(const BadgeFacts(tasksCompleted: 1)) == 1);
    final p = BadgeEvaluator.progress(def, const BadgeFacts(tasksCompleted: 1));
    expect(find.text('${p.current} of ${p.target}'), findsWidgets);
    await _unmount(tester);
  });

  testWidgets('a failed read shows the error with a retry', (tester) async {
    await _open(tester, overrides: [
      badgeBoardProvider.overrideWith((ref) => Stream.error('boom')),
    ]);
    expect(find.text('Your progress could not be loaded'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('loading shows a skeleton', (tester) async {
    final h = await pumpApp(
      tester,
      home: const ProgressionScreen(tab: ProgressionTab.achievements),
      overrides: [
        badgeBoardProvider.overrideWith((ref) => const Stream.empty()),
      ],
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.bySemanticsLabel('Loading your progress'), findsWidgets);
    await h.dispose();
  });

  testWidgets('keyboard: Tab reaches a badge and Enter opens its detail',
      (tester) async {
    await _open(tester);
    final key = ValueKey('rbadge-${first.key}');
    bool onTile() {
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
    while (!onTile() && guard++ < 80) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(onTile(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('What it takes'), findsOneWidget);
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
        owned: [first.key],
      );
      expect(tester.takeException(), isNull);
      await _unmount(tester);
    });
  }
}
