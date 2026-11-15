// P10-T01 and T05: the palette registry. Ids are unique and stable, the
// default exists, every font a palette names is bundled by this package, and
// no colour is written outside the palette files.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

/// Family names declared under `flutter: fonts:` in this package's pubspec.
Set<String> _declaredFamilies() {
  final pubspec = File('pubspec.yaml').readAsStringSync();
  return RegExp(r'^\s*-\s*family:\s*(\S+)\s*$', multiLine: true)
      .allMatches(pubspec)
      .map((m) => m.group(1)!)
      .toSet();
}

void main() {
  test('ids are unique, lower case and the default exists', () {
    final ids = TfPalettes.all.map((p) => p.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
    for (final id in ids) {
      expect(id, matches(RegExp(r'^[a-z][a-z0-9-]*$')));
    }
    expect(ids, contains(TfPalettes.defaultId));
    expect(TfPalettes.defaultPalette.id, TfPalettes.defaultId);
    expect(TfPalettes.defaultId, 'grove', reason: 'decision D-1');
  });

  test('the palettes of this phase, in picker order', () {
    expect(
      TfPalettes.all.map((p) => p.id),
      ['grove', 'tidewater', 'classic'],
    );
    expect(TfPalettes.tidewater.name, 'Tidewater (current)');
    expect(TfPalettes.grove.group, TfPaletteGroup.recommended);
    expect(TfPalettes.tidewater.group, TfPaletteGroup.previous);
    expect(TfPalettes.classic.group, TfPaletteGroup.previous);
  });

  test('lookup by id; unknown or removed ids fall back to the default', () {
    expect(TfPalettes.byId('classic'), same(TfPalettes.classic));
    expect(TfPalettes.byId('mono'), isNull);
    expect(TfPalettes.byId(null), isNull);
    expect(TfPalettes.resolve('mono'), same(TfPalettes.defaultPalette));
    expect(TfPalettes.resolve(''), same(TfPalettes.defaultPalette));
    expect(TfPalettes.resolve('tidewater'), same(TfPalettes.tidewater));
  });

  test('groups list only groups with palettes, in screen order', () {
    final grouped = TfPalettes.grouped();
    expect(grouped.map((g) => g.$1), [
      TfPaletteGroup.recommended,
      TfPaletteGroup.previous,
    ]);
    expect(grouped.last.$2, [TfPalettes.tidewater, TfPalettes.classic]);
    final listed = grouped.expand((g) => g.$2).toList();
    expect(listed.toSet(), TfPalettes.all.toSet());
  });

  test('every font family a palette references is declared in pubspec', () {
    final declared = _declaredFamilies();
    expect(declared, containsAll(['Inter', 'Tinos', TfScripts.naskh]));
    for (final p in TfPalettes.all) {
      expect(declared, containsAll(p.fonts.families), reason: p.id);
      expect(
        declared,
        containsAll(p.fonts.variableWeight),
        reason: '${p.id} variable families',
      );
    }
  });

  test('numerals default to the body family', () {
    const set = TfFontSet(heading: 'Tinos', body: 'Inter');
    expect(set.numerals, 'Inter');
    const own = TfFontSet(heading: 'A', body: 'B', numerals: 'C');
    expect(own.numerals, 'C');
    expect(own.families, {'A', 'B', 'C'});
  });

  test('Grove records its target fonts for P11 (not yet bundled)', () {
    expect(groveTargetFonts.heading, 'Newsreader');
    expect(groveTargetFonts.body, 'Figtree');
    expect(TfPalettes.grove.fonts.heading, 'Tinos');
  });

  test('the signal rule names the signal tokens', () {
    for (final p in TfPalettes.all) {
      for (final c in [p.light, p.dark]) {
        expect(p.signal.text(c), c.signalText);
        expect(p.signal.fill(c), c.signalFill);
      }
      expect(p.signal.allowed, contains(TfSignalUse.todayLabel));
      expect(p.signal.allowed, contains(TfSignalUse.nowLine));
    }
    expect(TfPalettes.grove.signal.sharesAccent, isFalse);
    expect(
      TfPalettes.grove.light.signalFill,
      isNot(TfPalettes.grove.light.copperFill),
    );
  });

  test(
      'no colour literal outside the palette files in lib/src/tokens and '
      'lib/src/theme', () {
    final literal = RegExp(r'Color\(0x');
    final offenders = <String>[];
    for (final dir in ['lib/src/tokens', 'lib/src/theme']) {
      for (final f in Directory(dir).listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        if (f.path.contains('/palettes/')) continue;
        // metrics.dart: elevation shadows, a translucent slate shared by all
        // themes (TOKENS section 10), not a theme colour.
        if (f.path.endsWith('metrics.dart')) continue;
        if (literal.hasMatch(f.readAsStringSync())) offenders.add(f.path);
      }
    }
    expect(offenders, isEmpty);
  });

  test('the brightness helper picks the matching set', () {
    for (final p in TfPalettes.all) {
      expect(p.colorsFor(Brightness.light), same(p.light));
      expect(p.colorsFor(Brightness.dark), same(p.dark));
    }
  });
}
