import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

Widget _wrap(Widget child, {TextDirection dir = TextDirection.ltr}) =>
    MaterialApp(
      theme: TfTheme.light(),
      home: Directionality(
        textDirection: dir,
        child: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );

void main() {
  group('TfPageHeader', () {
    testWidgets('title is a heading; the back arrow leads and is labelled',
        (tester) async {
      var back = 0;
      await tester.pumpWidget(
        _wrap(
          TfPageHeader(
            title: 'Logbook',
            backLabel: 'Back to Tasks',
            backKey: const ValueKey('back'),
            onBack: () => back++,
          ),
        ),
      );
      expect(find.text('Logbook'), findsOneWidget);
      expect(find.bySemanticsLabel('Back to Tasks'), findsOneWidget);
      final arrow = tester.getTopLeft(find.byKey(const ValueKey('back')));
      final title = tester.getTopLeft(find.text('Logbook'));
      expect(arrow.dx, lessThan(title.dx), reason: 'the arrow leads');
      await tester.tap(find.byKey(const ValueKey('back')));
      expect(back, 1);
    });

    testWidgets('mirrors in a right-to-left language', (tester) async {
      await tester.pumpWidget(
        _wrap(
          TfPageHeader(title: 'T', backLabel: 'B', onBack: () {}),
          dir: TextDirection.rtl,
        ),
      );
      final arrow = tester.getTopLeft(find.byType(TfIconButton));
      final title = tester.getTopLeft(find.text('T'));
      expect(arrow.dx, greaterThan(title.dx));
    });

    testWidgets('without a back label there is no arrow', (tester) async {
      await tester.pumpWidget(_wrap(const TfPageHeader(title: 'Inbox')));
      expect(find.byType(TfIconButton), findsNothing);
    });

    testWidgets('actions share the row on a wide page and wrap on a phone',
        (tester) async {
      Widget header() => TfPageHeader(
            title: 'Weekly wellbeing report',
            backLabel: 'Back',
            onBack: () {},
            actions: [TfButton.primary(label: 'Add', onPressed: () {})],
          );
      tester.view.physicalSize = const Size(1000, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_wrap(header()));
      expect(
        tester.getCenter(find.text('Add')).dy,
        closeTo(tester.getCenter(find.text('Weekly wellbeing report')).dy, 30),
      );
      tester.view.physicalSize = const Size(300, 800);
      await tester.pumpWidget(_wrap(header()));
      expect(tester.takeException(), isNull);
      expect(
        tester.getTopLeft(find.text('Add')).dy,
        greaterThan(tester.getTopLeft(find.text('Weekly wellbeing report')).dy),
      );
    });
  });

  group('TfButton.tertiary', () {
    testWidgets('is underlined so it reads as tappable; others are not',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          Column(
            children: [
              TfButton.tertiary(label: 'Link', onPressed: () {}),
              TfButton.tertiary(
                label: 'Quiet',
                underline: false,
                onPressed: () {},
              ),
              TfButton.secondary(label: 'Second', onPressed: () {}),
            ],
          ),
        ),
      );
      TextDecoration? of(String t) =>
          tester.widget<Text>(find.text(t)).style?.decoration;
      expect(of('Link'), TextDecoration.underline);
      expect(of('Quiet'), isNot(TextDecoration.underline));
      expect(of('Second'), isNot(TextDecoration.underline));
    });

    testWidgets('keeps the body-text colour, so contrast is unchanged',
        (tester) async {
      await tester.pumpWidget(
        _wrap(TfButton.tertiary(label: 'Link', onPressed: () {})),
      );
      final colours = TfColorSet.of(tester.element(find.text('Link')));
      expect(
        tester.widget<Text>(find.text('Link')).style?.color,
        colours.textPrimary,
      );
    });
  });
}
