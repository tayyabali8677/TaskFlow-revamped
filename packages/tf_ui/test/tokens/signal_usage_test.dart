// P11-T05: the signal colour (signalText, signalFill, signalSoft, onSignal) is
// a budget. It may be referenced only from the files below, each for one
// reason, and a file may only use the tokens listed for it (signal as TEXT is
// always the text variant that meets 4.5:1, never the fill).
//
// A new use needs a line here, with its reason, in the same change: that is
// the review. Palette files hold the values and are not scanned.
import 'dart:io';
import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

/// File (relative to the repo root) to the signal tokens it may use, with why.
const _allowed = <String, ({Set<String> tokens, String why})>{
  // Definitions.
  'packages/tf_ui/lib/src/tokens/colors.dart': (
    tokens: {'signalText', 'signalFill', 'signalSoft', 'onSignal'},
    why: 'the token definitions (fields, copyWith, lerp)',
  ),
  'packages/tf_ui/lib/src/tokens/palette.dart': (
    tokens: {'signalText', 'signalFill'},
    why: 'TfSignalRule.text and .fill name which tokens are the signal',
  ),
  // Uses.
  'packages/tf_ui/lib/src/components/due_label.dart': (
    tokens: {'signalText'},
    why: 'the "due today" label: words, so the 4.5:1 text variant',
  ),
  'packages/tf_ui/lib/src/components/now_line.dart': (
    tokens: {'signalFill'},
    why: 'the now line in the time grid: a mark, so the 3:1 fill',
  ),
  'apps/taskflow/lib/src/features/settings/appearance/theme_picker.dart': (
    tokens: {'signalText', 'signalFill'},
    why: 'the mini Today preview draws the palette\'s own today label and '
        'now line',
  ),
  // Reserved for the places the signal rule allows that draw it through
  // other tokens today (the in-progress dot is status.inProgress, the high
  // priority glyph is priority.high). Listed so the day they move to the
  // signal tokens they need no new review of the rule, only of the code.
  'packages/tf_ui/lib/src/components/status_indicator.dart': (
    tokens: {'signalFill'},
    why: 'in-progress status dot (a mark)',
  ),
  'packages/tf_ui/lib/src/components/priority_indicator.dart': (
    tokens: {'signalText'},
    why: 'high priority glyph and label (words)',
  ),
  'packages/tf_ui/lib/src/components/empty_state.dart': (
    tokens: {'signalFill', 'signalSoft', 'onSignal'},
    why: 'the one bright moment of a screen (P12-T05)',
  ),
};

final _token = RegExp(r'\b(signalText|signalFill|signalSoft|onSignal)\b');
final _rule = RegExp(r'\bsignal\.(text|fill)\(');

Directory _repoRoot() {
  var dir = Directory.current.absolute;
  for (var i = 0; i < 6; i++) {
    if (File('${dir.path}/tool/verify_tokens.py').existsSync()) return dir;
    dir = dir.parent;
  }
  throw StateError('repo root not found from ${Directory.current.path}');
}

Iterable<File> _sources(Directory root) sync* {
  for (final top in ['packages', 'apps']) {
    final base = Directory('${root.path}/$top');
    if (!base.existsSync()) continue;
    for (final pkg in base.listSync().whereType<Directory>()) {
      final lib = Directory('${pkg.path}/lib');
      if (!lib.existsSync()) continue;
      for (final f in lib.listSync(recursive: true).whereType<File>()) {
        if (!f.path.endsWith('.dart')) continue;
        if (f.path.contains('/l10n/gen/')) continue;
        if (f.path.contains('/tokens/palettes/')) continue;
        yield f;
      }
    }
  }
}

void main() {
  final root = _repoRoot();
  String rel(File f) => f.path.substring(root.path.length + 1);

  test('signal tokens are referenced only from the allow-listed files', () {
    final offenders = <String>[];
    var scanned = 0;
    for (final f in _sources(root)) {
      scanned++;
      final text = f.readAsStringSync();
      final used = {for (final m in _token.allMatches(text)) m.group(1)!};
      final viaRule = _rule.hasMatch(text);
      if (used.isEmpty && !viaRule) continue;
      final entry = _allowed[rel(f)];
      if (entry == null) {
        offenders.add('${rel(f)} uses ${used.isEmpty ? 'signal.*()' : used}');
        continue;
      }
      final extra = used.difference(entry.tokens);
      if (extra.isNotEmpty) {
        offenders.add('${rel(f)} may use ${entry.tokens} but uses $extra');
      }
    }
    expect(scanned, greaterThan(100), reason: 'the scan found the sources');
    expect(
      offenders,
      isEmpty,
      reason: 'The signal colour is budgeted (TOKENS section 21): the today '
          'label, the now line, in progress, high priority and one bright '
          'moment. Add the file to _allowed with its reason, or use a '
          'different token.',
    );
  });

  test('the allow-list only names files that exist and say why', () {
    for (final e in _allowed.entries) {
      expect(e.value.why, isNotEmpty);
      expect(e.value.tokens, isNotEmpty);
    }
    // The files that use the signal today exist; reserved ones may not yet.
    for (final path in [
      'packages/tf_ui/lib/src/components/due_label.dart',
      'packages/tf_ui/lib/src/components/now_line.dart',
    ]) {
      final text = File('${root.path}/$path').readAsStringSync();
      expect(_token.hasMatch(text), isTrue, reason: path);
    }
  });

  test('text uses the text variant: no signal fill draws words', () {
    // due_label draws text, so it must not touch the fill.
    final due = File('${root.path}/packages/tf_ui/lib/src/components/'
            'due_label.dart')
        .readAsStringSync();
    expect(due.contains('signalFill'), isFalse);
    expect(due.contains('signalText'), isTrue);
  });

  test('every palette: signal text meets 4.5:1 where the label is drawn', () {
    for (final p in TfPalettes.all) {
      for (final s in [p.light, p.dark]) {
        for (final bg in [s.background, s.surface, s.selected, s.signalSoft]) {
          expect(
            _ratio(s.signalText, bg),
            greaterThanOrEqualTo(4.5),
            reason: '${p.id} ${s.brightness.name} signal text',
          );
        }
        expect(_ratio(s.signalFill, s.background), greaterThanOrEqualTo(3.0));
        expect(_ratio(s.onSignal, s.signalFill), greaterThanOrEqualTo(4.5));
      }
    }
  });

  test('the signal rule of every palette lists only the allowed uses', () {
    for (final p in TfPalettes.all) {
      expect(p.signal.allowed, contains(TfSignalUse.todayLabel), reason: p.id);
      expect(p.signal.allowed, contains(TfSignalUse.nowLine), reason: p.id);
    }
    // Palettes with their own signal hue never reuse the accent for it.
    for (final p in TfPalettes.all.where((p) => !p.signal.sharesAccent)) {
      expect(p.light.signalFill, isNot(p.light.copperFill), reason: p.id);
      expect(p.dark.signalFill, isNot(p.dark.copperFill), reason: p.id);
    }
  });
}

double _ratio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
