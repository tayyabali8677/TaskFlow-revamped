/// Export for the old app, driven through the Data and backup screen.
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tf_import/tf_import.dart';

import 'harness.dart';

void main() {
  testWidgets('explains merge vs replace, and saves a valid .taskflow', (
    tester,
  ) async {
    final h = DataHarness(tester);
    await h.start();
    await h.seedTask('Alpha');

    await h.tap(find.text('Export compressed (.gz)'));
    await h.settleUntil(find.textContaining('Saved 1 tasks'));
    expect(find.textContaining('choose Merge, never Replace'), findsOneWidget);
    h.gateway.saved.clear();

    await h.tap(find.text('Export for the old app').last);
    await h.settleUntil(find.textContaining('Saved 1 tasks'));

    expect(h.gateway.saved, hasLength(1));
    final saved = h.gateway.saved.single;
    expect(saved.name, startsWith('taskflow-from-flutter-'));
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
    await h.settleUntil(find.textContaining('Saved 0 tasks'));
    expect(h.gateway.saved.single.name, endsWith('.taskflow.gz'));
  });

  testWidgets('cancelling the dialog is quiet; a failing disk is reported', (
    tester,
  ) async {
    final h = DataHarness(tester);
    await h.start();
    h.gateway.saveSucceeds = false;
    await h.tap(find.text('Export compressed (.gz)'));
    await h.settle();
    expect(find.textContaining('Saved'), findsNothing);
    expect(find.textContaining('could not be saved'), findsNothing);

    h.gateway.saveSucceeds = true;
    h.gateway.saveThrows = true;
    await h.tap(find.text('Export compressed (.gz)'));
    await h.settleUntil(find.textContaining('export could not be saved'));
    expect(h.gateway.saved, isEmpty);
  });
}
