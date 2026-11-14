/// P9-T06: the long-string and text-scale sweep. See
/// `overflow_sweep_support.dart` for the matrix and `docs/i18n/truncations.md`
/// for how to run all of it.
///
/// * The normal gate runs [fastCases] over every route, the dense surfaces
///   (S-07 table, S-21 week, S-77 analytics and the task row) in the longest
///   language at the biggest scale, and the empty database.
/// * `flutter test -t sweep test/hardening/overflow_sweep_test.dart` runs the
///   full matrix (7 languages x 3 scales x 2 widths, about 15 minutes).
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'overflow_sweep_support.dart';

void _expectClean(List<String> errors, String what) {
  expect(errors, isEmpty,
      reason: '$what raised ${errors.length} framework error(s):\n'
          '${errors.join('\n')}');
}

void main() {
  test('the sweep names every route path of the router', () {
    final all = sweepRoutes.map((r) => r.path(SweepIds())).toList();
    bool covered(String path) => all.any(
        (l) => l == path || l.startsWith('$path/') || l.startsWith('$path?'));

    final routes = File('lib/src/router/app_routes.dart').readAsStringSync();
    final top = {
      for (final m in RegExp(r"const String \w+Path = '(/[a-z-/]+)';")
          .allMatches(routes))
        m[1]!,
    };
    expect(top, isNotEmpty);
    final router = File('lib/src/router/app_router.dart').readAsStringSync();
    final settings = {
      for (final m
          in RegExp(r"const String \w+Path = '([a-z-]+)';").allMatches(router))
        '/settings/${m[1]}',
    };
    expect(settings, isNotEmpty);
    final missing = [
      for (final p in {...top, ...settings})
        if (!covered(p)) p,
    ];
    expect(missing, isEmpty,
        reason:
            'add these paths to sweepRoutes in overflow_sweep_support.dart');
  });

  for (final c in fastCases) {
    testWidgets('every route, ${c.name}', (tester) async {
      _expectClean(await runSweep(tester, c), c.name);
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  // Dense surfaces: the longest real language (Spanish: "Bandeja de entrada",
  // "Fecha de vencimiento") and +40% pseudo text at the biggest scale, both
  // widths.
  final dense = [
    for (final name in [
      'tasks list',
      'tasks table',
      'tasks board',
      'calendar week',
      'analytics',
      'inbox',
      'today',
    ])
      sweepRoutes.firstWhere((r) => r.name == name),
  ];
  for (final c in [
    const SweepCase(sweepEs, 2.0, compactWidth),
    const SweepCase(sweepEs, 2.0, largeWidth),
    const SweepCase(sweepEnXa, 2.0, largeWidth),
  ]) {
    testWidgets('dense surfaces, ${c.name}', (tester) async {
      _expectClean(await runSweep(tester, c, routes: dense), c.name);
    });
  }

  testWidgets('empty database, Spanish at 2x, 360 px', (tester) async {
    _expectClean(
      await runSweep(
        tester,
        const SweepCase(sweepEs, 2.0, compactWidth),
        empty: true,
        routes: dense,
      ),
      'empty database',
    );
  }, timeout: const Timeout(Duration(minutes: 5)));

  // The whole matrix, behind a tag.
  group('full matrix', () {
    for (final c in fullCases) {
      testWidgets('every route, ${c.name}', (tester) async {
        _expectClean(await runSweep(tester, c), c.name);
      }, tags: 'sweep', timeout: const Timeout(Duration(minutes: 5)));
    }
  });
}
