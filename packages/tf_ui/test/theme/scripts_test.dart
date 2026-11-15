/// Script support of the type scale (P9-T02): the fonts cover the sample
/// strings of each locale (no tofu), CJK is left to the system, and the
/// line-height rule per locale is pinned.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/font_cmap.dart';

/// One short, realistic string per locale: a task title, a date, a number.
const _samples = <String, String>{
  'en': 'Write the weekly report 9 Nov 2026 ₨ 1,250.00',
  'es': 'Escribir el informe semanal ¡mañana! ¿Cuándo? 9 de noviembre 1.250,00',
  'ar': 'كتابة التقرير الأسبوعي قبل يوم الخميس ٩ نوفمبر ٢٠٢٦ ١٬٢٥٠٫٠٠',
  'ur':
      'اپنی ہفتہ وار رپورٹ ٹھیک کریں، بچے کو سکول چھوڑیں ۹ نومبر ۲۰۲۶ ۱٬۲۵۰٫۰۰',
};

void main() {
  late FontCoverage inter;
  late FontCoverage naskh;
  late FontCoverage naskhBold;

  setUpAll(() {
    inter = FontCoverage.fromFile('fonts/Inter.ttf');
    naskh = FontCoverage.fromFile('fonts/NotoNaskhArabic-Regular.ttf');
    naskhBold = FontCoverage.fromFile('fonts/NotoNaskhArabic-Bold.ttf');
  });

  group('glyph coverage of the bundled fonts (no tofu)', () {
    test('the font reader finds what it should', () {
      expect(inter.covers('A'.codeUnitAt(0)), isTrue);
      expect(inter.covers(0x0628), isFalse); // Inter has no Arabic
      expect(naskh.covers(0x0628), isTrue);
      expect(naskh.covers(0x6C49), isFalse); // and no Chinese
    });

    test('English and Spanish are covered by Inter', () {
      for (final lang in ['en', 'es']) {
        // The rupee sign is drawn by the Naskh fallback when Inter lacks it.
        final lacking = inter.missing(_samples[lang]!)
          ..removeWhere((m) => m.contains('₨') && naskh.covers(0x20A8));
        expect(lacking, isEmpty, reason: lang);
      }
    });

    test('Arabic and Urdu are covered by Naskh, regular and bold', () {
      for (final lang in ['ar', 'ur']) {
        expect(naskh.missing(_samples[lang]!), isEmpty, reason: lang);
        expect(naskhBold.missing(_samples[lang]!), isEmpty, reason: lang);
      }
    });

    test('every Urdu-specific letter and mark is covered', () {
      const urdu = 'ٹڈڑںےھہۂۓکگچپژ ٔ ؤ ئ';
      expect(naskh.missing(urdu), isEmpty);
    });

    test('Latin text in an Arabic or Urdu UI falls back to the palette fonts',
        () {
      // Naskh lacks Latin letters: the theme must name a Latin fallback.
      expect(naskh.covers('A'.codeUnitAt(0)), isFalse);
      final style = TfTheme.light(locale: const Locale('ur')).textTheme;
      expect(style.bodyLarge!.fontFamilyFallback, contains('Figtree'));
      expect(style.titleLarge!.fontFamilyFallback, contains('Newsreader'));
      final classic =
          TfTheme.light(palette: TfPalettes.classic, locale: const Locale('ur'))
              .textTheme;
      expect(classic.bodyLarge!.fontFamilyFallback, contains('Inter'));
      expect(classic.titleLarge!.fontFamilyFallback, contains('Tinos'));
    });

    test('no CJK font is bundled, so Chinese depends on the system fallback',
        () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final families = RegExp(r'family:\s*(\w+)')
          .allMatches(pubspec)
          .map((m) => m.group(1))
          .toList();
      expect(families, [
        'Inter',
        'Tinos',
        'NotoNaskhArabic',
        'Newsreader',
        'Figtree',
        'Fraunces',
        'InstrumentSans',
        'Sora',
        'BigShouldersDisplay',
        'TfSymbols',
      ]);
      for (final path in [
        'fonts/Inter.ttf',
        'fonts/NotoNaskhArabic-Regular.ttf'
      ]) {
        expect(FontCoverage.fromFile(path).covers(0x5468), isFalse,
            reason: path);
      }
      final zh = TfTheme.light(locale: const Locale('zh')).textTheme;
      expect(
          zh.bodyLarge!.fontFamilyFallback, containsAll(TfScripts.cjkFallback));
    });
  });

  group('theme per locale', () {
    TextTheme textOf(Locale? l) => TfTheme.light(locale: l).textTheme;

    test('the default (no locale) is the Latin scale of TOKENS section 7', () {
      final t = textOf(null);
      expect(t.displayLarge!.fontFamily, 'Newsreader');
      expect(t.bodyLarge!.fontFamily, 'Figtree');
      expect(t.bodyLarge!.height, 1.6);
      expect(t.labelMedium!.height, 1.0);
      // Newsreader's small x-height gets 5 percent more air (P11-T03).
      expect(t.displayLarge!.height, closeTo(1.1 * 1.05, 1e-9));
      final classic = TfTheme.light(palette: TfPalettes.classic).textTheme;
      expect(classic.displayLarge!.height, 1.1);
    });

    test('every style names the Naskh and CJK fallbacks in every locale', () {
      for (final l in [null, const Locale('en'), const Locale('es')]) {
        final t = textOf(l);
        for (final style in [
          t.displayLarge,
          t.bodyLarge,
          t.labelMedium,
          t.labelSmall,
        ]) {
          expect(style!.fontFamilyFallback, contains(TfScripts.naskh));
          expect(style.fontFamilyFallback, containsAll(TfScripts.cjkFallback));
        }
      }
    });

    test('English and Spanish keep the Latin line heights', () {
      for (final l in [const Locale('en'), const Locale('es')]) {
        final t = textOf(l);
        expect(t.bodyLarge!.height, 1.6);
        expect(t.labelMedium!.height, 1.0);
      }
    });

    test('Arabic: Naskh leads, heights scaled with a floor', () {
      final t = textOf(const Locale('ar'));
      expect(t.bodyLarge!.fontFamily, TfScripts.naskh);
      expect(t.displayLarge!.fontFamily, TfScripts.naskh);
      expect(t.bodyLarge!.fontVariations, isNull);
      expect(t.bodyLarge!.height, closeTo(1.6 * 1.2, 1e-9));
      expect(t.labelMedium!.height, 1.45); // 1.0 raised to the floor
      expect(t.displayLarge!.height, 1.45); // 1.1 * 1.2 = 1.32, below floor
    });

    test('Urdu is looser than Arabic', () {
      final ur = textOf(const Locale('ur'));
      final ar = textOf(const Locale('ar'));
      expect(ur.bodyLarge!.fontFamily, TfScripts.naskh);
      expect(ur.bodyLarge!.height, closeTo(1.6 * 1.3, 1e-9));
      expect(ur.labelMedium!.height, 1.6);
      expect(ur.bodyLarge!.height, greaterThan(ar.bodyLarge!.height!));
    });

    test('Chinese keeps the palette fonts and gets a modest scale', () {
      final t = textOf(const Locale.fromSubtags(
        languageCode: 'zh',
        scriptCode: 'Hans',
      ));
      expect(t.bodyLarge!.fontFamily, 'Figtree');
      expect(t.bodyLarge!.height, closeTo(1.6 * 1.1, 1e-9));
      expect(t.labelMedium!.height, 1.3);
    });

    test('no line height in any locale is below its script floor', () {
      for (final l in ['en', 'es', 'ar', 'ur', 'zh']) {
        final script = TfScripts.of(Locale(l));
        final floor = TfScripts.lineHeight(script).floor;
        final t = textOf(Locale(l));
        for (final style in [
          t.displayLarge,
          t.headlineSmall,
          t.titleMedium,
          t.bodyLarge,
          t.bodySmall,
          t.labelMedium,
          t.labelSmall,
        ]) {
          expect(style!.height, greaterThanOrEqualTo(floor), reason: l);
        }
      }
    });

    test('localize rebuilds the text theme and keeps the colours', () {
      final base = TfTheme.dark();
      final ur = TfTheme.localize(base, const Locale('ur'));
      expect(ur.textTheme.bodyLarge!.fontFamily, TfScripts.naskh);
      expect(ur.extension<TfColors>()!.set, base.extension<TfColors>()!.set);
      expect(ur.textTheme.bodyLarge!.color, base.textTheme.bodyLarge!.color);
      expect(
          TfTheme.localize(base, const Locale('en'))
              .textTheme
              .bodyLarge!
              .height,
          1.6);
    });

    test('scripts and directions', () {
      expect(TfScripts.of(const Locale('ar')), TfScript.arabic);
      expect(TfScripts.of(const Locale('ur')), TfScript.urdu);
      expect(TfScripts.of(const Locale('zh')), TfScript.cjk);
      expect(TfScripts.of(const Locale('es')), TfScript.latin);
      expect(TfScripts.of(null), TfScript.latin);
      expect(TfScripts.isRtl(TfScript.urdu), isTrue);
      expect(TfScripts.isRtl(TfScript.cjk), isFalse);
    });
  });

  testWidgets('Arabic and Urdu sample text lays out inside its line box',
      (tester) async {
    for (final lang in ['ar', 'ur']) {
      await tester.pumpWidget(
        MaterialApp(
          theme: TfTheme.light(locale: Locale(lang)),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Builder(
              builder: (context) => Text(
                _samples[lang]!,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final size = tester.getSize(find.byType(Text));
      // 16px at height >= 1.6: the box is at least 25.6px tall.
      expect(size.height, greaterThanOrEqualTo(25.6), reason: lang);
      expect(tester.takeException(), isNull, reason: lang);
    }
  });
}
