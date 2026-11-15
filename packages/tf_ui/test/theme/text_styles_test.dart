// P11-T03: per-font line heights, the numerals style, and the locale script
// rules (Arabic and Urdu Naskh, Chinese system fonts) holding for every
// palette.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

void main() {
  group('line height per font', () {
    test('the scales are pinned', () {
      expect(TfPalettes.grove.fonts.lineScale('Newsreader'), 1.05);
      expect(TfPalettes.grove.fonts.lineScale('Figtree'), 1.0);
      expect(TfPalettes.kiln.fonts.lineScale('InstrumentSans'), 1.02);
      expect(TfPalettes.kiln.fonts.lineScale('Fraunces'), 1.0);
      expect(TfPalettes.etch.fonts.lineScale('Sora'), 1.05);
      expect(TfPalettes.etch.fonts.lineScale('BigShouldersDisplay'), 0.95);
      expect(TfPalettes.classic.fonts.lineScale('Tinos'), 1.0);
      expect(TfPalettes.classic.fonts.lineScale('Anything'), 1.0);
    });

    test('Latin heights are the section 7 ratio times the family scale', () {
      for (final p in TfPalettes.all) {
        final t = TfTheme.light(palette: p).textTheme;
        expect(
          t.displayLarge!.height,
          closeTo(1.1 * p.fonts.lineScale(p.fonts.heading), 1e-9),
          reason: p.id,
        );
        expect(
          t.bodyLarge!.height,
          closeTo(1.6 * p.fonts.lineScale(p.fonts.body), 1e-9),
          reason: p.id,
        );
        expect(
          t.labelSmall!.height,
          closeTo(1.2 * p.fonts.lineScale(p.fonts.numerals), 1e-9),
          reason: p.id,
        );
      }
    });

    test('no height in any palette and locale is below its script floor', () {
      for (final p in TfPalettes.all) {
        for (final l in ['en', 'es', 'ar', 'ur', 'zh']) {
          final floor = TfScripts.lineHeight(TfScripts.of(Locale(l))).floor;
          final t = TfTheme.light(palette: p, locale: Locale(l)).textTheme;
          for (final s in [
            t.displayLarge,
            t.headlineSmall,
            t.titleMedium,
            t.bodyLarge,
            t.bodySmall,
            t.labelMedium,
            t.labelSmall,
          ]) {
            expect(s!.height, greaterThanOrEqualTo(floor),
                reason: '${p.id} $l');
          }
        }
      }
    });
  });

  group('locale scripts keep working in every palette', () {
    for (final p in TfPalettes.all) {
      test('${p.id}: Arabic and Urdu lead with Naskh, Latin falls back', () {
        for (final l in ['ar', 'ur']) {
          final t = TfTheme.light(palette: p, locale: Locale(l)).textTheme;
          for (final (s, role) in [
            (t.displayLarge!, p.fonts.heading),
            (t.bodyLarge!, p.fonts.body),
            (t.labelSmall!, p.fonts.numerals),
          ]) {
            expect(s.fontFamily, TfScripts.naskh, reason: '${p.id} $l');
            expect(s.fontVariations, isNull);
            final fb = s.fontFamilyFallback!;
            // Latin letters fall back to the role's font, then the symbols.
            expect(fb.first, role, reason: '${p.id} $l');
            expect(fb[1], 'TfSymbols', reason: '${p.id} $l');
            expect(fb, containsAll(TfScripts.cjkFallback));
          }
        }
      });

      test('${p.id}: Chinese keeps the palette fonts and names system CJK', () {
        final t =
            TfTheme.light(palette: p, locale: const Locale('zh')).textTheme;
        expect(t.bodyLarge!.fontFamily, p.fonts.body);
        expect(t.displayLarge!.fontFamily, p.fonts.heading);
        expect(t.bodyLarge!.fontFamilyFallback,
            containsAll(TfScripts.cjkFallback));
        expect(t.bodyLarge!.fontFamilyFallback!.first, 'TfSymbols');
      });

      test('${p.id}: English and Spanish use the Latin scale', () {
        for (final l in ['en', 'es']) {
          final t = TfTheme.light(palette: p, locale: Locale(l)).textTheme;
          expect(t.bodyLarge!.fontFamily, p.fonts.body);
          expect(t.bodyLarge!.height,
              closeTo(1.6 * p.fonts.lineScale(p.fonts.body), 1e-9));
        }
      });
    }
  });

  group('TfTextStyles.numerals', () {
    Future<TextStyle> numerals(
      WidgetTester tester,
      TfPalette p, {
      Locale? locale,
      double? size,
      FontWeight? weight,
    }) async {
      late TextStyle seen;
      var theme = TfTheme.light(palette: p);
      if (locale != null) theme = TfTheme.localize(theme, locale);
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: theme,
          home: Builder(
            builder: (context) {
              seen = TfTextStyles.numerals(context, size: size, weight: weight);
              return const SizedBox();
            },
          ),
        ),
      );
      return seen;
    }

    testWidgets('palette family, tabular figures, symbols first', (t) async {
      final s = await numerals(t, TfPalettes.grove);
      expect(s.fontFamily, 'Figtree');
      expect(s.fontSize, 16);
      expect(s.fontWeight, FontWeight.w500);
      expect(s.fontFeatures, [const FontFeature.tabularFigures()]);
      expect(s.fontFamilyFallback!.first, 'TfSymbols');
      expect(s.fontVariations, [const FontVariation.weight(500)]);
    });

    testWidgets('size and weight move the variable axes together', (t) async {
      final s = await numerals(
        t,
        TfPalettes.grove,
        size: 40,
        weight: FontWeight.w600,
      );
      expect(s.fontSize, 40);
      expect(s.fontWeight, FontWeight.w600);
      expect(s.fontVariations, [const FontVariation.weight(600)]);
    });

    testWidgets('Etch: Big Shoulders Display 800, a static face', (t) async {
      final s = await numerals(t, TfPalettes.etch, size: 56);
      expect(s.fontFamily, 'BigShouldersDisplay');
      expect(s.fontWeight, FontWeight.w800);
      expect(s.fontVariations, isNull);
      expect(s.fontFeatures, contains(const FontFeature.tabularFigures()));
    });

    testWidgets('Urdu and Arabic keep Naskh digits and the taller line',
        (t) async {
      for (final l in ['ur', 'ar']) {
        final s = await numerals(t, TfPalettes.etch, locale: Locale(l));
        expect(s.fontFamily, TfScripts.naskh, reason: l);
        expect(s.fontVariations, isNull, reason: l);
        expect(
          s.height,
          greaterThanOrEqualTo(
              TfScripts.lineHeight(TfScripts.of(Locale(l))).floor),
          reason: l,
        );
      }
    });

    testWidgets('every palette: tabular and the symbol fallback', (t) async {
      for (final p in TfPalettes.all) {
        final s = await numerals(t, p);
        expect(s.fontFamily, p.fonts.numerals, reason: p.id);
        expect(s.fontWeight, p.fonts.numeralsWeight, reason: p.id);
        expect(s.fontFeatures, contains(const FontFeature.tabularFigures()));
        expect(s.fontFamilyFallback!.first, 'TfSymbols');
      }
    });
  });
}
