import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import 'contrast_pairs.dart';

void main() {
  group('the default sets are Grove (decision D-1)', () {
    test('TfColorSet.light and .dark are the default palette', () {
      expect(TfColorSet.light, same(TfPalettes.defaultPalette.light));
      expect(TfColorSet.dark, same(TfPalettes.defaultPalette.dark));
      expect(TfSidebarSet.light, same(TfColorSet.light.sidebar));
      expect(TfSidebarSet.dark, same(TfColorSet.dark.sidebar));
    });

    test('Grove light pins the options README section 3A values', () {
      const g = groveLight;
      expect(g.background, const Color(0xFFF5F2EA));
      expect(g.surface, const Color(0xFFFCFAF5));
      expect(g.textPrimary, const Color(0xFF17211C));
      expect(g.primary, const Color(0xFF1B5E45));
      expect(g.copperFill, const Color(0xFF2A7A5A));
      expect(g.signalText, const Color(0xFFB14510));
      expect(g.signalFill, const Color(0xFFE55D1F));
      expect(g.dangerText, const Color(0xFFB3213A));
    });

    test('Grove light has the paper rail (README section 8, D-4)', () {
      const s = groveSidebarLight;
      expect(s.background, const Color(0xFFEAE4D6));
      expect(s.text, const Color(0xFF1F3A2D));
      expect(s.textMuted, const Color(0xFF475A50));
      expect(s.textActive, const Color(0xFF144A36));
      expect(s.pillActive, const Color(0xFFC6DAC6));
      expect(s.divider, const Color(0xFFD9D2C0));
    });

    test('Grove dark has the forest rail, lighter than the canvas', () {
      const d = groveDark;
      expect(d.sidebar.background, const Color(0xFF14271E));
      expect(d.primary, const Color(0xFF86D4A7));
      expect(d.onPrimary, const Color(0xFF0A2016));
      expect(
        relativeLuminance(d.sidebar.background),
        greaterThan(relativeLuminance(d.background)),
      );
    });
  });

  group('Tidewater (current) is the look as built, unchanged (D-3)', () {
    const l = tidewaterLight;
    const d = tidewaterDark;

    test('canvas, accent and danger, per TOKENS.md section 21.2', () {
      expect(l.background, const Color(0xFFF5F9F7));
      expect(d.background, const Color(0xFF08100E));
      expect(l.copperText, const Color(0xFF0B7A71));
      expect(l.copperFill, const Color(0xFF0E9488));
      expect(l.dangerFill, const Color(0xFFD23A3A));
      expect(l.dangerText, const Color(0xFFC42B2B));
      expect(l.sidebar.background, const Color(0xFFEBF3EF));
      expect(d.sidebar.background, const Color(0xFF060C0B));
      expect(l.tooltip, const Color(0xFF0F231E));
    });

    test('primary is the accent text value in both themes', () {
      for (final c in [l, d]) {
        expect(c.primary, c.copperText);
      }
    });

    test('the signal repeats the accent, as the today label drew before', () {
      expect(l.signalText, l.copperText);
      expect(l.signalFill, l.copperFill);
      expect(d.signalText, d.copperText);
      expect(TfPalettes.tidewater.signal.sharesAccent, isTrue);
    });

    test('the dark rail is darker than the page; the light rail is light', () {
      expect(
        relativeLuminance(d.sidebar.background),
        lessThan(relativeLuminance(d.background)),
      );
      expect(relativeLuminance(l.sidebar.background), greaterThan(0.5));
    });
  });

  group('Classic is the original navy and copper (D-2)', () {
    test('canvas, navy, copper and the navy rail come from before ba21ab0', () {
      const l = classicLight;
      expect(l.background, const Color(0xFFFAF8F3));
      expect(l.primary, const Color(0xFF0F2747));
      expect(l.copperFill, const Color(0xFFB87333));
      expect(l.sidebar.background, const Color(0xFF0F2747));
      expect(classicDark.sidebar.background, const Color(0xFF0F2747));
      expect(classicDark.surface, const Color(0xFF111B2E));
      expect(classicDark.copperFill, const Color(0xFFD28B57));
    });
  });

  for (final palette in TfPalettes.all) {
    group('${palette.id}: structure', () {
      test('light is light and dark is dark', () {
        expect(palette.light.brightness, Brightness.light);
        expect(palette.dark.brightness, Brightness.dark);
        expect(palette.colorsFor(Brightness.dark), same(palette.dark));
      });

      test('dark has its own character, not an inversion of light', () {
        final d = palette.dark;
        final l = palette.light;
        // Layers separate by lightness: canvas, surface, raised step up.
        expect(
            contrastRatio(d.surface, d.background), greaterThanOrEqualTo(1.15));
        expect(contrastRatio(d.surfaceRaised, d.surface),
            greaterThanOrEqualTo(1.10));
        for (final tone in TfStatusTone.values) {
          expect(tone.colorIn(d), isNot(tone.colorIn(l)), reason: '$tone');
        }
        expect(d.dangerText, isNot(l.dangerText));
        expect(d.successText, isNot(l.successText));
      });

      test('chart ramp is the lead accent plus four neutral steps', () {
        for (final c in [palette.light, palette.dark]) {
          expect(c.chart, hasLength(5));
          expect(c.chart.first, c.copperFill);
          for (final mark in c.chart) {
            expect(contrastRatio(mark, c.surface), greaterThanOrEqualTo(3.0));
          }
        }
      });

      test('statuses and priorities are distinct in both themes', () {
        for (final c in [palette.light, palette.dark]) {
          expect(
            TfStatusTone.values.map((s) => s.colorIn(c)).toSet(),
            hasLength(TfStatusTone.values.length),
          );
          expect(
            TfPriorityLevel.values.map((p) => p.colorIn(c)).toSet(),
            hasLength(TfPriorityLevel.values.length),
          );
        }
      });

      test('the scrim is translucent; every other token is opaque', () {
        for (final c in [palette.light, palette.dark]) {
          expect(c.scrim.a, inExclusiveRange(0, 1));
          for (final MapEntry(:key, :value) in tokensOf(c).entries) {
            expect(value.a, 1.0, reason: key);
          }
        }
      });
    });
  }

  test('TfColors.copyWith replaces or preserves the set', () {
    const original = TfColors(TfColorSet.light);
    final replaced = original.copyWith(set: TfColorSet.dark);
    expect(replaced.set, TfColorSet.dark);

    final preserved = original.copyWith();
    expect(preserved.set, TfColorSet.light);
  });

  test('TfColorSet.copyWith replaces only what it is given', () {
    const base = tidewaterLight;
    final next = base.copyWith(copperFill: const Color(0xFF123456));
    expect(next.copperFill, const Color(0xFF123456));
    expect(next.copperText, base.copperText);
    expect(next.status, same(base.status));
    expect(next.sidebar, same(base.sidebar));
    expect(next.tooltip, base.tooltip);
  });

  test('lerp snaps at the 0.5 boundary', () {
    const colorsA = TfColors(TfColorSet.light);
    const colorsB = TfColors(TfColorSet.dark);
    expect(colorsA.lerp(colorsB, 0.49), same(colorsA));
    expect(colorsA.lerp(colorsB, 0.5), same(colorsB));
  });

  testWidgets(
    'TfColorSet.of falls back to brightness when no TfColors extension '
    'is registered',
    (tester) async {
      late BuildContext capturedContext;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: Brightness.dark),
          home: Builder(
            builder: (context) {
              capturedContext = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(TfColorSet.of(capturedContext), TfColorSet.dark);
    },
  );
}
