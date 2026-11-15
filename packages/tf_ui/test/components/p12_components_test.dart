/// P12 components: the segmented ring (T08), the priority and status pills
/// (T03), the empty state's bright moment (T05) and the timer's numerals
/// (T08), in every palette.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

Widget _themed(
  Widget child, {
  required TfPalette palette,
  Brightness brightness = Brightness.light,
  bool disableAnimations = false,
  TextDirection direction = TextDirection.ltr,
}) {
  final theme = brightness == Brightness.dark
      ? TfTheme.dark(palette: palette)
      : TfTheme.light(palette: palette);
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: theme,
    builder: (context, app) => MediaQuery(
      data:
          MediaQuery.of(context).copyWith(disableAnimations: disableAnimations),
      child: Directionality(textDirection: direction, child: app!),
    ),
    home: Scaffold(body: Center(child: child)),
  );
}

TfPalette _palette(String id) => TfPalettes.byId(id)!;

void main() {
  group('segmentedRingFill', () {
    test('one segment per item up to the cap', () {
      expect(segmentedRingFill(3, 7), (segments: 7, filled: 3));
      expect(segmentedRingFill(0, 1), (segments: 1, filled: 0));
      expect(segmentedRingFill(5, 5), (segments: 5, filled: 5));
    });

    test('nothing due is one empty track', () {
      expect(segmentedRingFill(0, 0), (segments: 1, filled: 0));
    });

    test(
        'past the cap a segment is a share; any progress shows, only all '
        'done fills', () {
      expect(segmentedRingFill(1, 100, maxSegments: 24),
          (segments: 24, filled: 1));
      expect(segmentedRingFill(50, 100, maxSegments: 24),
          (segments: 24, filled: 12));
      expect(segmentedRingFill(99, 100, maxSegments: 24),
          (segments: 24, filled: 23));
      expect(segmentedRingFill(100, 100, maxSegments: 24),
          (segments: 24, filled: 24));
    });

    test('done is clamped into 0..total', () {
      expect(segmentedRingFill(9, 4), (segments: 4, filled: 4));
      expect(segmentedRingFill(-2, 4), (segments: 4, filled: 0));
    });
  });

  group('TfSegmentedRing', () {
    testWidgets('says its progress in words and hides the drawing',
        (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_themed(
        const TfSegmentedRing(
          done: 3,
          total: 7,
          semanticLabel: '3 of 7 done',
          child: Text('4'),
        ),
        palette: TfPalettes.byId(TfPalettes.defaultId)!,
      ));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('3 of 7 done'), findsOneWidget);
      expect(find.bySemanticsLabel('4'), findsNothing);
      handle.dispose();
    });

    testWidgets('sweeps in, and is drawn at once under reduced motion',
        (tester) async {
      SegmentedRingPainter painter() => tester
          .widgetList<CustomPaint>(find.descendant(
            of: find.byType(TfSegmentedRing),
            matching: find.byType(CustomPaint),
          ))
          .map((p) => p.painter)
          .whereType<SegmentedRingPainter>()
          .single;
      const ring = TfSegmentedRing(done: 4, total: 8, semanticLabel: 'x');
      final grove = _palette('grove');
      await tester.pumpWidget(_themed(ring, palette: grove));
      expect(painter().filled, lessThan(4));
      await tester.pumpAndSettle();
      expect(painter().filled, 4);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        _themed(ring, palette: grove, disableAnimations: true),
      );
      await tester.pump();
      expect(painter().filled, 4);
      expect(painter().segments, 8);
    });

    for (final p in TfPalettes.all) {
      for (final b in Brightness.values) {
        testWidgets(
            '${p.id} ${b.name}: done in the accent, the rest in the '
            'divider', (tester) async {
          await tester.pumpWidget(_themed(
            const TfSegmentedRing(done: 1, total: 3, semanticLabel: 'x'),
            palette: p,
            brightness: b,
            disableAnimations: true,
          ));
          final painter = tester
              .widgetList<CustomPaint>(find.byType(CustomPaint))
              .map((c) => c.painter)
              .whereType<SegmentedRingPainter>()
              .single;
          final set = p.colorsFor(b);
          expect(painter.doneColor, set.copperFill);
          expect(painter.todoColor, set.borderDivider);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('priority and status pills', () {
    for (final p in TfPalettes.all) {
      testWidgets('${p.id}: every level has its glyph and its word',
          (tester) async {
        for (final level in TfPriorityLevel.values) {
          await tester.pumpWidget(_themed(
            TfPriorityIndicator.pill(
              level: level,
              label: 'Word ${level.name}',
              semanticLabel: 'Priority: ${level.name}',
            ),
            palette: p,
          ));
          final icon = tester.widget<Icon>(find.byType(Icon));
          expect(icon.icon, TfIcons.priority[level]);
          expect(find.text('Word ${level.name}'), findsOneWidget);
          final signal = p.signal.allowed.contains(TfSignalUse.highPriority) &&
              level == TfPriorityLevel.high;
          expect(
            icon.color,
            signal ? p.light.signalText : level.colorIn(p.light),
            reason: '${p.id} ${level.name}',
          );
        }
      });

      testWidgets(
          '${p.id}: status pill marks in progress with the signal only '
          'where allowed', (tester) async {
        for (final tone in TfStatusTone.values) {
          await tester.pumpWidget(_themed(
            TfStatusIndicator.pill(tone: tone, label: 'S ${tone.name}'),
            palette: p,
          ));
          final icon = tester.widget<Icon>(find.byType(Icon));
          expect(icon.icon, TfIcons.status[tone]);
          expect(find.text('S ${tone.name}'), findsOneWidget);
          final signal = p.signal.allowed.contains(TfSignalUse.inProgress) &&
              tone == TfStatusTone.inProgress;
          expect(
              icon.color, signal ? p.light.signalFill : tone.colorIn(p.light));
        }
      });
    }

    testWidgets(
        'a long word ellipsises in a narrow row and RTL keeps the '
        'glyph first', (tester) async {
      await tester.pumpWidget(_themed(
        const SizedBox(
          width: 80,
          child: TfPriorityIndicator.pill(
            level: TfPriorityLevel.veryHigh,
            label: 'A very long priority name',
            semanticLabel: 'Priority',
          ),
        ),
        palette: _palette('grove'),
        direction: TextDirection.rtl,
      ));
      expect(tester.takeException(), isNull);
      final glyph = tester.getCenter(find.byType(Icon)).dx;
      final word = tester.getCenter(find.byType(Text)).dx;
      expect(glyph, greaterThan(word), reason: 'start is on the right');
    });
  });

  group('empty state bright moment', () {
    for (final p in TfPalettes.all) {
      testWidgets('${p.id}: first use is in the signal only where allowed',
          (tester) async {
        await tester.pumpWidget(_themed(
          TfEmptyState.firstUse(
            title: 'Nothing yet',
            message: 'Add one.',
            actionLabel: 'Add',
            onAction: () {},
          ),
          palette: p,
        ));
        final icon = tester.widget<Icon>(find.byType(Icon).first);
        final bright = p.signal.allowed.contains(TfSignalUse.brightMoment);
        expect(icon.color, bright ? p.light.signalText : p.light.copperText,
            reason: p.id);
      });
    }

    testWidgets('no results stays quiet in every palette', (tester) async {
      for (final p in TfPalettes.all) {
        // A fresh tree per palette: MaterialApp animates a theme change.
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(_themed(
          TfEmptyState.noResults(
            title: 'No match',
            message: 'Nothing matches.',
            clearLabel: 'Clear',
            onClear: () {},
          ),
          palette: p,
        ));
        final icon = tester.widget<Icon>(find.byType(Icon).first);
        expect(icon.color, p.light.textMuted, reason: p.id);
      }
    });
  });

  group('timer numerals', () {
    for (final p in TfPalettes.all) {
      testWidgets('${p.id}: digits use the numerals face with tabular figures',
          (tester) async {
        await tester.pumpWidget(_themed(
          TfTimerDisplay(
            state: TfTimerState.runningWork,
            digitsText: '25:00',
            phaseLabel: 'Focus',
            semanticLabel: '25 minutes left',
            labels: const TfTimerLabels(
              start: 'Start',
              pause: 'Pause',
              resume: 'Resume',
              skip: 'Skip',
              stop: 'Stop',
            ),
            onStart: () {},
          ),
          palette: p,
        ));
        final digits = tester.widget<Text>(find.text('25:00'));
        expect(digits.style!.fontFamily, p.fonts.numerals, reason: p.id);
        expect(digits.style!.fontWeight, p.fonts.numeralsWeight);
        expect(digits.style!.fontFeatures,
            contains(const FontFeature.tabularFigures()));
      });
    }
  });
}
