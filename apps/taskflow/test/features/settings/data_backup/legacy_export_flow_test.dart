/// Export for the old app, driven through the Data and backup screen.
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/settings/data_backup/legacy_export_controller.dart';
import 'package:tf_import/tf_import.dart';

import 'harness.dart';

const _confirm = 'Export, I will choose Merge';

void main() {
  testWidgets('explains merge vs replace, and saves a valid .taskflow', (
    tester,
  ) async {
    final h = DataHarness(tester);
    await h.start();
    await h.seedTask('Alpha');

    await h.tap(find.text('Export compressed (.gz)'));
    await h.tapInDialog(_confirm);
    await h.settleUntil(find.textContaining('Saved 1 tasks'));
    expect(find.textContaining('choose Merge, never Replace'), findsOneWidget);
    h.gateway.saved.clear();

    await h.tap(find.text('Export for the old app').last);
    await h.tapInDialog(_confirm);
    await h.settleUntil(find.textContaining('Saved 1 tasks'));

    expect(h.gateway.saved, hasLength(1));
    final saved = h.gateway.saved.single;
    expect(saved.name, startsWith('taskflow-from-flutter-MERGE-ONLY-'));
    expect(saved.name, contains('MERGE-ONLY'));
    expect(saved.name, endsWith('.taskflow'));
    final data = jsonDecode(utf8.decode(saved.bytes)) as Map<String, Object?>;
    expect(validateLegacyExport(data), isEmpty);
    expect(data.containsKey('settings'), isFalse);
    final tasks = (data['tasks']! as List).cast<Map<String, Object?>>();
    expect(tasks.single['name'], 'Alpha');
  });

  testWidgets('the compressed variant is a .taskflow.gz', (tester) async {
    final h = DataHarness(tester);
    await h.start();
    await h.tap(find.text('Export compressed (.gz)'));
    await h.tapInDialog(_confirm);
    await h.settleUntil(find.textContaining('Saved 0 tasks'));
    expect(h.gateway.saved.single.name, contains('MERGE-ONLY'));
    expect(h.gateway.saved.single.name, endsWith('.taskflow.gz'));
  });

  testWidgets('cancelling the dialog is quiet; a failing disk is reported', (
    tester,
  ) async {
    final h = DataHarness(tester);
    await h.start();
    h.gateway.saveSucceeds = false;
    await h.tap(find.text('Export compressed (.gz)'));
    await h.tapInDialog(_confirm);
    await h.settle();
    expect(find.textContaining('Saved'), findsNothing);
    expect(find.textContaining('could not be saved'), findsNothing);

    h.gateway.saveSucceeds = true;
    h.gateway.saveThrows = true;
    await h.tap(find.text('Export compressed (.gz)'));
    await h.tapInDialog(_confirm);
    await h.settleUntil(find.textContaining('export could not be saved'));
    expect(h.gateway.saved, isEmpty);
  });

  testWidgets(
      'the confirm step says Merge, never Replace; Cancel writes '
      'nothing', (tester) async {
    final h = DataHarness(tester);
    await h.start();
    await h.seedTask('Alpha');

    await h.tap(find.text('Export for the old app').last);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
        find.textContaining('In the old app choose Merge, never Replace. '
            'Replace deletes everything the old app has that this file does '
            'not contain'),
        findsOneWidget);
    expect(find.textContaining('MERGE-ONLY'), findsOneWidget);
    expect(find.textContaining('have not exported'), findsOneWidget);

    // Nothing has been built or saved yet, and the deliberate button is not
    // the focused one.
    expect(h.gateway.saved, isEmpty);
    final confirmButton = find.descendant(
        of: find.byType(AlertDialog), matching: find.text(_confirm));
    expect(confirmButton, findsOneWidget);
    expect(
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<AlertDialog>(),
        isNull,
        reason: 'no dialog button starts focused');

    await h.tapInDialog('Cancel');
    expect(find.byType(AlertDialog), findsNothing);
    await h.settle();
    expect(h.gateway.saved, isEmpty);
    expect(find.textContaining('Saved'), findsNothing);
    expect(
        await tester
            .runAsync(() => h.container.read(lastLegacyExportProvider.future)),
        isNull);
  });

  testWidgets('the last export date is remembered and shown next time', (
    tester,
  ) async {
    final h = DataHarness(tester);
    await h.start();
    await h.tap(find.text('Export compressed (.gz)'));
    await h.tapInDialog(_confirm);
    await h.settleUntil(find.textContaining('Saved 0 tasks'));

    await h.tap(find.text('Export compressed (.gz)'));
    expect(find.textContaining('Last export for the old app: Nov 1, 2026'),
        findsOneWidget);
    await h.tapInDialog('Cancel');
  });
}
