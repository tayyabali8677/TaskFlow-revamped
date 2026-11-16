// P16-L4: the strike-through of a completed title sweeps across once, never
// on first paint, and is instant under reduced motion.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';

const _lineColor = Color(0xFF123456);

Widget _host(ValueNotifier<bool> struck, {String title = 'Pay the rent'}) =>
    ValueListenableBuilder<bool>(
      valueListenable: struck,
      builder: (context, value, _) => SizedBox(
        width: 240,
        child: TfStrikeSweep(
          struck: value,
          color: _lineColor,
          child: Text(title, maxLines: 2),
        ),
      ),
    );

/// The decoration the title is drawn with, read where the Text sits.
TextDecoration? _decoration(WidgetTester tester) {
  final element = tester.element(find.text('Pay the rent').first);
  return DefaultTextStyle.of(element).style.decoration;
}

Finder get _clip => find.descendant(
      of: find.byType(TfStrikeSweep),
      matching: find.byType(ClipRect),
    );

void main() {
  testWidgets('already struck on first build: the line is there at once', (
    tester,
  ) async {
    await tester.pumpWidget(tfHarness(_host(ValueNotifier(true))));
    expect(_decoration(tester), TextDecoration.lineThrough);
    expect(_clip, findsNothing, reason: 'no sweep on first paint');
    expect(find.text('Pay the rent'), findsOneWidget);
  });

  testWidgets('not struck: no line, no clip', (tester) async {
    await tester.pumpWidget(tfHarness(_host(ValueNotifier(false))));
    expect(_decoration(tester), isNot(TextDecoration.lineThrough));
    expect(_clip, findsNothing);
  });

  testWidgets('completing sweeps the line from the start edge, then settles', (
    tester,
  ) async {
    final struck = ValueNotifier(false);
    await tester.pumpWidget(tfHarness(_host(struck)));
    struck.value = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(_clip, findsOneWidget, reason: 'mid sweep');
    final r = tester.renderObject<RenderClipRect>(_clip);
    final rect = r.clipper!.getClip(r.size);
    expect(rect.left, 0, reason: 'anchored at the start edge');
    expect(rect.width, inExclusiveRange(0, r.size.width));
    await tester.pumpAndSettle();
    expect(_clip, findsNothing, reason: 'settled: one struck Text');
    expect(_decoration(tester), TextDecoration.lineThrough);
  });

  testWidgets('the sweep clip grows over time', (tester) async {
    final struck = ValueNotifier(false);
    await tester.pumpWidget(tfHarness(_host(struck)));
    struck.value = true;
    await tester.pump();
    double clipWidth() {
      final r = tester.renderObject<RenderClipRect>(_clip);
      return r.clipper!.getClip(r.size).width;
    }

    await tester.pump(const Duration(milliseconds: 40));
    final early = clipWidth();
    await tester.pump(const Duration(milliseconds: 80));
    final later = clipWidth();
    expect(early, greaterThan(0));
    expect(later, greaterThan(early));
    await tester.pumpAndSettle();
  });

  testWidgets('right to left: the sweep starts at the right edge', (
    tester,
  ) async {
    final struck = ValueNotifier(false);
    await tester.pumpWidget(
      tfHarness(_host(struck), direction: TextDirection.rtl),
    );
    struck.value = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final r = tester.renderObject<RenderClipRect>(_clip);
    final rect = r.clipper!.getClip(r.size);
    expect(rect.right, r.size.width, reason: 'anchored at the start (right)');
    expect(rect.left, greaterThan(0));
    await tester.pumpAndSettle();
  });

  testWidgets('reduced motion: the line is there at once, nothing moves', (
    tester,
  ) async {
    final struck = ValueNotifier(false);
    await tester.pumpWidget(tfHarness(_host(struck), disableAnimations: true));
    struck.value = true;
    await tester.pump();
    expect(_clip, findsNothing);
    expect(_decoration(tester), TextDecoration.lineThrough);
  });

  testWidgets('un-completing removes the line at once', (tester) async {
    final struck = ValueNotifier(true);
    await tester.pumpWidget(tfHarness(_host(struck)));
    struck.value = false;
    await tester.pump();
    expect(_clip, findsNothing);
    expect(_decoration(tester), isNot(TextDecoration.lineThrough));
  });

  testWidgets('the sweep is not read twice by a screen reader', (tester) async {
    final struck = ValueNotifier(false);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(tfHarness(_host(struck)));
    struck.value = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.bySemanticsLabel('Pay the rent'), findsOneWidget);
    await tester.pumpAndSettle();
    handle.dispose();
  });

  testWidgets('a task row sweeps when completed in place, not when built', (
    tester,
  ) async {
    final done = ValueNotifier(false);
    await tester.pumpWidget(
      tfHarness(
        ValueListenableBuilder<bool>(
          valueListenable: done,
          builder: (context, v, _) => SizedBox(
            width: 480,
            child: TfTaskRow(
              title: 'Pay the rent',
              completed: v,
              onToggleComplete: (_) {},
              checkboxLabel: 'Done',
            ),
          ),
        ),
        platform: TargetPlatform.android,
      ),
    );
    expect(find.byType(ClipRect), findsNothing);
    done.value = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(_clip, findsOneWidget);
    await tester.pumpAndSettle();
    expect(_clip, findsNothing);
  });
}
