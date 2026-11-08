/// The appearance controller (P7-T35): changes show at once and are stored per
/// device, a failed write puts the old value back, the stored value never
/// overwrites a change made while it was loading, and the palette's theme
/// switch goes through the same door.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/core/theme/appearance.dart';
import 'package:taskflow/src/core/theme/theme_mode_controller.dart';
import 'package:taskflow/src/di/appearance_providers.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

/// A store whose writes fail on demand.
final class FlakyStore implements PreferenceStore {
  final Map<String, String> values = {};
  bool failWrites = false;

  @override
  Future<String?> get(String key) async => values[key];

  @override
  Future<void> set(String key, String value) async {
    if (failWrites) throw StateError('disk full');
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    if (failWrites) throw StateError('disk full');
    values.remove(key);
  }
}

ProviderContainer _container(PreferenceStore store) {
  final c = ProviderContainer(
    overrides: [preferenceStoreProvider.overrideWith((ref) async => store)],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  test('starts on the defaults and loads what is stored', () async {
    final store = FlakyStore()
      ..values[AppearanceKeys.themeMode] = 'dark'
      ..values[AppearanceKeys.density] = 'compact'
      ..values[AppearanceKeys.textScale] = '1.15'
      ..values[AppearanceKeys.accent] = '#336699';
    final c = _container(store);
    expect(c.read(appearanceProvider), AppearanceSettings.defaults);

    await c.read(appearanceLoadProvider.future);
    final s = c.read(appearanceProvider);
    expect(s.themeMode, ThemeMode.dark);
    expect(s.density, TfDensity.compact);
    expect(s.textScale, 1.15);
    expect(s.accent, '#336699');
    expect(c.read(themeModeProvider), ThemeMode.dark);
  });

  test('every setter shows at once and is stored under its own key', () async {
    final store = FlakyStore();
    final c = _container(store);
    final controller = c.read(appearanceProvider.notifier);

    final pending = controller.setThemeMode(ThemeMode.light);
    expect(c.read(appearanceProvider).themeMode, ThemeMode.light);
    await pending;
    await controller.setDensity(TfDensity.compact);
    await controller.setTextScale(1.3);
    await controller.setAccent('green');

    expect(store.values, {
      AppearanceKeys.themeMode: 'light',
      AppearanceKeys.density: 'compact',
      AppearanceKeys.textScale: '1.3',
      AppearanceKeys.accent: 'green',
    });
  });

  test('a hex accent is stored normalised; junk becomes the default', () async {
    final store = FlakyStore();
    final c = _container(store);
    final controller = c.read(appearanceProvider.notifier);
    await controller.setAccent('b8735a');
    expect(c.read(appearanceProvider).accent, '#B8735A');
    await controller.setAccent('not a colour');
    expect(c.read(appearanceProvider).accent, defaultAccentId);
  });

  test('a failed write puts the old value back and says so', () async {
    final store = FlakyStore();
    final c = _container(store);
    final controller = c.read(appearanceProvider.notifier);
    await controller.setThemeMode(ThemeMode.dark);

    store.failWrites = true;
    await expectLater(
      controller.setThemeMode(ThemeMode.light),
      throwsA(isA<StateError>()),
    );
    expect(c.read(appearanceProvider).themeMode, ThemeMode.dark);
    expect(store.values[AppearanceKeys.themeMode], 'dark');
  });

  test('a change made before the stored value arrives is not overwritten',
      () async {
    final store = FlakyStore()..values[AppearanceKeys.themeMode] = 'dark';
    final c = _container(store);
    // Hold the load back until after the person's change.
    final controller = c.read(appearanceProvider.notifier);
    await controller.setDensity(TfDensity.compact);
    await c.read(appearanceLoadProvider.future);
    expect(c.read(appearanceProvider).density, TfDensity.compact);
    // What they did not touch still comes from the store.
    expect(c.read(appearanceProvider).themeMode, ThemeMode.dark);
  });

  test('reset goes back to the defaults and forgets the stored keys', () async {
    final store = FlakyStore();
    final c = _container(store);
    final controller = c.read(appearanceProvider.notifier);
    await controller.setThemeMode(ThemeMode.dark);
    await controller.setAccent('blue');
    await controller.reset();
    expect(c.read(appearanceProvider), AppearanceSettings.defaults);
    expect(store.values, isEmpty);
  });

  test('a store that cannot be read leaves the defaults and fails the load',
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
      c.read(appearanceLoadProvider.future),
      throwsA(isA<StateError>()),
    );
    expect(c.read(appearanceProvider), AppearanceSettings.defaults);
  });

  test('the palette theme switch and Appearance set the same value', () async {
    final store = FlakyStore();
    final c = _container(store);
    c.read(themeModeProvider.notifier).toggleFrom(Brightness.light);
    expect(c.read(themeModeProvider), ThemeMode.dark);
    expect(c.read(appearanceProvider).themeMode, ThemeMode.dark);
    await Future<void>.delayed(Duration.zero);
    expect(store.values[AppearanceKeys.themeMode], 'dark');

    await c.read(appearanceProvider.notifier).setThemeMode(ThemeMode.light);
    expect(c.read(themeModeProvider), ThemeMode.light);
  });

  test('a failed palette switch is swallowed and the old theme returns',
      () async {
    final store = FlakyStore()..failWrites = true;
    final c = _container(store);
    c.read(themeModeProvider.notifier).set(ThemeMode.dark);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(c.read(themeModeProvider), ThemeMode.system);
  });
}
