import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';
import '../support/overlay_support.dart';
import '../support/picker_support.dart';

final _many = [
  for (var i = 0; i < 5000; i++)
    TfEntityOption<int>(value: i, label: 'Item $i'),
];

Widget panel(
  List<TfEntityOption<int>> options, {
  ValueChanged<List<int>>? onChanged,
  Future<TfEntityOption<int>?> Function(String)? onCreate,
}) =>
    SizedBox(
      width: 320,
      child: TfEntityPickerPanel<int>(
        options: options,
        selected: const [],
        labels: entityLabels,
        onChanged: onChanged ?? (_) {},
        onCreate: onCreate,
        multiple: true,
      ),
    );

void main() {
  group('5,000 options', () {
    testWidgets('builds only the visible rows, quickly', (tester) async {
      setView(tester, const Size(400, 700));
      final watch = Stopwatch()..start();
      await tester.pumpWidget(tfHarness(panel(_many)));
      await tester.pump();
      watch.stop();
      expect(watch.elapsedMilliseconds, lessThan(3000));
      final built = find.textContaining('Item ').evaluate().length;
      expect(built, lessThan(40), reason: 'rows built: $built');
      expect(find.text('Item 0'), findsOneWidget);
    });

    testWidgets('Ctrl+End and PageDown move the highlight and scroll it in',
        (tester) async {
      setView(tester, const Size(400, 700));
      final picked = <List<int>>[];
      await tester.pumpWidget(tfHarness(panel(_many, onChanged: picked.add)));
      await tester.pump();
      final state = tester.state<TfEntityPickerPanelState<int>>(
        find.byType(TfEntityPickerPanel<int>),
      );
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      }
      await tester.pump();
      await tester.pump();
      expect(state.highlightIndex, 15);
      expect(find.text('Item 15'), findsOneWidget);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
      await tester.pump();
      expect(state.highlightIndex, 4999);
      expect(find.text('Item 4999'), findsOneWidget);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      expect(picked.last, [4999]);
    });

    testWidgets('search filters thousands of rows', (tester) async {
      setView(tester, const Size(400, 700));
      await tester.pumpWidget(tfHarness(panel(_many)));
      await tester.enterText(find.byType(TextField), 'item 4999');
      await tester.pump();
      expect(find.text('Item 4999'), findsOneWidget);
      expect(find.text('Item 0'), findsNothing);
      await tester.enterText(find.byType(TextField), 'item 12');
      await tester.pump();
      // 12, 120-129, 1200-1299 ... all match but only a screenful is built.
      expect(find.textContaining('Item 12').evaluate().length, lessThan(40));
    });
  });

  group('Arabic and Urdu', () {
    final options = [
      const TfEntityOption<int>(value: 1, label: 'كتاب'),
      const TfEntityOption<int>(value: 2, label: 'گھر'),
      const TfEntityOption<int>(value: 3, label: 'دفتر'),
      const TfEntityOption<int>(value: 4, label: 'Café'),
    ];

    testWidgets('a Persian kaf finds an Arabic kaf, and vice versa',
        (tester) async {
      setView(tester, const Size(400, 700));
      await tester.pumpWidget(tfHarness(panel(options)));
      await tester.enterText(find.byType(TextField), 'کتاب');
      await tester.pump();
      expect(find.text('كتاب'), findsOneWidget);
      expect(find.text('دفتر'), findsNothing);
    });

    testWidgets('Urdu text and accents filter', (tester) async {
      setView(tester, const Size(400, 700));
      await tester.pumpWidget(tfHarness(panel(options)));
      await tester.enterText(find.byType(TextField), 'گھ');
      await tester.pump();
      expect(find.text('گھر'), findsOneWidget);
      expect(find.text('كتاب'), findsNothing);
      await tester.enterText(find.byType(TextField), 'cafe');
      await tester.pump();
      expect(find.text('Café'), findsOneWidget);
    });

    testWidgets('creating a near-duplicate is refused with a message',
        (tester) async {
      setView(tester, const Size(400, 700));
      await tester.pumpWidget(
        tfHarness(panel(options, onCreate: (n) async => null)),
      );
      await tester.enterText(find.byType(TextField), 'کتاب ');
      await tester.pump();
      expect(find.text('"کتاب" already exists'), findsOneWidget);
      expect(find.textContaining('Create'), findsNothing);
      await tester.enterText(find.byType(TextField), 'CAFE');
      await tester.pump();
      expect(find.text('"CAFE" already exists'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'كتب');
      await tester.pump();
      expect(find.text('Create "كتب"'), findsOneWidget);
    });
  });

  test('tfFoldText', () {
    expect(tfFoldText(' Café '), 'cafe');
    expect(tfFoldText('كتاب'), tfFoldText('کتاب'));
    expect(tfFoldText('أحمد'), tfFoldText('احمد'));
    expect(tfFoldText('مُحَمَّد'), tfFoldText('محمد'));
    expect(tfFoldText('١٢٣'), '123');
    expect(tfFoldText('دفتر'), isNot(tfFoldText('كتاب')));
  });
}
