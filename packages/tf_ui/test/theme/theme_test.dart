import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

void main() {
  testWidgets('TfTheme.light wires the light TfColorSet', (tester) async {
    late BuildContext capturedContext;
    await tester.pumpWidget(
      MaterialApp(
        theme: TfTheme.light(),
        home: Builder(
          builder: (context) {
            capturedContext = context;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(TfColorSet.of(capturedContext), TfColorSet.light);
    expect(
      Theme.of(capturedContext).scaffoldBackgroundColor,
      TfColorSet.light.background,
    );
  });

  testWidgets('TfTheme.dark wires the dark TfColorSet', (tester) async {
    late BuildContext capturedContext;
    await tester.pumpWidget(
      MaterialApp(
        theme: TfTheme.dark(),
        home: Builder(
          builder: (context) {
            capturedContext = context;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(TfColorSet.of(capturedContext), TfColorSet.dark);
  });

  test('display heading uses Tinos at 48/400, per TOKENS.md section 7', () {
    final theme = TfTheme.light();
    final style = theme.textTheme.displayLarge!;
    expect(style.fontFamily, 'Tinos');
    expect(style.fontSize, 48);
    expect(style.fontWeight, FontWeight.w400);
  });

  test('labels use Inter 500 and set the variable wght axis to match', () {
    final style = TfTheme.light().textTheme.labelMedium!;
    expect(style.fontWeight, FontWeight.w500);
    expect(style.fontVariations, [const FontVariation.weight(500)]);
  });

  test('body text uses Inter at 16/400, per TOKENS.md section 7', () {
    final theme = TfTheme.light();
    final style = theme.textTheme.bodyLarge!;
    expect(style.fontFamily, 'Inter');
    expect(style.fontSize, 16);
    expect(style.fontWeight, FontWeight.w400);
  });

  group('palettes (P10-T01)', () {
    test('the default theme is Grove', () {
      final t = TfTheme.light();
      expect(t.extension<TfColors>()!.set, same(groveLight));
      expect(t.extension<TfPaletteTheme>()!.palette, TfPalettes.grove);
      expect(TfTheme.dark().extension<TfColors>()!.set, same(groveDark));
    });

    for (final p in TfPalettes.all) {
      test('${p.id}: light and dark carry the palette and its sets', () {
        final light = TfTheme.light(palette: p);
        final dark = TfTheme.dark(palette: p);
        expect(light.extension<TfColors>()!.set, same(p.light));
        expect(dark.extension<TfColors>()!.set, same(p.dark));
        expect(light.scaffoldBackgroundColor, p.light.background);
        expect(dark.colorScheme.primary, p.dark.primary);
        expect(light.extension<TfPaletteTheme>()!.palette, p);
        expect(light.textTheme.displayLarge!.fontFamily, p.fonts.heading);
        expect(light.textTheme.bodyLarge!.fontFamily, p.fonts.body);
        expect(light.textTheme.labelSmall!.fontFamily, p.fonts.numerals);
      });
    }

    test('fonts come from the palette roles, numerals included', () {
      const custom = TfPalette(
        id: 'test',
        name: 'Test',
        group: TfPaletteGroup.calm,
        light: tidewaterLight,
        dark: tidewaterDark,
        fonts: TfFontSet(
          heading: 'Inter',
          body: 'Tinos',
          numerals: 'Inter',
          fallback: ['Extra'],
          variableWeight: {'Inter'},
        ),
        signal: TfSignalRule(allowed: {}),
      );
      final t = TfTheme.light(palette: custom).textTheme;
      expect(t.displayLarge!.fontFamily, 'Inter');
      expect(
        t.displayLarge!.fontVariations,
        [const FontVariation.weight(400)],
      );
      expect(t.bodyLarge!.fontFamily, 'Tinos');
      expect(t.bodyLarge!.fontVariations, isNull, reason: 'Tinos is static');
      expect(t.labelSmall!.fontFamily, 'Inter');
      expect(t.bodyLarge!.fontFamilyFallback!.first, 'Extra');
      expect(t.bodyLarge!.fontFamilyFallback, contains(TfScripts.naskh));
    });

    test('localize keeps the palette, its colours and its fonts', () {
      final base = TfTheme.dark(palette: TfPalettes.classic);
      final ar = TfTheme.localize(base, const Locale('ar'));
      expect(ar.extension<TfColors>()!.set, same(classicDark));
      expect(ar.extension<TfPaletteTheme>()!.palette, TfPalettes.classic);
      expect(ar.textTheme.bodyLarge!.fontFamily, TfScripts.naskh);
      expect(ar.textTheme.bodyLarge!.fontFamilyFallback!.first, 'Inter');
      final zh = TfTheme.localize(base, const Locale('zh'));
      expect(zh.textTheme.displayLarge!.fontFamily, 'Tinos');
      expect(
        zh.textTheme.bodyLarge!.height,
        greaterThan(base.textTheme.bodyLarge!.height!),
      );
    });

    testWidgets('TfPaletteTheme.of reads the palette, else the default',
        (tester) async {
      late TfPalette seen;
      Widget probe() => Builder(
            builder: (context) {
              seen = TfPaletteTheme.of(context);
              return const SizedBox();
            },
          );
      await tester.pumpWidget(MaterialApp(
        theme: TfTheme.light(palette: TfPalettes.tidewater),
        home: probe(),
      ));
      expect(seen, TfPalettes.tidewater);
      await tester.pumpWidget(
        MaterialApp(key: const ValueKey(2), theme: ThemeData(), home: probe()),
      );
      expect(seen, TfPalettes.defaultPalette);
    });
  });

  for (final entry in {
    'light': TfTheme.light(),
    'dark': TfTheme.dark(),
  }.entries) {
    test(
      'every one of the 15 Material text slots is defined (${entry.key})',
      () {
        final t = entry.value.textTheme;
        final slots = {
          'displayLarge': t.displayLarge,
          'displayMedium': t.displayMedium,
          'displaySmall': t.displaySmall,
          'headlineLarge': t.headlineLarge,
          'headlineMedium': t.headlineMedium,
          'headlineSmall': t.headlineSmall,
          'titleLarge': t.titleLarge,
          'titleMedium': t.titleMedium,
          'titleSmall': t.titleSmall,
          'bodyLarge': t.bodyLarge,
          'bodyMedium': t.bodyMedium,
          'bodySmall': t.bodySmall,
          'labelLarge': t.labelLarge,
          'labelMedium': t.labelMedium,
          'labelSmall': t.labelSmall,
        };
        for (final MapEntry(:key, :value) in slots.entries) {
          expect(value, isNotNull, reason: key);
          expect(['Inter', 'Tinos'], contains(value!.fontFamily), reason: key);
          expect(value.color, isNotNull, reason: key);
          expect(value.fontSize, isNotNull, reason: key);
          expect(value.height, isNotNull, reason: key);
          expect(
            [FontWeight.w400, FontWeight.w500],
            contains(value.fontWeight),
            reason: key,
          );
        }
      },
    );
  }
}
