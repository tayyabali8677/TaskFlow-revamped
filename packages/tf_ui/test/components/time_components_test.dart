import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';
import '../support/time_support.dart';

Finder _ring(TfColorSet c) => find.byWidgetPredicate(
      (w) =>
          w is DecoratedBox &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration)
                  .boxShadow
                  ?.any((s) => s.color == c.focusRing) ==
              true,
    );

void main() {
  group('TfEnergyBand', () {
    for (final level in TfEnergyLevel.values) {
      testWidgets('${level.name} shows its label and the energy icon',
          (tester) async {
        await tester.pumpWidget(
          tfHarness(
            SizedBox(
              width: 240,
              height: 60,
              child: TfEnergyBand(level: level, label: 'Level ${level.name}'),
            ),
          ),
        );
        expect(find.text('Level ${level.name}'), findsOneWidget);
        expect(find.byIcon(TfIcons.energy), findsOneWidget);
      });
    }

    testWidgets('levels have different fills in both themes', (tester) async {
      for (final c in [TfColorSet.light, TfColorSet.dark]) {
        final fills = {
          for (final l in TfEnergyLevel.values) TfEnergyBand.fillFor(c, l),
        };
        expect(fills, hasLength(3));
      }
    });

    testWidgets('current, editing and conflict change the edge',
        (tester) async {
      Future<Color?> top(
          {bool current = false,
          bool conflict = false,
          bool editing = false}) async {
        await tester.pumpWidget(
          tfHarness(
            SizedBox(
              width: 200,
              height: 40,
              child: TfEnergyBand(
                level: TfEnergyLevel.good,
                label: 'Good',
                current: current,
                conflict: conflict,
                editing: editing,
              ),
            ),
          ),
        );
        final box = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byType(TfEnergyBand),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        return ((box.decoration as BoxDecoration).border as BoxBorder)
            .top
            .color;
      }

      const c = TfColorSet.light;
      expect(await top(), c.borderDivider);
      expect(await top(current: true), c.primary);
      expect(await top(conflict: true), c.dangerFill);
      expect(await top(editing: true), c.borderStrong);
    });

    testWidgets('speaks its full description', (tester) async {
      final h = tester.ensureSemantics();
      await tester.pumpWidget(
        tfHarness(
          const SizedBox(
            width: 200,
            height: 40,
            child: TfEnergyBand(
              level: TfEnergyLevel.peak,
              label: 'Peak',
              semanticLabel: 'Peak energy, 9:00 to 12:00',
            ),
          ),
        ),
      );
      expect(
          find.bySemanticsLabel('Peak energy, 9:00 to 12:00'), findsOneWidget);
      h.dispose();
    });

    testWidgets('a thin band does not overflow', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          const SizedBox(
            width: 60,
            height: 6,
            child: TfEnergyBand(level: TfEnergyLevel.low, label: 'Low energy'),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('TfBlockChip', () {
    Widget chip(TfTimeBlock b,
            {bool selected = false, VoidCallback? onTap, double h = 56}) =>
        SizedBox(
          width: 160,
          height: h,
          child: TfBlockChip(block: b, selected: selected, onTap: onTap),
        );

    testWidgets('shows title and time and reports taps', (tester) async {
      var taps = 0;
      await tester.pumpWidget(tfHarness(chip(block('a'), onTap: () => taps++)));
      expect(find.text('Task a'), findsOneWidget);
      expect(find.text('540 to 600'), findsOneWidget);
      await tester.tap(find.text('Task a'));
      expect(taps, 1);
    });

    testWidgets('a short chip clips instead of overflowing', (tester) async {
      await tester.pumpWidget(tfHarness(chip(block('a'), h: 20)));
      expect(tester.takeException(), isNull);
    });

    testWidgets('kinds show their marker; tasks do not', (tester) async {
      await tester
          .pumpWidget(tfHarness(chip(block('a', kind: TfBlockKind.recurring))));
      expect(find.byIcon(TfIcons.recurring), findsOneWidget);
      await tester.pumpWidget(
          tfHarness(chip(block('a', kind: TfBlockKind.focusSession))));
      expect(find.byIcon(TfIcons.estimate), findsOneWidget);
      await tester.pumpWidget(tfHarness(chip(block('a'))));
      expect(find.byIcon(TfIcons.recurring), findsNothing);
    });

    testWidgets('completed blocks are struck through', (tester) async {
      const done = TfTimeBlock(
        id: 'x',
        title: 'Done',
        startMinute: 0,
        endMinute: 30,
        semanticLabel: 'Done',
        completed: true,
      );
      await tester.pumpWidget(tfHarness(chip(done)));
      final text = tester.widget<Text>(find.text('Done'));
      expect(text.style!.decoration, TextDecoration.lineThrough);
    });

    testWidgets('neutral and coloured accents', (tester) async {
      await tester.pumpWidget(
        tfHarness(chip(block('a', color: const Color(0xFF16A34A)))),
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is ColoredBox && w.color == const Color(0xFF16A34A),
        ),
        findsOneWidget,
      );
    });

    testWidgets('dark theme renders', (tester) async {
      await tester.pumpWidget(
        tfHarness(
            chip(block('a', color: const Color(0xFF2563EB)), selected: true),
            brightness: Brightness.dark),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('TfWeekStrip', () {
    List<TfWeekStripDay> days() => [
          for (var i = 0; i < 7; i++)
            TfWeekStripDay(
              weekdayText: 'D$i',
              dayText: '${i + 2}',
              semanticLabel: 'Day ${i + 2}${i == 1 ? ', today' : ''}',
              isToday: i == 1,
              contentCount: i,
              disabled: i == 6,
            ),
        ];

    Widget strip(List<int> picked, {int selected = 0}) => TfWeekStrip(
          days: days(),
          selectedIndex: selected,
          onSelect: picked.add,
          label: 'Days of this week',
        );

    testWidgets('tap selects; a disabled day does not', (tester) async {
      final picked = <int>[];
      await tester.pumpWidget(
          tfHarness(strip(picked), platform: TargetPlatform.android));
      await tester.tap(find.text('4'));
      await tester.tap(find.text('8'));
      expect(picked, [2]);
    });

    testWidgets('cells are at least 48px tall', (tester) async {
      await tester.pumpWidget(
        tfHarness(strip([]), platform: TargetPlatform.android),
      );
      for (final t in ['2', '5']) {
        final cell = find.ancestor(
          of: find.text(t),
          matching: find.byType(ConstrainedBox),
        );
        expect(tester.getSize(cell.first).height, greaterThanOrEqualTo(48));
      }
    });

    testWidgets('keyboard: arrows then Enter select; one tab stop',
        (tester) async {
      final picked = <int>[];
      await tester.pumpWidget(tfHarness(strip(picked)));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(picked, [2]);
      await tester.pump();
      expect(_ring(TfColorSet.light), findsOneWidget);
      // Disabled day: the focus can land on it but Enter does nothing.
      for (var i = 0; i < 6; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(picked, [2]);
    });

    testWidgets('RTL flips the arrows', (tester) async {
      final picked = <int>[];
      await tester.pumpWidget(
        tfHarness(
          Directionality(
              textDirection: TextDirection.rtl, child: strip(picked)),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(picked, [1]);
    });

    testWidgets('semantics: selected, label, today rule', (tester) async {
      final h = tester.ensureSemantics();
      await tester.pumpWidget(tfHarness(strip([], selected: 1)));
      final node = tester.getSemantics(find.bySemanticsLabel('Day 3, today'));
      expect(node.flagsCollection.isSelected, Tristate.isTrue);
      expect(find.bySemanticsLabel('Days of this week'), findsOneWidget);
      h.dispose();
    });

    for (final entry in tfBrightnesses.entries) {
      testWidgets('2x text at 360px in ${entry.key}', (tester) async {
        await setSize(tester, const Size(360, 400));
        await tester.pumpWidget(
          tfHarness(strip([]),
              textScale: 2, brightness: entry.value, center: false),
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('TfTimerDisplay', () {
    const labels = TfTimerLabels(
      start: 'Start',
      pause: 'Pause',
      resume: 'Resume',
      skip: 'Skip',
      stop: 'Stop',
    );

    Widget timer(
      TfTimerState state, {
      TfTimerVariant variant = TfTimerVariant.large,
      double? progress = 0.4,
      Map<String, VoidCallback>? on,
      String digits = '24:59',
      String? note,
    }) =>
        SizedBox(
          width: variant == TfTimerVariant.large ? 360 : 300,
          child: TfTimerDisplay(
            state: state,
            digitsText: digits,
            phaseLabel: 'Phase ${state.name}',
            semanticLabel: 'Phase ${state.name}, $digits',
            labels: labels,
            variant: variant,
            progress: progress,
            taskTitle: 'Write the report',
            note: note,
            onStart: on?['start'],
            onPause: on?['pause'],
            onResume: on?['resume'],
            onSkip: on?['skip'],
            onStop: on?['stop'],
          ),
        );

    for (final variant in TfTimerVariant.values) {
      for (final state in TfTimerState.values) {
        testWidgets('${variant.name} ${state.name} renders in both themes',
            (tester) async {
          for (final b in Brightness.values) {
            await tester.pumpWidget(
              tfHarness(
                timer(state, variant: variant, note: 'Restored after restart'),
                brightness: b,
              ),
            );
            expect(find.text('24:59'), findsOneWidget);
            expect(find.text('Phase ${state.name}'), findsOneWidget);
            expect(tester.takeException(), isNull);
          }
        });
      }
    }

    testWidgets('each state has a different glyph (not colour alone)',
        (tester) async {
      final icons = <IconData>{};
      for (final s in TfTimerState.values) {
        await tester.pumpWidget(tfHarness(timer(s)));
        final icon = tester.widget<Icon>(find.byType(Icon).first);
        icons.add(icon.icon!);
      }
      expect(icons.length, TfTimerState.values.length);
    });

    testWidgets('idle offers Start; running offers Pause, Skip, Stop',
        (tester) async {
      final calls = <String>[];
      final on = {
        for (final k in ['start', 'pause', 'resume', 'skip', 'stop'])
          k: () => calls.add(k),
      };
      await tester.pumpWidget(tfHarness(timer(TfTimerState.idle, on: on)));
      expect(find.text('Start'), findsOneWidget);
      expect(find.text('Pause'), findsNothing);
      expect(find.text('Stop'), findsNothing);
      await tester.tap(find.text('Start'));

      await tester
          .pumpWidget(tfHarness(timer(TfTimerState.runningWork, on: on)));
      expect(find.text('Pause'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
      await tester.tap(find.text('Pause'));
      await tester.tap(find.text('Skip'));
      await tester.tap(find.text('Stop'));

      await tester.pumpWidget(tfHarness(timer(TfTimerState.paused, on: on)));
      expect(find.text('Resume'), findsOneWidget);
      await tester.tap(find.text('Resume'));

      await tester.pumpWidget(tfHarness(timer(TfTimerState.recovered, on: on)));
      expect(find.text('Resume'), findsOneWidget);

      await tester.pumpWidget(tfHarness(timer(TfTimerState.overRun, on: on)));
      expect(find.text('Pause'), findsOneWidget);
      expect(calls, ['start', 'pause', 'skip', 'stop', 'resume']);
    });

    testWidgets('compact has no Skip', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          timer(TfTimerState.runningBreak,
              variant: TfTimerVariant.compact,
              on: {'pause': () {}, 'skip': () {}, 'stop': () {}}),
        ),
      );
      expect(find.text('Skip'), findsNothing);
      expect(find.text('Stop'), findsOneWidget);
    });

    testWidgets('digits use tabular figures and never animate', (tester) async {
      await tester.pumpWidget(tfHarness(timer(TfTimerState.runningWork)));
      final text = tester.widget<Text>(find.text('24:59'));
      expect(text.style!.fontFeatures,
          contains(const FontFeature.tabularFigures()));
      for (final type in [AnimatedSwitcher, AnimatedDefaultTextStyle]) {
        expect(
          find.descendant(
            of: find.byType(TfTimerDisplay),
            matching: find.byType(type),
          ),
          findsNothing,
        );
      }
    });

    testWidgets('semantics: one label, buttons stay reachable', (tester) async {
      final h = tester.ensureSemantics();
      await tester.pumpWidget(
        tfHarness(timer(TfTimerState.runningWork,
            on: {'pause': () {}, 'stop': () {}})),
      );
      expect(find.bySemanticsLabel('Phase runningWork, 24:59'), findsOneWidget);
      expect(find.bySemanticsLabel('Pause'), findsOneWidget);
      expect(find.bySemanticsLabel('Stop'), findsOneWidget);
      h.dispose();
    });

    testWidgets('a long digit string and 2x text stay inside the ring',
        (tester) async {
      await setSize(tester, const Size(360, 700));
      await tester.pumpWidget(
        tfHarness(
          timer(TfTimerState.overRun, digits: '+125:59'),
          textScale: 2,
          center: false,
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('RTL renders', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          Directionality(
            textDirection: TextDirection.rtl,
            child: timer(TfTimerState.paused,
                variant: TfTimerVariant.compact, on: {'resume': () {}}),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('TfParsedTokenChip', () {
    Widget chip(
      TfTokenType type,
      TfTokenState state, {
      VoidCallback? primary,
      VoidCallback? reject,
      FocusNode? node,
    }) =>
        TfParsedTokenChip(
          type: type,
          state: state,
          label: 'Value ${type.name}',
          semanticLabel: '${type.name} ${state.name}',
          onPrimary: primary,
          onReject: reject,
          rejectLabel: 'Remove ${type.name}',
          focusNode: node,
        );

    testWidgets('every type has its own glyph', (tester) async {
      final icons = {
        for (final t in TfTokenType.values) TfParsedTokenChip.iconFor(t),
      };
      expect(icons.length, TfTokenType.values.length);
    });

    for (final type in TfTokenType.values) {
      for (final state in TfTokenState.values) {
        testWidgets('${type.name} ${state.name} renders', (tester) async {
          for (final b in Brightness.values) {
            await tester.pumpWidget(
              tfHarness(chip(type, state, primary: () {}, reject: () {}),
                  brightness: b),
            );
            expect(find.text('Value ${type.name}'), findsOneWidget);
            expect(tester.takeException(), isNull);
          }
        });
      }
    }

    testWidgets('states differ by glyph or style, not colour alone',
        (tester) async {
      Future<(bool check, bool chevron, TextDecoration? deco)> probe(
        TfTokenState s,
      ) async {
        await tester.pumpWidget(
          tfHarness(chip(TfTokenType.date, s, primary: () {}, reject: () {})),
        );
        return (
          find.byIcon(TfIcons.check).evaluate().isNotEmpty,
          find.byIcon(TfIcons.expandMore).evaluate().isNotEmpty,
          tester.widget<Text>(find.text('Value date')).style!.decoration,
        );
      }

      expect((await probe(TfTokenState.confirmed)).$1, isTrue);
      expect((await probe(TfTokenState.ambiguous)).$2, isTrue);
      expect(
          (await probe(TfTokenState.rejected)).$3, TextDecoration.lineThrough);
      final detected = await probe(TfTokenState.detected);
      expect((detected.$1, detected.$2), (false, false));
      expect(detected.$3, isNot(TextDecoration.lineThrough));
    });

    testWidgets('tap runs the primary action; x rejects', (tester) async {
      final calls = <String>[];
      await tester.pumpWidget(
        tfHarness(
          chip(TfTokenType.tag, TfTokenState.detected,
              primary: () => calls.add('primary'),
              reject: () => calls.add('reject')),
        ),
      );
      await tester.tap(find.text('Value tag'));
      await tester.tap(find.byIcon(TfIcons.close));
      expect(calls, ['primary', 'reject']);
    });

    testWidgets('a rejected chip has no x and can be restored', (tester) async {
      var restored = 0;
      await tester.pumpWidget(
        tfHarness(
          chip(TfTokenType.tag, TfTokenState.rejected,
              primary: () => restored++, reject: () {}),
        ),
      );
      expect(find.byIcon(TfIcons.close), findsNothing);
      await tester.tap(find.text('Value tag'));
      expect(restored, 1);
    });

    testWidgets('keyboard: Enter and Space accept, Delete rejects',
        (tester) async {
      final calls = <String>[];
      await tester.pumpWidget(
        tfHarness(
          chip(TfTokenType.project, TfTokenState.ambiguous,
              primary: () => calls.add('choose'),
              reject: () => calls.add('reject')),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      expect(calls, ['choose', 'choose', 'reject', 'reject']);
      await tester.pump();
      expect(_ring(TfColorSet.light), findsOneWidget);
    });

    testWidgets('semantics: label, button, dismiss', (tester) async {
      final h = tester.ensureSemantics();
      await tester.pumpWidget(
        tfHarness(
          chip(TfTokenType.date, TfTokenState.detected,
              primary: () {}, reject: () {}),
        ),
      );
      final node = tester.getSemantics(find.bySemanticsLabel('date detected'));
      expect(node.flagsCollection.isButton, isTrue);
      expect(
          node.getSemanticsData().hasAction(SemanticsAction.dismiss), isTrue);
      h.dispose();
    });

    testWidgets('a long value truncates inside maxWidth; touch grows to 48',
        (tester) async {
      await tester.pumpWidget(
        tfHarness(
          TfParsedTokenChip(
            type: TfTokenType.project,
            state: TfTokenState.confirmed,
            label: 'A very long project name ' * 8,
            semanticLabel: 'project',
            onPrimary: () {},
            onReject: () {},
            rejectLabel: 'Remove',
            maxWidth: 180,
          ),
          platform: TargetPlatform.android,
          textScale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
      final size = tester.getSize(find.byType(TfParsedTokenChip));
      expect(size.width, lessThanOrEqualTo(180));
      expect(size.height, greaterThanOrEqualTo(48));
    });

    testWidgets('RTL renders', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          Directionality(
            textDirection: TextDirection.rtl,
            child: chip(TfTokenType.date, TfTokenState.confirmed,
                primary: () {}, reject: () {}),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
