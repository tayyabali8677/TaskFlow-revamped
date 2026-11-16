// P11-T06: the sidebar treatment of every palette, light and dark. The rail
// must read as its own area, the active row must differ from an idle one by
// more than colour, and every label, pill, hover and focus pair must pass.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

double _ratio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

enum _Rail { lighter, darker }

/// The treatment each palette ships: the rail against its canvas.
const _treatment = <String, ({_Rail light, _Rail dark})>{
  // Paper rail in light (decision D-4); forest rail, lighter, in dark.
  'grove': (light: _Rail.darker, dark: _Rail.lighter),
  'alpine_ledger': (light: _Rail.darker, dark: _Rail.lighter),
  // Light: the deep graphite rail of the board; dark: darker than the canvas.
  'velvet_graphite': (light: _Rail.darker, dark: _Rail.darker),
  'ember_moss': (light: _Rail.darker, dark: _Rail.darker),
  'kiln': (light: _Rail.darker, dark: _Rail.lighter),
  // Etch: surface-2 rail (#EFEDE9) in light, #0F0E0D (darker) in dark.
  'etch': (light: _Rail.darker, dark: _Rail.darker),
  // Hero: cool slate rail in light, a navy darker than the canvas in dark.
  'hero': (light: _Rail.darker, dark: _Rail.darker),
  'tidewater': (light: _Rail.darker, dark: _Rail.darker),
  'classic': (light: _Rail.darker, dark: _Rail.lighter),
};

void main() {
  test('every palette has a pinned treatment', () {
    expect(_treatment.keys.toSet(), TfPalettes.all.map((p) => p.id).toSet());
  });

  for (final p in TfPalettes.all) {
    for (final set in [p.light, p.dark]) {
      final mode = set.brightness.name;
      final s = set.sidebar;

      test('${p.id} $mode: rail text, active pill, hover and focus pass', () {
        void text(String name, Color fg, Color bg) => expect(
              _ratio(fg, bg),
              greaterThanOrEqualTo(4.5),
              reason: '${p.id} $mode $name',
            );
        void mark(String name, Color fg, Color bg) => expect(
              _ratio(fg, bg),
              greaterThanOrEqualTo(3.0),
              reason: '${p.id} $mode $name',
            );
        text('text on rail', s.text, s.background);
        text('muted on rail', s.textMuted, s.background);
        text('active text on rail', s.textActive, s.background);
        text('active text on pill', s.textActive, s.pillActive);
        text('text on pill', s.text, s.pillActive);
        text('muted on pill', s.textMuted, s.pillActive);
        text('text on hover', s.text, s.pillHover);
        text('muted on hover', s.textMuted, s.pillHover);
        text('wordmark on rail', s.wordmark, s.background);
        mark('focus ring on rail', s.focusRing, s.background);
        mark('focus ring on pill', s.focusRing, s.pillActive);
        mark('focus ring on hover', s.focusRing, s.pillHover);
      });

      test('${p.id} $mode: the rail is its own area, the pill is visible', () {
        final want =
            mode == 'light' ? _treatment[p.id]!.light : _treatment[p.id]!.dark;
        final railLum = s.background.computeLuminance();
        final canvasLum = set.background.computeLuminance();
        expect(
          railLum > canvasLum ? _Rail.lighter : _Rail.darker,
          want,
          reason: '${p.id} $mode rail against canvas',
        );
        expect(
            _ratio(set.background, s.background), greaterThanOrEqualTo(1.02));
        // The active row is never marked by the pill colour alone: its text
        // is a different, stronger colour than an idle row's.
        expect(s.textActive, isNot(s.textMuted));
        expect(_ratio(s.pillActive, s.background), greaterThan(1.05));
        // Hover is a visible state of its own, apart from the idle rail.
        expect(_ratio(s.pillHover, s.background), greaterThanOrEqualTo(1.03));
      });
    }
  }

  test('the specific treatments the plan names', () {
    // Grove: paper rail in light, forest rail lighter than the canvas in dark.
    expect(TfPalettes.grove.light.sidebar.background, const Color(0xFFEAE4D6));
    expect(
      TfPalettes.grove.dark.sidebar.background.computeLuminance(),
      greaterThan(TfPalettes.grove.dark.background.computeLuminance()),
    );
    // Etch: light rail is surface 2 with ink text and a white active pill;
    // dark rail is #0F0E0D with off-white text.
    const etch = TfPalettes.etch;
    expect(etch.light.sidebar.background, etch.light.surfaceSubtle);
    expect(etch.light.sidebar.text, etch.light.textPrimary);
    expect(etch.light.sidebar.pillActive, const Color(0xFFFFFFFF));
    expect(etch.dark.sidebar.background, const Color(0xFF0F0E0D));
    expect(etch.dark.sidebar.text, const Color(0xFFEEEBE5));
    // Velvet Graphite: the graphite rail in light, as the board shows.
    expect(
      TfPalettes.velvetGraphite.light.sidebar.background,
      const Color(0xFF3A3638),
    );
    // Alpine Ledger: the cloud rail.
    expect(
      TfPalettes.alpineLedger.light.sidebar.background,
      const Color(0xFFE9EDF2),
    );
    // Ember Moss: warm stone.
    expect(
      TfPalettes.emberMoss.light.sidebar.background,
      const Color(0xFFE7DED1),
    );
  });
}
