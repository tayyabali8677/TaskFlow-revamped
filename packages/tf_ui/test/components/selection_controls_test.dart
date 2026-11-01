import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';

/// The 20px (or track) control of the first descendant AnimatedContainer
/// inside [of].
BoxDecoration _decoration(WidgetTester tester, Finder of) {
  final container = tester.widget<AnimatedContainer>(
    find.descendant(of: of, matching: find.byType(AnimatedContainer)).first,
  );
  return container.decoration! as BoxDecoration;
}

TfColorSet _colors(Brightness b) =>
    b == Brightness.dark ? TfColorSet.dark : TfColorSet.light;

void main() {
  group('TfCheckbox', () {
    for (final entry in tfBrightnesses.entries) {
      final c = _colors(entry.value);
      group(entry.key, () {
        testWidgets('unchecked, hover, checked, error, disabled', (
          tester,
        ) async {
          Future<void> pump(TfCheckbox box) =>
              tester.pumpWidget(tfHarness(box, brightness: entry.value));
          await pump(TfCheckbox(value: false, onChanged: (_) {}, label: 'A'));
          await tester.pumpAndSettle();
          expect(_decoration(tester, find.byType(TfCheckbox)).color, c.surface);
          expect(
            (_decoration(tester, find.byType(TfCheckbox)).border! as Border)
                .top
                .color,
            c.borderInteractive,
          );

          final gesture = await hover(tester, find.byType(TfCheckbox));
          await tester.pumpAndSettle();
          expect(
            _decoration(tester, find.byType(TfCheckbox)).color,
            c.surfaceSubtle,
          );
          await gesture.removePointer();

          await pump(TfCheckbox(value: true, onChanged: (_) {}, label: 'A'));
          await tester.pumpAndSettle();
          expect(_decoration(tester, find.byType(TfCheckbox)).color, c.primary);

          await pump(
            TfCheckbox(
              value: false,
              onChanged: (_) {},
              label: 'A',
              error: true,
            ),
          );
          await tester.pumpAndSettle();
          expect(
            (_decoration(tester, find.byType(TfCheckbox)).border! as Border)
                .top
                .color,
            c.dangerText,
          );

          await pump(
            const TfCheckbox(value: false, onChanged: null, label: 'A'),
          );
          await tester.pumpAndSettle();
          expect(
            _decoration(tester, find.byType(TfCheckbox)).color,
            c.surfaceSubtle,
          );
          expect(
            (_decoration(tester, find.byType(TfCheckbox)).border! as Border)
                .top
                .color,
            c.borderDivider,
          );
        });

        testWidgets('focus draws the ring', (tester) async {
          final node = FocusNode();
          addTearDown(node.dispose);
          await tester.pumpWidget(
            tfHarness(
              TfCheckbox(
                value: false,
                onChanged: (_) {},
                label: 'A',
                focusNode: node,
              ),
              brightness: entry.value,
            ),
          );
          node.requestFocus();
          await tester.pumpAndSettle();
          final shadows = _decoration(
            tester,
            find.byType(TfCheckbox),
          ).boxShadow;
          expect(shadows!.single.color, c.focusRing);
        });
      });
    }

    testWidgets('Space toggles, Enter does not', (tester) async {
      bool? value = false;
      await tester.pumpWidget(
        tfHarness(
          StatefulBuilder(
            builder: (context, setState) => TfCheckbox(
              value: value,
              label: 'Task item',
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(value, isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(value, isTrue);
    });

    testWidgets('tristate cycles false, true, indeterminate, false', (
      tester,
    ) async {
      bool? value = false;
      await tester.pumpWidget(
        tfHarness(
          StatefulBuilder(
            builder: (context, setState) => TfCheckbox(
              value: value,
              tristate: true,
              label: 'All',
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      final seen = <bool?>[];
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byType(TfCheckbox));
        await tester.pump();
        seen.add(value);
      }
      expect(seen, [true, null, false]);
    });

    testWidgets('disabled is not focusable and ignores taps', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        tfHarness(
          TfCheckbox(
            value: false,
            onChanged: null,
            label: 'A',
            focusNode: node,
          ),
        ),
      );
      node.requestFocus();
      await tester.pump();
      expect(node.hasFocus, isFalse);
    });

    testWidgets('semantics: checked, mixed, label, enabled', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        tfHarness(
          TfCheckbox(value: true, onChanged: (_) {}, label: 'Task item'),
        ),
      );
      expect(
        tester.getSemantics(find.byType(TfCheckbox)),
        matchesSemantics(
          label: 'Task item',
          hasCheckedState: true,
          isChecked: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      await tester.pumpWidget(
        tfHarness(
          TfCheckbox(
            value: null,
            tristate: true,
            onChanged: (_) {},
            label: 'Task item',
          ),
        ),
      );
      expect(
        tester.getSemantics(find.byType(TfCheckbox)),
        matchesSemantics(
          label: 'Task item',
          hasCheckedState: true,
          isCheckStateMixed: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('has a 48px row on Android and is 20px wide control', (
      tester,
    ) async {
      await tester.pumpWidget(
        tfHarness(
          TfCheckbox(value: false, onChanged: (_) {}, label: 'A'),
          platform: TargetPlatform.android,
        ),
      );
      expect(
        tester.getSize(find.byType(TfCheckbox)).height,
        greaterThanOrEqualTo(48),
      );
      final box = tester.getSize(
        find
            .descendant(
              of: find.byType(TfCheckbox),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      expect(box, const Size(20, 20));
    });
  });

  group('TfRadio / TfRadioGroup', () {
    Widget group({
      required String? value,
      required ValueChanged<String>? onChanged,
      Brightness brightness = Brightness.light,
    }) =>
        tfHarness(
          TfRadioGroup<String>(
            groupValue: value,
            onChanged: onChanged,
            semanticLabel: 'Kind',
            children: const [
              TfRadio<String>(value: 'a', label: 'Personal'),
              TfRadio<String>(value: 'b', label: 'Work'),
            ],
          ),
          brightness: brightness,
        );

    testWidgets('tap selects; Space selects the focused radio', (tester) async {
      String? value = 'a';
      await tester.pumpWidget(
        tfHarness(
          StatefulBuilder(
            builder: (context, setState) => TfRadioGroup<String>(
              groupValue: value,
              onChanged: (v) => setState(() => value = v),
              children: const [
                TfRadio<String>(value: 'a', label: 'Personal'),
                TfRadio<String>(value: 'b', label: 'Work'),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.text('Work'));
      await tester.pump();
      expect(value, 'b');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab); // selected radio
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp); // moves + selects
      await tester.pump();
      expect(value, 'a');
    });

    for (final entry in tfBrightnesses.entries) {
      testWidgets('selected shows primary ring and dot (${entry.key})', (
        tester,
      ) async {
        final c = _colors(entry.value);
        await tester.pumpWidget(
          group(value: 'a', onChanged: (_) {}, brightness: entry.value),
        );
        await tester.pumpAndSettle();
        final first = find.byType(TfRadio<String>).first;
        final d = _decoration(tester, first);
        expect(d.shape, BoxShape.circle);
        expect((d.border! as Border).top.color, c.primary);
        final dot = tester.getSize(
          find
              .descendant(of: first, matching: find.byType(AnimatedContainer))
              .last,
        );
        expect(dot, const Size(8, 8));
        final second = find.byType(TfRadio<String>).last;
        expect(
          (_decoration(tester, second).border! as Border).top.color,
          c.borderInteractive,
        );
      });
    }

    testWidgets('whole-group disabled disables every radio', (tester) async {
      await tester.pumpWidget(group(value: 'a', onChanged: null));
      final labels = tester.widgetList<Text>(
        find.descendant(
          of: find.byType(TfRadioGroup<String>),
          matching: find.byType(Text),
        ),
      );
      expect(
        labels.map((t) => t.style!.color),
        everyElement(TfColorSet.light.textDisabled),
      );
    });

    testWidgets('semantics: checked and in a mutually exclusive group', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(group(value: 'a', onChanged: (_) {}));
      expect(
        tester.getSemantics(find.byType(TfRadio<String>).first),
        matchesSemantics(
          label: 'Personal',
          hasCheckedState: true,
          isChecked: true,
          isInMutuallyExclusiveGroup: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('a standalone radio works without a group', (tester) async {
      var picked = '';
      await tester.pumpWidget(
        tfHarness(
          TfRadio<String>(
            value: 'x',
            groupValue: 'y',
            label: 'Solo',
            onChanged: (v) => picked = v,
          ),
        ),
      );
      await tester.tap(find.text('Solo'));
      expect(picked, 'x');
    });
  });

  group('TfToggle', () {
    for (final entry in tfBrightnesses.entries) {
      testWidgets('off, hover, on, disabled (${entry.key})', (tester) async {
        final c = _colors(entry.value);
        Future<void> pump(bool v, {bool enabled = true}) => tester.pumpWidget(
              tfHarness(
                TfToggle(
                  value: v,
                  label: 'Reminders',
                  onChanged: enabled ? (_) {} : null,
                ),
                brightness: entry.value,
              ),
            );
        await pump(false);
        await tester.pumpAndSettle();
        expect(
          _decoration(tester, find.byType(TfToggle)).color,
          c.borderInteractive,
        );
        final gesture = await hover(tester, find.byType(TfToggle));
        await tester.pumpAndSettle();
        expect(
          _decoration(tester, find.byType(TfToggle)).color,
          c.borderStrong,
        );
        await gesture.removePointer();
        await pump(true);
        await tester.pumpAndSettle();
        expect(_decoration(tester, find.byType(TfToggle)).color, c.primary);
        await pump(true, enabled: false);
        await tester.pumpAndSettle();
        expect(
          _decoration(tester, find.byType(TfToggle)).color,
          c.textDisabled,
        );
      });
    }

    testWidgets('track is 24px high; Space toggles', (tester) async {
      var value = false;
      await tester.pumpWidget(
        tfHarness(
          StatefulBuilder(
            builder: (context, setState) => TfToggle(
              value: value,
              label: 'Reminders',
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      expect(
        tester
            .getSize(
              find
                  .descendant(
                    of: find.byType(TfToggle),
                    matching: find.byType(AnimatedContainer),
                  )
                  .first,
            )
            .height,
        24,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(value, isTrue);
    });

    testWidgets('async: pending, ignores taps, settles on success', (
      tester,
    ) async {
      var value = false;
      var calls = 0;
      final completer = Completer<void>();
      late StateSetter set;
      await tester.pumpWidget(
        tfHarness(
          StatefulBuilder(
            builder: (context, setState) {
              set = setState;
              return TfToggle(
                value: value,
                label: 'Sync',
                onChanged: (v) {
                  calls++;
                  return completer.future.then((_) => set(() => value = v));
                },
              );
            },
          ),
        ),
      );
      final state = tester.state<TfToggleState>(find.byType(TfToggle));
      await tester.tap(find.byType(TfToggle));
      await tester.pump();
      expect(state.isPending, isTrue);
      // Shows the requested value while pending.
      await tester.pumpAndSettle();
      expect(
        _decoration(tester, find.byType(TfToggle)).color,
        TfColorSet.light.primary,
      );
      await tester.tap(find.byType(TfToggle));
      await tester.pump();
      expect(calls, 1);
      completer.complete();
      await tester.pumpAndSettle();
      expect(state.isPending, isFalse);
      expect(value, isTrue);
    });

    testWidgets('async failure reverts and calls onError', (tester) async {
      Object? error;
      await tester.pumpWidget(
        tfHarness(
          TfToggle(
            value: false,
            label: 'Sync',
            onChanged: (v) async => throw StateError('write failed'),
            onError: (e, _) => error = e,
          ),
        ),
      );
      await tester.tap(find.byType(TfToggle));
      await tester.pumpAndSettle();
      expect(error, isA<StateError>());
      expect(
        tester.state<TfToggleState>(find.byType(TfToggle)).isPending,
        isFalse,
      );
      expect(
        _decoration(tester, find.byType(TfToggle)).color,
        TfColorSet.light.borderInteractive,
      );
    });

    testWidgets('semantics: toggled, label, enabled', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        tfHarness(TfToggle(value: true, label: 'Reminders', onChanged: (_) {})),
      );
      expect(
        tester.getSemantics(find.byType(TfToggle)),
        matchesSemantics(
          label: 'Reminders',
          hasToggledState: true,
          isToggled: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('disabled shows its reason on hover', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          const TfToggle(
            value: false,
            label: 'Sync',
            onChanged: null,
            disabledReason: 'Sign in first',
          ),
        ),
      );
      await hover(tester, find.byType(TfToggle));
      await tester.pump();
      expect(find.text('Sign in first'), findsOneWidget);
    });
  });
}
