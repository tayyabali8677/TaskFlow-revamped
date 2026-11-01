import 'dart:ui' show SemanticsValidationResult;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/src/foundation/input_shell.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';

Size _shellSize(WidgetTester tester) =>
    tester.getSize(find.byType(TfInputShell).first);

BoxDecoration _border(WidgetTester tester) {
  final container = tester.widget<AnimatedContainer>(
    find.descendant(
      of: find.byType(TfInputShell).first,
      matching: find.byType(AnimatedContainer),
    ),
  );
  return container.foregroundDecoration! as BoxDecoration;
}

void main() {
  for (final entry in tfBrightnesses.entries) {
    final colors = entry.value == Brightness.dark
        ? TfColorSet.dark
        : TfColorSet.light;

    group('TfTextField (${entry.key})', () {
      testWidgets('default border, then focus makes a 2px focus ring', (
        tester,
      ) async {
        final node = FocusNode();
        addTearDown(node.dispose);
        await tester.pumpWidget(
          tfHarness(
            SizedBox(
              width: 300,
              child: TfTextField(focusNode: node, hintText: 'Task name'),
            ),
            brightness: entry.value,
          ),
        );
        var border = (_border(tester).border! as Border).top;
        expect(border.color, colors.borderInteractive);
        expect(border.width, 1);
        expect(find.text('Task name'), findsOneWidget);
        node.requestFocus();
        await tester.pumpAndSettle();
        border = (_border(tester).border! as Border).top;
        expect(border.color, colors.focusRing);
        expect(border.width, TfFocusRing.width);
      });

      testWidgets('hover strengthens the border', (tester) async {
        await tester.pumpWidget(
          tfHarness(
            const SizedBox(width: 300, child: TfTextField(hintText: 'x')),
            brightness: entry.value,
          ),
        );
        await hover(tester, find.byType(TfInputShell));
        await tester.pumpAndSettle();
        expect(
          (_border(tester).border! as Border).top.color,
          colors.borderStrong,
        );
      });

      testWidgets('error draws a 1px danger border and the message', (
        tester,
      ) async {
        await tester.pumpWidget(
          tfHarness(
            const SizedBox(
              width: 300,
              child: TfTextField(errorText: 'Name needed'),
            ),
            brightness: entry.value,
          ),
        );
        final side = (_border(tester).border! as Border).top;
        expect(side.color, colors.dangerText);
        expect(side.width, 1);
        expect(find.text('Name needed'), findsOneWidget);
      });

      testWidgets('disabled and readonly use the subtle fill', (tester) async {
        await tester.pumpWidget(
          tfHarness(
            const SizedBox(
              width: 300,
              child: TfTextField(enabled: false, hintText: 'x'),
            ),
            brightness: entry.value,
          ),
        );
        var container = tester.widget<AnimatedContainer>(
          find.descendant(
            of: find.byType(TfInputShell),
            matching: find.byType(AnimatedContainer),
          ),
        );
        expect(
          (container.decoration! as BoxDecoration).color,
          colors.surfaceSubtle,
        );
        await tester.pumpWidget(
          tfHarness(
            const SizedBox(width: 300, child: TfTextField(readOnly: true)),
            brightness: entry.value,
          ),
        );
        container = tester.widget<AnimatedContainer>(
          find.descendant(
            of: find.byType(TfInputShell),
            matching: find.byType(AnimatedContainer),
          ),
        );
        expect(
          (container.decoration! as BoxDecoration).color,
          colors.surfaceSubtle,
        );
      });
    });
  }

  group('TfTextField behaviour', () {
    testWidgets('controller and onChanged work', (tester) async {
      final controller = TextEditingController(text: 'abc');
      addTearDown(controller.dispose);
      final changes = <String>[];
      await tester.pumpWidget(
        tfHarness(
          SizedBox(
            width: 300,
            child: TfTextField(controller: controller, onChanged: changes.add),
          ),
        ),
      );
      expect(find.text('abc'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'abcd');
      expect(changes, ['abcd']);
      expect(controller.text, 'abcd');
    });

    testWidgets('height is 40 comfortable, 32 compact desktop, 48 Android', (
      tester,
    ) async {
      Future<double> height(TfDensity d, TargetPlatform p) async {
        await tester.pumpWidget(
          tfHarness(
            const SizedBox(width: 300, child: TfTextField()),
            density: d,
            platform: p,
          ),
        );
        await tester.pumpAndSettle();
        return _shellSize(tester).height;
      }

      expect(await height(TfDensity.comfortable, TargetPlatform.windows), 40);
      expect(await height(TfDensity.compact, TargetPlatform.windows), 32);
      expect(await height(TfDensity.compact, TargetPlatform.android), 48);
    });

    testWidgets('an error appearing does not change the widget height', (
      tester,
    ) async {
      Future<Size> size(String? error) async {
        await tester.pumpWidget(
          tfHarness(SizedBox(width: 300, child: TfTextField(errorText: error))),
        );
        await tester.pumpAndSettle();
        return tester.getSize(find.byType(TfTextField));
      }

      final without = await size(null);
      final withError = await size('Name needed');
      expect(withError, without);
    });

    testWidgets('without reserved space the error grows the widget', (
      tester,
    ) async {
      Future<double> height(String? error) async {
        await tester.pumpWidget(
          tfHarness(
            SizedBox(
              width: 300,
              child: TfTextField(errorText: error, reserveErrorSpace: false),
            ),
          ),
        );
        return tester.getSize(find.byType(TfTextField)).height;
      }

      expect(await height('Oops'), greaterThan(await height(null)));
    });

    testWidgets('exposes label, hint and invalid state in semantics', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        tfHarness(
          const SizedBox(
            width: 300,
            child: TfTextField(
              semanticLabel: 'Task name',
              hintText: 'Enter a name',
              errorText: 'Required',
            ),
          ),
        ),
      );
      final node = tester.getSemantics(find.byType(TextField));
      expect(node.label, contains('Task name'));
      expect(node.validationResult, SemanticsValidationResult.invalid);
      handle.dispose();
    });

    testWidgets('error message is a live region', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        tfHarness(
          const SizedBox(width: 300, child: TfTextField(errorText: 'Required')),
        ),
      );
      expect(
        tester.getSemantics(find.byType(TfValidationMessage)),
        matchesSemantics(label: 'Required', isLiveRegion: true),
      );
      handle.dispose();
    });

    testWidgets('disabled shows its reason as a hint and tooltip', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        tfHarness(
          const SizedBox(
            width: 300,
            child: TfTextField(
              enabled: false,
              disabledReason: 'Locked while syncing',
            ),
          ),
        ),
      );
      expect(find.bySemanticsLabel(RegExp('.*')), findsWidgets);
      await hover(tester, find.byType(TfInputShell));
      await tester.pump();
      expect(find.text('Locked while syncing'), findsOneWidget);
      handle.dispose();
    });
  });

  group('TfSearchField', () {
    testWidgets('clear button appears only with a value and clears', (
      tester,
    ) async {
      var cleared = 0;
      final changes = <String>[];
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        tfHarness(
          SizedBox(
            width: 300,
            child: TfSearchField(
              controller: controller,
              clearLabel: 'Clear search',
              hintText: 'Search tasks',
              onChanged: changes.add,
              onCleared: () => cleared++,
            ),
          ),
        ),
      );
      expect(find.bySemanticsLabel('Clear search'), findsNothing);
      await tester.enterText(find.byType(TextField), 'plan');
      await tester.pump();
      final clear = find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == 'Clear search',
      );
      expect(clear, findsOneWidget);
      await tester.tap(clear);
      await tester.pump();
      expect(controller.text, '');
      expect(cleared, 1);
      expect(changes.last, '');
      expect(clear, findsNothing);
    });

    testWidgets('disabled exposes its reason', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          const SizedBox(
            width: 300,
            child: TfSearchField(
              clearLabel: 'Clear',
              enabled: false,
              disabledReason: 'Nothing to search yet',
            ),
          ),
        ),
      );
      await hover(tester, find.byType(TfSearchField));
      await tester.pump();
      expect(find.text('Nothing to search yet'), findsOneWidget);
    });
  });

  group('TfTextArea', () {
    testWidgets('has a 96px minimum height and grows', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          const SizedBox(width: 300, child: TfTextArea(hintText: 'Details')),
        ),
      );
      expect(_shellSize(tester).height, 96);
      final controller = TextEditingController(
        text: List.filled(12, 'line').join('\n'),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        tfHarness(
          SizedBox(width: 300, child: TfTextArea(controller: controller)),
        ),
      );
      await tester.pumpAndSettle();
      expect(_shellSize(tester).height, greaterThan(96));
    });

    testWidgets('shows an error message and border', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          const SizedBox(
            width: 300,
            child: TfTextArea(errorText: 'Add details'),
          ),
        ),
      );
      expect(find.text('Add details'), findsOneWidget);
      expect(
        (_border(tester).border! as Border).top.color,
        TfColorSet.light.dangerText,
      );
    });
  });

  group('TfValidationMessage', () {
    for (final entry in tfBrightnesses.entries) {
      testWidgets('uses text-family colours (${entry.key})', (tester) async {
        final c = entry.value == Brightness.dark
            ? TfColorSet.dark
            : TfColorSet.light;
        await tester.pumpWidget(
          tfHarness(
            const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TfValidationMessage(
                  kind: TfValidationKind.success,
                  message: 's',
                ),
                TfValidationMessage(kind: TfValidationKind.error, message: 'e'),
                TfValidationMessage(
                  kind: TfValidationKind.warning,
                  message: 'w',
                ),
                TfValidationMessage(kind: TfValidationKind.info, message: 'i'),
              ],
            ),
            brightness: entry.value,
          ),
        );
        Color colorOf(String t) =>
            tester.widget<Text>(find.text(t)).style!.color!;
        expect(colorOf('s'), c.successText);
        expect(colorOf('e'), c.dangerText);
        expect(colorOf('w'), c.warningText);
        expect(colorOf('i'), c.infoText);
      });
    }

    testWidgets('each kind has a distinct filled icon', (tester) async {
      final icons = TfValidationKind.values
          .map(TfValidationMessage.iconFor)
          .toSet();
      expect(icons.length, 4);
    });
  });

  group('TfFormField', () {
    testWidgets('shows label, marker, help and reserves the error slot', (
      tester,
    ) async {
      Future<Size> size(String? error) async {
        await tester.pumpWidget(
          tfHarness(
            SizedBox(
              width: 300,
              child: TfFormField(
                label: 'Title',
                markerText: 'Optional',
                helpText: 'Shown on the card',
                errorText: error,
                child: TfTextField(
                  hasError: error != null,
                  reserveErrorSpace: false,
                ),
              ),
            ),
          ),
        );
        return tester.getSize(find.byType(TfFormField));
      }

      final without = await size(null);
      expect(find.textContaining('Title'), findsOneWidget);
      expect(find.textContaining('Optional'), findsOneWidget);
      expect(find.text('Shown on the card'), findsOneWidget);
      expect(await size('Required'), without);
    });
  });

  group('large text', () {
    testWidgets('fields do not overflow at 2x text on a narrow view', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        tfHarness(
          const Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                TfSearchField(clearLabel: 'Clear', hintText: 'Search tasks'),
                TfTextField(
                  errorText: 'A long error message that wraps around',
                ),
                TfTextArea(hintText: 'Details'),
              ],
            ),
          ),
          textScale: 2,
          center: false,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
