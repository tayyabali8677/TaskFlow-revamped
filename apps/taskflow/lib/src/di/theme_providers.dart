/// The theme (palette) chosen on this device (P10-T02).
///
/// Stored like the language choice, in `device_preferences` through the
/// `PreferenceStore` under `appearance.theme` (the palette id): per install,
/// never synced. It is separate from light, dark or system and from the
/// language, and Appearance's "Reset to defaults" leaves it alone. The
/// controller holds the id in memory (the app root watches it, so a change
/// shows at once, with no restart) and persists behind it; the stored value
/// never overwrites a change made while it was loading, and a failed write
/// puts the old value back. Until the stored value arrives, and for an
/// unknown or removed id, the default palette is used.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import 'data_providers.dart' show preferenceStoreProvider;

/// Preference key of the theme.
abstract final class ThemeKeys {
  static const theme = 'appearance.theme';
}

/// A stored id that names a shipped palette, or the default.
String normalisePaletteId(String? raw) =>
    TfPalettes.byId(raw)?.id ?? TfPalettes.defaultId;

class ThemeController extends Notifier<String> {
  bool _touched = false;

  @override
  String build() => TfPalettes.defaultId;

  /// Applies the stored id, unless the person already chose one this session.
  void hydrate(String stored) {
    if (_touched) return;
    state = normalisePaletteId(stored);
  }

  /// [id] must name a shipped palette; anything else is ignored.
  Future<void> setPalette(String id) async {
    final palette = TfPalettes.byId(id);
    if (palette == null) return;
    final before = state;
    _touched = true;
    state = palette.id;
    try {
      final store = await ref.read(preferenceStoreProvider.future);
      await store.set(ThemeKeys.theme, palette.id);
    } catch (_) {
      state = before;
      rethrow;
    }
  }
}

final themeProvider = NotifierProvider<ThemeController, String>(
  ThemeController.new,
);

/// Reads the stored id once. A missing, damaged or removed id means the
/// default. No automatic retry: the Appearance screen offers one.
final themeLoadProvider = FutureProvider<void>((ref) async {
  final store = await ref.watch(preferenceStoreProvider.future);
  final stored = await store.get(ThemeKeys.theme);
  ref.read(themeProvider.notifier).hydrate(normalisePaletteId(stored));
}, retry: (_, __) => null);

/// The palette the app draws with. Never null.
final activePaletteProvider = Provider<TfPalette>(
  (ref) => TfPalettes.resolve(ref.watch(themeProvider)),
);
