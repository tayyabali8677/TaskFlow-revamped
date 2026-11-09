/// The print outputs on the Export screen (P7-T39): task PDF, weekly print
/// planner, dashboard export and standup text, through the same one flow as
/// the other exports: progress and Cancel, one save, nothing written on a
/// cancel, plus the copy action of the standup, the honest note about the
/// PDF font, and the layout at phone size on both platform kinds.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/export_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/settings/data_backup/file_gateway.dart';
import 'package:taskflow/src/features/settings/export/export_screen.dart';
import 'package:taskflow/src/features/settings/export/print_labels.dart';
import 'package:taskflow/src/l10n/l10n.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../support/pump_app.dart';

final class SavedGateway implements FileGateway {
  final List<({String name, Uint8List bytes, String mime})> saved = [];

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
    saved.add((name: fileName, bytes: bytes, mime: mimeType));
    return true;
  }
}

Future<AppHarness> open(
  WidgetTester t, {
  SavedGateway? gateway,
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
  double textScale = 1,
  List<String> titles = const ['Plain task'],
  List<Override> overrides = const [],
}) async {
  final h = await pumpApp(
    t,
    home: const ExportScreen(),
    platform: platform,
    size: size,
    textScale: textScale,
    seed: (s) async {
      final project = await s.project('Home');
      for (final title in titles) {
        await s.task(title, project: project, dueInDays: 0);
      }
    },
    overrides: [
      fileGatewayProvider.overrideWithValue(gateway ?? SavedGateway()),
      ...overrides,
    ],
  );
  await settle(h);
  return h;
}

Future<void> settle(AppHarness h) async {
  for (var i = 0; i < 8; i++) {
    await h.tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await h.tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> reveal(AppHarness h, Finder finder) async {
  // The export page's own list (the first Scrollable on screen is the
  // sidebar's).
  final scroll = find
      .descendant(
        of: find.byType(ExportScreen),
        matching: find.byType(Scrollable),
      )
      .first;
  // The page is a lazy list: look downwards, then back up.
  for (var i = 0; i < 80 && finder.evaluate().isEmpty; i++) {
    await h.tester.drag(scroll, Offset(0, i < 40 ? -300 : 300));
    await h.tester.pump();
  }
  expect(finder, findsWidgets, reason: 'never built');
  await h.tester.ensureVisible(finder.first);
  await h.tester.pump();
}

Finder rowButton(String id, String label) => find.descendant(
      of: find.byKey(ValueKey('export-$id')),
      matching: find.widgetWithText(TfButton, label),
    );

Future<void> tapRow(AppHarness h, String id, String label) async {
  final f = rowButton(id, label);
  await reveal(h, f);
  await h.tester.tap(f.first);
  await settle(h);
}

void main() {
  group('the print section', () {
    testWidgets('lists the four outputs, their buttons and the font note',
        (t) async {
      final h = await open(t);
      await reveal(h, find.text('Print and share'));
      expect(find.text('Print and share'), findsOneWidget);
      for (final title in [
        'Task list (PDF)',
        'Weekly print planner (PDF)',
        'Dashboard (PDF)',
        'Standup (text)',
      ]) {
        await reveal(h, find.text(title));
        expect(find.text(title), findsOneWidget, reason: title);
      }
      await reveal(h, find.byKey(const ValueKey('print-font-note')));
      expect(
        find.textContaining('draw Latin, Arabic and Urdu text'),
        findsOneWidget,
      );
      expect(find.text('Save PDF'), findsNWidgets(3));
      expect(find.text('Save text file'), findsOneWidget);
      expect(find.text('Copy text'), findsOneWidget);
    });
  });

  group('saving', () {
    testWidgets('the task PDF is built and saved once, as a PDF', (t) async {
      final gateway = SavedGateway();
      final h = await open(t, gateway: gateway);
      await tapRow(h, PrintExportIds.taskPdf, 'Save PDF');
      expect(gateway.saved, hasLength(1));
      final file = gateway.saved.single;
      expect(file.name, 'taskflow-tasks-2026-11-01.pdf');
      expect(file.mime, 'application/pdf');
      expect(latin1.decode(file.bytes.sublist(0, 5)), '%PDF-');
      await reveal(h, find.byKey(const ValueKey('export-notice')));
      expect(find.textContaining('Saved taskflow-tasks-2026-11-01.pdf'),
          findsOneWidget);
    });

    testWidgets('the weekly planner, dashboard and standup save too',
        (t) async {
      final gateway = SavedGateway();
      final h = await open(t, gateway: gateway);
      await tapRow(h, PrintExportIds.weekPdf, 'Save PDF');
      await tapRow(h, PrintExportIds.dashboardPdf, 'Save PDF');
      await tapRow(h, PrintExportIds.standupText, 'Save text file');
      expect(gateway.saved.map((f) => f.name), [
        'taskflow-week-2026-11-01.pdf',
        'taskflow-dashboard-2026-11-01.pdf',
        'taskflow-standup-2026-11-01.txt',
      ]);
      expect(gateway.saved.last.mime, 'text/plain');
      expect(utf8.decode(gateway.saved.last.bytes),
          contains('Standup 2026-11-01'));
      expect(utf8.decode(gateway.saved.last.bytes), contains('Blockers'));
    });

    testWidgets('a cancel while building writes nothing', (t) async {
      final gate = Completer<void>();
      final gateway = SavedGateway();
      final h = await open(
        t,
        gateway: gateway,
        overrides: [
          exporterRegistryProvider.overrideWith(
            (ref) async => ExporterRegistry([
              ExporterSpec(
                id: PrintExportIds.taskPdf,
                format: ExportFormat.pdf,
                group: PrintExportIds.groupPrint,
                build: (ctx) async {
                  ctx.report(1, 3, 'build');
                  await gate.future;
                  ctx.cancellation.throwIfCancelled();
                  return ExportArtifact(
                    fileName: 'x.pdf',
                    mimeType: 'application/pdf',
                    bytes: Uint8List(1),
                    recordCount: 1,
                  );
                },
              ),
            ]),
          ),
        ],
      );
      await tapRow(h, PrintExportIds.taskPdf, 'Save PDF');
      await reveal(h, find.byKey(const ValueKey('export-progress')));
      expect(find.text('Cancel export'), findsOneWidget);
      await t.tap(find.text('Cancel export'));
      await t.pump();
      gate.complete();
      await settle(h);
      expect(gateway.saved, isEmpty);
      await reveal(h, find.byKey(const ValueKey('export-notice')));
      expect(
          find.text('Export cancelled. No file was written.'), findsOneWidget);
    });
  });

  group('the standup', () {
    testWidgets('Copy text puts it on the clipboard and saves no file',
        (t) async {
      final copied = <String>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(() => t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      final gateway = SavedGateway();
      final h = await open(t, gateway: gateway);
      await tapRow(h, PrintExportIds.standupText, 'Copy text');
      expect(gateway.saved, isEmpty);
      expect(copied.single, startsWith('Standup 2026-11-01'));
      await reveal(h, find.byKey(const ValueKey('export-notice')));
      expect(find.text('Copied the standup to the clipboard.'), findsOneWidget);
    });
  });

  group('characters', () {
    testWidgets(
        'a PDF with Arabic and Chinese titles draws the Arabic (Naskh is '
        'embedded) and says the Chinese could not be drawn', (t) async {
      final gateway = SavedGateway();
      final h = await open(
        t,
        gateway: gateway,
        titles: const ['اكتب التقرير', '写周报', 'Plain'],
      );
      await tapRow(h, PrintExportIds.taskPdf, 'Save PDF');
      expect(gateway.saved, hasLength(1));
      await reveal(h, find.byKey(const ValueKey('export-notice')));
      // Only the notice after saving: the standing note also names Arabic.
      expect(
          find.textContaining('Saved with a limit: Chinese'), findsOneWidget);
      expect(find.textContaining('show as ? in the PDF'), findsOneWidget);
    });

    testWidgets('the standup file keeps every script and warns of nothing',
        (t) async {
      final gateway = SavedGateway();
      final h = await open(t, gateway: gateway, titles: const ['写周报']);
      await tapRow(h, PrintExportIds.standupText, 'Save text file');
      expect(utf8.decode(gateway.saved.single.bytes), contains('写周报'));
      await reveal(h, find.byKey(const ValueKey('export-notice')));
      expect(find.textContaining('could not be drawn'), findsNothing);
    });
  });

  group('words', () {
    testWidgets('the labels cover every print word, weekday and enum',
        (t) async {
      late PrintLabels labels;
      await pumpApp(
        t,
        home: Builder(builder: (context) {
          labels = buildPrintLabels(context.l10n, 'en');
          return const SizedBox();
        }),
      );
      expect(
          labels.weekdays, ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']);
      expect(labels.priorities.keys, Priority.values.map((p) => p.dbValue));
      expect(labels.statuses.keys, TaskStatus.values.map((s) => s.dbValue));
      expect(labels.priorities.values.every((v) => v.isNotEmpty), isTrue);
      expect(labels.statuses.values.every((v) => v.isNotEmpty), isTrue);
      expect(labels.tasksTitle, isNotEmpty);
      expect(labels.doneMark, 'x');
    });
  });

  group('keyboard', () {
    testWidgets('Enter on a focused print button runs it', (t) async {
      final gateway = SavedGateway();
      final h = await open(t, gateway: gateway);
      final f = rowButton(PrintExportIds.dashboardPdf, 'Save PDF');
      await reveal(h, f);
      t.state<TfButtonState>(f.first).focusNode.requestFocus();
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(h);
      expect(gateway.saved.single.name, 'taskflow-dashboard-2026-11-01.pdf');
    });
  });

  group('phone size and large text', () {
    for (final platform in TfPlatformKind.values) {
      testWidgets('360 px at 2x text on ${platform.name}: the section fits',
          (t) async {
        final h = await open(
          t,
          platform: platform,
          size: const Size(360, 740),
          textScale: 2,
        );
        await reveal(h, find.text('Print and share'));
        for (final title in [
          'Weekly print planner (PDF)',
          'Standup (text)',
        ]) {
          await reveal(h, find.text(title));
        }
        await reveal(h, find.text('Copy text'));
        expect(t.takeException(), isNull);
      });
    }
  });
}
