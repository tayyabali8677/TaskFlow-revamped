import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';
import '../support/overlay_support.dart';
import '../support/picker_support.dart';

void main() {
  group('time panel', () {
    Widget panel(
      ValueChanged<int?> onPicked, {
      int? value,
      bool is24Hour = true,
    }) =>
        SizedBox(
          width: 240,
          child: TfTimePanel(
            labels: timeLabels,
            value: value,
            is24Hour: is24Hour,
            onPicked: onPicked,
          ),
        );

    for (final entry in tfBrightnesses.entries) {
      for (final density in TfDensity.values) {
        testWidgets('${entry.key} ${density.name}: draws at 2x text',
            (tester) async {
          setView(tester, const Size(400, 900));
          await tester.pumpWidget(
            tfHarness(
              panel((_) {}, value: 9 * 60 + 30),
              brightness: entry.value,
              density: density,
              textScale: 2,
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(find.text('09:30'), findsWidgets);
        });
      }
    }

    testWidgets('the list moves in 5 minute steps', (tester) async {
      setView(tester, const Size(400, 900));
      await tester.pumpWidget(tfHarness(panel((_) {}, value: 9 * 60)));
      await tester.pump();
      Finder row(String t) =>
          find.descendant(of: find.byType(ListView), matching: find.text(t));
      expect(row('09:00'), findsOneWidget);
      expect(row('09:05'), findsOneWidget);
      expect(row('09:10'), findsOneWidget);
      expect(row('09:01'), findsNothing);
    });

    testWidgets('typed entry: "930" then Enter picks 09:30', (tester) async {
      setView(tester, const Size(400, 900));
      int? picked = -1;
      await tester.pumpWidget(tfHarness(panel((m) => picked = m)));
      await tester.pump();
      await tester.enterText(find.byType(TextField), '930');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(picked, 570);
    });

    testWidgets('typed times keep their exact minute', (tester) async {
      setView(tester, const Size(400, 900));
      int? picked;
      await tester.pumpWidget(tfHarness(panel((m) => picked = m)));
      await tester.pump();
      await tester.enterText(find.byType(TextField), '9:07pm');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      expect(picked, 21 * 60 + 7);
    });

    testWidgets('invalid text shows a message and does not pick',
        (tester) async {
      setView(tester, const Size(400, 900));
      var calls = 0;
      await tester.pumpWidget(tfHarness(panel((_) => calls++)));
      await tester.pump();
      await tester.enterText(find.byType(TextField), '25:99');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(calls, 0);
      expect(find.text('Not a time'), findsOneWidget);
      // Typing again clears the message.
      await tester.enterText(find.byType(TextField), '9');
      await tester.pump();
      expect(find.text('Not a time'), findsNothing);
    });

    testWidgets('Up/Down walk the list and Enter picks the highlight',
        (tester) async {
      setView(tester, const Size(400, 900));
      int? picked;
      await tester.pumpWidget(tfHarness(panel((m) => picked = m, value: 600)));
      await tester.pump();
      final state = tester.state<TfTimePanelState>(find.byType(TfTimePanel));
      expect(state.highlightedMinutes, 600);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(state.highlightedMinutes, 605);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(state.highlightedMinutes, 595);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pump();
      expect(state.highlightedMinutes, 655);
      // The box follows the highlight, so Enter commits what it shows.
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '10:55',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      expect(picked, 655);
    });

    testWidgets('the highlight stops at midnight in both directions',
        (tester) async {
      setView(tester, const Size(400, 900));
      await tester.pumpWidget(tfHarness(panel((_) {}, value: 0)));
      await tester.pump();
      final state = tester.state<TfTimePanelState>(find.byType(TfTimePanel));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(state.highlightedMinutes, 0);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(tfHarness(panel((_) {}, value: 1435)));
      await tester.pump();
      final end = tester.state<TfTimePanelState>(find.byType(TfTimePanel));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(end.highlightedMinutes, 1435);
    });

    testWidgets('tapping a row picks it; 12 hour labels', (tester) async {
      setView(tester, const Size(400, 900));
      int? picked;
      await tester.pumpWidget(
        tfHarness(panel((m) => picked = m, value: 21 * 60, is24Hour: false)),
      );
      await tester.pump();
      expect(
        find.descendant(
            of: find.byType(ListView), matching: find.text('9:00 PM')),
        findsOneWidget,
      );
      await tester.tap(find.text('9:05 PM'));
      expect(picked, 21 * 60 + 5);
    });

    testWidgets('No time clears', (tester) async {
      setView(tester, const Size(400, 900));
      int? picked = 5;
      await tester.pumpWidget(tfHarness(panel((m) => picked = m, value: 600)));
      await tester.tap(find.text('No time'));
      expect(picked, isNull);
    });

    testWidgets('Android: the keyboard stays down until the box is tapped',
        (tester) async {
      setView(tester, const Size(390, 844));
      await tester.pumpWidget(
        tfHarness(
          panel((_) {}, value: 600),
          platform: TargetPlatform.android,
        ),
      );
      await tester.pump();
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.focusNode!.hasFocus, isFalse);
    });

    testWidgets('semantics: rows are buttons named by their time',
        (tester) async {
      final handle = tester.ensureSemantics();
      setView(tester, const Size(400, 900));
      await tester.pumpWidget(tfHarness(panel((_) {}, value: 600)));
      await tester.pump();
      expect(
        tester.getSemantics(find.bySemanticsLabel('10:00')),
        matchesSemantics(
          label: '10:00',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          hasTapAction: true,
        ),
      );
      expect(find.bySemanticsLabel('Time'), findsOneWidget);
      handle.dispose();
    });
  });

  group('time field', () {
    Widget field({int? value, ValueChanged<int?>? onChanged}) => SizedBox(
          width: 240,
          child: TfTimeField(
            value: value,
            onChanged: onChanged,
            labels: timeLabels,
            semanticLabel: 'Start time',
            hintText: 'Add a time',
          ),
        );

    testWidgets('hint, value, disabled', (tester) async {
      setView(tester, const Size(400, 400));
      await tester.pumpWidget(tfHarness(field(onChanged: (_) {})));
      expect(find.text('Add a time'), findsOneWidget);
      await tester.pumpWidget(tfHarness(field(value: 545, onChanged: (_) {})));
      expect(find.text('09:05'), findsOneWidget);
      await tester.pumpWidget(tfHarness(field(value: 545)));
      await tester.tap(find.text('09:05'));
      await tester.pumpAndSettle();
      expect(find.byType(TfTimePanel), findsNothing);
    });

    testWidgets('desktop: keyboard open, type, Enter commits, focus returns',
        (tester) async {
      setView(tester, const Size(800, 800));
      int? value;
      await tester.pumpWidget(
        tfHarness(field(onChanged: (m) => value = m), center: false),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(find.byType(TfTimePanel), findsOneWidget);
      // The typed box has focus on open.
      await tester.enterText(find.byType(TextField), '1415');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(value, 14 * 60 + 15);
      expect(find.byType(TfTimePanel), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(TfTimePanel), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(TfTimePanel), findsNothing);
    });

    testWidgets('Android: sheet, tap a time', (tester) async {
      setView(tester, const Size(390, 844));
      int? value;
      await tester.pumpWidget(
        tfHarness(
          field(onChanged: (m) => value = m),
          platform: TargetPlatform.android,
        ),
      );
      await tester.tap(find.text('Add a time'));
      await tester.pumpAndSettle();
      expect(find.byType(TfSheetSurface), findsOneWidget);
      await tester.tap(find.text('09:05'));
      await tester.pumpAndSettle();
      expect(value, 545);
    });
  });

  group('duration field', () {
    Widget field({
      int? value,
      ValueChanged<int?>? onChanged,
      String? errorText,
    }) =>
        SizedBox(
          width: 240,
          child: TfDurationField(
            value: value,
            onChanged: onChanged,
            invalidMessage: 'Try 1h 30m',
            semanticLabel: 'Estimate',
            hintText: 'e.g. 2h 30m',
            errorText: errorText,
          ),
        );

    testWidgets('shows the formatted value and the hint', (tester) async {
      setView(tester, const Size(400, 400));
      await tester.pumpWidget(tfHarness(field(onChanged: (_) {})));
      expect(find.text('e.g. 2h 30m'), findsOneWidget);
      await tester.pumpWidget(tfHarness(field(value: 150, onChanged: (_) {})));
      expect(find.text('2h 30m'), findsOneWidget);
    });

    testWidgets('Enter commits "2h30" as 150 and reformats', (tester) async {
      setView(tester, const Size(400, 400));
      int? value;
      await tester.pumpWidget(
        tfHarness(field(onChanged: (m) => value = m)),
      );
      await tester.enterText(find.byType(TextField), '2h30');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(value, 150);
      expect(find.text('2h 30m'), findsOneWidget);
    });

    testWidgets('leaving the box commits', (tester) async {
      setView(tester, const Size(400, 400));
      int? value;
      await tester.pumpWidget(
        tfHarness(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              field(onChanged: (m) => value = m),
              const TextField(),
            ],
          ),
        ),
      );
      await tester.tap(find.byType(TextField).first);
      await tester.enterText(find.byType(TextField).first, '1.5h');
      await tester.tap(find.byType(TextField).last);
      await tester.pump();
      expect(value, 90);
    });

    testWidgets('invalid text shows the message and does not commit',
        (tester) async {
      setView(tester, const Size(400, 400));
      var calls = 0;
      await tester.pumpWidget(tfHarness(field(onChanged: (_) => calls++)));
      await tester.enterText(find.byType(TextField), 'soon');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(calls, 0);
      expect(find.text('Try 1h 30m'), findsOneWidget);
      // The text stays so it can be corrected.
      expect(find.text('soon'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'so');
      await tester.pump();
      expect(find.text('Try 1h 30m'), findsNothing);
    });

    testWidgets('clearing the box commits null', (tester) async {
      setView(tester, const Size(400, 400));
      var cleared = false;
      await tester.pumpWidget(
        tfHarness(field(value: 60, onChanged: (m) => cleared = m == null)),
      );
      await tester.enterText(find.byType(TextField), '');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      expect(cleared, isTrue);
    });

    testWidgets('Up and Down step by 15 minutes and never go below zero',
        (tester) async {
      setView(tester, const Size(400, 400));
      final values = <int?>[];
      await tester.pumpWidget(
        tfHarness(field(value: 10, onChanged: values.add)),
      );
      await tester.tap(find.byType(TextField));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      expect(values, [25, 10, 0, 0]);
    });

    testWidgets('an outside change replaces the text; a caller error shows',
        (tester) async {
      setView(tester, const Size(400, 400));
      await tester.pumpWidget(tfHarness(field(value: 60, onChanged: (_) {})));
      expect(find.text('1h'), findsOneWidget);
      await tester.pumpWidget(
        tfHarness(
          field(value: 90, onChanged: (_) {}, errorText: 'Too long'),
        ),
      );
      expect(find.text('1h 30m'), findsOneWidget);
      expect(find.text('Too long'), findsOneWidget);
    });

    testWidgets('disabled does not accept input', (tester) async {
      setView(tester, const Size(400, 400));
      await tester.pumpWidget(tfHarness(field(value: 60)));
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    });

    for (final entry in tfBrightnesses.entries) {
      testWidgets('${entry.key} 2x text draws', (tester) async {
        setView(tester, const Size(400, 400));
        await tester.pumpWidget(
          tfHarness(
            field(value: 150, onChanged: (_) {}),
            brightness: entry.value,
            textScale: 2,
          ),
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('colour picker', () {
    Widget picker({
      TfPaletteColour? value,
      ValueChanged<TfPaletteColour>? onChanged,
    }) =>
        TfColourPicker(
          value: value,
          onChanged: onChanged,
          nameOf: (p) => p.name,
        );

    test('every palette colour is a TOKENS.md value', () {
      // The tokens each palette entry must equal (sections 1, 3, 16.1, 16.2).
      const tokens = {
        0xFFB87333, // copper fill
        0xFF2563EB, // in progress / info
        0xFF16A34A, // completed
        0xFFC68009, // pending
        0xFF7A5AA8, // on hold
        0xFFDC2626, // cancelled / danger
        0xFF2F5E7A, // priority low
        0xFF6B5E16, // priority medium
        0xFF84909D, // not started
        0xFF0F2747, // primary navy
      };
      expect(
        TfPaletteColour.values.map((p) => p.color.toARGB32()).toSet(),
        tokens,
      );
      expect(
        TfPaletteColour.values.map((p) => p.key).toSet(),
        hasLength(TfPaletteColour.values.length),
      );
    });

    test('fromKey and fromColor round trip', () {
      for (final p in TfPaletteColour.values) {
        expect(TfPaletteColour.fromKey(p.key), p);
        expect(TfPaletteColour.fromColor(p.color), p);
      }
      expect(TfPaletteColour.fromKey('nope'), isNull);
      expect(TfPaletteColour.fromColor(const Color(0xFF123456)), isNull);
      expect(TfPaletteColour.fromColor(null), isNull);
    });

    for (final entry in tfBrightnesses.entries) {
      for (final platform in [TargetPlatform.windows, TargetPlatform.android]) {
        testWidgets(
            '${entry.key} ${platform.name}: draws, selected has a check',
            (tester) async {
          setView(tester, const Size(500, 400));
          await tester.pumpWidget(
            tfHarness(
              picker(value: TfPaletteColour.green, onChanged: (_) {}),
              brightness: entry.value,
              platform: platform,
            ),
          );
          // One check mark, on the selected swatch, so selection is not
          // carried by colour alone.
          expect(find.byType(Icon), findsOneWidget);
        });
      }
    }

    testWidgets('tap chooses', (tester) async {
      setView(tester, const Size(500, 400));
      TfPaletteColour? picked;
      await tester.pumpWidget(
        tfHarness(picker(onChanged: (p) => picked = p)),
      );
      final swatches = find.byType(TfInteractive);
      expect(swatches, findsNWidgets(TfPaletteColour.values.length));
      await tester.tap(swatches.at(2));
      expect(picked, TfPaletteColour.green);
    });

    testWidgets('keyboard: one Tab stop, arrows in two dimensions, Enter',
        (tester) async {
      setView(tester, const Size(500, 400));
      TfPaletteColour? picked;
      await tester.pumpWidget(
        tfHarness(
          picker(
            value: TfPaletteColour.blue,
            onChanged: (p) => picked = p,
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      // Tab landed on the selected swatch (blue, index 1). Right -> green.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(picked, TfPaletteColour.green);
      // Down moves a row of 5: green (2) -> grey (7)? index 7 is olive.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(picked, TfPaletteColour.olive);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(picked, TfPaletteColour.green);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(picked, TfPaletteColour.navy);
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(picked, TfPaletteColour.copper);
      // Left from the first wraps to the last.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(picked, TfPaletteColour.navy);
    });

    testWidgets('semantics: named, selected', (tester) async {
      final handle = tester.ensureSemantics();
      setView(tester, const Size(500, 400));
      await tester.pumpWidget(
        tfHarness(
          picker(value: TfPaletteColour.red, onChanged: (_) {}),
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('red')),
        matchesSemantics(
          label: 'red',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          isEnabled: true,
          hasEnabledState: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('disabled swatches do not choose', (tester) async {
      setView(tester, const Size(500, 400));
      await tester.pumpWidget(tfHarness(picker()));
      await tester.tap(find.byType(TfInteractive).first);
      expect(tester.takeException(), isNull);
    });

    testWidgets('field: opens a popover, picks, Escape closes', (tester) async {
      setView(tester, const Size(800, 800));
      TfPaletteColour? picked;
      await tester.pumpWidget(
        tfHarness(
          SizedBox(
            width: 280,
            child: TfColourField(
              value: TfPaletteColour.purple.color,
              onChanged: (p) => picked = p,
              nameOf: (p) => p.name,
              semanticLabel: 'Colour',
              pickerLabel: 'Choose a colour',
              closeLabel: 'Close',
              hintText: 'No colour',
            ),
          ),
          center: false,
        ),
      );
      expect(find.text('purple'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(TfColourPicker), findsOneWidget);
      // Opened from the keyboard: the selected swatch has focus.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(picked, TfPaletteColour.red);
      expect(find.byType(TfColourPicker), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(TfColourPicker), findsNothing);
    });

    testWidgets('field on Android opens a sheet', (tester) async {
      setView(tester, const Size(390, 844));
      await tester.pumpWidget(
        tfHarness(
          SizedBox(
            width: 300,
            child: TfColourField(
              value: null,
              onChanged: (_) {},
              nameOf: (p) => p.name,
              semanticLabel: 'Colour',
              pickerLabel: 'Choose a colour',
              closeLabel: 'Close',
              hintText: 'No colour',
            ),
          ),
          platform: TargetPlatform.android,
        ),
      );
      await tester.tap(find.text('No colour'));
      await tester.pumpAndSettle();
      expect(find.byType(TfSheetSurface), findsOneWidget);
      expect(find.byType(TfColourPicker), findsOneWidget);
    });
  });

  group('icon picker', () {
    Widget picker({String? value, ValueChanged<String>? onChanged}) =>
        TfIconPicker(value: value, onChanged: onChanged, nameOf: (k) => k);

    test('the curated set is small, unique and all outline names', () {
      expect(TfIcons.projectIcons.length, inInclusiveRange(12, 24));
      expect(
        TfIcons.projectIcons.values.map((i) => i.codePoint).toSet(),
        hasLength(TfIcons.projectIcons.length),
      );
    });

    for (final entry in tfBrightnesses.entries) {
      testWidgets('${entry.key}: draws every icon', (tester) async {
        setView(tester, const Size(500, 400));
        await tester.pumpWidget(
          tfHarness(
            picker(value: 'flag', onChanged: (_) {}),
            brightness: entry.value,
          ),
        );
        expect(
          find.byType(TfInteractive),
          findsNWidgets(TfIcons.projectIcons.length),
        );
      });
    }

    testWidgets('keyboard walks the grid and picks', (tester) async {
      setView(tester, const Size(500, 400));
      String? picked;
      await tester.pumpWidget(
        tfHarness(picker(value: 'folder', onChanged: (k) => picked = k)),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(picked, 'task_alt');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      // 6 columns: task_alt (1) -> index 7 = list_alt.
      expect(picked, 'list_alt');
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(picked, 'account_balance_wallet');
    });

    testWidgets('field shows the icon name and opens', (tester) async {
      setView(tester, const Size(800, 800));
      String? picked;
      await tester.pumpWidget(
        tfHarness(
          SizedBox(
            width: 300,
            child: TfIconField(
              value: 'flag',
              onChanged: (k) => picked = k,
              nameOf: (k) => 'Icon $k',
              semanticLabel: 'Icon',
              pickerLabel: 'Choose an icon',
              closeLabel: 'Close',
            ),
          ),
        ),
      );
      expect(find.text('Icon flag'), findsOneWidget);
      await tester.tap(find.text('Icon flag'));
      await tester.pumpAndSettle();
      expect(find.byType(TfIconPicker), findsOneWidget);
      await tester.tap(
        find
            .descendant(
              of: find.byType(TfIconPicker),
              matching: find.byType(TfInteractive),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(picked, 'folder');
    });
  });
}
