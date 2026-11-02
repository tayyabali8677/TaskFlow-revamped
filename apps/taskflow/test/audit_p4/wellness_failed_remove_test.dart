/// Audit P4: a removal that fails must not wipe what the person is typing.
///
/// The mood entry reset its note field after "Remove entry" whether or not the
/// write succeeded, so an unsaved edit was lost together with a toast that
/// said the removal failed.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/features/wellness/mood_entry.dart';
import 'package:tf_data/tf_data.dart';

import '../support/overlay_helpers.dart';
import '../support/pump_app.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

void main() {
  testWidgets('a failed removal keeps the typed note and the stored mood',
      (tester) async {
    late MoodLogRow stored;
    final h = await pumpApp(
      tester,
      home: Scaffold(
        body: SingleChildScrollView(
          child: Builder(
            builder: (_) => MoodEntry(date: testToday, row: stored),
          ),
        ),
      ),
      seed: (s) async {
        stored = await s.container
            .read(moodRepositoryProvider)
            .log(testToday, 3, note: 'old note');
      },
    );
    await h.settle();

    final note = find.descendant(
      of: find.byType(MoodEntry),
      matching: find.byType(EditableText),
    );
    await tester.enterText(note.first, 'typed but not saved');
    await tester.pump();

    // Removal is a soft delete: an UPDATE of the row. Make it fail.
    await tester.runAsync(
      () => h.db.customStatement(
        'CREATE TRIGGER boom BEFORE UPDATE ON mood_logs '
        "BEGIN SELECT RAISE(ABORT, 'boom'); END",
      ),
    );
    final remove = find.text('Remove entry');
    await tester.ensureVisible(remove);
    await tester.pumpAndSettle();
    await tester.tap(remove);
    await tester.pumpAndSettle();
    await h.settle();

    expectToast('That change could not be saved. It was put back.');
    final field = tester.widget<EditableText>(note.first);
    expect(field.controller.text, 'typed but not saved');
    final row = await h.write(
      () => h.container.read(moodRepositoryProvider).onDate(testToday),
    );
    expect(row?.note, 'old note');
    await _unmount(tester);
  });
}
