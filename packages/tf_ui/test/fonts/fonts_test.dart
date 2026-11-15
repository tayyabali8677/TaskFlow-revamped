// P11-T01 and T02: the bundled theme fonts are real, small, licensed, draw
// three distinct weights, keep tabular figures, and every theme can draw the
// currency signs (the symbol subset covers what the theme fonts lack).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/font_cmap.dart';
import '../support/render_png.dart';

/// Family to its first asset file, from `pubspec.yaml`.
Map<String, String> _assets() {
  final out = <String, String>{};
  String? family;
  for (final line in File('pubspec.yaml').readAsLinesSync()) {
    final f = RegExp(r'^\s*-\s*family:\s*(\S+)').firstMatch(line);
    if (f != null) family = f.group(1);
    final a = RegExp(r'^\s*-\s*asset:\s*(\S+)').firstMatch(line);
    if (a != null && family != null) out.putIfAbsent(family, () => a.group(1)!);
  }
  return out;
}

/// The signs every theme must draw: dollar, euro, pound, yen, the Pakistani
/// rupee (U+20A8), and the Indian rupee, naira and won the subset adds.
const _signs = {
  r'$': 0x24,
  'euro': 0x20AC,
  'pound': 0xA3,
  'yen': 0xA5,
  'Pakistani rupee': 0x20A8,
  'Indian rupee': 0x20B9,
  'naira': 0x20A6,
  'won': 0x20A9,
};

void main() {
  final assets = _assets();

  group('files', () {
    const themeFamilies = [
      'Newsreader',
      'Figtree',
      'Fraunces',
      'InstrumentSans',
      'Sora',
      'BigShouldersDisplay',
      'TfSymbols',
    ];

    test('each is declared, exists, is a TrueType file and has a licence', () {
      for (final family in themeFamilies) {
        final path = assets[family];
        expect(path, isNotNull, reason: family);
        final file = File(path!);
        expect(file.existsSync(), isTrue, reason: family);
        final head = file.readAsBytesSync().sublist(0, 4);
        expect(head, [0, 1, 0, 0], reason: '$family is TrueType');
      }
      final licences = File('fonts/LICENSES.md').readAsStringSync();
      for (final family in [
        'Newsreader',
        'Figtree',
        'Fraunces',
        'Instrument Sans',
        'Sora',
        'Big Shoulders Display',
        'TfSymbols',
      ]) {
        expect(licences, contains(family));
      }
      for (final f in [
        'Newsreader',
        'Figtree',
        'Fraunces',
        'InstrumentSans',
        'Sora',
        'BigShouldersDisplay',
      ]) {
        expect(File('fonts/$f-OFL.txt').existsSync(), isTrue, reason: f);
      }
    });

    test('the added weight stays under 1.5 MB', () {
      var bytes = 0;
      for (final family in themeFamilies) {
        bytes += File(assets[family]!).lengthSync();
      }
      expect(bytes, lessThan(1500 * 1024), reason: '$bytes bytes added');
    });
  });

  group('currency signs resolve in every theme (cmap)', () {
    late FontCoverage symbols;
    setUpAll(() => symbols = FontCoverage.fromFile(assets['TfSymbols']!));

    test('the subset holds the signs the theme fonts lack', () {
      for (final code in [0x20A8, 0x20B9, 0x20A6, 0x20A9, 0x2192, 0x2713]) {
        expect(symbols.covers(code), isTrue, reason: code.toRadixString(16));
      }
    });

    for (final p in TfPalettes.all) {
      test('${p.id}: every role font, with TfSymbols behind it', () {
        for (final role in {
          'heading': p.fonts.heading,
          'body': p.fonts.body,
          'numerals': p.fonts.numerals,
        }.entries) {
          final font = FontCoverage.fromFile(assets[role.value]!);
          for (final sign in _signs.entries) {
            final resolved =
                font.covers(sign.value) || symbols.covers(sign.value);
            expect(
              resolved,
              isTrue,
              reason: '${p.id} ${role.key} (${role.value}): ${sign.key} '
                  'U+${sign.value.toRadixString(16)} would draw as a box',
            );
          }
        }
        expect(p.fonts.fallback.first, 'TfSymbols');
      });
    }

    test('the Pakistani rupee is really missing from most theme fonts', () {
      // The reason the fallback exists: pin it so it is not removed as dead.
      var missing = 0;
      for (final family in [
        'Newsreader',
        'Figtree',
        'Fraunces',
        'InstrumentSans',
        'Sora',
        'BigShouldersDisplay',
      ]) {
        if (!FontCoverage.fromFile(assets[family]!).covers(0x20A8)) missing++;
      }
      expect(missing, 6);
    });
  });

  group('rendering', () {
    setUpAll(loadTfFonts);

    double width(TextStyle style, String text) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      return painter.width;
    }

    const sample = 'Quick brown foxes judge my very big sphinx of quartz';

    for (final p in TfPalettes.all) {
      testWidgets('${p.id}: 400, 500 and 600 are three distinct widths',
          (tester) async {
        // Every variable family the palette uses, through the real theme
        // helper (the wght axis; fontWeight alone does not move it).
        for (final family in p.fonts.variableWeight) {
          double at(FontWeight w) => width(
                TextStyle(
                  fontFamily: family,
                  fontWeight: w,
                  fontSize: 20,
                  fontVariations: p.fonts.variations(family, w, 20),
                ),
                sample,
              );
          final w4 = at(FontWeight.w400);
          final w5 = at(FontWeight.w500);
          final w6 = at(FontWeight.w600);
          expect(w4, lessThan(w5), reason: '${p.id} $family 400 vs 500');
          expect(w5, lessThan(w6), reason: '${p.id} $family 500 vs 600');
        }
      });
    }

    testWidgets('Etch numerals: one static 800 instance, no synthetic bold',
        (tester) async {
      const style = TextStyle(
        fontFamily: 'BigShouldersDisplay',
        fontWeight: FontWeight.w800,
        fontSize: 40,
      );
      // Declared at 800: asking for 500 or 800 draws the same file.
      expect(
        width(style, '0123456789'),
        width(style.copyWith(fontWeight: FontWeight.w500), '0123456789'),
      );
    });

    testWidgets('tabular figures: every digit is as wide as every other',
        (tester) async {
      // Fraunces only sets headings (no tnum) and Big Shoulders Display has
      // proportional figures; the UI and numerals families all have tnum.
      for (final family in [
        'Newsreader',
        'Figtree',
        'InstrumentSans',
        'Sora',
        'Inter',
      ]) {
        final style = TextStyle(
          fontFamily: family,
          fontSize: 20,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
        expect(
          width(style, '1111111111'),
          closeTo(width(style, '0000000000'), 0.01),
          reason: family,
        );
        expect(
          width(style, '1111111111'),
          closeTo(width(style, '8888888888'), 0.01),
          reason: family,
        );
      }
    });

    testWidgets('the numerals helper uses the palette numerals family, tabular',
        (tester) async {
      for (final p in TfPalettes.all) {
        late TextStyle seen;
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(p.id),
            theme: TfTheme.light(palette: p),
            home: Builder(
              builder: (context) {
                seen = TfTextStyles.numerals(context, size: 48);
                return const SizedBox();
              },
            ),
          ),
        );
        expect(seen.fontFamily, p.fonts.numerals, reason: p.id);
        expect(seen.fontSize, 48);
        expect(seen.fontWeight, p.fonts.numeralsWeight, reason: p.id);
        expect(seen.fontFeatures, contains(const FontFeature.tabularFigures()));
        expect(seen.fontFamilyFallback!.first, 'TfSymbols');
      }
    });
  });
}
