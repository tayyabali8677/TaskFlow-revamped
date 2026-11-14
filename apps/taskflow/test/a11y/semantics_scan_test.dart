/// P9-T07 (2): source scans for the semantics rules that no route sweep can
/// see on its own: every progress indicator speaks, every `IconButton` has a
/// tooltip, every chart canvas has a text alternative next to it.
library;

import 'package:flutter_test/flutter_test.dart';

import '../support/source_scan.dart';

/// Source windows around each match of [pattern], with the file and line.
Iterable<({String where, String window})> _around(
  RegExp pattern, {
  int before = 0,
  int after = 600,
}) sync* {
  for (final (path, raw) in appSourceFiles()) {
    final src = stripComments(raw);
    for (final m in pattern.allMatches(src)) {
      final from = (m.start - before).clamp(0, src.length);
      final to = (m.end + after).clamp(0, src.length);
      yield (
        where: '$path:${lineOf(src, m.start)}',
        window: src.substring(from, to),
      );
    }
  }
}

/// Canvases with no text alternative of their own, by painter name, and why
/// that is acceptable (or a known gap). Mirrored in docs/a11y/audit.md.
const Map<String, String> _canvasExceptions = {
  '_LegendPainter': 'a 24 px legend swatch; the legend text beside it is the '
      'alternative',
  '_HeaderPainter': 'the Gantt time axis; every bar and row is its own '
      'labelled node (gantt_view_test.dart)',
  '_LiveStrokePainter': 'the in-progress pen stroke of the whiteboard; '
      'pointer-only drawing',
  '_StrokePainter': 'GAP: whiteboard strokes have no text alternative',
  '_ShapePainter': 'GAP: whiteboard shapes have no text alternative (their '
      'text is a real Text widget)',
};

void main() {
  test('every progress indicator has a spoken label or sits in Semantics', () {
    final bad = <String>[];
    for (final hit in _around(
      RegExp(r'\b(Linear|Circular)ProgressIndicator\('),
      before: 400,
      after: 1100,
    )) {
      if (!RegExp(r'semanticsLabel|semanticsValue|Semantics\(')
          .hasMatch(hit.window)) {
        bad.add(hit.where);
      }
    }
    // Intentional (docs/a11y/audit.md): the first-frame spinner has no
    // localisation yet, so it cannot be given a translated label.
    bad.removeWhere(
        (w) => w.startsWith('lib/src/bootstrap/bootstrap_gate.dart'));
    expect(bad, isEmpty,
        reason: 'progress indicators a screen reader says nothing about:\n'
            '${bad.join('\n')}');
  });

  test('every IconButton has a tooltip', () {
    final bad = <String>[];
    for (final hit
        in _around(RegExp(r'\bIconButton\('), before: 250, after: 500)) {
      // A Semantics label right above is also a name (the celebration card
      // sits above the navigator, where a tooltip has no Overlay).
      final named = hit.window.contains('tooltip:') ||
          RegExp(r'Semantics\([^)]*label:').hasMatch(hit.window);
      if (!named) bad.add(hit.where);
    }
    expect(bad, isEmpty, reason: 'IconButton without tooltip: $bad');
  });

  test('every chart canvas has a summary, a label or a data table beside it',
      () {
    // Files that paint a chart with CustomPaint: each must also carry text
    // for a screen reader (a summary sentence, a Semantics label, or the rows
    // of a data table).
    final bad = <String>[];
    for (final hit in _around(
      RegExp(r'\bCustomPaint\('),
      before: 1400,
      after: 900,
    )) {
      final alternative = RegExp(
        r'summary:|Semantics\(|semanticLabel|semanticsBuilder|rows:|ChartBody|ChartFrame',
      ).hasMatch(hit.window);
      final excused = _canvasExceptions.keys.any(hit.window.contains);
      if (!alternative && !excused) bad.add(hit.where);
    }
    expect(bad, isEmpty,
        reason: 'chart canvases with no text alternative:\n${bad.join('\n')}');
  });
}
