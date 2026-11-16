/// The contrast pairs every theme must pass, in Dart: the same list as
/// `tool/verify_tokens.py` (which reads the palette files), so a palette
/// built in code is checked by the same rules the gate's script applies.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

/// WCAG relative luminance, the formula `tool/verify_tokens.py` uses.
double relativeLuminance(Color c) {
  double channel(double v) =>
      v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double contrastRatio(Color a, Color b) {
  final la = relativeLuminance(a) + 0.05;
  final lb = relativeLuminance(b) + 0.05;
  return la > lb ? la / lb : lb / la;
}

/// [fg] at [alpha] over the opaque [bg].
Color mix(Color fg, Color bg, double alpha) => Color.lerp(bg, fg, alpha)!;

const double text = 4.5;
const double ui = 3.0;

/// One pair and its requirement.
final class Pair {
  const Pair(this.name, this.fg, this.bg, this.need);
  final String name;
  final Color fg;
  final Color bg;
  final double need;
  double get ratio => contrastRatio(fg, bg);
  bool get passes => ratio >= need - 1e-9;
  @override
  String toString() => '$name: ${ratio.toStringAsFixed(2)}:1, needs $need:1';
}

/// Every opaque token of [c] by name (the scrim is translucent by design).
Map<String, Color> tokensOf(TfColorSet c) => {
      'background': c.background,
      'surface': c.surface,
      'surfaceSubtle': c.surfaceSubtle,
      'surfaceRaised': c.surfaceRaised,
      'primary': c.primary,
      'primaryHover': c.primaryHover,
      'primaryPressed': c.primaryPressed,
      'onPrimary': c.onPrimary,
      'onDanger': c.onDanger,
      'onAccent': c.onAccent,
      'accentText': c.accentText,
      'accentFill': c.accentFill,
      'accentSubtle': c.accentSubtle,
      'selected': c.selected,
      'signalText': c.signalText,
      'signalFill': c.signalFill,
      'signalSoft': c.signalSoft,
      'onSignal': c.onSignal,
      'successText': c.successText,
      'successFill': c.successFill,
      'successSoft': c.successSoft,
      'warningText': c.warningText,
      'warningFill': c.warningFill,
      'warningSoft': c.warningSoft,
      'dangerText': c.dangerText,
      'dangerFill': c.dangerFill,
      'dangerSoft': c.dangerSoft,
      'infoText': c.infoText,
      'infoFill': c.infoFill,
      'infoSoft': c.infoSoft,
      'textPrimary': c.textPrimary,
      'textSecondary': c.textSecondary,
      'textMuted': c.textMuted,
      'textDisabled': c.textDisabled,
      'borderDivider': c.borderDivider,
      'borderInteractive': c.borderInteractive,
      'borderStrong': c.borderStrong,
      'focusRing': c.focusRing,
      'tooltip': c.tooltip,
      'onTooltip': c.onTooltip,
      for (final (i, v) in c.chart.indexed) 'chart$i': v,
      for (final t in TfStatusTone.values) 'status.${t.name}': t.colorIn(c),
      for (final p in TfPriorityLevel.values)
        'priority.${p.name}': p.colorIn(c),
      'sidebar.background': c.sidebar.background,
      'sidebar.text': c.sidebar.text,
      'sidebar.textMuted': c.sidebar.textMuted,
      'sidebar.textActive': c.sidebar.textActive,
      'sidebar.textDisabled': c.sidebar.textDisabled,
      'sidebar.pillActive': c.sidebar.pillActive,
      'sidebar.pillHover': c.sidebar.pillHover,
      'sidebar.divider': c.sidebar.divider,
      'sidebar.focusRing': c.sidebar.focusRing,
      'sidebar.wordmark': c.sidebar.wordmark,
    };

/// Every enforced pair one theme draws (exempt pairs are left out).
List<Pair> pairsOf(TfColorSet t) {
  final out = <Pair>[];
  void add(String n, Color fg, Color bg, double need) =>
      out.add(Pair(n, fg, bg, need));
  final dark = t.brightness == Brightness.dark;
  final backgrounds = {
    'canvas': t.background,
    'surface': t.surface,
    'raised': t.surfaceRaised,
    'subtle': t.surfaceSubtle,
    'selected row': t.selected,
  };
  for (final (role, colour) in [
    ('text.primary', t.textPrimary),
    ('text.secondary', t.textSecondary),
    ('text.muted', t.textMuted),
  ]) {
    for (final b in backgrounds.entries) {
      add('$role on ${b.key}', colour, b.value, text);
    }
    add('$role on accent.subtle', colour, t.accentSubtle, text);
  }
  for (final b in {...backgrounds, 'accent.subtle': t.accentSubtle}.entries) {
    add('accent.text on ${b.key}', t.accentText, b.value, text);
  }
  add('primary on canvas', t.primary, t.background, ui);
  add('primary on surface', t.primary, t.surface, ui);
  add('accent.fill on canvas', t.accentFill, t.background, ui);
  add('accent.fill on surface', t.accentFill, t.surface, ui);
  add('accent.fill on subtle', t.accentFill, t.surfaceSubtle, ui);
  add('onPrimary on primary', t.onPrimary, t.primary, text);
  add('onPrimary on hover', t.onPrimary, t.primaryHover, text);
  add('onPrimary on pressed', t.onPrimary, t.primaryPressed, text);
  add('onAccent on accent.fill', t.onAccent, t.accentFill, ui);
  add('text.primary on selected chip', t.textPrimary,
      mix(t.primary, t.surface, 0.12), text);
  add('text.primary on primary 10% tint', t.textPrimary,
      mix(t.primary, t.surface, 0.10), text);

  for (final b in {
    'canvas': t.background,
    'surface': t.surface,
    'selected row': t.selected,
    'signal.soft': t.signalSoft,
  }.entries) {
    add('signal.text on ${b.key}', t.signalText, b.value, text);
  }
  add('signal.fill on canvas', t.signalFill, t.background, ui);
  add('signal.fill on surface', t.signalFill, t.surface, ui);
  add('onSignal on signal.fill', t.onSignal, t.signalFill, text);

  for (final (fam, txt, fill, soft) in [
    ('success', t.successText, t.successFill, t.successSoft),
    ('warning', t.warningText, t.warningFill, t.warningSoft),
    ('danger', t.dangerText, t.dangerFill, t.dangerSoft),
    ('info', t.infoText, t.infoFill, t.infoSoft),
  ]) {
    add('$fam.text on canvas', txt, t.background, text);
    add('$fam.text on surface', txt, t.surface, text);
    add('$fam.text on $fam.soft', txt, soft, text);
    add('$fam.fill on canvas', fill, t.background, ui);
    add('$fam.fill on surface', fill, t.surface, ui);
    add('text.primary on $fam.soft', t.textPrimary, soft, text);
    add('text.secondary on $fam.soft', t.textSecondary, soft, text);
    add('text.muted on $fam.soft', t.textMuted, soft, text);
  }
  add('onDanger on danger.text', t.onDanger, t.dangerText, text);
  add('onDanger on danger hover', t.onDanger,
      Color.lerp(t.dangerText, t.textPrimary, 0.08)!, text);
  add('onDanger on danger pressed', t.onDanger,
      Color.lerp(t.dangerText, t.textPrimary, 0.16)!, text);

  for (final b in {
    'canvas': t.background,
    'surface': t.surface,
    'raised': t.surfaceRaised,
  }.entries) {
    add('border.interactive on ${b.key}', t.borderInteractive, b.value, ui);
  }
  add('border.strong on canvas', t.borderStrong, t.background, ui);
  add('border.strong on surface', t.borderStrong, t.surface, ui);
  for (final b in {
    'canvas': t.background,
    'surface': t.surface,
    'subtle': t.surfaceSubtle,
    'selected row': t.selected,
  }.entries) {
    add('focus.ring on ${b.key}', t.focusRing, b.value, ui);
  }
  if (dark) {
    add('separation: canvas to surface', t.surface, t.background, 1.15);
    add('separation: surface to raised', t.surfaceRaised, t.surface, 1.10);
    add('separation: divider on surface', t.borderDivider, t.surface, 1.4);
  } else {
    add('separation: divider on surface', t.borderDivider, t.surface, 1.2);
  }

  for (final s in TfStatusTone.values) {
    add('status.${s.name} on canvas', s.colorIn(t), t.background, ui);
    add('status.${s.name} on surface', s.colorIn(t), t.surface, ui);
  }
  for (final p in TfPriorityLevel.values) {
    for (final b in {
      'canvas': t.background,
      'surface': t.surface,
      'selected row': t.selected,
    }.entries) {
      add('priority.${p.name} on ${b.key}', p.colorIn(t), b.value, text);
    }
  }
  for (final (i, mark) in t.chart.indexed) {
    add('chart $i on surface', mark, t.surface, ui);
    add('chart $i on raised', mark, t.surfaceRaised, ui);
  }

  final s = t.sidebar;
  add('sidebar.text on sidebar', s.text, s.background, text);
  add('sidebar.textActive on sidebar', s.textActive, s.background, text);
  add('sidebar.textActive on pill', s.textActive, s.pillActive, text);
  add('sidebar.text on pill', s.text, s.pillActive, text);
  add('sidebar.text on hover', s.text, s.pillHover, text);
  add('sidebar.textMuted on sidebar', s.textMuted, s.background, text);
  add('sidebar.textMuted on pill', s.textMuted, s.pillActive, text);
  add('sidebar.textMuted on hover', s.textMuted, s.pillHover, text);
  add('sidebar.wordmark on sidebar', s.wordmark, s.background, text);
  add('sidebar.focusRing on sidebar', s.focusRing, s.background, ui);
  add('sidebar.focusRing on pill', s.focusRing, s.pillActive, ui);
  add('separation: sidebar to canvas', t.background, s.background, 1.02);

  add('tooltip text on tooltip', t.onTooltip, t.tooltip, text);
  add('tooltip hint on tooltip', mix(t.onTooltip, t.tooltip, 0.7), t.tooltip,
      text);
  return out;
}

/// The pairs of [t] that fail.
List<Pair> failuresOf(TfColorSet t) =>
    pairsOf(t).where((p) => !p.passes).toList();
