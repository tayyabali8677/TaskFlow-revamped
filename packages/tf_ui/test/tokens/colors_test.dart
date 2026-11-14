import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

void main() {
  test('light background matches TOKENS.md section 1', () {
    expect(TfColorSet.light.background, const Color(0xFFF5F9F7));
  });

  test('dark background matches TOKENS.md section 2', () {
    expect(TfColorSet.dark.background, const Color(0xFF08100E));
  });

  test('copper text and fill differ, per TOKENS.md section 3', () {
    expect(TfColorSet.light.copperText, const Color(0xFF0B7A71));
    expect(TfColorSet.light.copperFill, const Color(0xFF0E9488));
    expect(TfColorSet.light.copperText, isNot(TfColorSet.light.copperFill));
  });

  test(
      'danger text is the darker value, fill the brighter, per TOKENS.md '
      'section 4', () {
    expect(TfColorSet.light.dangerFill, const Color(0xFFD23A3A));
    expect(TfColorSet.light.dangerText, const Color(0xFFC42B2B));
  });

  test('primary is the accent text value in both themes', () {
    for (final c in [TfColorSet.light, TfColorSet.dark]) {
      expect(c.primary, c.copperText);
      expect(_contrastRatio(c.onPrimary, c.primary), greaterThanOrEqualTo(4.5));
      expect(
        _contrastRatio(c.onPrimary, c.primaryHover),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(c.onPrimary, c.primaryPressed),
        greaterThanOrEqualTo(4.5),
      );
    }
  });

  test('dark has its own character, not an inversion of light', () {
    const d = TfColorSet.dark;
    const l = TfColorSet.light;
    // Layers separate by lightness: canvas, surface, raised step up.
    expect(_contrastRatio(d.surface, d.background), greaterThanOrEqualTo(1.15));
    expect(
      _contrastRatio(d.surfaceRaised, d.surface),
      greaterThanOrEqualTo(1.10),
    );
    // Depth does not invert: the sidebar is darker than the page.
    expect(
      _relativeLuminance(d.sidebar.background),
      lessThan(_relativeLuminance(d.background)),
    );
    // Light mode has a light rail, not a navy slab.
    expect(
      _relativeLuminance(l.sidebar.background),
      greaterThan(0.5),
    );
    // Status and semantic colours are dark-specific values.
    for (final tone in TfStatusTone.values) {
      expect(tone.darkColor, isNot(tone.color));
    }
    expect(d.dangerText, isNot(l.dangerText));
    expect(d.successText, isNot(l.successText));
  });

  test('chart ramp is the lead accent plus four neutral steps', () {
    for (final c in [TfColorSet.light, TfColorSet.dark]) {
      expect(c.chart, hasLength(5));
      expect(c.chart.first, c.copperFill);
      for (final mark in c.chart) {
        expect(_contrastRatio(mark, c.surface), greaterThanOrEqualTo(3.0));
      }
    }
  });

  test('text.muted clears 4.5:1, the value section 5 says failed before', () {
    // TOKENS.md section 5 states 4.76:1. Re-derive it here so a future
    // colour edit that breaks contrast breaks this test, not just the
    // separate tool/verify_tokens.py script (which only reads the doc).
    final muted = TfColorSet.light.textMuted;
    final bg = TfColorSet.light.background;
    expect(_contrastRatio(muted, bg), greaterThanOrEqualTo(4.5));
  });

  test('all six status tones are distinct', () {
    final colors = TfStatusTone.values.map((s) => s.color).toSet();
    expect(colors, hasLength(TfStatusTone.values.length));
  });

  test('all five priority levels are distinct', () {
    final colors = TfPriorityLevel.values.map((p) => p.color).toSet();
    expect(colors, hasLength(TfPriorityLevel.values.length));
  });

  test('TfColors.copyWith replaces or preserves the set', () {
    const original = TfColors(TfColorSet.light);
    final replaced = original.copyWith(set: TfColorSet.dark);
    expect(replaced.set, TfColorSet.dark);

    final preserved = original.copyWith();
    expect(preserved.set, TfColorSet.light);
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

/// WCAG relative luminance and contrast ratio, mirroring the formula
/// `tool/verify_tokens.py` uses, so this test and the CI token check agree.
double _relativeLuminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrastRatio(Color a, Color b) {
  final la = _relativeLuminance(a) + 0.05;
  final lb = _relativeLuminance(b) + 0.05;
  return la > lb ? la / lb : lb / la;
}
