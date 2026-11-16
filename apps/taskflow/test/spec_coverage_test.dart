/// The census (P7-T01): every screen and state of `01-SCREEN-INVENTORY.md` and
/// every locked feature of `00-STAGE-A-DECISIONS.md` section 2.1 is mapped, in
/// `docs/specs/coverage.txt`, to the code that builds it and the test that
/// proves it, or to a deliberate gap or skip with a reason.
///
/// The test fails when a screen or feature is added to or removed from the
/// specs without a manifest line, when a line names a file that does not
/// exist or a test file with no tests, and when the set of gaps changes
/// without [knownGaps] changing with it. Closing a gap therefore means two
/// edits: the manifest line, and this list.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Items that are deliberately not built or only partly built in this phase,
/// each with its reason in the manifest. Keep sorted.
const Set<String> knownGaps = {};

/// Items that are out of scope on purpose.
const Set<String> knownSkips = {
  'S-91', // import conflict resolution: old-app import is out of scope
  'ST-03', // offline: not applicable to a local-first app
};

/// Items built but not complete: the part that is missing is in the note.
const Set<String> knownPartials = {
  'F-20', // five languages: four machine translations, not yet reviewed
};

final class Entry {
  Entry(this.id, this.status, this.impl, this.tests, this.note);

  final String id;
  final String status;
  final List<String> impl;
  final List<String> tests;
  final String note;
}

const _repoRoot = '../..';

String _read(String repoRelative) =>
    File('$_repoRoot/$repoRelative').readAsStringSync();

List<String> _paths(String cell) => [
      for (final p in cell.split(','))
        if (p.trim().isNotEmpty && p.trim() != '-') p.trim(),
    ];

Map<String, Entry> _manifest() {
  final entries = <String, Entry>{};
  final lines = _read('docs/specs/coverage.txt').split('\n');
  for (final raw in lines) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final cells = line.split('|').map((c) => c.trim()).toList();
    expect(cells.length, 5, reason: 'five cells expected in: $line');
    final entry = Entry(
      cells[0],
      cells[1],
      _paths(cells[2]),
      _paths(cells[3]),
      cells[4],
    );
    expect(entries.containsKey(entry.id), isFalse,
        reason: 'duplicate manifest line for ${entry.id}');
    entries[entry.id] = entry;
  }
  return entries;
}

/// Screens `S-01..S-96` from the headings of the inventory.
Set<String> _inventoryScreens() => {
      for (final m in RegExp(r'^### (S-\d\d) ', multiLine: true)
          .allMatches(_read('docs/specs/01-SCREEN-INVENTORY.md')))
        m[1]!,
    };

/// States `ST-01..ST-12` from the table of section K.
Set<String> _inventoryStates() => {
      for (final m in RegExp(r'^\| (ST-\d\d) \|', multiLine: true)
          .allMatches(_read('docs/specs/01-SCREEN-INVENTORY.md')))
        m[1]!,
    };

/// The 20 locked features from the table of section 2.1, as `F-01..F-20`.
Set<String> _lockedFeatures() {
  final text = _read('docs/specs/00-STAGE-A-DECISIONS.md');
  final start = text.indexOf('### 2.1 Feature cut list');
  final end = text.indexOf('#### 2.1.1');
  expect(start, greaterThanOrEqualTo(0));
  expect(end, greaterThan(start));
  return {
    for (final m in RegExp(r'^\| (\d+) \| ', multiLine: true)
        .allMatches(text.substring(start, end)))
      'F-${m[1]!.padLeft(2, '0')}',
  };
}

void main() {
  late Map<String, Entry> manifest;
  late Set<String> expected;

  setUpAll(() {
    manifest = _manifest();
    expected = {
      ..._inventoryScreens(),
      ..._inventoryStates(),
      ..._lockedFeatures(),
    };
  });

  test('the specs still list 96 screens, 12 states and 20 features', () {
    expect(_inventoryScreens().length, 96);
    expect(_inventoryStates().length, 12);
    expect(_lockedFeatures().length, 20);
  });

  test('every screen, state and feature has a manifest line', () {
    final missing = expected.difference(manifest.keys.toSet());
    expect(missing, isEmpty,
        reason: 'add a line to docs/specs/coverage.txt for: $missing');
  });

  test('no manifest line names a screen, state or feature that is gone', () {
    final stale = manifest.keys.toSet().difference(expected);
    expect(stale, isEmpty,
        reason: 'remove from docs/specs/coverage.txt: $stale');
  });

  test('every status is one of the four and has what it needs', () {
    for (final e in manifest.values) {
      expect(
        const {'built', 'partial', 'gap', 'skipped'},
        contains(e.status),
        reason: '${e.id} status ${e.status}',
      );
      if (e.status == 'built' || e.status == 'partial') {
        expect(e.impl, isNotEmpty, reason: '${e.id} names no code');
        expect(e.tests, isNotEmpty, reason: '${e.id} names no test');
      } else {
        expect(e.note, isNotEmpty, reason: '${e.id} needs a reason');
      }
      if (e.status == 'partial') {
        expect(e.note, isNotEmpty, reason: '${e.id} needs a note');
      }
    }
  });

  test('every named file exists, and every named test file has tests', () {
    final problems = <String>[];
    for (final e in manifest.values) {
      for (final p in e.impl) {
        if (!File(p).existsSync()) problems.add('${e.id}: missing $p');
      }
      for (final p in e.tests) {
        final f = File(p);
        if (!f.existsSync()) {
          problems.add('${e.id}: missing test $p');
        } else if (!RegExp(r'\b(test|testWidgets|tw)\(')
            .hasMatch(f.readAsStringSync())) {
          problems.add('${e.id}: $p has no tests');
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test('the gaps, skips and partial items are exactly the deliberate lists',
      () {
    Set<String> byStatus(String s) => {
          for (final e in manifest.values)
            if (e.status == s) e.id,
        };
    expect(byStatus('gap'), knownGaps,
        reason: 'the gap list changed: update knownGaps with the manifest');
    expect(byStatus('skipped'), knownSkips);
    expect(byStatus('partial'), knownPartials);
  });

  test('the P16 lane K work is claimed by its screens and tested', () {
    final m = _manifest();
    for (final (id, test) in [
      ('S-01', 'test/features/dashboard/today_schedule_ticker_test.dart'),
      ('S-02', 'test/features/capture/capture_context_test.dart'),
      ('S-25', 'test/features/projects/starter_templates_test.dart'),
      ('S-50', 'test/features/focus/blocker/blocker_schedule_test.dart'),
      ('S-84', 'test/features/settings/settings_hub_test.dart'),
      ('ST-12', 'test/features/capture/voice/voice_languages_test.dart'),
      ('F-09', 'test/features/capture/voice/voice_languages_test.dart'),
    ]) {
      expect(m[id]!.tests, contains(test), reason: id);
      expect(m[id]!.note, contains('P16-K'), reason: id);
    }
  });

  test('every route constant in app_routes is claimed by the census', () {
    // A screen added to the router without a manifest line is caught by the
    // inventory check above only when the specs change. This catches the
    // other direction: a new top-level path nobody has accounted for.
    final routes = File('lib/src/router/app_routes.dart').readAsStringSync();
    final paths = {
      for (final m in RegExp(r"const String \w+Path = '(/[a-z-/]+)';")
          .allMatches(routes))
        m[1]!,
    };
    expect(paths, containsAll(<String>{'/focus', '/student', '/rpg'}));
    final unknown = paths.difference(_knownRoutePaths);
    expect(unknown, isEmpty,
        reason: 'new route paths need a census decision: $unknown');
  });
}

/// Every top-level path constant of `app_routes.dart` at the time of the
/// census. Adding a route means adding it here and mapping its screen in
/// `docs/specs/coverage.txt`.
const Set<String> _knownRoutePaths = {
  '/tasks',
  '/inbox',
  '/projects',
  '/areas',
  '/tags',
  '/recurrence',
  '/eisenhower',
  '/logbook',
  '/schedule',
  '/daily',
  '/sprints',
  '/activity',
  '/automations',
  '/student',
  '/calendar',
  '/calendar/heatmap', // S-23 (P15-T05)
  '/plan',
  '/plan/energy',
  '/habits',
  '/routine',
  '/focus',
  '/focus/history',
  '/focus/sound',
  '/focus/blocker',
  '/wellness',
  '/goals',
  '/milestones',
  '/ritual',
  '/weekly-review',
  '/search',
  '/notes',
  '/reading',
  '/templates',
  '/finance',
  '/finance/statements', // S-68 (P15-T06)
  '/finance/analytics', // S-69 (P15-T07)
  '/rpg',
  '/roadmap',
  '/dependencies',
  '/whiteboard',
  '/knowledge-graph',
};
