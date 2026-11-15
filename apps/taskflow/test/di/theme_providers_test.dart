/// The theme (palette) preference (P10-T02): stored per device under
/// `appearance.theme`, applied at once, separate from light or dark, from the
/// language and from Appearance's reset; unknown ids fall back to the default.
library;

import 'dart:ui' show Locale;

import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/core/theme/appearance.dart';
import 'package:taskflow/src/di/appearance_providers.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/locale_providers.dart';
import 'package:taskflow/src/di/theme_providers.dart';
import 'package:tf_ui/tf_ui.dart';

import 'appearance_providers_test.dart' show FlakyStore;

ProviderContainer _container(FlakyStore store) {
  final c = ProviderContainer(
    overrides: [preferenceStoreProvider.overrideWith((ref) async => store)],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  test('starts on the default palette, Grove, before anything loads', () {
    final c = _container(FlakyStore());
    expect(c.read(themeProvider), TfPalettes.defaultId);
    expect(c.read(activePaletteProvider), TfPalettes.grove);
  });

  test('a change shows at once and is stored under appearance.theme', () async {
    final store = FlakyStore();
    final c = _container(store);
    final pending = c.read(themeProvider.notifier).setPalette('classic');
    expect(c.read(activePaletteProvider), TfPalettes.classic);
    await pending;
    expect(ThemeKeys.theme, 'appearance.theme');
    expect(store.values, {ThemeKeys.theme: 'classic'});
  });

  test('persists: a new container reads the stored theme', () async {
    final store = FlakyStore();
    await _container(store)
        .read(themeProvider.notifier)
        .setPalette('tidewater');

    final second = _container(store);
    expect(second.read(activePaletteProvider), TfPalettes.grove);
    await second.read(themeLoadProvider.future);
    expect(second.read(activePaletteProvider), TfPalettes.tidewater);
  });

  test('an unknown or removed id falls back to the default', () async {
    for (final junk in ['mono', '', 'GROVE', 'hero']) {
      final store = FlakyStore()..values[ThemeKeys.theme] = junk;
      final c = _container(store);
      await c.read(themeLoadProvider.future);
      expect(c.read(themeProvider), TfPalettes.defaultId, reason: junk);
    }
    expect(normalisePaletteId(null), TfPalettes.defaultId);
    expect(normalisePaletteId('classic'), 'classic');
  });

  test('setting an unknown id is ignored and writes nothing', () async {
    final store = FlakyStore();
    final c = _container(store);
    await c.read(themeProvider.notifier).setPalette('mono');
    expect(c.read(themeProvider), TfPalettes.defaultId);
    expect(store.values, isEmpty);
  });

  test('a failed write puts the old theme back', () async {
    final store = FlakyStore();
    final c = _container(store);
    final controller = c.read(themeProvider.notifier);
    await controller.setPalette('classic');
    store.failWrites = true;
    await expectLater(
      controller.setPalette('tidewater'),
      throwsA(isA<StateError>()),
    );
    expect(c.read(themeProvider), 'classic');
    expect(store.values[ThemeKeys.theme], 'classic');
  });

  test('the stored value never overwrites a change made while loading',
      () async {
    final store = FlakyStore()..values[ThemeKeys.theme] = 'classic';
    final c = _container(store);
    await c.read(themeProvider.notifier).setPalette('tidewater');
    await c.read(themeLoadProvider.future);
    expect(c.read(themeProvider), 'tidewater');
  });

  test('separate from light or dark, and from the language', () async {
    final store = FlakyStore();
    final c = _container(store);
    await c.read(appearanceProvider.notifier).setThemeMode(ThemeMode.dark);
    await c.read(languageProvider.notifier).setLocale(const Locale('ur'));
    await c.read(themeProvider.notifier).setPalette('classic');
    expect(c.read(appearanceProvider).themeMode, ThemeMode.dark);
    expect(c.read(languageProvider).locale, const Locale('ur'));
    expect(store.values[AppearanceKeys.themeMode], 'dark');
    expect(store.values[ThemeKeys.theme], 'classic');
    expect(AppearanceKeys.all, isNot(contains(ThemeKeys.theme)));
  });

  test('Appearance reset keeps the theme and the language', () async {
    final store = FlakyStore();
    final c = _container(store);
    await c.read(themeProvider.notifier).setPalette('classic');
    await c.read(languageProvider.notifier).setLocale(const Locale('es'));
    await c.read(appearanceProvider.notifier).setAccent('blue');
    await c.read(appearanceProvider.notifier).reset();

    expect(c.read(appearanceProvider), AppearanceSettings.defaults);
    expect(c.read(themeProvider), 'classic');
    expect(c.read(languageProvider).locale, const Locale('es'));
    expect(store.values[ThemeKeys.theme], 'classic');
    expect(store.values[LanguageKeys.language], 'es');
    expect(store.values.containsKey(AppearanceKeys.accent), isFalse);
  });

  test('a store that cannot be read keeps the default and fails the load',
      () async {
    final c = ProviderContainer(
      overrides: [
        preferenceStoreProvider.overrideWith(
          (ref) async => throw StateError('no database'),
        ),
      ],
    );
    addTearDown(c.dispose);
    await expectLater(
      c.read(themeLoadProvider.future),
      throwsA(isA<StateError>()),
    );
    expect(c.read(activePaletteProvider), TfPalettes.defaultPalette);
  });
}
