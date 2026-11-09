/// The Export screen (S-90 export part, P7-T38): what there is to export, one
/// flow with real progress and Cancel, one save at the end, never a partial
/// file, and the plain states around it.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/data_busy.dart';
import 'package:taskflow/src/di/export_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/settings/data_backup/file_gateway.dart';
import 'package:taskflow/src/features/settings/export/export_controller.dart';
import 'package:taskflow/src/features/settings/export/export_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../support/pump_app.dart';

final class _Gateway implements FileGateway {
  final List<({String name, Uint8List bytes, String mime})> saved = [];
  bool saveSucceeds = true;
  bool saveThrows = false;
  int saveCalls = 0;

  @override
  Future<PickedFile?> pickFile({
    required String dialogTitle,
    required int maxBytes,
  }) async =>
      null;

  @override
  Future<bool> saveFile({
    required String dialogTitle,
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    saveCalls++;
    if (saveThrows) throw StateError('disk full');
    if (!saveSucceeds) return false;
    saved.add((name: fileName, bytes: bytes, mime: mimeType));
    return true;
  }
}

Future<AppHarness> _open(
  WidgetTester tester, {
  _Gateway? gateway,
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  bool seed = true,
  List<Override> overrides = const [],
}) async {
  final h = await pumpApp(
    tester,
    home: const ExportScreen(),
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    seed: seed
        ? (s) async {
            final project = await s.project('Home');
            await s.task('=cmd|calc', project: project, dueInDays: 0);
            await s.task('Plain, with comma', dueInDays: 2);
            await s.task('Unscheduled');
          }
        : null,
    overrides: [
      fileGatewayProvider.overrideWithValue(gateway ?? _Gateway()),
      ...overrides,
    ],
  );
  await _settle(h);
  return h;
}

Future<void> _settle(AppHarness h) async {
  for (var i = 0; i < 8; i++) {
    await h.tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await h.tester.pump(const Duration(milliseconds: 50));
  }
}

/// Scrolls the page until [finder] is built: the page is a lazy list, so
/// what is far from the viewport does not exist yet.
Future<void> _reveal(AppHarness h, Finder finder) async {
  final scroll = find.byType(Scrollable).first;
  // The page has grown with each section (the print outputs are the last),
  // so look further in each direction.
  for (var i = 0; i < 120 && finder.evaluate().isEmpty; i++) {
    await h.tester.drag(scroll, Offset(0, i < 40 ? -300 : 300));
    await h.tester.pump();
  }
  expect(finder, findsWidgets, reason: 'never built');
  await h.tester.ensureVisible(finder.first);
  await h.tester.pump();
}

Future<void> _tap(AppHarness h, Finder finder) async {
  await _reveal(h, finder);
  await h.tester.tap(finder.first);
  await _settle(h);
}

String _text(({String name, Uint8List bytes, String mime}) f) =>
    utf8.decode(f.bytes);

void main() {
  group('overview', () {
    testWidgets('lists every export with what there is to export',
        (tester) async {
      await _open(tester);
      expect(find.text('Export your data'), findsWidgets);
      expect(find.text('All your data'), findsOneWidget);
      expect(find.text('Schedule'), findsOneWidget);
      expect(find.text('2 events'), findsOneWidget);
      expect(find.text('3 items'), findsOneWidget, reason: 'tasks');
      expect(find.text('1 item'), findsOneWidget, reason: 'projects');
      expect(find.text('Export all data'), findsOneWidget);
      expect(find.text('Export schedule'), findsOneWidget);
      expect(find.text('Export Tasks'), findsOneWidget);
      expect(find.text('Export Money records'), findsOneWidget);
    });

    testWidgets('an empty database says so and offers nothing', (tester) async {
      await _open(tester, seed: false);
      expect(find.text('Nothing to export yet'), findsOneWidget);
      expect(find.text('Export all data'), findsNothing);
    });

    testWidgets('a kind with nothing in it has a disabled button',
        (tester) async {
      await _open(tester);
      // Habits, notes and money records: none seeded.
      final button = tester.widget<TfButton>(
        find.widgetWithText(TfButton, 'Export Habits'),
      );
      expect(button.onPressed, isNull);
      expect(button.disabledReason, 'There is nothing to export');
    });

    testWidgets('loading shows a labelled skeleton, error offers retry',
        (tester) async {
      final gate = Completer<ExportOverview>();
      await pumpApp(
        tester,
        home: const ExportScreen(),
        overrides: [
          exportOverviewProvider.overrideWith((ref) => gate.future),
        ],
      );
      await tester.pump();
      expect(find.byType(TfSkeleton), findsOneWidget);
      expect(find.text('All your data'), findsNothing);
      gate.complete(const ExportOverview(
        tasks: 1,
        scheduled: 0,
        projects: 0,
        habits: 0,
        notes: 0,
        transactions: 0,
      ));
      await tester.pump();
      await tester.pump();
      expect(find.text('All your data'), findsOneWidget);
    });

    testWidgets('a failing overview shows an error and Try again',
        (tester) async {
      var calls = 0;
      final h = await pumpApp(
        tester,
        home: const ExportScreen(),
        overrides: [
          exportOverviewProvider.overrideWith((ref) async {
            calls++;
            if (calls == 1) throw StateError('db gone');
            return const ExportOverview(
              tasks: 1,
              scheduled: 0,
              projects: 0,
              habits: 0,
              notes: 0,
              transactions: 0,
            );
          }),
        ],
      );
      await _settle(h);
      expect(find.text('Could not check your data'), findsOneWidget);
      expect(find.textContaining('StateError'), findsNothing,
          reason: 'no raw exception text');
      await _tap(h, find.text('Try again'));
      expect(find.text('All your data'), findsOneWidget);
    });
  });

  group('running an export', () {
    testWidgets('CSV: saves one finished file, guards formulas, remembers it',
        (tester) async {
      final gw = _Gateway();
      final h = await _open(tester, gateway: gw);
      await _tap(h, find.text('Export Tasks'));

      expect(gw.saved, hasLength(1));
      final f = gw.saved.single;
      expect(f.name, 'taskflow-tasks-2026-11-01.csv');
      expect(f.mime, 'text/csv');
      final rows = decodeCsv(_text(f));
      expect(rows, hasLength(4));
      final titles = [for (final r in rows.skip(1)) r[1]]..sort();
      expect(titles, ["'=cmd|calc", 'Plain, with comma', 'Unscheduled']);
      await _reveal(h, find.textContaining('Saved taskflow-tasks'));
      expect(
        find.text('Saved taskflow-tasks-2026-11-01.csv with 3 items.'),
        findsOneWidget,
      );
      await _reveal(h, find.textContaining('Last export'));
      expect(find.textContaining('Last export: Nov 1, 2026'), findsOneWidget);
    });

    testWidgets('the byte order mark option adds the three bytes',
        (tester) async {
      final gw = _Gateway();
      final h = await _open(tester, gateway: gw);
      await _tap(
          h,
          find.text('Add a byte order mark (helps Excel show '
              'accents and other scripts)'));
      await _tap(h, find.text('Export Tasks'));
      expect(gw.saved.single.bytes.take(3), [0xEF, 0xBB, 0xBF]);
    });

    testWidgets('ICS: scheduled tasks as events with floating times',
        (tester) async {
      final gw = _Gateway();
      final h = await _open(tester, gateway: gw);
      await _tap(h, find.text('Export schedule'));
      final f = gw.saved.single;
      expect(f.name, 'taskflow-schedule-2026-11-01.ics');
      expect(f.mime, 'text/calendar');
      final text = _text(f);
      expect(text, startsWith('BEGIN:VCALENDAR\r\n'));
      expect(text, contains('SUMMARY:=cmd|calc\r\n'));
      expect(text, contains('DTSTART;VALUE=DATE:20261101\r\n'));
      expect(text, isNot(contains('Unscheduled')));
      await _reveal(h, find.textContaining('Saved taskflow-schedule'));
      expect(find.textContaining('Saved taskflow-schedule'), findsOneWidget);
    });

    testWidgets('JSON: all data, deleted items only when asked',
        (tester) async {
      final gw = _Gateway();
      final h = await _open(tester, gateway: gw);
      await _tap(h, find.text('Export all data'));
      final doc = jsonDecode(_text(gw.saved.single)) as Map<String, Object?>;
      expect(doc['format'], dataExportFormatName);
      expect(doc['includeDeleted'], isFalse);
      final tasks = (doc['tables']! as Map)['tasks']! as List;
      expect(tasks, hasLength(3));

      await _tap(h, find.text('Include deleted items'));
      await _tap(h, find.text('Export all data'));
      final again = jsonDecode(_text(gw.saved.last)) as Map<String, Object?>;
      expect(again['includeDeleted'], isTrue);
    });

    testWidgets('closing the save dialog is quiet and writes nothing',
        (tester) async {
      final gw = _Gateway()..saveSucceeds = false;
      final h = await _open(tester, gateway: gw);
      await _tap(h, find.text('Export Tasks'));
      expect(gw.saveCalls, 1);
      expect(gw.saved, isEmpty);
      expect(find.byKey(const ValueKey('export-notice')), findsNothing);
      expect(find.byKey(const ValueKey('export-progress')), findsNothing);
      expect(find.textContaining('Last export'), findsNothing);
    });

    testWidgets('a failing save is reported and nothing is claimed',
        (tester) async {
      final gw = _Gateway()..saveThrows = true;
      final h = await _open(tester, gateway: gw);
      await _tap(h, find.text('Export Tasks'));
      await _reveal(h, find.textContaining('did not finish'));
      expect(
        find.text('The export did not finish and no file was written. '
            'Try again.'),
        findsOneWidget,
      );
      expect(find.textContaining('disk full'), findsNothing);
      expect(find.textContaining('Last export'), findsNothing);
    });

    testWidgets('a build that fails never reaches the save dialog',
        (tester) async {
      final gw = _Gateway();
      final registry = ExporterRegistry([
        ExporterSpec(
          id: ExportIds.csvTasks,
          format: ExportFormat.csv,
          group: ExportIds.groupSpreadsheet,
          build: (ctx) async {
            ctx.report(1, 3, 'tasks');
            throw StateError('boom');
          },
        ),
      ]);
      final h = await _open(
        tester,
        gateway: gw,
        overrides: [
          exporterRegistryProvider.overrideWith((ref) async => registry),
        ],
      );
      await _tap(h, find.text('Export Tasks'));
      expect(gw.saveCalls, 0);
      await _reveal(h, find.textContaining('did not finish'));
      expect(find.textContaining('did not finish'), findsOneWidget);
    });

    testWidgets('an empty result offers no file', (tester) async {
      final gw = _Gateway();
      final registry = ExporterRegistry([
        ExporterSpec(
          id: ExportIds.csvTasks,
          format: ExportFormat.csv,
          group: ExportIds.groupSpreadsheet,
          build: (ctx) async => ExportArtifact(
            fileName: 'x.csv',
            mimeType: 'text/csv',
            bytes: Uint8List(0),
            recordCount: 0,
          ),
        ),
      ]);
      final h = await _open(
        tester,
        gateway: gw,
        overrides: [
          exporterRegistryProvider.overrideWith((ref) async => registry),
        ],
      );
      await _tap(h, find.text('Export Tasks'));
      expect(gw.saveCalls, 0);
      await _reveal(h, find.textContaining('nothing to export, so'));
      expect(
        find.text('There was nothing to export, so no file was written.'),
        findsOneWidget,
      );
    });

    testWidgets('progress shows a count; Cancel stops it and saves nothing',
        (tester) async {
      final gw = _Gateway();
      final gate = Completer<void>();
      final registry = ExporterRegistry([
        ExporterSpec(
          id: ExportIds.csvTasks,
          format: ExportFormat.csv,
          group: ExportIds.groupSpreadsheet,
          build: (ctx) async {
            ctx.report(2, 5, 'tasks');
            await gate.future;
            ctx.cancellation.throwIfCancelled();
            return ExportArtifact(
              fileName: 'never.csv',
              mimeType: 'text/csv',
              bytes: Uint8List.fromList([1]),
              recordCount: 1,
            );
          },
        ),
      ]);
      final h = await _open(
        tester,
        gateway: gw,
        overrides: [
          exporterRegistryProvider.overrideWith((ref) async => registry),
        ],
      );
      await _tap(h, find.text('Export Tasks'));
      await _reveal(h, find.text('Exporting: Tasks'));

      expect(find.text('Exporting: Tasks'), findsOneWidget);
      expect(find.text('Step 2 of 5'), findsOneWidget);
      final bar = tester.widget<LinearProgressIndicator>(
        find.descendant(
          of: find.byKey(const ValueKey('export-progress')),
          matching: find.byType(LinearProgressIndicator),
        ),
      );
      expect(bar.value, closeTo(0.4, 1e-9));
      // Everything else is locked while it runs.
      expect(
        tester
            .widget<TfButton>(find.widgetWithText(TfButton, 'Export schedule'))
            .onPressed,
        isNull,
      );

      await _reveal(h, find.text('Cancel export'));
      await tester.tap(find.text('Cancel export'));
      await tester.pump();
      gate.complete();
      await _settle(h);

      expect(gw.saveCalls, 0);
      await _reveal(h, find.textContaining('Export cancelled'));
      expect(
          find.text('Export cancelled. No file was written.'), findsOneWidget);
      expect(find.byKey(const ValueKey('export-progress')), findsNothing);
      expect(find.textContaining('Last export'), findsNothing);
    });

    testWidgets('no Cancel once the save dialog is open', (tester) async {
      final saveGate = Completer<bool>();
      final gw = _GateGateway(saveGate);
      final h = await _open(tester, gateway: gw);
      await _tap(h, find.text('Export Tasks'));
      await _reveal(h, find.text('Choose where to save the file'));
      expect(find.text('Choose where to save the file'), findsOneWidget);
      expect(find.text('Cancel export'), findsNothing);
      saveGate.complete(true);
      await _settle(h);
      await _reveal(h, find.textContaining('Saved taskflow-tasks'));
      expect(find.textContaining('Saved taskflow-tasks'), findsOneWidget);
    });

    testWidgets('another data operation disables every export', (tester) async {
      final h = await _open(tester);
      h.container
          .read(dataBusyProvider.notifier)
          .tryBegin(DataOperation.backingUp);
      await _settle(h);
      for (final label in [
        'Export all data',
        'Export schedule',
        'Export Tasks'
      ]) {
        final b = tester.widget<TfButton>(find.widgetWithText(TfButton, label));
        expect(b.onPressed, isNull, reason: label);
        expect(b.disabledReason, 'Another export or backup is running');
      }
    });

    testWidgets('a second run cannot start while one is running',
        (tester) async {
      final gate = Completer<void>();
      var builds = 0;
      final registry = ExporterRegistry([
        ExporterSpec(
          id: ExportIds.csvTasks,
          format: ExportFormat.csv,
          group: ExportIds.groupSpreadsheet,
          build: (ctx) async {
            builds++;
            await gate.future;
            throw const ExportCancelled();
          },
        ),
      ]);
      final h = await _open(
        tester,
        overrides: [
          exporterRegistryProvider.overrideWith((ref) async => registry),
        ],
      );
      final c = h.container.read(exportControllerProvider.notifier);
      unawaited(c.run(ExportIds.csvTasks, dialogTitle: 't', dueLabel: 'Due'));
      unawaited(c.run(ExportIds.csvTasks, dialogTitle: 't', dueLabel: 'Due'));
      await _settle(h);
      expect(builds, 1);
      gate.complete();
      await _settle(h);
    });
  });

  group('keyboard and semantics', () {
    testWidgets('an export is reachable and started from the keyboard',
        (tester) async {
      final gw = _Gateway();
      final h = await _open(tester, gateway: gw);
      String? focused() => FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<TfButton>()
          ?.label;
      for (var i = 0; i < 40 && focused() != 'Export Tasks'; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(focused(), 'Export Tasks');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await _settle(h);
      expect(gw.saved, hasLength(1));
    });

    testWidgets('headings, buttons and progress are announced', (tester) async {
      final handle = tester.ensureSemantics();
      final gate = Completer<void>();
      final registry = ExporterRegistry([
        ExporterSpec(
          id: ExportIds.csvTasks,
          format: ExportFormat.csv,
          group: ExportIds.groupSpreadsheet,
          build: (ctx) async {
            ctx.report(1, 4, 'tasks');
            await gate.future;
            throw const ExportCancelled();
          },
        ),
      ]);
      final h = await _open(
        tester,
        overrides: [
          exporterRegistryProvider.overrideWith((ref) async => registry),
        ],
      );
      expect(find.bySemanticsLabel('Export schedule'), findsOneWidget);
      expect(find.bySemanticsLabel('Export Tasks'), findsOneWidget);
      await _tap(h, find.text('Export Tasks'));
      await _reveal(h, find.text('Exporting: Tasks'));
      final progress = find.bySemanticsLabel(RegExp('Exporting: Tasks'));
      expect(progress, findsOneWidget);
      expect(
        tester.getSemantics(progress).flagsCollection.isLiveRegion,
        isTrue,
      );
      gate.complete();
      await _settle(h);
      handle.dispose();
    });
  });

  group('layout at 360 px wide and 2x text', () {
    for (final platform in TfPlatformKind.values) {
      for (final brightness in Brightness.values) {
        testWidgets('${platform.name} ${brightness.name}: every state fits',
            (tester) async {
          final gate = Completer<void>();
          final registry = ExporterRegistry([
            ExporterSpec(
              id: ExportIds.csvTasks,
              format: ExportFormat.csv,
              group: ExportIds.groupSpreadsheet,
              build: (ctx) async {
                ctx.report(1, 4, 'tasks');
                await gate.future;
                throw const ExportCancelled();
              },
            ),
          ]);
          final h = await _open(
            tester,
            platform: platform,
            brightness: brightness,
            size: const Size(360, 740),
            textScale: 2,
            overrides: [
              exporterRegistryProvider.overrideWith((ref) async => registry),
            ],
          );
          expect(tester.takeException(), isNull, reason: 'data');
          // Scroll through the whole page.
          final scroll = find.byType(Scrollable).first;
          for (var i = 0; i < 6; i++) {
            await tester.drag(scroll, const Offset(0, -400));
            await tester.pump();
          }
          expect(tester.takeException(), isNull, reason: 'scrolled');
          await tester.drag(scroll, const Offset(0, 4000));
          await tester.pump();

          await _tap(h, find.text('Export Tasks'));
          await _reveal(h, find.text('Exporting: Tasks'));
          expect(tester.takeException(), isNull, reason: 'running');
          gate.complete();
          await _settle(h);
          await _reveal(h, find.textContaining('Export cancelled'));
          expect(tester.takeException(), isNull, reason: 'cancelled notice');
        });

        testWidgets('${platform.name} ${brightness.name}: empty',
            (tester) async {
          final h = await _open(
            tester,
            platform: platform,
            brightness: brightness,
            size: const Size(360, 740),
            textScale: 2,
            seed: false,
          );
          await _reveal(h, find.text('Nothing to export yet'));
          expect(find.text('Nothing to export yet'), findsOneWidget);
          expect(tester.takeException(), isNull);
        });

        testWidgets('${platform.name} ${brightness.name}: error',
            (tester) async {
          final h = await pumpApp(
            tester,
            home: const ExportScreen(),
            platform: platform,
            brightness: brightness,
            size: const Size(360, 740),
            textScale: 2,
            overrides: [
              exportOverviewProvider
                  .overrideWith((ref) async => throw StateError('x')),
            ],
          );
          await _settle(h);
          await _reveal(h, find.text('Could not check your data'));
          expect(find.text('Could not check your data'), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}

/// A gateway whose save waits for the test.
final class _GateGateway extends _Gateway {
  _GateGateway(this._gate);
  final Completer<bool> _gate;

  @override
  Future<bool> saveFile({
    required String dialogTitle,
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    final ok = await _gate.future;
    if (ok) {
      saved.add((name: fileName, bytes: bytes, mime: mimeType));
    }
    return ok;
  }
}
