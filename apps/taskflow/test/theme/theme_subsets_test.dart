/// P14-T01 fast subsets per theme, part of the merge gate: for every
/// palette, the overflow sweep on five key routes (the +40% pseudo-locale at
/// 2x text on a 360 px phone, where the wider heading fonts such as Fraunces
/// and Newsreader hurt most), and the three accessibility guidelines (text
/// contrast, Android tap targets, labelled tap targets) on the same five
/// routes in light and dark at 360 px.
///
/// The full overflow matrix stays behind the `sweep` tag
/// (`test/hardening/overflow_sweep_test.dart`); the new P12, P13 and P15
/// screens in every palette are `new_screens_theme_matrix_test.dart`.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/finance_providers.dart' show fileStoreProvider;
import 'package:tf_data/tf_data.dart' show MemoryFileStore;
import 'package:tf_ui/tf_ui.dart';

import '../hardening/hardening_support.dart' show seedTime;
import '../hardening/overflow_sweep_support.dart';
import 'theme_matrix_support.dart';

/// The routes every theme is checked on: the daily screens and the one that
/// shows every theme at once.
const themeKeyRoutes = [
  '/today',
  '/tasks',
  '/calendar',
  '/finance',
  '/settings/appearance',
];

void main() {
  final routes = [
    for (final path in themeKeyRoutes)
      sweepRoutes.firstWhere((r) =>
          r.path(SweepIds()) == path ||
          r.path(SweepIds()).startsWith('$path?')),
  ];

  for (final p in TfPalettes.all) {
    testWidgets(
        '${p.id}: five key routes, en-XA at 360 px and 2x text, '
        'no overflow', (tester) async {
      final errors = await runSweep(
        tester,
        const SweepCase(sweepEnXa, 2.0, compactWidth),
        routes: routes,
        palette: p,
      );
      expect(errors, isEmpty, reason: '${p.id}:\n${errors.join('\n')}');
    });

    for (final b in Brightness.values) {
      testWidgets('${p.id} ${b.name}: five key routes pass the guidelines',
          (tester) async {
        final failures = await runThemeMatrix(
          tester,
          palette: p,
          brightness: b,
          textScale: 1,
          seed: seedTime,
          overrides: [
            fileStoreProvider.overrideWith((ref) async => MemoryFileStore()),
          ],
          guidelines: const {'contrast', 'tap-target', 'label'},
          steps: [for (final r in themeKeyRoutes) ThemeStep.path(r, r)],
        );
        expect(failures, isEmpty,
            reason: '${p.id} ${b.name}:\n${failures.join('\n')}');
      });
    }
  }
}
