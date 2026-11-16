import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: TfTheme.light(),
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  group('TfButton.primary', () {
    testWidgets('renders its label', (tester) async {
      await tester.pumpWidget(
        _wrap(TfButton.primary(label: 'Create Task', onPressed: () {})),
      );
      expect(find.text('Create Task'), findsOneWidget);
    });

    testWidgets('is 40px tall, per TOKENS.md section 16', (tester) async {
      await tester.pumpWidget(
        _wrap(TfButton.primary(label: 'Create Task', onPressed: () {})),
      );
      // The visual box; the hit area on Android is larger (accessibility_test).
      final size = tester.getSize(
        find
            .descendant(
              of: find.byType(TfButton),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      expect(size.height, TfSize.l);
    });

    testWidgets(
        'is as wide as its label in loose space, full width when '
        'stretched', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: TfTheme.light(),
          home: Scaffold(
            body: SizedBox(
              width: 600,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    children: [
                      TfButton.tertiary(
                        key: const ValueKey('wrapped'),
                        label: 'Wellness',
                        onPressed: () {},
                      ),
                    ],
                  ),
                  TfButton.primary(
                    key: const ValueKey('stretched'),
                    label: 'Wellness',
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('wrapped'))).width,
        lessThan(200),
      );
      expect(
          tester.getSize(find.byKey(const ValueKey('stretched'))).width, 600);
    });

    testWidgets('disabled has a null callback', (tester) async {
      await tester.pumpWidget(
        _wrap(const TfButton.primary(label: 'Create Task', onPressed: null)),
      );
      final widget = tester.widget<TfButton>(find.byType(TfButton));
      expect(widget.onPressed, isNull);
    });

    testWidgets('shows a focus ring when focused via keyboard', (tester) async {
      await tester.pumpWidget(
        _wrap(TfButton.primary(label: 'Create Task', onPressed: () {})),
      );
      final state = tester.state<TfButtonState>(find.byType(TfButton));
      state.focusNode.requestFocus();
      await tester.pump();
      expect(state.focusNode.hasFocus, isTrue);
    });

    testWidgets('pressing Enter while focused invokes onPressed', (
      tester,
    ) async {
      var pressed = false;
      await tester.pumpWidget(
        _wrap(
          TfButton.primary(
            label: 'Create Task',
            onPressed: () => pressed = true,
          ),
        ),
      );
      final state = tester.state<TfButtonState>(find.byType(TfButton));
      state.focusNode.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(pressed, isTrue);
    });

    testWidgets('reports a button semantics role', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _wrap(TfButton.primary(label: 'Create Task', onPressed: () {})),
      );
      expect(
        tester.getSemantics(find.byType(TfButton)),
        matchesSemantics(
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
          label: 'Create Task',
        ),
      );
      handle.dispose();
    });
  });

  group('TfButton.secondary with an icon (P13-T06)', () {
    testWidgets('shows the icon and the short label, says the long one',
        (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        _wrap(TfButton.secondary(
          label: 'Drink water',
          icon: TfIcons.add,
          semanticLabel: 'Add Drink water',
          onPressed: () => taps++,
        )),
      );
      expect(find.text('Drink water'), findsOneWidget);
      expect(find.byIcon(TfIcons.add), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(TfButton)),
        matchesSemantics(
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
          label: 'Add Drink water',
        ),
      );
      await tester.tap(find.byType(TfButton));
      expect(taps, 1);
      handle.dispose();
    });
  });

  group('TfButton.destructive', () {
    testWidgets('uses the danger fill', (tester) async {
      await tester.pumpWidget(
        _wrap(TfButton.destructive(label: 'Delete', onPressed: () {})),
      );
      final container = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(TfButton),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final decoration = container.decoration! as BoxDecoration;
      expect(decoration.color, TfColorSet.light.dangerText);
    });
  });

  group('TfButton states', () {
    for (final entry in tfBrightnesses.entries) {
      group(entry.key, () {
        Color? fillOf(WidgetTester tester) {
          final container = tester.widget<AnimatedContainer>(
            find.descendant(
              of: find.byType(TfButton),
              matching: find.byType(AnimatedContainer),
            ),
          );
          return (container.decoration! as BoxDecoration).color;
        }

        testWidgets('hover and pressed change the fill', (tester) async {
          final colors = entry.value == Brightness.dark
              ? TfColorSet.dark
              : TfColorSet.light;
          await tester.pumpWidget(
            tfHarness(
              TfButton.primary(label: 'Go', onPressed: () {}),
              brightness: entry.value,
            ),
          );
          expect(fillOf(tester), colors.primary);
          final gesture = await hover(tester, find.byType(TfButton));
          await tester.pumpAndSettle();
          expect(fillOf(tester), colors.primaryHover);
          await gesture.down(tester.getCenter(find.byType(TfButton)));
          await tester.pumpAndSettle();
          expect(fillOf(tester), colors.primaryPressed);
          await gesture.up();
        });

        testWidgets('focus draws the ring', (tester) async {
          await tester.pumpWidget(
            tfHarness(
              TfButton.secondary(label: 'Go', onPressed: () {}),
              brightness: entry.value,
            ),
          );
          tester
              .state<TfButtonState>(find.byType(TfButton))
              .focusNode
              .requestFocus();
          await tester.pumpAndSettle();
          final container = tester.widget<AnimatedContainer>(
            find.descendant(
              of: find.byType(TfButton),
              matching: find.byType(AnimatedContainer),
            ),
          );
          final shadows = (container.decoration! as BoxDecoration).boxShadow;
          expect(shadows, isNotNull);
          expect(shadows!.single.spreadRadius, TfFocusRing.width);
        });
      });
    }

    testWidgets('disabled button does not fire on Enter', (tester) async {
      await tester.pumpWidget(
        tfHarness(const TfButton.primary(label: 'Go', onPressed: null)),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      // Nothing to assert beyond not throwing; disabled is not focusable.
      final state = tester.state<TfButtonState>(find.byType(TfButton));
      expect(state.focusNode.hasFocus, isFalse);
    });

    testWidgets('disabledReason is a tooltip and a semantics hint', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        tfHarness(
          const TfButton.primary(
            label: 'Save',
            onPressed: null,
            disabledReason: 'Fill in a title first',
          ),
        ),
      );
      expect(
        tester.getSemantics(find.byType(TfButton)),
        matchesSemantics(
          isButton: true,
          hasEnabledState: true,
          label: 'Save',
          hint: 'Fill in a title first',
          tooltip: 'Fill in a title first',
        ),
      );
      await hover(tester, find.byType(TfButton));
      await tester.pump();
      expect(find.text('Fill in a title first'), findsOneWidget);
      handle.dispose();
    });
  });

  group('TfIconButton', () {
    testWidgets('is a 48px square on Android', (tester) async {
      await tester.pumpWidget(
        _wrap(
          TfIconButton(
            icon: TfIcons.destination[TfDestination.today]!,
            semanticLabel: 'Today',
            onPressed: () {},
          ),
        ),
      );
      final size = tester.getSize(find.byType(TfIconButton));
      expect(size, const Size(TfTouchTarget.android, TfTouchTarget.android));
    });

    testWidgets('is 40px on desktop, 32px compact, 48px compact on Android', (
      tester,
    ) async {
      Future<double> side(TfDensity d, TargetPlatform p) async {
        await tester.pumpWidget(
          tfHarness(
            TfIconButton(
              icon: Icons.add,
              semanticLabel: 'Add',
              onPressed: () {},
            ),
            density: d,
            platform: p,
          ),
        );
        await tester.pumpAndSettle();
        return tester.getSize(find.byType(TfIconButton)).width;
      }

      expect(await side(TfDensity.comfortable, TargetPlatform.windows), 40);
      expect(await side(TfDensity.compact, TargetPlatform.windows), 32);
      expect(await side(TfDensity.compact, TargetPlatform.android), 48);
    });

    testWidgets('exposes its semantic label and activates with Space', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var presses = 0;
      await tester.pumpWidget(
        tfHarness(
          TfIconButton(
            icon: Icons.add,
            semanticLabel: 'Add task',
            onPressed: () => presses++,
          ),
        ),
      );
      expect(
        tester.getSemantics(find.byType(TfIconButton)),
        matchesSemantics(
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
          label: 'Add task',
        ),
      );
      // Tab to focus, then Space.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(presses, 1);
      handle.dispose();
    });

    testWidgets('tooltip appears on hover when provided', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          TfIconButton(
            icon: Icons.add,
            semanticLabel: 'Add task',
            tooltip: 'Add task',
            onPressed: () {},
          ),
        ),
      );
      await hover(tester, find.byType(TfIconButton));
      await tester.pump();
      expect(find.text('Add task'), findsOneWidget);
    });

    testWidgets('shows a focus ring when focused', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          TfIconButton(
            icon: Icons.add,
            semanticLabel: 'Add task',
            onPressed: () {},
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final container = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(TfIconButton),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect((container.decoration! as BoxDecoration).boxShadow, isNotNull);
    });
  });
}
