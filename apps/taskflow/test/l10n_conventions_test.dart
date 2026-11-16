/// ARB conventions (see `lib/l10n/README.md`): keys are feature-prefixed and
/// grouped in one block per feature, every key a widget reads exists, every
/// key is read somewhere, placeholders are declared and used, plurals have an
/// `other` branch, and no message hand-builds a plural with "(s)".
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/l10n/gen/app_localizations_en.dart';
import 'package:taskflow/l10n/gen/app_localizations_ur.dart';

import 'support/source_scan.dart';

/// The feature prefixes a key may start with. Add one here, and a block to the
/// ARB, when a new feature folder needs strings. A key is `<prefix>` followed
/// by an upper-case letter: `tasksDetailTitle` has the prefix `tasks`.
const _prefixes = <String>{
  'app', // product name
  'backup', // Settings > Data and backup (P0)
  'bootstrap', // fatal start-up screen
  'common', // words shared by several features: Close, Loading
  'data', // Data and backup screen chrome (P0)
  'dest', // the twelve shell destinations
  'error', // ErrorBoundary and error states
  'nav', // navigation chrome
  'placeholder', // not-yet-built screens
  'priority', // the five priority names
  'route', // router-level pages
  'settings', // Settings
  'shell', // shell chrome: search, New
  'import', // import report (P0)
  'notice', // data-lifecycle notices (P0)
  'recon', // import reconciliation (P0)
  'report', // import report (P0)
  'restore', // restore flow (P0)
  'dialog', // data dialogs (P0)
  'size', // file sizes (P0)
  'table', // table names in the backup summary (P0)
  'spike', // developer notification check
  'today', // Today
  'undo', // undo toasts
  // P1 features (folders under lib/src/features)
  'areas',
  'capture',
  'inbox',
  'projects',
  'recurrence',
  'reminders',
  'search',
  'tags',
  'task', // task form (taskForm...)
  'tasks',
  'legacy', // Export for the old app (P1-T23)
  'reminder', // reminder notification text (P1-T20)
  'taskdetail', // Task detail (P1-T10)
  'tasklist', // Tasks workspace list mode and bulk bar (P1-T09, T14)
  'rrule', // recurrence rule form and rule list (P1-T18)
  'occ', // occurrences of repeating tasks in lists (P1-T19)
  'rstop', // stop repeating, keep the task; host notice and Open task
  'notifs', // reminders list and notification settings (P1-T21)
  'palette', // command palette and search (P1-T22)
  'sync', // Settings > Sync, pairing and diagnostics (P2-T16)
  'cal', // Calendar week and month (P3-T05, T06)
  'energy', // Energy zones editor (P3-T08)
  'plan', // Daily plan (P3-T07)
  'viewmode', // Tasks view switch: list, board, table (P3-T09, T10)
  'kanban', // Tasks board (P3-T09)
  'tasktable', // Tasks table (P3-T10)
  'capparse', // Quick capture parse chips (P3-T12)
  'habits', // Habits list S-36 (P4-T04)
  'habitd', // Habit detail S-37 (P4-T05)
  'chal', // Habit challenges S-38 (P4-T05)
  'routine', // Daily routine S-39 and the Today widget (P4-T07)
  'fnotify', // Focus phase-end notification text (P3-T13)
  'focus', // Focus hub, settings and recovery notices (P3-T15)
  'fhist', // Focus history (P3-T15)
  'fmini', // Floating focus widget (P3-T16)
  'well', // Wellness hub S-40 and shared wellness chrome (P4-T09)
  'mood', // Mood tracker S-41 (P4-T09)
  'sleep', // Sleep tracker S-42 (P4-T09)
  'grat', // Gratitude journal S-43 (P4-T10)
  'hydr', // Water and steps S-44 (P4-T10)
  'wbr', // Weekly wellbeing report S-45 and burnout card (P4-T10)
  'goals', // Goals S-29 (P4-T12)
  'miles', // Milestones S-28 (P4-T13)
  'review', // Weekly review S-31 (P4-T16)
  'ritual', // Daily ritual wizard S-05 (P4-T15)
  'fgs', // Focus foreground-service notification, Android (P3-T14)
  'notes', // Notes list and folders S-51, S-53 (P5-T05)
  'nedit', // Note editor S-52 (P5-T06)
  'nver', // Note version history S-54 (P5-T07)
  'reading', // Reading list S-57 (P5-T09)
  'templates', // Task and project templates S-16, S-34 (P5-T11)
  'fin', // Finance shell, overview and shared chrome (P6-T08)
  'facct', // Accounts S-61 (P6-T09)
  'fform', // Transaction form S-60 and keypad (P6-T10)
  'ftx', // Transactions S-59, history and audit (P6-T11)
  'fxfer', // Transfers S-62 (P6-T12)
  'fcom', // Finance part 2 shared widgets: month bar (P6-T13 to T17)
  'fbud', // Budgets S-63 (P6-T14)
  'fsav', // Savings goals S-64 (P6-T15)
  'fdebt', // Debts S-65 and debt detail S-66 (P6-T16)
  'frcpt', // Receipt vault S-67 (P6-T17)
  'fdash', // Finance dashboard S-58 (P6-T13)
  'shub', // Settings hub rows, search and keywords (P7-T35)
  'appear', // Appearance S-85 (P7-T35)
  'lang', // Language and number format, S-84 (P9-T03)
  'kbd', // Keyboard shortcuts reference S-94 (P7-T42)
  'help', // Help S-93 (P7-T42)
  'dbh', // Database health S-95 (P7-T43)
  'about', // About S-96 (P7-T43)
  'sysst', // System states ST-04, ST-05, ST-07 (P7-T43)
  'export', // Export your data S-90 (P7-T38)
  'onboard', // First-run setup S-92 (P7-T41)
  'modules', // Settings > Modules and setup, module enablement (P7-T41)
  'rpg', // Progression shell and character S-70 (P7-T19)
  'rcard', // Card collection S-71 (P7-T20)
  'rprog', // 66-Day Reset S-72 (P7-T20)
  'rbadge', // Achievements S-74 (P7-T21)
  'rcel', // Celebration overlay S-75 (P7-T21)
  'rseason', // Seasons S-73 (P7-T22)
  'rrec', // Personal records and yearly wrapped S-76 (P7-T22)
  'cfield', // Custom fields S-89 and the task detail panel (P7-T06)
  'people', // Assignees, People screen and votes in the task detail (P7-T07)
  'gallery', // Tasks gallery mode (P7-T08)
  'tfiles', // Tasks files mode (P7-T08)
  'eisen', // Eisenhower matrix S-17 (P7-T12)
  'sprint', // Sprints S-30 (P7-T13)
  'gantt', // Timeline mode S-07 and Gantt roadmap S-33 (P7-T09)
  'cvs', // words shared by the canvas screens (P7-T10)
  'mmap', // Mind map mode of Tasks S-07 (P7-T10)
  'depg', // Dependency graph S-32 (P7-T11)
  'wb', // Whiteboard S-55 (P7-T15)
  'kgr', // Knowledge graph S-56 (P7-T16)
  'anl', // Analytics S-77 (P7-T24)
  'actlog', // Activity log S-78 (P7-T25)
  'auto', // Automations, rule builder, scheduled triggers, logs S-79..S-82 (P7-T28)
  'dashw', // Today dashboard widgets and their editor (P7-T29)
  'tdash', // Today v2 panels and layouts (P12)
  'student', // Student mode S-35 (P7-T31)
  'fsound', // Focus sound S-49 (P7-T32)
  'catedit', // Categories S-86 (P7-T36)
  'blocker', // Distraction blocker S-50 and the focus lock (P7-T33)
  'voice', // Voice capture ST-12 (P7-T34)
  'print', // Print outputs on the Export screen (P7-T39)
  'logbook', // Logbook S-14 (P15-T01)
  'dnote', // Daily note S-04 (P15-T02)
  'sview', // Saved views S-12 (P15-T03)
  'sched', // Schedule S-20 (P15-T04)
  'heat', // Year heatmap of completions S-23 (P15-T05)
  'stmt', // Monthly statements S-68 (P15-T06)
  'fanl', // Finance analytics and trends S-69 (P15-T07)
  'wkst', // First day of the week, Language and region (P16-J)
  'tour', // Guided tour S-93, C-53 (P15-T08)
  'upd', // Update check on About S-96 (P15-T09)
  'vmodel', // Voice input settings and the speech model ST-12 (P15-T10)
  'appblock', // App blocking on Android S-50 (P15-T11)
};

/// Keys read only through generated code that this scan cannot see, or
/// reserved for a task that is about to land. Keep empty if possible.
const _allowUnused = <String>{};

String _prefixOf(String key) {
  final m = RegExp(r'^[a-z]+').firstMatch(key);
  return m?.group(0) ?? key;
}

/// Names after `l10n.` that are not message keys.
const _notKeys = {'localeName'};

void main() {
  final arb = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync())
      as Map<String, dynamic>;
  final keys = [
    for (final k in arb.keys)
      if (!k.startsWith('@')) k,
  ];

  group('ARB structure', () {
    test('every key is lowerCamelCase with a known feature prefix', () {
      final bad = <String>[];
      for (final key in keys) {
        if (!RegExp(r'^[a-z][a-zA-Z0-9]*$').hasMatch(key)) {
          bad.add('$key: not lowerCamelCase');
          continue;
        }
        final prefix = _prefixOf(key);
        if (!_prefixes.contains(prefix)) {
          bad.add('$key: unknown prefix "$prefix" (add it to _prefixes)');
        } else if (key.length > prefix.length &&
            !RegExp(r'[A-Z]').hasMatch(key[prefix.length])) {
          bad.add('$key: prefix "$prefix" must end at a capital letter');
        }
      }
      expect(bad, isEmpty, reason: bad.join('\n'));
    });

    test('keys of one feature form a single block', () {
      // Split before this convention existed (merged from the P0 backup work).
      // Do not add to this list: append a new block instead.
      const legacySplit = {'settings', 'backup'};
      // A prefix may not reappear after another prefix started: parallel
      // agents append a block per feature, so interleaving means a merge
      // went wrong or a key was dropped in the wrong place.
      final seen = <String>{};
      String? current;
      final bad = <String>[];
      for (final key in keys) {
        final prefix = _prefixOf(key);
        if (prefix == current) continue;
        if (seen.contains(prefix) && !legacySplit.contains(prefix)) {
          bad.add('$key: block "$prefix" is split');
        }
        seen.add(prefix);
        current = prefix;
      }
      expect(bad, isEmpty, reason: bad.join('\n'));
    });

    test('every message is a non-empty string and metadata matches a key', () {
      for (final key in keys) {
        expect(arb[key], isA<String>(), reason: key);
        expect((arb[key] as String).trim(), isNotEmpty, reason: key);
      }
      for (final meta in arb.keys.where((k) => k.startsWith('@'))) {
        if (meta.startsWith('@@')) continue;
        expect(keys, contains(meta.substring(1)),
            reason: '$meta has no message');
      }
    });

    test(
        'placeholders: every one used is declared, every one declared is '
        'used', () {
      final bad = <String>[];
      for (final key in keys) {
        final message = arb[key] as String;
        final used = _placeholdersIn(message);
        final meta = arb['@$key'] as Map<String, dynamic>?;
        final declared =
            ((meta?['placeholders'] as Map<String, dynamic>?) ?? {})
                .keys
                .toSet();
        for (final name in used.difference(declared)) {
          bad.add('$key: {$name} is not declared in @$key.placeholders');
        }
        for (final name in declared.difference(used)) {
          bad.add('$key: placeholder "$name" is declared but not used');
        }
      }
      expect(bad, isEmpty, reason: bad.join('\n'));
    });

    test('plural and select messages have an "other" branch', () {
      final bad = [
        for (final key in keys)
          if (RegExp(r'\{\w+,\s*(plural|select)\s*,').hasMatch(
                arb[key] as String,
              ) &&
              !(arb[key] as String).contains('other{'))
            key,
      ];
      expect(bad, isEmpty, reason: 'no "other" branch: ${bad.join(', ')}');
    });

    test('no message builds a plural by hand with "(s)"', () {
      final bad = [
        for (final key in keys)
          if ((arb[key] as String).contains('(s)')) key,
      ];
      expect(bad, isEmpty, reason: 'use an ICU plural: ${bad.join(', ')}');
    });

    test('placeholder-bearing messages carry a description for translators',
        () {
      // Only for the date formats, where the expected shape is not obvious.
      for (final key in keys) {
        final meta = arb['@$key'] as Map<String, dynamic>?;
        final placeholders = meta?['placeholders'] as Map<String, dynamic>?;
        if (placeholders == null) continue;
        final hasDate = placeholders.values.any(
          (p) => (p as Map<String, dynamic>)['type'] == 'DateTime',
        );
        if (hasDate) {
          expect(meta!['description'], isNotNull,
              reason: '$key formats a date; say what it looks like');
        }
      }
    });
  });

  group('usage', () {
    final used = <String, List<String>>{};
    for (final (path, source) in appSourceFiles()) {
      final code = stripComments(source);
      // `l10n.key` (not the file name in an import path) and the long form.
      final reads = RegExp(
        r'(?<![/\w])l10n\.([a-z][A-Za-z0-9]*)'
        r'|AppLocalizations\.of\([^)]*\)\.([a-z][A-Za-z0-9]*)',
      );
      for (final m in reads.allMatches(code)) {
        used.putIfAbsent(m.group(1) ?? m.group(2)!, () => []).add(path);
      }
    }
    used.removeWhere((name, _) => _notKeys.contains(name));

    test('every key a widget reads exists in the ARB', () {
      final missing = [
        for (final name in used.keys)
          if (!keys.contains(name)) '$name (${used[name]!.first})',
      ];
      expect(missing, isEmpty, reason: missing.join('\n'));
    });

    test('every key in the ARB is read somewhere', () {
      final unused = [
        for (final key in keys)
          if (!used.containsKey(key) && !_allowUnused.contains(key)) key,
      ];
      expect(unused, isEmpty,
          reason: 'delete these or use them: ${unused.join(', ')}');
    });

    test('the scan sees real usage (guards the regex itself)', () {
      expect(used.keys, contains('appName'));
      expect(used.keys, contains('undoAction'));
    });
  });

  group('plural examples', () {
    final l10n = AppLocalizationsEn();

    test('todayTaskCount: one, other and zero', () {
      expect(l10n.todayTaskCount(1), '1 task'); // ICU `one{...}`, not `=1{...}`
      expect(l10n.todayTaskCount(2), '2 tasks');
      expect(l10n.todayTaskCount(0), '0 tasks');
      expect(l10n.todayTaskCount(1200), '1200 tasks');
    });
  });

  test('the generated class covers every key (gen-l10n is current)', () {
    final generated =
        File('lib/l10n/gen/app_localizations.dart').readAsStringSync();
    final missing = [
      for (final key in keys)
        if (!RegExp('\\b$key\\b').hasMatch(generated)) key,
    ];
    expect(missing, isEmpty,
        reason: 'run `flutter gen-l10n`: ${missing.join(', ')}');
  });

  test(
      'the locales with an ARB include English (template), Urdu, Chinese, Arabic and Spanish',
      () {
    // `tool/l10n_check.dart` checks each against the template key for key.
    final arbs = Directory('lib/l10n')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.arb'))
        .map((f) => f.uri.pathSegments.last)
        .toSet();
    expect(
        arbs,
        containsAll([
          'app_en.arb',
          'app_ur.arb',
          'app_zh.arb',
          'app_ar.arb',
          'app_es.arb'
        ]));
    expect(AppLocalizationsEn().localeName, 'en');
    expect(AppLocalizationsUr().localeName, 'ur');
    expect(const Locale('en'), isNotNull);
  });
}

/// Names of the placeholders [message] uses: `{name}` and the first argument
/// of `{name, plural, ...}`. Branch text inside plural/select is scanned too,
/// so `{count}` inside `other{...}` counts as a use of `count`.
Set<String> _placeholdersIn(String message) {
  final names = <String>{};
  for (final m in RegExp(r'(?<![\w=])\{\s*([A-Za-z_]\w*)\s*(?:,|\})')
      .allMatches(message)) {
    final name = m.group(1)!;
    // `other{...}` / `=1{...}` branch openers are not placeholders.
    names.add(name);
  }
  names.removeWhere(
      (n) => const {'other', 'zero', 'one', 'two', 'few', 'many'}.contains(n));
  return names;
}
