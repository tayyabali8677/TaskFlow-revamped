/// The theme the user picked: system by default.
///
/// A view of the saved appearance (`appearanceProvider`, stored per device in
/// `device_preferences`), kept so the command palette's "Switch theme" and the
/// Appearance screen (S-85) set the same one value through the same door.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../di/appearance_providers.dart';

final class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.watch(appearanceProvider.select((a) => a.themeMode));

  /// Shows [mode] at once and saves it. A failed save puts the old mode back;
  /// the palette is a convenience and says nothing about it.
  void set(ThemeMode mode) {
    ref
        .read(appearanceProvider.notifier)
        .setThemeMode(mode)
        .catchError((Object _) {});
  }

  /// Flips to the opposite of what is showing now. [showing] is the
  /// brightness the user currently sees, which for "system" is the OS choice.
  void toggleFrom(Brightness showing) =>
      set(showing == Brightness.dark ? ThemeMode.light : ThemeMode.dark);
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);
