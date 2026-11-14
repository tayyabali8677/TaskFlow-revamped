/// Motion building blocks (docs/design/TOKENS.md section 17): every one runs
/// with motion on and is a no-movement, no-wait version under
/// `MediaQuery.disableAnimations`.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';

Finder _opacityOf(Finder of) => find.descendant(
      of: of,
      matching: find.byType(Opacity),
    );

void main() {
  group('TfPressScale', () {
    for (final reduced in [false, true]) {
      testWidgets('pressed scale (reduced: $reduced)', (tester) async {
        await tester.pumpWidget(
          tfHarness(
            const TfPressScale(pressed: true, child: SizedBox(key: Key('c'))),
            disableAnimations: reduced,
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        final scales = tester.widgetList<AnimatedScale>(
          find.ancestor(
            of: find.byKey(const Key('c')),
            matching: find.byType(AnimatedScale),
          ),
        );
        if (reduced) {
          expect(scales, isEmpty, reason: 'no scale under reduced motion');
        } else {
          expect(scales.single.scale, tfPressedScale);
        }
      });
    }

    testWidgets('a button scales while it is held down', (tester) async {
      await tester.pumpWidget(
        tfHarness(TfButton.primary(label: 'Go', onPressed: () {})),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Go')),
      );
      await tester.pump(const Duration(milliseconds: 200));
      final scale = tester.widget<AnimatedScale>(
        find.descendant(
          of: find.byType(TfButton),
          matching: find.byType(AnimatedScale),
        ),
      );
      expect(scale.scale, tfPressedScale);
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        tester
            .widget<AnimatedScale>(
              find.descendant(
                of: find.byType(TfButton),
                matching: find.byType(AnimatedScale),
              ),
            )
            .scale,
        1,
      );
    });
  });

  group('TfAppear', () {
    testWidgets('fades and rises when animated, once', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          const TfAppear(animate: true, child: SizedBox(key: Key('c'))),
        ),
      );
      final host = find.byType(TfAppear);
      expect(tester.widget<Opacity>(_opacityOf(host)).opacity, lessThan(1));
      await tester.pump(const Duration(milliseconds: 100));
      final mid = tester.widget<Opacity>(_opacityOf(host)).opacity;
      expect(mid, inInclusiveRange(0.0, 1.0));
      await tester.pumpAndSettle();
      expect(tester.widget<Opacity>(_opacityOf(host)).opacity, 1);
    });

    testWidgets('does nothing when not animated', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          const TfAppear(animate: false, child: SizedBox(key: Key('c'))),
        ),
      );
      expect(_opacityOf(find.byType(TfAppear)), findsNothing);
      expect(tester.binding.transientCallbackCount, 0);
    });

    testWidgets('shows at once under reduced motion', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          const TfAppear(animate: true, child: SizedBox(key: Key('c'))),
          disableAnimations: true,
        ),
      );
      expect(_opacityOf(find.byType(TfAppear)), findsNothing);
      expect(tester.binding.transientCallbackCount, 0);
    });
  });

  group('TfCollapseOut', () {
    testWidgets('collapses then reports done', (tester) async {
      var done = 0;
      await tester.pumpWidget(
        tfHarness(
          TfCollapseOut(
            onDone: () => done++,
            child: const SizedBox(key: Key('c'), height: 40, width: 40),
          ),
        ),
      );
      expect(done, 0);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getSize(find.byKey(const Key('c'))).height, 40);
      expect(
        tester.getSize(find.byType(TfCollapseOut)).height,
        lessThan(40),
      );
      await tester.pumpAndSettle();
      expect(done, 1);
    });

    testWidgets('reduced motion finishes at once', (tester) async {
      var done = 0;
      await tester.pumpWidget(
        tfHarness(
          TfCollapseOut(
            onDone: () => done++,
            child: const SizedBox(height: 40, width: 40),
          ),
          disableAnimations: true,
        ),
      );
      await tester.pump();
      expect(done, 1);
    });
  });

  group('TfNumberTween', () {
    Widget figure(int v) => TfAnimatedCount(value: v, format: (n) => 'n$n');

    testWidgets('the first build shows the value, a change tweens',
        (tester) async {
      await tester.pumpWidget(tfHarness(figure(10)));
      expect(find.text('n10'), findsOneWidget);
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pumpWidget(tfHarness(figure(20)));
      await tester.pump(const Duration(milliseconds: 100));
      final mid = tester.widget<Text>(find.byType(Text)).data!;
      expect(mid, isNot('n10'));
      expect(mid, isNot('n20'));
      await tester.pumpAndSettle();
      expect(find.text('n20'), findsOneWidget);
    });

    testWidgets('reduced motion jumps to the value', (tester) async {
      await tester.pumpWidget(tfHarness(figure(10), disableAnimations: true));
      await tester.pumpWidget(tfHarness(figure(20), disableAnimations: true));
      // One frame, no waiting: the figure is already at its new value.
      await tester.pump();
      expect(find.text('n20'), findsOneWidget);
    });

    testWidgets('uses tabular figures', (tester) async {
      await tester.pumpWidget(tfHarness(figure(7)));
      final style = tester.widget<Text>(find.byType(Text)).style!;
      expect(style.fontFeatures, isNotNull);
      expect(
        style.fontFeatures!.map((f) => f.feature),
        contains('tnum'),
      );
    });
  });

  group('TfSiblingTransition', () {
    testWidgets('keeps the child state when the index changes', (tester) async {
      final key = GlobalKey<_CounterState>();
      Widget host(int i) =>
          tfHarness(TfSiblingTransition(index: i, child: _Counter(key: key)));
      await tester.pumpWidget(host(0));
      key.currentState!.bump();
      await tester.pumpWidget(host(1));
      await tester.pump(const Duration(milliseconds: 50));
      expect(key.currentState!.count, 1);
      await tester.pumpAndSettle();
      expect(key.currentState!.count, 1);
    });

    testWidgets('slides from the end side, mirrored in RTL', (tester) async {
      Future<double> dx(TextDirection d) async {
        final key = GlobalKey<_CounterState>();
        Widget host(int i) => tfHarness(
              TfSiblingTransition(index: i, child: _Counter(key: key)),
              direction: d,
            );
        await tester.pumpWidget(host(0));
        await tester.pumpWidget(host(1));
        await tester.pump(const Duration(milliseconds: 20));
        final t = tester.widget<Transform>(
          find
              .descendant(
                of: find.byType(TfSiblingTransition),
                matching: find.byType(Transform),
              )
              .first,
        );
        return t.transform.getTranslation().x;
      }

      expect(await dx(TextDirection.ltr), greaterThan(0));
      expect(await dx(TextDirection.rtl), lessThan(0));
    });
  });

  group('page transitions', () {
    test('leaving is quicker than arriving', () {
      const b = TfPageTransitionsBuilder();
      expect(b.reverseTransitionDuration, lessThan(b.transitionDuration));
      expect(b.transitionDuration, const TfMotion(reduced: false).slow);
    });

    testWidgets('the theme uses it on every platform', (tester) async {
      final theme = TfTheme.light();
      for (final p in TargetPlatform.values) {
        expect(
          theme.pageTransitionsTheme.builders[p],
          isA<TfPageTransitionsBuilder>(),
        );
      }
    });

    Future<double> pushedDx(
      WidgetTester tester, {
      TextDirection direction = TextDirection.ltr,
      bool reduced = false,
    }) async {
      await tester.pumpWidget(
        tfHarness(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SizedBox(key: Key('next')),
                ),
              ),
              child: const Text('push'),
            ),
          ),
          direction: direction,
          disableAnimations: reduced,
        ),
      );
      await tester.tap(find.text('push'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final pageWidgets = tester.widgetList<Transform>(
        find.ancestor(
          of: find.byKey(const Key('next')),
          matching: find.byType(Transform),
        ),
      );
      var dx = 0.0;
      for (final t in pageWidgets) {
        final x = t.transform.getTranslation().x;
        if (x.abs() > dx.abs()) dx = x;
      }
      await tester.pumpAndSettle();
      return dx;
    }

    testWidgets('a pushed page enters from the end side', (tester) async {
      expect(await pushedDx(tester), greaterThan(0));
    });

    testWidgets('mirrored in RTL', (tester) async {
      expect(
        await pushedDx(tester, direction: TextDirection.rtl),
        lessThan(0),
      );
    });

    testWidgets('reduced motion has no movement', (tester) async {
      expect(await pushedDx(tester, reduced: true), 0);
    });
  });

  group('overlays', () {
    Future<double> dialogRise(
      WidgetTester tester, {
      required bool reduced,
    }) async {
      await tester.pumpWidget(
        tfHarness(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showTfDialog<void>(
                context,
                builder: (_) => const SizedBox(key: Key('dlg'), height: 40),
              ),
              child: const Text('open'),
            ),
          ),
          overlayScope: true,
          disableAnimations: reduced,
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      var dy = 0.0;
      for (final t in tester.widgetList<Transform>(
        find.ancestor(
          of: find.byKey(const Key('dlg')),
          matching: find.byType(Transform),
        ),
      )) {
        final y = t.transform.getTranslation().y;
        if (y.abs() > dy.abs()) dy = y;
      }
      await tester.pumpAndSettle();
      return dy;
    }

    testWidgets('a dialog rises a few pixels, never more', (tester) async {
      final dy = await dialogRise(tester, reduced: false);
      expect(dy, greaterThan(0));
      expect(dy, lessThanOrEqualTo(tfDialogRise));
    });

    testWidgets('a dialog only fades under reduced motion', (tester) async {
      expect(await dialogRise(tester, reduced: true), 0);
    });
  });
}

class _Counter extends StatefulWidget {
  const _Counter({super.key});

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int count = 0;

  void bump() => setState(() => count++);

  @override
  Widget build(BuildContext context) => Text('$count');
}
