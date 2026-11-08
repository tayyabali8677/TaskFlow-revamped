/// Providers for the saved appearance of this device (S-85).
///
/// The choice lives in `device_preferences` through the existing
/// `PreferenceStore`: per install, never synced, left out of backups. The
/// controller holds the value in memory (the app root watches it, so a change
/// shows at once) and persists behind it. Loading is a separate provider so
/// the Appearance screen can say "loading" and "could not be read" without the
/// app root ever waiting on storage: until the stored value arrives the
/// defaults are in use, and a value the person changed in the meantime is not
/// overwritten by the older stored one.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../core/theme/appearance.dart';
import 'data_providers.dart' show preferenceStoreProvider;

class AppearanceController extends Notifier<AppearanceSettings> {
  /// Preference keys the person changed this session; the stored value of
  /// those is older than what they see and is not applied.
  final Set<String> _touched = {};

  @override
  AppearanceSettings build() => AppearanceSettings.defaults;

  /// Applies the stored value, field by field, except for fields the person
  /// already changed.
  void hydrate(AppearanceSettings stored) {
    state = state.copyWith(
      themeMode:
          _touched.contains(AppearanceKeys.themeMode) ? null : stored.themeMode,
      density:
          _touched.contains(AppearanceKeys.density) ? null : stored.density,
      textScale:
          _touched.contains(AppearanceKeys.textScale) ? null : stored.textScale,
      accent: _touched.contains(AppearanceKeys.accent) ? null : stored.accent,
    );
  }

  Future<void> _change(
      AppearanceSettings next, Map<String, String> writes) async {
    final before = state;
    _touched.addAll(writes.keys);
    state = next;
    try {
      final store = await ref.read(preferenceStoreProvider.future);
      for (final e in writes.entries) {
        await store.set(e.key, e.value);
      }
    } catch (_) {
      state = before;
      rethrow;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) => _change(
        state.copyWith(themeMode: mode),
        {AppearanceKeys.themeMode: mode.name},
      );

  Future<void> setDensity(TfDensity density) => _change(
        state.copyWith(density: density),
        {AppearanceKeys.density: density.name},
      );

  Future<void> setTextScale(double scale) => _change(
        state.copyWith(textScale: scale),
        {AppearanceKeys.textScale: '$scale'},
      );

  /// [accent] is a curated id or a `#RRGGBB` value; anything else is ignored.
  Future<void> setAccent(String accent) {
    final clean = normaliseAccent(accent);
    return _change(
      state.copyWith(accent: clean),
      {AppearanceKeys.accent: clean},
    );
  }

  /// Back to the defaults: forgets the stored choices, so a later release
  /// that changes a default reaches this device too.
  Future<void> reset() async {
    final before = state;
    _touched.addAll(AppearanceKeys.all);
    state = AppearanceSettings.defaults;
    try {
      final store = await ref.read(preferenceStoreProvider.future);
      for (final key in AppearanceKeys.all) {
        await store.remove(key);
      }
    } catch (_) {
      state = before;
      rethrow;
    }
  }
}

final appearanceProvider =
    NotifierProvider<AppearanceController, AppearanceSettings>(
  AppearanceController.new,
);

/// Reads the stored appearance once and hands it to the controller. A failure
/// is shown by the Appearance screen; the app keeps running on the defaults.
/// No automatic retry: the screen offers one.
final appearanceLoadProvider = FutureProvider<void>(
  (ref) async {
    final store = await ref.watch(preferenceStoreProvider.future);
    final stored = await loadAppearance(store.get);
    ref.read(appearanceProvider.notifier).hydrate(stored);
  },
  retry: (_, __) => null,
);
