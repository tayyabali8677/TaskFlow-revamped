import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';

void main() {
  group('TfTooltip', () {
    testWidgets('hover shows the message and leaving removes it', (
      tester,
    ) async {
      await tester.pumpWidget(
        tfHarness(
          const TfTooltip(message: 'Create a new task', child: Text('target')),
        ),
      );
      expect(find.text('Create a new task'), findsNothing);
      final gesture = await hover(tester, find.text('target'));
      await tester.pump();
      expect(find.text('Create a new task'), findsOneWidget);
      await gesture.moveTo(const Offset(1, 1));
      await tester.pump();
      expect(find.text('Create a new task'), findsNothing);
    });

    testWidgets('shows a shortcut hint when given', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          const TfTooltip(
            message: 'New task',
            shortcutHint: 'Ctrl+N',
            child: Text('target'),
          ),
        ),
      );
      await hover(tester, find.text('target'));
      await tester.pump();
      expect(find.text('Ctrl+N'), findsOneWidget);
    });

    testWidgets('uses the dark fill with white text in both themes', (
      tester,
    ) async {
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          tfHarness(
            const TfTooltip(message: 'Tip', child: Text('target')),
            brightness: brightness,
          ),
        );
        final gesture = await hover(tester, find.text('target'));
        await tester.pump();
        final box = tester.widget<DecoratedBox>(
          find.ancestor(
            of: find.text('Tip'),
            matching: find.byType(DecoratedBox),
          ),
        );
        final decoration = box.decoration as BoxDecoration;
        final set =
            brightness == Brightness.dark ? TfColorSet.dark : TfColorSet.light;
        expect(decoration.color, set.tooltip);
        // A dark fill in both themes (TOKENS section 16).
        expect(decoration.color!.computeLuminance(), lessThan(0.05));
        expect(decoration.borderRadius, BorderRadius.circular(TfRadius.sm));
        expect(
          tester.widget<Text>(find.text('Tip')).style?.color,
          const Color(0xFFFFFFFF),
        );
        await gesture.removePointer();
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('long press shows it on Android', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          const TfTooltip(message: 'Tip', child: Text('target')),
          platform: TargetPlatform.android,
        ),
      );
      await tester.longPress(find.text('target'));
      await tester.pump();
      expect(find.text('Tip'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Tip'), findsNothing);
    });

    testWidgets('hover does not show it on Android', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          const TfTooltip(message: 'Tip', child: Text('target')),
          platform: TargetPlatform.android,
        ),
      );
      await hover(tester, find.text('target'));
      await tester.pump();
      expect(find.text('Tip'), findsNothing);
    });

    testWidgets('needs no animation frames with reduced motion', (
      tester,
    ) async {
      await tester.pumpWidget(
        tfHarness(
          const TfTooltip(message: 'Tip', child: Text('target')),
          disableAnimations: true,
        ),
      );
      await hover(tester, find.text('target'));
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text('Tip'), findsOneWidget);
    });

    testWidgets('exposes the message as a semantics tooltip', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        tfHarness(const TfTooltip(message: 'Tip', child: Text('target'))),
      );
      expect(
        tester.getSemantics(find.text('target')),
        matchesSemantics(label: 'target', tooltip: 'Tip'),
      );
      handle.dispose();
    });
  });

  group('TfDensityScope', () {
    Future<double> heightOf(
      WidgetTester tester, {
      required TfDensity density,
      required TargetPlatform platform,
    }) async {
      late double h;
      await tester.pumpWidget(
        tfHarness(
          Builder(
            builder: (context) {
              h = TfDensityScope.controlHeight(context);
              return const SizedBox();
            },
          ),
          density: density,
          platform: platform,
        ),
      );
      return h;
    }

    testWidgets('comfortable is 40 on desktop', (tester) async {
      expect(
        await heightOf(
          tester,
          density: TfDensity.comfortable,
          platform: TargetPlatform.windows,
        ),
        40,
      );
    });

    testWidgets('compact is 32 on desktop', (tester) async {
      expect(
        await heightOf(
          tester,
          density: TfDensity.compact,
          platform: TargetPlatform.windows,
        ),
        32,
      );
    });

    testWidgets('compact is still 48 on Android', (tester) async {
      expect(
        await heightOf(
          tester,
          density: TfDensity.compact,
          platform: TargetPlatform.android,
        ),
        48,
      );
    });

    testWidgets('defaults to comfortable without a scope', (tester) async {
      late TfDensity d;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              d = TfDensityScope.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(d, TfDensity.comfortable);
    });
  });
}
