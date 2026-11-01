import 'dart:ui' show SemanticsRole, Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/src/foundation/input_shell.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';

TfColorSet _colors(Brightness b) =>
    b == Brightness.dark ? TfColorSet.dark : TfColorSet.light;

const _options = [
  TfSelectOption(value: 'low', label: 'Low'),
  TfSelectOption(value: 'medium', label: 'Medium'),
  TfSelectOption(
    value: 'high',
    label: 'High',
    enabled: false,
    disabledReason: 'Needs a due date',
  ),
  TfSelectOption(value: 'urgent', label: 'Urgent'),
];

Widget _select({
  String? value,
  ValueChanged<String>? onChanged,
  FocusNode? node,
  String? errorText,
  List<TfSelectOption<String>> options = _options,
}) =>
    SizedBox(
      width: 240,
      child: TfSelect<String>(
        options: options,
        value: value,
        onChanged: onChanged,
        hintText: 'Priority',
        emptyMessage: 'No options',
        semanticLabel: 'Priority',
        sheetTitle: 'Choose priority',
        focusNode: node,
        errorText: errorText,
      ),
    );

void main() {
  group('TfSelect on desktop', () {
    for (final entry in tfBrightnesses.entries) {
      testWidgets('closed shows the hint, then the selection (${entry.key})', (
        tester,
      ) async {
        await tester.pumpWidget(
          tfHarness(_select(onChanged: (_) {}), brightness: entry.value),
        );
        expect(find.text('Priority'), findsOneWidget);
        await tester.pumpWidget(
          tfHarness(
            _select(value: 'medium', onChanged: (_) {}),
            brightness: entry.value,
          ),
        );
        expect(find.text('Medium'), findsOneWidget);
        expect(tester.getSize(find.byType(TfInputShell)).height, 40);
      });
    }

    testWidgets('opens on tap, selects with the mouse, closes', (tester) async {
      String? picked;
      await tester.pumpWidget(tfHarness(_select(onChanged: (v) => picked = v)));
      final state = tester.state<TfSelectState<String>>(
        find.byType(TfSelect<String>),
      );
      await tester.tap(find.byType(TfInputShell));
      await tester.pumpAndSettle();
      expect(state.isOpen, isTrue);
      expect(find.text('Medium'), findsOneWidget);
      await tester.tap(find.text('Medium'));
      await tester.pumpAndSettle();
      expect(picked, 'medium');
      expect(state.isOpen, isFalse);
      expect(find.text('Medium'), findsNothing);
    });

    testWidgets('open list uses medium elevation and radius.md', (
      tester,
    ) async {
      await tester.pumpWidget(tfHarness(_select(onChanged: (_) {})));
      await tester.tap(find.byType(TfInputShell));
      await tester.pumpAndSettle();
      final box = tester.widget<DecoratedBox>(
        find
            .ancestor(of: find.text('Low'), matching: find.byType(DecoratedBox))
            .last,
      );
      final d = box.decoration as BoxDecoration;
      expect(d.boxShadow, TfElevation.medium);
      expect(d.borderRadius, BorderRadius.circular(TfRadius.md));
    });

    testWidgets('selected row is tinted', (tester) async {
      await tester.pumpWidget(
        tfHarness(_select(value: 'medium', onChanged: (_) {})),
      );
      await tester.tap(find.byType(TfInputShell));
      await tester.pumpAndSettle();
      final row = tester.widget<Container>(
        find
            .ancestor(
              of: find.text('Medium').last,
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        (row.decoration! as BoxDecoration).color,
        TfColorSet.light.surfaceSubtle,
      );
    });

    testWidgets(
      'keyboard: arrows skip disabled, Enter selects, Escape closes',
      (tester) async {
        String? picked;
        final node = FocusNode();
        addTearDown(node.dispose);
        await tester.pumpWidget(
          tfHarness(_select(onChanged: (v) => picked = v, node: node)),
        );
        node.requestFocus();
        await tester.pump();
        final state = tester.state<TfSelectState<String>>(
          find.byType(TfSelect<String>),
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(state.isOpen, isTrue);
        // Highlight starts on Low; down -> Medium; down skips disabled High.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(picked, 'urgent');
        expect(state.isOpen, isFalse);

        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        expect(state.isOpen, isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(state.isOpen, isFalse);
        expect(node.hasFocus, isTrue);
      },
    );

    testWidgets('disabled option is not selectable and shows its reason', (
      tester,
    ) async {
      String? picked;
      await tester.pumpWidget(tfHarness(_select(onChanged: (v) => picked = v)));
      await tester.tap(find.byType(TfInputShell));
      await tester.pumpAndSettle();
      await tester.tap(find.text('High'));
      await tester.pumpAndSettle();
      expect(picked, isNull);
      await hover(tester, find.text('High'));
      await tester.pump();
      expect(find.text('Needs a due date'), findsOneWidget);
    });

    testWidgets('tapping outside closes it', (tester) async {
      await tester.pumpWidget(tfHarness(_select(onChanged: (_) {})));
      final state = tester.state<TfSelectState<String>>(
        find.byType(TfSelect<String>),
      );
      await tester.tap(find.byType(TfInputShell));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(state.isOpen, isFalse);
    });

    testWidgets('empty options show the empty message', (tester) async {
      await tester.pumpWidget(
        tfHarness(_select(onChanged: (_) {}, options: const [])),
      );
      await tester.tap(find.byType(TfInputShell));
      await tester.pumpAndSettle();
      expect(find.text('No options'), findsOneWidget);
    });

    testWidgets('error state keeps height and shows the message', (
      tester,
    ) async {
      Future<Size> size(String? e) async {
        await tester.pumpWidget(
          tfHarness(_select(onChanged: (_) {}, errorText: e)),
        );
        return tester.getSize(find.byType(TfSelect<String>));
      }

      final without = await size(null);
      expect(await size('Select'), without);
      expect(find.text('Select'), findsOneWidget);
    });

    testWidgets('disabled: not openable, shows reason', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          const SizedBox(
            width: 240,
            child: TfSelect<String>(
              options: _options,
              value: null,
              onChanged: null,
              emptyMessage: 'none',
              hintText: 'Priority',
              disabledReason: 'Pick a project first',
            ),
          ),
        ),
      );
      await tester.tap(find.byType(TfInputShell));
      await tester.pumpAndSettle();
      expect(find.text('Low'), findsNothing);
      await hover(tester, find.byType(TfSelect<String>));
      await tester.pump();
      expect(find.text('Pick a project first'), findsOneWidget);
    });

    testWidgets('semantics: button with value and expanded state', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        tfHarness(_select(value: 'low', onChanged: (_) {})),
      );
      final finder = find.bySemanticsLabel('Priority');
      expect(finder, findsOneWidget);
      final node = tester.getSemantics(finder);
      expect(node.value, 'Low');
      expect(node.flagsCollection.isButton, isTrue);
      handle.dispose();
    });
  });

  group('TfSelect on Android', () {
    testWidgets('opens a bottom sheet instead of a floating menu', (
      tester,
    ) async {
      String? picked;
      await tester.pumpWidget(
        tfHarness(
          _select(onChanged: (v) => picked = v),
          platform: TargetPlatform.android,
        ),
      );
      await tester.tap(find.byType(TfInputShell));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text('Choose priority'), findsOneWidget);
      final row = tester.getSize(
        find
            .ancestor(of: find.text('Low'), matching: find.byType(Container))
            .first,
      );
      expect(row.height, greaterThanOrEqualTo(48));
      await tester.tap(find.text('Urgent'));
      await tester.pumpAndSettle();
      expect(picked, 'urgent');
      expect(find.byType(BottomSheet), findsNothing);
    });
  });

  group('TfSegmentedControl', () {
    Widget seg({
      String value = 'list',
      ValueChanged<String>? onChanged,
      Brightness brightness = Brightness.light,
      double width = 320,
      TargetPlatform platform = TargetPlatform.windows,
    }) =>
        tfHarness(
          SizedBox(
            width: width,
            child: TfSegmentedControl<String>(
              segments: const [
                TfSegment(value: 'list', label: 'List'),
                TfSegment(value: 'board', label: 'Board'),
                TfSegment(
                  value: 'cal',
                  label: 'Calendar',
                  enabled: false,
                  disabledReason: 'Needs dates',
                ),
              ],
              value: value,
              onChanged: onChanged,
              semanticLabel: 'View',
            ),
          ),
          brightness: brightness,
          platform: platform,
        );

    for (final entry in tfBrightnesses.entries) {
      testWidgets('selected segment is primary fill (${entry.key})', (
        tester,
      ) async {
        final c = _colors(entry.value);
        await tester.pumpWidget(
          seg(onChanged: (_) {}, brightness: entry.value),
        );
        await tester.pumpAndSettle();
        final listFill = tester
            .widget<AnimatedContainer>(
              find
                  .ancestor(
                    of: find.text('List'),
                    matching: find.byType(AnimatedContainer),
                  )
                  .first,
            )
            .decoration! as BoxDecoration;
        expect(listFill.color, c.primary);
        final label = tester.widget<Text>(find.text('List')).style!.color;
        expect(label, c.onPrimary);
      });
    }

    testWidgets('is 36px high on desktop and 48 on Android', (tester) async {
      await tester.pumpWidget(seg(onChanged: (_) {}));
      expect(
        tester.getSize(find.byType(TfSegmentedControl<String>)).height,
        36,
      );
      await tester.pumpWidget(
        seg(onChanged: (_) {}, platform: TargetPlatform.android),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(TfSegmentedControl<String>)).height,
        48,
      );
    });

    testWidgets('tap selects; Space selects focused segment', (tester) async {
      var value = 'list';
      await tester.pumpWidget(
        tfHarness(
          StatefulBuilder(
            builder: (context, setState) => SizedBox(
              width: 320,
              child: TfSegmentedControl<String>(
                segments: const [
                  TfSegment(value: 'list', label: 'List'),
                  TfSegment(value: 'board', label: 'Board'),
                ],
                value: value,
                onChanged: (v) => setState(() => value = v),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Board'));
      await tester.pump();
      expect(value, 'board');
      // One tab stop, on the selected segment; arrows move focus.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(value, 'list');
    });

    testWidgets('disabled segment exposes its reason and ignores taps', (
      tester,
    ) async {
      String? picked;
      await tester.pumpWidget(seg(onChanged: (v) => picked = v));
      await tester.tap(find.text('Calendar'));
      expect(picked, isNull);
      await hover(tester, find.text('Calendar'));
      await tester.pump();
      expect(find.text('Needs dates'), findsOneWidget);
    });

    testWidgets('7 segments in 320px do not overflow and scroll', (
      tester,
    ) async {
      await tester.pumpWidget(
        tfHarness(
          SizedBox(
            width: 320,
            child: TfSegmentedControl<int>(
              segments: [
                for (var i = 0; i < 7; i++)
                  TfSegment(value: i, label: 'Segment $i'),
              ],
              value: 0,
              onChanged: (_) {},
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });

    testWidgets('semantics: selected, in a group, enabled', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(seg(onChanged: (_) {}));
      expect(
        tester.getSemantics(find.text('List')),
        matchesSemantics(
          label: 'List',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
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
  });

  group('TfTabs', () {
    Widget tabs({
      int index = 0,
      ValueChanged<int>? onChanged,
      Brightness brightness = Brightness.light,
      bool reduced = false,
      double width = 400,
    }) =>
        tfHarness(
          SizedBox(
            width: width,
            child: TfTabs(
              tabs: const [
                TfTab(label: 'Tasks', count: '12'),
                TfTab(label: 'Calendar'),
                TfTab(
                  label: 'Analytics',
                  enabled: false,
                  disabledReason: 'Coming later',
                ),
              ],
              selectedIndex: index,
              onChanged: onChanged,
              semanticLabel: 'Sections',
            ),
          ),
          brightness: brightness,
          disableAnimations: reduced,
        );

    Rect indicator(WidgetTester tester) =>
        tester.getRect(find.byKey(const ValueKey('tf-tab-indicator')));

    for (final entry in tfBrightnesses.entries) {
      testWidgets('indicator is the primary colour (${entry.key})', (
        tester,
      ) async {
        await tester.pumpWidget(
          tabs(onChanged: (_) {}, brightness: entry.value),
        );
        final box = tester.widget<ColoredBox>(
          find.descendant(
            of: find.byKey(const ValueKey('tf-tab-indicator')),
            matching: find.byType(ColoredBox),
          ),
        );
        expect(box.color, _colors(entry.value).primary);
      });
    }

    testWidgets('is 40px high with a 2px underline', (tester) async {
      await tester.pumpWidget(tabs(onChanged: (_) {}));
      expect(tester.getSize(find.byType(TfTabs)).height, 40);
      expect(indicator(tester).height, 2);
    });

    testWidgets('tapping a tab calls onChanged and the indicator slides', (
      tester,
    ) async {
      var index = 0;
      await tester.pumpWidget(
        tfHarness(
          StatefulBuilder(
            builder: (context, setState) => SizedBox(
              width: 400,
              child: TfTabs(
                tabs: const [
                  TfTab(label: 'Tasks'),
                  TfTab(label: 'Calendar'),
                ],
                selectedIndex: index,
                onChanged: (i) => setState(() => index = i),
              ),
            ),
          ),
        ),
      );
      final before = indicator(tester).left;
      await tester.tap(find.text('Calendar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final mid = indicator(tester).left;
      expect(mid, greaterThan(before));
      await tester.pumpAndSettle();
      final after = indicator(tester).left;
      expect(after, greaterThan(mid));
      expect(index, 1);
    });

    testWidgets('reduced motion jumps the indicator without frames', (
      tester,
    ) async {
      var index = 0;
      await tester.pumpWidget(
        tfHarness(
          StatefulBuilder(
            builder: (context, setState) => SizedBox(
              width: 400,
              child: TfTabs(
                tabs: const [
                  TfTab(label: 'A'),
                  TfTab(label: 'B'),
                ],
                selectedIndex: index,
                onChanged: (i) => setState(() => index = i),
              ),
            ),
          ),
          disableAnimations: true,
        ),
      );
      await tester.tap(find.text('B'));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      expect(indicator(tester).left, greaterThan(0));
    });

    testWidgets('disabled tab ignores taps and shows its reason', (
      tester,
    ) async {
      var changed = false;
      await tester.pumpWidget(tabs(onChanged: (_) => changed = true));
      await tester.tap(find.text('Analytics'));
      expect(changed, isFalse);
      await hover(tester, find.text('Analytics'));
      await tester.pump();
      expect(find.text('Coming later'), findsOneWidget);
    });

    testWidgets('keyboard: Enter activates the focused tab', (tester) async {
      var index = 0;
      await tester.pumpWidget(
        tfHarness(
          StatefulBuilder(
            builder: (context, setState) => SizedBox(
              width: 400,
              child: TfTabs(
                tabs: const [
                  TfTab(label: 'A'),
                  TfTab(label: 'B'),
                ],
                selectedIndex: index,
                onChanged: (i) => setState(() => index = i),
              ),
            ),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(index, 1);
    });

    testWidgets('overflowing tabs scroll without an overflow error', (
      tester,
    ) async {
      await tester.pumpWidget(tabs(onChanged: (_) {}, width: 160));
      expect(tester.takeException(), isNull);
    });

    testWidgets('semantics: tab role, selected, enabled', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(tabs(onChanged: (_) {}));
      final node = tester.getSemantics(
        find.text('Tasks 12', findRichText: true),
      );
      expect(node.role, SemanticsRole.tab);
      expect(node.flagsCollection.isSelected, Tristate.isTrue);
      handle.dispose();
    });
  });
}
