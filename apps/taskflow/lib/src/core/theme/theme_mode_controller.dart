/// The theme the user picked for this run: system by default.
///
/// Held in memory for now. The Appearance settings (S-85) own the stored
/// choice; the command palette's "Switch theme" and that screen will both set
/// this one provider.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void set(ThemeMode mode) => state = mode;

  /// Flips to the opposite of what is showing now. [showing] is the
  /// brightness the user currently sees, which for "system" is the OS choice.
  void toggleFrom(Brightness showing) =>
      state = showing == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);
