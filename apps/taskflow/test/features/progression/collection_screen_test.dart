/// The card collection (S-71): locked silhouettes, owned cards with their
/// date, rarity filters and progress, the detail sheet with the unlock hint,
/// the reveal in reduced motion, loading and error states, keyboard
/// operation, and the layout at 360 px and 2x text on both platforms.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/rpg_providers.dart';
import 'package:taskflow/src/features/progression/collection_screen.dart';
import 'package:taskflow/src/features/progression/progression_providers.dart';
import 'package:taskflow/src/features/progression/progression_screen.dart';
import 'package:taskflow/src/l10n/l10n.dart';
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
    home: const ProgressionScreen(tab: ProgressionTab.cards),
    platform: platform,
    size: size,
    textScale: textScale,
    overrides: overrides,
  );
  if (owned.isNotEmpty) {
    await h.write(() async {
      final awards = h.container.read(rpgAwardRepositoryProvider);
      for (final key in owned) {
        await awards.recordCard(key, on: testToday, at: testNow);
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
  final first = cardCatalogue.first;

  testWidgets('with nothing owned every card is a locked silhouette',
      (tester) async {
    await _open(tester);
    expect(find.text('0 of ${cardCatalogue.length} cards'), findsOneWidget);
    for (final card in cardCatalogue) {
      expect(find.byKey(ValueKey('rcard-${card.key}'), skipOffstage: false),
          findsOneWidget);
    }
    expect(find.text('Locked'), findsWidgets);
    expect(find.byIcon(Icons.lock_outline), findsWidgets);
    await _unmount(tester);
  });

  testWidgets('an owned card shows its art and the day it was earned',
      (tester) async {
    await _open(tester, owned: [first.key]);
    expect(find.text('1 of ${cardCatalogue.length} cards'), findsOneWidget);
    expect(find.text(first.emoji), findsWidgets);
    expect(find.textContaining('Earned'), findsWidgets);
    await _unmount(tester);
  });

  testWidgets('a locked card detail shows the hint, an owned one its story',
      (tester) async {
    await _open(tester, owned: [first.key]);
    final locked = cardCatalogue.firstWhere((c) => c.key != first.key);
    await tester.ensureVisible(find.byKey(ValueKey('rcard-${locked.key}')));
    await tester.tap(find.byKey(ValueKey('rcard-${locked.key}')));
    await tester.pumpAndSettle();
    expect(find.text('How to earn it'), findsOneWidget);
    expect(find.byKey(const ValueKey('rcard-detail-hint')), findsOneWidget);
    expect(find.text(locked.hint), findsOneWidget);
    await tester.tap(find.text('Close').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(ValueKey('rcard-${first.key}')));
    await tester.tap(find.byKey(ValueKey('rcard-${first.key}')));
    await tester.pumpAndSettle();
    expect(find.text(first.description), findsOneWidget);
    expect(find.byKey(const ValueKey('rcard-detail-earned')), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('filters by rarity and by owned state, and can come back',
      (tester) async {
    await _open(tester, owned: [first.key]);
    await tester.tap(find.byKey(const ValueKey('rcard-owned-owned')));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('rcard-${first.key}')), findsOneWidget);
    final other = cardCatalogue.firstWhere((c) => c.key != first.key);
    expect(find.byKey(ValueKey('rcard-${other.key}')), findsNothing);

    // Owned and a rarity that has no owned card: nothing matches.
    final emptyRarity = CardRarity.values.firstWhere((r) => r != first.rarity);
    await tester.tap(find.byKey(ValueKey('rcard-rarity-${emptyRarity.wire}')));
    await tester.pumpAndSettle();
    expect(find.text('No cards match'), findsOneWidget);
    await tester.tap(find.text('Show all cards'));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('rcard-${other.key}')), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('progress per rarity is written out', (tester) async {
    await _open(tester, owned: [first.key]);
    final total = cardCatalogue.where((c) => c.rarity == first.rarity).length;
    final name = rarityName(_l10n(tester), first.rarity);
    expect(find.text('$name: 1 of $total'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('a failed read shows the error with a retry', (tester) async {
    await _open(tester, overrides: [
      cardBoardProvider.overrideWith((ref) => Stream.error('boom')),
    ]);
    expect(find.text('Your progress could not be loaded'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('loading shows a skeleton', (tester) async {
    final h = await pumpApp(
      tester,
      home: const ProgressionScreen(tab: ProgressionTab.cards),
      overrides: [
        cardBoardProvider.overrideWith((ref) => const Stream.empty()),
      ],
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.bySemanticsLabel('Loading your progress'), findsWidgets);
    await h.dispose();
  });

  testWidgets('keyboard: Tab reaches a card and Enter opens its detail',
      (tester) async {
    await _open(tester);
    final key = ValueKey('rcard-${first.key}');
    bool onCard() {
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
    while (!onCard() && guard++ < 80) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(onCard(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('How to earn it'), findsOneWidget);
    await _unmount(tester);
  });

  group('the reveal', () {
    Future<void> pumpArt(WidgetTester tester, {required bool reduced}) =>
        tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: Scaffold(
                body: CardArt(card: first, owned: true, reveal: true),
              ),
            ),
          ),
        );

    testWidgets('moves when motion is allowed', (tester) async {
      await pumpArt(tester, reduced: false);
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        find.descendant(
            of: find.byType(CardArt), matching: find.byType(Transform)),
        findsWidgets,
      );
      await tester.pumpAndSettle();
    });

    testWidgets('only fades with reduced motion, and is done at once',
        (tester) async {
      await pumpArt(tester, reduced: true);
      await tester.pump();
      await tester.pump();
      expect(
        find.descendant(
            of: find.byType(CardArt), matching: find.byType(Transform)),
        findsNothing,
      );
      final opacity = tester.widget<Opacity>(find.descendant(
          of: find.byType(CardArt), matching: find.byType(Opacity)));
      expect(opacity.opacity, 1);
    });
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

AppLocalizations _l10n(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(CardsSection)));
