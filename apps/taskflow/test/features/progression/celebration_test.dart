/// The celebration queue and overlay (S-75): local events only, queued in
/// priority order, auto-dismiss, dismissible, never blocking input, reduced
/// motion, the settings switch, a hidden module, placement on a phone, and
/// keyboard operation.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/rpg_providers.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';
import 'package:taskflow/src/features/onboarding/onboarding_providers.dart';
import 'package:taskflow/src/features/progression/celebration_controller.dart';
import 'package:taskflow/src/features/progression/celebration_host.dart';
import 'package:taskflow/src/features/progression/progression_providers.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/pump_app.dart';

/// A clock the test moves.
final class _Clock {
  DateTime now = DateTime(2026, 11, 1, 9);
  DateTime call() => now;
  void advance(Duration d) => now = now.add(d);
}

CelebrationEvent _ev(CelebrationKind k, String key,
        [int amount = 0, String label = '']) =>
    CelebrationEvent(kind: k, key: key, amount: amount, label: label);

class _Probe extends StatefulWidget {
  const _Probe();

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topLeft,
        child: TextButton(
          key: const ValueKey('behind'),
          onPressed: () => setState(() => taps++),
          child: Text('taps $taps'),
        ),
      );
}

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 900),
  double textScale = 1,
  _Clock? clock,
  List<Override> overrides = const [],
  void Function(ProgressionTab tab)? onView,
}) async {
  final c = clock ?? _Clock();
  final h = await pumpApp(
    tester,
    home: CelebrationHost(
      onView: onView,
      child: const _Probe(),
    ),
    platform: platform,
    size: size,
    textScale: textScale,
    overrides: [
      celebrationClockProvider.overrideWithValue(c.call),
      ...overrides,
    ],
  );
  return h;
}

CelebrationController _ctl(AppHarness h) =>
    h.container.read(celebrationControllerProvider.notifier);

void main() {
  group('the queue', () {
    testWidgets(
        'a local completion celebrates, a row that only arrives does not',
        (tester) async {
      final h = await _open(tester);
      // A row written without the awarder (the way sync applies it).
      await h.write(() async {
        final awards = h.container.read(rpgAwardRepositoryProvider);
        await awards.append([
          AwardRecord(
            kind: AwardKind.taskComplete,
            sourceKind: 'task',
            sourceId: 'remote',
            occurredOn: testToday,
            occurredAtMs: 1000,
            xp: 10,
          ),
        ]);
        await awards.recordBadge('first_task', on: testToday, at: testNow);
      });
      await h.settle();
      expect(h.container.read(celebrationControllerProvider).isIdle, isTrue);

      // A local one does.
      final t = await h.write(() => h.tasks.create(title: 'Write'));
      await h.write(() => h.tasks.setStatus(t.id, TaskStatus.completed));
      await h.settle();
      final q = h.container.read(celebrationControllerProvider);
      expect(q.isIdle, isFalse);
      await h.dispose();
    });

    testWidgets('four at once queue in priority order and all show in turn',
        (tester) async {
      final h = await _open(tester);
      _ctl(h).enqueue([
        _ev(CelebrationKind.xp, 'xp', 25),
        _ev(CelebrationKind.card, 'card:first_light', 0, 'first_light'),
        _ev(CelebrationKind.badge, 'badge:first_task', 0, 'first_task'),
        _ev(CelebrationKind.levelUp, 'level:2', 2),
      ]);
      await tester.pump();
      var q = h.container.read(celebrationControllerProvider);
      expect(q.visible.single.kind, CelebrationKind.levelUp);
      expect(q.pending.map((e) => e.kind), [
        CelebrationKind.badge,
        CelebrationKind.card,
        CelebrationKind.xp,
      ]);
      final seen = <CelebrationKind>[];
      for (var i = 0; i < 4; i++) {
        q = h.container.read(celebrationControllerProvider);
        seen.add(q.visible.single.kind);
        _ctl(h).dismiss(q.visible.single.key);
        await tester.pump();
      }
      expect(seen, [
        CelebrationKind.levelUp,
        CelebrationKind.badge,
        CelebrationKind.card,
        CelebrationKind.xp,
      ]);
      expect(h.container.read(celebrationControllerProvider).isIdle, isTrue);
      await h.dispose();
    });

    testWidgets('each leaves by itself after its time', (tester) async {
      final clock = _Clock();
      final h = await _open(tester, clock: clock);
      _ctl(h).enqueue([
        _ev(CelebrationKind.levelUp, 'level:2', 2),
        _ev(CelebrationKind.badge, 'badge:first_task', 0, 'first_task'),
      ]);
      await tester.pump();
      expect(find.byKey(const ValueKey('rcel-level:2')), findsOneWidget);
      clock.advance(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(find.byKey(const ValueKey('rcel-level:2')), findsNothing);
      expect(
          find.byKey(const ValueKey('rcel-badge:first_task')), findsOneWidget);
      clock.advance(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(h.container.read(celebrationControllerProvider).isIdle, isTrue);
      await h.dispose();
    });

    testWidgets('switched off in settings shows nothing, and clears the queue',
        (tester) async {
      final h = await _open(tester);
      _ctl(h).enqueue([_ev(CelebrationKind.levelUp, 'level:2', 2)]);
      await tester.pump();
      expect(find.byKey(const ValueKey('rcel-level:2')), findsOneWidget);
      await h.write(() =>
          h.container.read(celebrationsEnabledProvider.notifier).set(false));
      await tester.pump();
      expect(find.byKey(const ValueKey('rcel-level:2')), findsNothing);
      _ctl(h).enqueue([_ev(CelebrationKind.levelUp, 'level:3', 3)]);
      await tester.pump();
      expect(find.byKey(const ValueKey('rcel-level:3')), findsNothing);
      await h.dispose();
    });
  });

  group('the overlay', () {
    testWidgets('shows the words, dismisses on the close button',
        (tester) async {
      final h = await _open(tester);
      _ctl(h).enqueue([_ev(CelebrationKind.levelUp, 'level:4', 4)]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Level 4'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('rcel-dismiss')));
      await tester.pump();
      expect(find.text('Level 4'), findsNothing);
      await h.dispose();
    });

    testWidgets('never blocks input behind it', (tester) async {
      final h = await _open(tester);
      _ctl(h).enqueue([_ev(CelebrationKind.xp, 'xp', 10)]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('+10 XP'), findsOneWidget);
      // The button in the corner is outside the card and still works.
      await tester.tap(find.byKey(const ValueKey('behind')));
      await tester.pump();
      expect(find.text('taps 1'), findsOneWidget);
      // And the card's own area does not reach the button either way: only
      // the card is hit-testable in the overlay layer.
      final card = tester.getRect(find.byKey(const ValueKey('rcel-xp')));
      expect(card.width, lessThanOrEqualTo(440));
      await h.dispose();
    });

    testWidgets('an unknown badge or card key still reads and still leaves',
        (tester) async {
      final clock = _Clock();
      final h = await _open(tester, clock: clock);
      _ctl(h).enqueue([
        _ev(CelebrationKind.badge, 'badge:nope', 0, 'nope'),
      ]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Badge earned'), findsOneWidget);
      expect(tester.takeException(), isNull);
      clock.advance(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(find.text('Badge earned'), findsNothing);
      await h.dispose();
    });

    testWidgets('a card unlock turns the card over; "View" opens the cards',
        (tester) async {
      ProgressionTab? opened;
      final h = await _open(tester, onView: (t) => opened = t);
      final card = cardCatalogue.first;
      _ctl(h).enqueue([
        _ev(CelebrationKind.card, 'card:${card.key}', 0, card.key),
      ]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Card unlocked: ${card.name}'), findsOneWidget);
      expect(find.text(card.emoji), findsWidgets);
      await tester.tap(find.byKey(const ValueKey('rcel-view')));
      await tester.pump();
      expect(opened, ProgressionTab.cards);
      expect(h.container.read(celebrationControllerProvider).isIdle, isTrue);
      await h.dispose();
    });

    testWidgets('reduced motion: no movement, shown at once', (tester) async {
      final h = await pumpApp(
        tester,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: const CelebrationHost(child: _Probe()),
          ),
        ),
        overrides: [celebrationClockProvider.overrideWithValue(_Clock().call)],
      );
      _ctl(h).enqueue([_ev(CelebrationKind.levelUp, 'level:2', 2)]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('rcel-level:2')),
          matching: find.byType(Transform),
        ),
        findsNothing,
      );
      final opacity = tester.widget<Opacity>(find
          .descendant(
            of: find.byKey(const ValueKey('rcel-level:2')),
            matching: find.byType(Opacity),
          )
          .first);
      expect(opacity.opacity, 1);
      await h.dispose();
    });

    testWidgets('is a live region, so a screen reader hears it',
        (tester) async {
      final handle = tester.ensureSemantics();
      final h = await _open(tester);
      _ctl(h).enqueue([_ev(CelebrationKind.levelUp, 'level:2', 2)]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final node = tester
          .getSemantics(find.bySemanticsLabel(RegExp('^Celebration. Level 2')));
      expect(node.flagsCollection.isLiveRegion, isTrue);
      handle.dispose();
      await h.dispose();
    });

    testWidgets('a hidden Habits module shows no celebration', (tester) async {
      final h = await _open(tester, overrides: [
        moduleSelectionProvider.overrideWith(_HiddenHabits.new),
      ]);
      _ctl(h).enqueue([_ev(CelebrationKind.levelUp, 'level:2', 2)]);
      await tester.pump();
      expect(find.byKey(const ValueKey('rcel-level:2')), findsNothing);
      await h.dispose();
    });

    testWidgets('keyboard: Tab reaches the close button and Enter dismisses',
        (tester) async {
      final h = await _open(tester);
      _ctl(h).enqueue([_ev(CelebrationKind.levelUp, 'level:2', 2)]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      var guard = 0;
      bool onClose() {
        final focused = FocusManager.instance.primaryFocus?.context;
        if (focused == null) return false;
        var found = false;
        focused.visitAncestorElements((e) {
          if (e.widget.key == const ValueKey('rcel-dismiss')) found = true;
          return !found;
        });
        return found;
      }

      while (!onClose() && guard++ < 10) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(onClose(), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(find.byKey(const ValueKey('rcel-level:2')), findsNothing);
      await h.dispose();
    });
  });

  for (final platform in TfPlatformKind.values) {
    testWidgets(
        '360 px wide at 2x text on ${platform.name}: fits, sits at the top, '
        'clear of the bottom bar', (tester) async {
      final h = await _open(
        tester,
        platform: platform,
        size: const Size(360, 780),
        textScale: 2,
      );
      _ctl(h).enqueue([
        _ev(CelebrationKind.card, 'card:first_light', 0, 'first_light'),
      ]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      final rect =
          tester.getRect(find.byKey(const ValueKey('rcel-card:first_light')));
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(360));
      expect(rect.top, lessThan(200));
      // Nothing of it reaches the lowest 120 px, where the bottom bar and the
      // floating focus widget live.
      expect(rect.bottom, lessThan(780 - 120));
      if (platform == TfPlatformKind.android) {
        expect(rect.width, greaterThan(360 - 40));
      }
      await h.dispose();
    });
  }
}

class _HiddenHabits extends ModuleSelectionNotifier {
  @override
  Future<ModuleSelection> build() async =>
      ModuleSelection.all.withEnabled(AppModule.habits, false);
}
