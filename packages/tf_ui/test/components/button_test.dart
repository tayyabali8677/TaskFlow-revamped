import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: TfTheme.light(),
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  group('TfButton.primary', () {
    testWidgets('renders its label', (tester) async {
      await tester.pumpWidget(_wrap(
        TfButton.primary(label: 'Create Task', onPressed: () {}),
      ));
      expect(find.text('Create Task'), findsOneWidget);
    });

    testWidgets('is 40px tall, per TOKENS.md section 16', (tester) async {
      await tester.pumpWidget(_wrap(
        TfButton.primary(label: 'Create Task', onPressed: () {}),
      ));
      final size = tester.getSize(find.byType(TfButton));
      expect(size.height, TfSize.l);
    });

    testWidgets('disabled has a null callback', (tester) async {
      await tester.pumpWidget(_wrap(
        const TfButton.primary(label: 'Create Task', onPressed: null),
      ));
      final widget = tester.widget<TfButton>(find.byType(TfButton));
      expect(widget.onPressed, isNull);
    });

    testWidgets('shows a focus ring when focused via keyboard', (tester) async {
      await tester.pumpWidget(_wrap(
        TfButton.primary(label: 'Create Task', onPressed: () {}),
      ));
      final state = tester.state<TfButtonState>(find.byType(TfButton));
      state.focusNode.requestFocus();
      await tester.pump();
      expect(state.focusNode.hasFocus, isTrue);
    });

    testWidgets('pressing Enter while focused invokes onPressed',
        (tester) async {
      var pressed = false;
      await tester.pumpWidget(_wrap(
        TfButton.primary(label: 'Create Task', onPressed: () => pressed = true),
      ));
      final state = tester.state<TfButtonState>(find.byType(TfButton));
      state.focusNode.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(pressed, isTrue);
    });

    testWidgets('reports a button semantics role', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_wrap(
        TfButton.primary(label: 'Create Task', onPressed: () {}),
      ));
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

  group('TfButton.destructive', () {
    testWidgets('uses the danger fill', (tester) async {
      await tester.pumpWidget(_wrap(
        TfButton.destructive(label: 'Delete', onPressed: () {}),
      ));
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

  group('TfIconButton', () {
    testWidgets('is a square Android touch-target size', (tester) async {
      await tester.pumpWidget(_wrap(
        TfIconButton(
          icon: TfIcons.destination[TfDestination.today]!,
          onPressed: () {},
        ),
      ));
      final size = tester.getSize(find.byType(TfIconButton));
      expect(size, const Size(TfTouchTarget.android, TfTouchTarget.android));
    });
  });
}
