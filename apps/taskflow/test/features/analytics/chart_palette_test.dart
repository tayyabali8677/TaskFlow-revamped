/// Chart colour (P9 audit finding 5): one lead accent plus neutral steps taken
/// from the theme tokens, never the semantic hues; and a draw-in on first paint
/// that reduced motion switches off.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/analytics/chart_painters.dart';
import 'package:tf_ui/tf_ui.dart';

void main() {
  for (final set in [TfColorSet.light, TfColorSet.dark]) {
    final name = set.brightness.name;

    test(
        'the lead is the first chart token and no series is a status hue '
        '($name)', () {
      final colors = chartSeriesColors(set);
      expect(colors.first, set.chart.first);
      expect(chartLead(set), set.chart.first);
      final statusHues = {
        set.infoFill,
        set.successFill,
        set.warningFill,
        set.dangerFill,
      };
      expect(colors.where(statusHues.contains), isEmpty);
    });

    test('neutral steps are distinct and none is the accent ($name)', () {
      final neutrals = [for (var i = 0; i < 4; i++) chartNeutral(set, i)];
      expect(neutrals.toSet().length, 4);
      for (final n in neutrals) {
        expect(n, isNot(chartLead(set)));
      }
    });
  }

  testWidgets('the draw-in runs once from 0 to 1', (tester) async {
    final seen = <double>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ChartDrawIn(
          builder: (context, p) {
            seen.add(p);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(seen.first, 0);
    await tester.pumpAndSettle();
    expect(seen.last, 1);
    final count = seen.length;
    await tester.pump(const Duration(seconds: 1));
    expect(seen.length, count, reason: 'it does not replay');
  });

  testWidgets('reduced motion draws the finished chart at once',
      (tester) async {
    final seen = <double>[];
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: ChartDrawIn(
            builder: (context, p) {
              seen.add(p);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect(seen, everyElement(1));
    expect(tester.binding.transientCallbackCount, 0);
  });

  test('painters draw less at the start of the draw-in than at the end', () {
    // Bars grow from the baseline: a recording canvas sees shorter bars.
    double tallest(double progress) {
      final recorder = _BarRecorder();
      BarsPainter(
        series: const [
          [4, 8],
        ],
        colors: const [Colors.black],
        xLabels: const ['a', 'b'],
        style: const TextStyle(),
        axis: Colors.grey,
        progress: progress,
      ).paint(recorder, const Size(200, 100));
      return recorder.tallest;
    }

    expect(tallest(0.5), lessThan(tallest(1)));
    expect(tallest(0), 0);
  });
}

/// A canvas that remembers the tallest rounded rectangle drawn.
class _BarRecorder implements Canvas {
  double tallest = 0;

  @override
  void drawRRect(RRect rrect, Paint paint) {
    if (rrect.height > tallest) tallest = rrect.height;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
