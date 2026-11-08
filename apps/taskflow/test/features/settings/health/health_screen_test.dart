/// S-95 Database health (P7-T43): contents by group, file size, last backup,
/// a check for damage with real progress, compacting only when it is safe,
/// and every block failing on its own. Plain words everywhere; never an
/// exception.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/data_busy.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/health_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/settings/data_backup/backup_controller.dart';
import 'package:taskflow/src/features/settings/health/health_controller.dart';
import 'package:taskflow/src/features/settings/health/health_screen.dart';
import 'package:taskflow/src/features/settings/health/table_groups.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../support/pump_app.dart';
import '../data_backup/harness.dart' show MemoryBackupStorage;

/// What the fake runner does, step by step, under the test's control.
final class FakeChecks {
  final List<Completer<IntegrityReport>> pending = [];
  void Function(int, int)? onProgress;
  int compactRuns = 0;
  bool compactFails = false;
  bool compactBusy = false;

  Future<IntegrityReport> run(void Function(int, int) progress) {
    onProgress = progress;
    final c = Completer<IntegrityReport>();
    pending.add(c);
    return c.future;
  }

  Future<bool> compact() async {
    compactRuns++;
    if (compactFails) throw StateError('disk full');
    return !compactBusy;
  }
}

const _counts = [
  TableCount('tasks', 12, 3),
  TableCount('subtasks', 5, 0),
  TableCount('projects', 2, 0),
  TableCount('habits', 4, 1),
  TableCount('transactions', 30, 0),
  TableCount('device', 1, 0),
  TableCount('brand_new_table', 7, 0),
];

Future<AppHarness> _pump(
  WidgetTester tester, {
  FakeChecks? checks,
  List<TableCount> counts = _counts,
  Object? countsError,
  Object? schemaError,
  int? fileSize = 2 * 1024 * 1024,
  Completer<List<TableCount>>? countsGate,
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1000, 2600),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  MemoryBackupStorage? storage,
}) async {
  final fake = checks ?? FakeChecks();
  final app = await pumpApp(
    tester,
    home: const HealthScreen(),
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    overrides: [
      backupStorageProvider.overrideWithValue(storage ?? MemoryBackupStorage()),
      preferenceStoreProvider
          .overrideWith((ref) async => MemoryPreferenceStore()),
      schemaVersionProvider.overrideWith((ref) async {
        if (schemaError != null) throw schemaError;
        return 9;
      }),
      tableCountsProvider.overrideWith((ref) async {
        if (countsGate != null) return countsGate.future;
        if (countsError != null) throw countsError;
        return counts;
      }),
      databaseFileSizeProvider.overrideWith((ref) async => fileSize),
      integrityRunnerProvider.overrideWithValue(fake.run),
      compactRunnerProvider.overrideWithValue(fake.compact),
    ],
  );
  return app;
}

Future<void> _tapText(AppHarness app, String text) async {
  final f = find.text(text).first;
  await app.tester.ensureVisible(f);
  await app.tester.pump();
  await app.tester.tap(f);
  await app.settle();
}

void main() {
  group('table groups', () {
    test('every table named in a group exists in the registry', () {
      final registered = {for (final s in schemaTables) s.name};
      for (final table in registered) {
        // Mapped or "other": both are fine; a registered table never throws.
        expect(healthGroupOf(table), isA<HealthGroup>());
      }
      // The reverse: a stale name in a group would hide a renamed table.
      for (final g in HealthGroup.values) {
        final tables = registered.where((t) => healthGroupOf(t) == g);
        if (g != HealthGroup.other) expect(tables, isNotEmpty, reason: g.name);
      }
    });

    test('an unknown table lands in other, never an error', () {
      expect(healthGroupOf('brand_new_table'), HealthGroup.other);
    });

    test('counts add up by group, in group order, leaving out empty ones', () {
      final groups = groupCounts(_counts);
      expect(groups.map((g) => g.group).toList(), [
        HealthGroup.tasks,
        HealthGroup.organise,
        HealthGroup.habits,
        HealthGroup.money,
        HealthGroup.system,
        HealthGroup.other,
      ]);
      final tasks = groups.first;
      expect((tasks.live, tasks.deleted), (17, 3));
      expect(groupCounts(const []), isEmpty);
      expect(groupCounts(const [TableCount('tasks', 0, 0)]), isEmpty);
    });
  });

  group('the page', () {
    testWidgets('shows version, size, contents by group and the backup line',
        (tester) async {
      final app = await _pump(tester);
      expect(find.text('Database health'), findsOneWidget);
      expect(find.text('Database version 9'), findsOneWidget);
      expect(find.text('File size: 2.0 MB'), findsOneWidget);
      expect(find.text('Tasks'), findsOneWidget);
      expect(find.text('17 items'), findsOneWidget);
      expect(find.text('3 deleted items kept for sync'), findsOneWidget);
      expect(find.text('Projects, areas and goals'), findsOneWidget);
      expect(find.text('Other'), findsOneWidget);
      expect(find.text('7 items'), findsOneWidget);
      expect(find.text('Money and receipts'), findsOneWidget);
      expect(find.text('1 deleted item kept for sync'), findsOneWidget);
      expect(find.text('No backup yet.'), findsWidgets);
      await app.dispose();
    });

    testWidgets('table names are never shown', (tester) async {
      final app = await _pump(tester);
      expect(find.text('brand_new_table'), findsNothing);
      expect(find.text('tasks'), findsNothing);
      await app.dispose();
    });

    testWidgets('an unknown file size says unknown, not zero', (tester) async {
      final app = await _pump(tester, fileSize: null);
      expect(find.text('File size: unknown'), findsOneWidget);
      expect(find.textContaining('0 bytes'), findsNothing);
      await app.dispose();
    });

    testWidgets('nothing stored says so', (tester) async {
      final app = await _pump(tester, counts: const []);
      expect(find.text('Nothing is stored yet.'), findsOneWidget);
      await app.dispose();
    });

    testWidgets('while counting there is a skeleton, not a zero',
        (tester) async {
      final gate = Completer<List<TableCount>>();
      final app = await _pump(tester, countsGate: gate);
      expect(find.bySemanticsLabel('Counting what is stored'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^\d+ items?$')), findsNothing);
      gate.complete(_counts);
      await app.settle();
      expect(find.bySemanticsLabel('Counting what is stored'), findsNothing);
      expect(find.text('17 items'), findsOneWidget);
      await app.dispose();
    });
  });

  group('each block fails on its own', () {
    testWidgets('counts failing leaves the rest working, in plain words',
        (tester) async {
      final app = await _pump(
        tester,
        countsError: StateError('SQLITE_CORRUPT: no such page'),
      );
      expect(find.text('What is stored could not be counted'), findsOneWidget);
      expect(find.textContaining('SQLITE'), findsNothing);
      expect(find.textContaining('StateError'), findsNothing);
      // The other blocks are all there.
      expect(find.text('Database version 9'), findsOneWidget);
      expect(find.text('Back up now'), findsOneWidget);
      expect(find.text('Run the check'), findsOneWidget);
      await app.dispose();
    });

    testWidgets('the version failing leaves counts and actions',
        (tester) async {
      final app = await _pump(tester, schemaError: StateError('x'));
      expect(
          find.text('The database details could not be read'), findsOneWidget);
      expect(find.text('17 items'), findsOneWidget);
      expect(find.text('Back up now'), findsOneWidget);
      await app.dispose();
    });

    testWidgets('Try again reloads just that block', (tester) async {
      var failing = true;
      final app = await pumpApp(
        tester,
        home: const HealthScreen(),
        size: const Size(1000, 2600),
        overrides: [
          backupStorageProvider.overrideWithValue(MemoryBackupStorage()),
          preferenceStoreProvider
              .overrideWith((ref) async => MemoryPreferenceStore()),
          schemaVersionProvider.overrideWith((ref) async => 9),
          databaseFileSizeProvider.overrideWith((ref) async => 1024),
          tableCountsProvider.overrideWith((ref) async {
            if (failing) throw StateError('locked');
            return _counts;
          }),
        ],
      );
      expect(find.text('What is stored could not be counted'), findsOneWidget);
      failing = false;
      await _tapText(app, 'Try again');
      expect(find.text('What is stored could not be counted'), findsNothing);
      expect(find.text('17 items'), findsOneWidget);
      await app.dispose();
    });
  });

  group('the check', () {
    testWidgets('shows real progress, step by step, then the result',
        (tester) async {
      final checks = FakeChecks();
      final app = await _pump(tester, checks: checks);
      await _tapText(app, 'Run the check');
      expect(find.text('Checking the database'), findsWidgets);

      checks.onProgress!(1, 4);
      await app.settle();
      expect(find.text('Checking, step 1 of 4'), findsOneWidget);
      var bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator).first,
      );
      expect(bar.value, 0.25);

      checks.onProgress!(3, 4);
      await app.settle();
      expect(find.text('Checking, step 3 of 4'), findsOneWidget);
      bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator).first,
      );
      expect(bar.value, 0.75);

      checks.pending.single.complete(
        const IntegrityReport(structureProblems: 0, brokenLinks: {}),
      );
      await app.settle();
      expect(find.text('No problems were found.'), findsOneWidget);
      expect(find.text('Run the check again'), findsOneWidget);
      expect(find.textContaining('Checking, step'), findsNothing);
      await app.dispose();
    });

    testWidgets(
        'the button is disabled while it runs, so it cannot start '
        'twice', (tester) async {
      final checks = FakeChecks();
      final app = await _pump(tester, checks: checks);
      await _tapText(app, 'Run the check');
      await _tapText(app, 'Run the check again');
      expect(checks.pending, hasLength(1));
      await app.dispose();
    });

    testWidgets('broken links are counted, the groups named, advice given',
        (tester) async {
      final checks = FakeChecks();
      final app = await _pump(tester, checks: checks);
      await _tapText(app, 'Run the check');
      checks.pending.single.complete(
        const IntegrityReport(
          structureProblems: 0,
          brokenLinks: {'projects': 2, 'tasks': 1},
        ),
      );
      await app.settle();
      expect(find.text('3 items point at something that no longer exists.'),
          findsOneWidget);
      expect(find.text('Affected: Tasks, Projects, areas and goals'),
          findsOneWidget);
      expect(
        find.text('TaskFlow keeps working, but these items may not show up. '
            'Back up your data now.'),
        findsOneWidget,
      );
      expect(find.text('No problems were found.'), findsNothing);
      await app.dispose();
    });

    testWidgets(
        'file damage is reported as a count with advice, never as '
        'SQLite text', (tester) async {
      final checks = FakeChecks();
      final app = await _pump(tester, checks: checks);
      await _tapText(app, 'Run the check');
      checks.pending.single.complete(
        const IntegrityReport(structureProblems: 2, brokenLinks: {}),
      );
      await app.settle();
      expect(find.textContaining('The file has 2 problems.'), findsOneWidget);
      expect(find.textContaining('restore from a backup'), findsOneWidget);
      await app.dispose();
    });

    testWidgets(
        'a check that fails says so in plain words and can be '
        'retried', (tester) async {
      final checks = FakeChecks();
      final app = await _pump(tester, checks: checks);
      await _tapText(app, 'Run the check');
      checks.pending.single.completeError(StateError('malformed'));
      await app.settle();
      expect(find.text('The check could not finish'), findsOneWidget);
      expect(find.textContaining('malformed'), findsNothing);
      await _tapText(app, 'Try again');
      expect(checks.pending, hasLength(2));
      await app.dispose();
    });
  });

  group('compacting is offered only when it is safe', () {
    testWidgets('not before a check', (tester) async {
      final checks = FakeChecks();
      final app = await _pump(tester, checks: checks);
      expect(find.text('Run the check first.'), findsOneWidget);
      await tester.tap(find.text('Compact now'), warnIfMissed: false);
      await app.settle();
      expect(find.text('Compact the database?'), findsNothing);
      expect(checks.compactRuns, 0);
      await app.dispose();
    });

    testWidgets('not while the check reports problems', (tester) async {
      final checks = FakeChecks();
      final app = await _pump(tester, checks: checks);
      await _tapText(app, 'Run the check');
      checks.pending.single.complete(
        const IntegrityReport(structureProblems: 0, brokenLinks: {'tasks': 1}),
      );
      await app.settle();
      expect(find.text('Not offered while the check reports problems.'),
          findsOneWidget);
      await app.dispose();
    });

    testWidgets('not while a backup or import is running', (tester) async {
      final checks = FakeChecks();
      final app = await _pump(tester, checks: checks);
      await _tapText(app, 'Run the check');
      checks.pending.single.complete(
        const IntegrityReport(structureProblems: 0, brokenLinks: {}),
      );
      await app.settle();
      expect(find.text('Run the check first.'), findsNothing);

      app.container.read(dataBusyProvider.notifier).tryBegin(
            DataOperation.importing,
          );
      await app.settle();
      expect(
          find.text('A backup, import or restore is running.'), findsOneWidget);
      await app.dispose();
    });

    testWidgets('after a clean check it asks first, then compacts and says so',
        (tester) async {
      final checks = FakeChecks();
      final app = await _pump(tester, checks: checks);
      await _tapText(app, 'Run the check');
      checks.pending.single.complete(
        const IntegrityReport(structureProblems: 0, brokenLinks: {}),
      );
      await app.settle();

      await _tapText(app, 'Compact now');
      expect(find.text('Compact the database?'), findsOneWidget);
      // Cancel changes nothing.
      await tester.tap(find.text('Cancel'));
      await app.settle();
      expect(checks.compactRuns, 0);

      await _tapText(app, 'Compact now');
      await tester.tap(find.text('Compact').last);
      await app.settle();
      expect(checks.compactRuns, 1);
      expect(find.text('The database was compacted.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      await app.dispose();
    });

    testWidgets('a compact that fails says nothing was changed',
        (tester) async {
      final checks = FakeChecks()..compactFails = true;
      final app = await _pump(tester, checks: checks);
      await _tapText(app, 'Run the check');
      checks.pending.single.complete(
        const IntegrityReport(structureProblems: 0, brokenLinks: {}),
      );
      await app.settle();
      await _tapText(app, 'Compact now');
      await tester.tap(find.text('Compact').last);
      await app.settle();
      expect(
        find.text('The database could not be compacted. Nothing was changed.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 10));
      await app.dispose();
    });

    testWidgets('a new check puts the "run it first" rule back',
        (tester) async {
      final checks = FakeChecks();
      final app = await _pump(tester, checks: checks);
      await _tapText(app, 'Run the check');
      checks.pending.single.complete(
        const IntegrityReport(structureProblems: 0, brokenLinks: {}),
      );
      await app.settle();
      expect(find.text('Run the check first.'), findsNothing);
      await _tapText(app, 'Run the check again');
      // Mid-check the old "all clear" must not unlock compacting.
      expect(
          find.text('A backup, import or restore is running.'), findsOneWidget);
      await app.dispose();
    });
  });

  group('back up now', () {
    testWidgets('makes a backup, shows the date and says so', (tester) async {
      final storage = MemoryBackupStorage();
      final app = await _pump(tester, storage: storage);
      await _tapText(app, 'Back up now');
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await app.settle();
      expect(find.text('The backup was made.'), findsOneWidget);
      expect(storage.files, isNotEmpty);
      await tester.pump(const Duration(seconds: 10));
      await app.dispose();
    });

    testWidgets('a failing backup says so in plain words', (tester) async {
      final storage = MemoryBackupStorage()..failWrites = true;
      final app = await _pump(tester, storage: storage);
      await _tapText(app, 'Back up now');
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await app.settle();
      expect(
        find.text('The backup could not be made. Check that there is free '
            'space, then try again.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 10));
      await app.dispose();
    });

    testWidgets('is disabled while another whole-database job runs',
        (tester) async {
      final app = await _pump(tester);
      app.container.read(dataBusyProvider.notifier).tryBegin(
            DataOperation.restoring,
          );
      await app.settle();
      await tester.tap(find.text('Back up now'));
      await app.settle();
      expect(app.container.read(backupControllerProvider).isBusy, isFalse);
      await app.dispose();
    });
  });

  group('layout and keys', () {
    for (final platform in TfPlatformKind.values) {
      for (final dark in [false, true]) {
        testWidgets(
            '360 wide, 2x text, ${platform.name}, ${dark ? 'dark' : 'light'}: '
            'idle, running and result', (tester) async {
          final checks = FakeChecks();
          final app = await _pump(
            tester,
            checks: checks,
            platform: platform,
            size: const Size(360, 700),
            textScale: 2,
            brightness: dark ? Brightness.dark : Brightness.light,
          );
          Future<void> scrollAll() async {
            final list = find.byKey(const ValueKey('health-screen'));
            for (var i = 0; i < 14; i++) {
              await tester.drag(list, const Offset(0, -350));
              await tester.pump();
            }
            expect(tester.takeException(), isNull);
          }

          await scrollAll();
          // Start the check the way the button does (the button itself is
          // far down a 2x-text page).
          unawaited(
            app.container.read(healthControllerProvider.notifier).runCheck(),
          );
          await app.settle();
          checks.onProgress!(2, 5);
          await app.settle();
          await scrollAll();
          checks.pending.single.complete(
            const IntegrityReport(
              structureProblems: 1,
              brokenLinks: {'tasks': 2, 'habits': 1, 'transactions': 1},
            ),
          );
          await app.settle();
          await scrollAll();
          await app.dispose();
        });
      }
    }

    testWidgets('the check works by keyboard: Tab to it, Enter starts it',
        (tester) async {
      final checks = FakeChecks();
      final app = await _pump(tester, checks: checks);
      bool focusIn(Finder f) => f.evaluate().any((e) {
            var within = false;
            FocusManager.instance.primaryFocus?.context
                ?.visitAncestorElements((a) {
              if (identical(a, e)) {
                within = true;
                return false;
              }
              return true;
            });
            return within;
          });

      final button = find.widgetWithText(TfButton, 'Run the check');
      for (var i = 0; i < 20 && !focusIn(button); i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(focusIn(button), isTrue, reason: 'reachable by Tab');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await app.settle();
      expect(checks.pending, hasLength(1));
      await app.dispose();
    });
  });
}
