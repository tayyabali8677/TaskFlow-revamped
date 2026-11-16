// P10-T05: every palette, light and dark, passes every pair it draws (text
// 4.5:1, large text and non-text 3:1), and the check itself can fail.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import 'contrast_pairs.dart';

void main() {
  for (final palette in TfPalettes.all) {
    for (final set in [palette.light, palette.dark]) {
      test('${palette.id} ${set.brightness.name}: every pair passes', () {
        final pairs = pairsOf(set);
        expect(pairs.length, greaterThan(130));
        expect(failuresOf(set), isEmpty);
      });
    }
  }

  group('the check can fail (fixtures)', () {
    test('a muted text that is too light fails on every background', () {
      final bad = _withTextMuted(tidewaterLight, const Color(0xFFA0B0AA));
      final names = failuresOf(bad).map((p) => p.name).toList();
      expect(names, contains('text.muted on canvas'));
      expect(names, contains('text.muted on surface'));
    });

    test('an accent fill below 3:1 fails as a mark', () {
      final bad = groveLight.copyWith(accentFill: const Color(0xFFB8D8C8));
      final names = failuresOf(bad).map((p) => p.name).toList();
      expect(names, contains('accent.fill on surface'));
      expect(names, contains('accent.fill on canvas'));
    });

    test('a sidebar label that matches its rail fails', () {
      final bad = classicDark.copyWith(
        sidebar: const TfSidebarSet(
          background: Color(0xFF0F2747),
          text: Color(0xFF1B3A63),
          textMuted: Color(0xFFB2B8C5),
          textActive: Color(0xFFE0B08A),
          textDisabled: Color(0xFF8798B0),
          pillActive: Color(0xFF1B3A63),
          pillHover: Color(0xFF16314F),
          divider: Color(0xFF2B4468),
          focusRing: Color(0xFF60A5FA),
          wordmark: Color(0xFFFFFFFF),
        ),
      );
      expect(
        failuresOf(bad).map((p) => p.name),
        containsAll(['sidebar.text on sidebar', 'sidebar.text on pill']),
      );
    });
  });
}

/// [base] with a different muted text (copyWith does not offer it: only the
/// accent family is meant to be replaced at run time).
TfColorSet _withTextMuted(TfColorSet base, Color muted) => TfColorSet(
      brightness: base.brightness,
      background: base.background,
      surface: base.surface,
      surfaceSubtle: base.surfaceSubtle,
      surfaceRaised: base.surfaceRaised,
      primary: base.primary,
      primaryHover: base.primaryHover,
      primaryPressed: base.primaryPressed,
      onPrimary: base.onPrimary,
      onDanger: base.onDanger,
      onAccent: base.onAccent,
      accentText: base.accentText,
      accentFill: base.accentFill,
      accentSubtle: base.accentSubtle,
      selected: base.selected,
      signalText: base.signalText,
      signalFill: base.signalFill,
      signalSoft: base.signalSoft,
      onSignal: base.onSignal,
      successText: base.successText,
      successFill: base.successFill,
      successSoft: base.successSoft,
      warningText: base.warningText,
      warningFill: base.warningFill,
      warningSoft: base.warningSoft,
      dangerText: base.dangerText,
      dangerFill: base.dangerFill,
      dangerSoft: base.dangerSoft,
      infoText: base.infoText,
      infoFill: base.infoFill,
      infoSoft: base.infoSoft,
      textPrimary: base.textPrimary,
      textSecondary: base.textSecondary,
      textMuted: muted,
      textDisabled: base.textDisabled,
      borderDivider: base.borderDivider,
      borderInteractive: base.borderInteractive,
      borderStrong: base.borderStrong,
      focusRing: base.focusRing,
      tooltip: base.tooltip,
      onTooltip: base.onTooltip,
      scrim: base.scrim,
      chart: base.chart,
      status: base.status,
      priority: base.priority,
      sidebar: base.sidebar,
    );
