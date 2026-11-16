/// The accent and appearance rules (P7-T35, S-85): every accent the screen can
/// produce clears TOKENS' contrast floors in both themes, the default is the
/// token set itself, and damaged stored values fall back instead of crashing.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/core/theme/appearance.dart';
import 'package:tf_ui/tf_ui.dart';

void main() {
  group('contrast maths', () {
    test('black on white is 21:1 and a colour on itself is 1:1', () {
      expect(
        contrastRatio(const Color(0xFF000000), const Color(0xFFFFFFFF)),
        closeTo(21, 0.01),
      );
      expect(
        contrastRatio(const Color(0xFF336699), const Color(0xFF336699)),
        closeTo(1, 0.001),
      );
    });

    test(
        'ensureContrast leaves a passing colour alone and moves a failing '
        'one the requested way', () {
      const white = Color(0xFFFFFFFF);
      const pale = Color(0xFFFFE082);
      expect(ensureContrast(pale, [white], 1.2, darken: true), pale);
      final moved = ensureContrast(pale, [white], 3.0, darken: true);
      expect(contrastRatio(moved, white), greaterThanOrEqualTo(3.0));
      expect(
        HSLColor.fromColor(moved).lightness,
        lessThan(HSLColor.fromColor(pale).lightness),
      );
      const ink = Color(0xFF111B2E);
      final lifted =
          ensureContrast(const Color(0xFF223355), [ink], 3.0, darken: false);
      expect(contrastRatio(lifted, ink), greaterThanOrEqualTo(3.0));
    });
  });

  group('hex values', () {
    test('parse with or without #, any case; nothing else', () {
      expect(parseHexColor('#B8735A'), const Color(0xFFB8735A));
      expect(parseHexColor('b8735a'), const Color(0xFFB8735A));
      expect(parseHexColor('  #b8735a '), const Color(0xFFB8735A));
      expect(parseHexColor('#B873'), isNull);
      expect(parseHexColor('#GG0000'), isNull);
      expect(parseHexColor('#B8735A80'), isNull);
      expect(parseHexColor(''), isNull);
    });

    test('hexOf is upper case with a #', () {
      expect(hexOf(const Color(0xFF0a0b0c)), '#0A0B0C');
    });

    test('a stored accent is a known id, a clean hex, or the default', () {
      expect(normaliseAccent('blue'), 'blue');
      expect(normaliseAccent('b8735a'), '#B8735A');
      expect(normaliseAccent('nonsense'), defaultAccentId);
      expect(normaliseAccent(null), defaultAccentId);
    });

    test('"Theme default" is the default accent (P10-T02)', () {
      expect(defaultAccentId, 'theme');
      expect(AppearanceSettings.defaults.accent, defaultAccentId);
      expect(normaliseAccent(defaultAccentId), defaultAccentId);
      expect(accentColorOf(defaultAccentId), isNull);
      expect(curatedAccents.map((a) => a.id), isNot(contains(defaultAccentId)));
    });

    test('the pre-P10 default teal is read as Theme default, not an override',
        () {
      expect(legacyDefaultAccentId, 'teal');
      expect(normaliseAccent('teal'), defaultAccentId);
      // The explicit teal override has its own id.
      expect(normaliseAccent('teal-accent'), 'teal-accent');
      expect(accentColorOf('teal-accent'), const Color(0xFF0E9488));
    });

    test('a stored teal loads as Theme default', () async {
      final s = await loadAppearance((k) async =>
          k == AppearanceKeys.accent ? legacyDefaultAccentId : null);
      expect(s.accent, defaultAccentId);
    });
  });

  group('accent resolution', () {
    final colours = <String, Color>{
      for (final a in curatedAccents) a.id: a.color,
      // Hostile custom values: nearly white, nearly black, pure yellow.
      'white': const Color(0xFFFFFFFF),
      'black': const Color(0xFF000000),
      'yellow': const Color(0xFFFFFF00),
      'pale': const Color(0xFFEFE9C8),
    };

    for (final entry in colours.entries) {
      for (final base in [TfColorSet.light, TfColorSet.dark]) {
        test('${entry.key} in ${base.brightness.name}: fill 3:1, text 4.5:1',
            () {
          final r = resolveAccent(base, entry.value);
          expect(contrastRatio(r.fill, base.surface), greaterThanOrEqualTo(3));
          expect(
              contrastRatio(r.text, base.surface), greaterThanOrEqualTo(4.5));
          expect(
            contrastRatio(r.text, base.background),
            greaterThanOrEqualTo(4.5),
          );
        });
      }
    }

    test('Theme default returns the token set itself, in every palette', () {
      for (final p in TfPalettes.all) {
        for (final set in [p.light, p.dark]) {
          expect(identical(applyAccent(set, defaultAccentId), set), isTrue,
              reason: p.id);
          expect(identical(applyAccent(set, 'teal'), set), isTrue,
              reason: 'the legacy default id is not a colour either');
        }
      }
      expect(
          identical(
              applyAccent(TfColorSet.light, defaultAccentId), TfColorSet.light),
          isTrue);
      expect(
          identical(
              applyAccent(TfColorSet.dark, defaultAccentId), TfColorSet.dark),
          isTrue);
    });

    test('a different accent replaces only the accent family', () {
      final set = applyAccent(TfColorSet.light, 'blue');
      expect(set.accentFill, isNot(TfColorSet.light.accentFill));
      expect(set.accentText, isNot(TfColorSet.light.accentText));
      expect(set.background, TfColorSet.light.background);
      expect(set.dangerText, TfColorSet.light.dangerText);
      // The primary button and the focus ring follow the accent.
      expect(set.primary, set.accentText);
      expect(set.focusRing, set.accentText);
      expect(set.sidebar, TfColorSet.light.sidebar);
    });

    test('adjusted says whether the colour moved', () {
      expect(resolveAccent(TfColorSet.light, const Color(0xFFFFFFFF)).adjusted,
          isTrue);
      expect(resolveAccent(TfColorSet.light, const Color(0xFF1B3A63)).adjusted,
          isFalse);
    });

    test('primary button label keeps 4.5:1 in every state, every accent', () {
      for (final base in [TfColorSet.light, TfColorSet.dark]) {
        for (final id in [...curatedAccents.map((a) => a.id), '#FFFF00']) {
          final set = applyAccent(base, id);
          for (final fill in [
            set.primary,
            set.primaryHover,
            set.primaryPressed,
          ]) {
            expect(
              contrastRatio(set.onPrimary, fill),
              greaterThanOrEqualTo(4.5),
              reason: '$id in ${base.brightness.name}',
            );
          }
        }
      }
    });

    test('the label colour on an accent fill is the more readable of two', () {
      for (final base in [TfColorSet.light, TfColorSet.dark]) {
        for (final a in curatedAccents) {
          final set = applyAccent(base, a.id);
          final onFill = contrastRatio(set.onAccent, set.accentFill);
          final white = TfColorSet.light.surfaceRaised;
          final ink = TfColorSet.dark.onPrimary;
          final best = contrastRatio(white, set.accentFill) >
                  contrastRatio(ink, set.accentFill)
              ? contrastRatio(white, set.accentFill)
              : contrastRatio(ink, set.accentFill);
          expect(onFill, closeTo(best, 0.001));
        }
      }
    });
  });

  group('accents on every palette', () {
    for (final p in TfPalettes.all) {
      for (final base in [p.light, p.dark]) {
        test(
            '${p.id} ${base.brightness.name}: every curated override keeps '
            'its contrast', () {
          for (final a in curatedAccents) {
            final set = applyAccent(base, a.id);
            expect(contrastRatio(set.accentFill, set.surface),
                greaterThanOrEqualTo(3),
                reason: a.id);
            expect(contrastRatio(set.accentText, set.background),
                greaterThanOrEqualTo(4.5),
                reason: a.id);
            expect(contrastRatio(set.onPrimary, set.primary),
                greaterThanOrEqualTo(4.5),
                reason: a.id);
            // Only the accent family moves; the palette's signal stays.
            expect(set.signalText, base.signalText);
            expect(set.sidebar, same(base.sidebar));
          }
        });
      }
    }
  });

  group('appearanceTheme', () {
    test('builds the chosen palette, with the accent on top', () {
      final t = appearanceTheme(Brightness.dark, defaultAccentId,
          palette: TfPalettes.classic);
      expect(t.extension<TfColors>()!.set, same(classicDark));
      expect(t.extension<TfPaletteTheme>()!.palette, TfPalettes.classic);
      final blue =
          appearanceTheme(Brightness.light, 'blue', palette: TfPalettes.grove);
      expect(blue.extension<TfColors>()!.set.background, groveLight.background);
      expect(blue.extension<TfColors>()!.set.accentFill,
          isNot(groveLight.accentFill));
      expect(blue.colorScheme.primary, blue.extension<TfColors>()!.set.primary);
    });

    test('the default accent is the plain TfTheme', () {
      final t = appearanceTheme(Brightness.light, defaultAccentId);
      expect(t.extension<TfColors>()!.set, TfColorSet.light);
    });

    test('another accent changes what TfColorSet.of reads', () {
      final t = appearanceTheme(Brightness.dark, 'green');
      expect(t.extension<TfColors>()!.set.accentFill,
          isNot(TfColorSet.dark.accentFill));
      expect(t.colorScheme.secondary, t.extension<TfColors>()!.set.accentFill);
      expect(t.brightness, Brightness.dark);
    });
  });

  group('loading stored values', () {
    Future<String?> Function(String) from(Map<String, String> m) =>
        (k) async => m[k];

    test('nothing stored is the defaults', () async {
      expect(await loadAppearance(from({})), AppearanceSettings.defaults);
    });

    test('a full set round-trips', () async {
      final s = await loadAppearance(from({
        AppearanceKeys.themeMode: 'dark',
        AppearanceKeys.density: 'compact',
        AppearanceKeys.textScale: '1.3',
        AppearanceKeys.accent: '#336699',
      }));
      expect(s.themeMode, ThemeMode.dark);
      expect(s.density, TfDensity.compact);
      expect(s.textScale, 1.3);
      expect(s.accent, '#336699');
    });

    test('damaged values fall back one by one', () async {
      final s = await loadAppearance(from({
        AppearanceKeys.themeMode: 'purple',
        AppearanceKeys.density: '',
        AppearanceKeys.textScale: '7.5',
        AppearanceKeys.accent: 'zzz',
      }));
      expect(s, AppearanceSettings.defaults);
    });
  });

  group('text scale', () {
    test('1.0 keeps the system scaler; other values multiply it', () {
      const system = TextScaler.linear(1.2);
      expect(identical(composeTextScaler(system, 1.0), system), isTrue);
      expect(composeTextScaler(system, 1.5).scale(10), closeTo(18, 0.001));
      expect(composeTextScaler(TextScaler.noScaling, 0.9).scale(20),
          closeTo(18, 0.001));
    });
  });
}
