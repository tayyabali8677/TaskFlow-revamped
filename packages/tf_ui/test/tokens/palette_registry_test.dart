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
      expect(id, matches(RegExp(r'^[a-z][a-z0-9_-]*$')));
    }
    expect(ids, contains(TfPalettes.defaultId));
    expect(TfPalettes.defaultPalette.id, TfPalettes.defaultId);
    expect(TfPalettes.defaultId, 'grove', reason: 'decision D-1');
  });

  test('the nine palettes, in picker order', () {
    expect(
      TfPalettes.all.map((p) => p.id),
      [
        'grove',
        'alpine_ledger',
        'velvet_graphite',
        'ember_moss',
        'kiln',
        'etch',
        'hero',
        'tidewater',
        'classic',
      ],
    );
    expect(TfPalettes.tidewater.name, 'Tidewater (current)');
    expect(TfPalettes.alpineLedger.name, 'Alpine Ledger');
    expect(TfPalettes.velvetGraphite.name, 'Velvet Graphite');
    expect(TfPalettes.emberMoss.name, 'Ember Moss');
    expect(TfPalettes.grove.group, TfPaletteGroup.recommended);
    expect(TfPalettes.alpineLedger.group, TfPaletteGroup.calm);
    expect(TfPalettes.velvetGraphite.group, TfPaletteGroup.calm);
    expect(TfPalettes.emberMoss.group, TfPaletteGroup.warm);
    expect(TfPalettes.kiln.group, TfPaletteGroup.warm);
    expect(TfPalettes.etch.group, TfPaletteGroup.minimal);
    expect(TfPalettes.hero.group, TfPaletteGroup.bold);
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
    expect(grouped.map((g) => g.$1), TfPaletteGroup.values);
    expect(grouped[1].$2, [TfPalettes.alpineLedger, TfPalettes.velvetGraphite]);
    expect(grouped[2].$2, [TfPalettes.emberMoss, TfPalettes.kiln]);
    expect(grouped[3].$2, [TfPalettes.etch]);
    expect(grouped[4].$2, [TfPalettes.hero]);
    expect(grouped.last.$2, [TfPalettes.tidewater, TfPalettes.classic]);
    final listed = grouped.expand((g) => g.$2).toList();
    expect(listed.toSet(), TfPalettes.all.toSet());
  });

  test('every font family a palette references is declared in pubspec', () {
    final declared = _declaredFamilies();
    expect(
      declared,
      containsAll([
        'Inter',
        'Tinos',
        TfScripts.naskh,
        'Newsreader',
        'Figtree',
        'Fraunces',
        'InstrumentSans',
        'Sora',
        'BigShouldersDisplay',
        'TfSymbols',
      ]),
    );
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

  test('the fonts of each palette (P11-T01)', () {
    String roles(TfPalette p) =>
        '${p.fonts.heading} + ${p.fonts.body} + ${p.fonts.numerals}';
    expect(roles(TfPalettes.grove), 'Newsreader + Figtree + Figtree');
    expect(roles(TfPalettes.alpineLedger), 'Newsreader + Figtree + Figtree');
    expect(roles(TfPalettes.velvetGraphite), 'Newsreader + Figtree + Figtree');
    expect(roles(TfPalettes.emberMoss), 'Fraunces + Inter + Inter');
    expect(
        roles(TfPalettes.kiln), 'Fraunces + InstrumentSans + InstrumentSans');
    expect(roles(TfPalettes.etch), 'Sora + Sora + BigShouldersDisplay');
    expect(TfPalettes.etch.fonts.numeralsWeight, FontWeight.w800);
    expect(roles(TfPalettes.hero), 'Sora + Inter + Sora');
    expect(TfPalettes.hero.fonts.numeralsWeight, FontWeight.w600);
    expect(roles(TfPalettes.tidewater), 'Tinos + Inter + Inter');
    expect(roles(TfPalettes.classic), 'Tinos + Inter + Inter');
  });

  test('the symbol subset leads every palette fallback (P11-T02)', () {
    for (final p in TfPalettes.all) {
      expect(p.fonts.fallback.first, 'TfSymbols', reason: p.id);
      for (final c in [p.light, p.dark]) {
        final t = TfTheme.build(p, c).textTheme;
        for (final s in [t.displayLarge, t.bodyLarge, t.labelSmall]) {
          expect(s!.fontFamilyFallback!.first, 'TfSymbols', reason: p.id);
        }
      }
    }
  });

  test('Kiln danger is a clearly different, cooler hue than the clay', () {
    double hue(Color c) => HSVColor.fromColor(c).hue;
    double gap(Color a, Color b) {
      final d = (hue(a) - hue(b)).abs();
      return d > 180 ? 360 - d : d;
    }

    for (final s in [TfPalettes.kiln.light, TfPalettes.kiln.dark]) {
      expect(gap(s.dangerText, s.primary), greaterThanOrEqualTo(30));
      expect(gap(s.dangerFill, s.copperFill), greaterThanOrEqualTo(30));
      // Cool red: on the magenta side of red, never orange.
      expect(hue(s.dangerText), greaterThan(300));
    }
  });

  test('Hero: blue primary (never red), a cyan signal of its own hue', () {
    double hue(Color c) => HSVColor.fromColor(c).hue;
    final hero = TfPalettes.hero;
    expect(hero.name, 'Hero');
    expect(hero.signal.sharesAccent, isFalse);
    for (final s in [hero.light, hero.dark]) {
      // Blue, not the red of the friend mockups.
      expect(hue(s.primary), inInclusiveRange(200, 250), reason: 'primary');
      expect(hue(s.copperFill), inInclusiveRange(200, 250), reason: 'accent');
      // Cyan signal, clearly apart from the primary.
      expect(hue(s.signalFill), inInclusiveRange(180, 200), reason: 'signal');
      expect(s.signalFill, isNot(s.copperFill));
      expect((hue(s.signalFill) - hue(s.primary)).abs(), greaterThan(20));
    }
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
