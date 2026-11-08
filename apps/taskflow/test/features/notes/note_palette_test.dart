/// Notes in the command palette (P5-T12, app side): the note source, the
/// phase 5 commands and the route a note result opens.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/l10n/gen/app_localizations_en.dart';
import 'package:taskflow/src/di/notes_providers.dart';
import 'package:taskflow/src/features/search/palette_commands.dart';
import 'package:taskflow/src/features/search/search_registry.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/pump_app.dart';

void main() {
  final l10n = AppLocalizationsEn();

  testWidgets('notes are searched by title and text and rank by relevance',
      (tester) async {
    final h = await pumpApp(tester, home: const SizedBox());
    final notes = h.container.read(noteRepositoryProvider);
    final source = NoteSearchSource(
      h.container.read(noteSearchRepositoryProvider),
      l10n,
    );
    await h.write(() async {
      await notes.create(
        title: 'Budget plan',
        body: deltaFromPlainText('Spend less on coffee'),
      );
      await notes.create(
        title: 'Groceries',
        body: deltaFromPlainText('Milk, eggs, a budget for the week'),
      );
      await notes.create(title: '', body: deltaFromPlainText('budget draft'));
      await notes.create(title: 'Other', body: deltaFromPlainText('unrelated'));
    });

    final hits = await h.write(() => source.search('budget'));
    expect(hits, hasLength(3));
    expect(hits.every((r) => r.kind == SearchKind.note), isTrue);
    // A title match outranks a text match.
    expect(hits.first.title, 'Budget plan');
    expect(hits.map((r) => r.title), contains('Untitled note'));
    expect(hits.last.score, lessThanOrEqualTo(hits.first.score));
    expect(await h.write(() => source.search('   ')), isEmpty);
    expect(await h.write(() => source.search('zzzz')), isEmpty);
  });

  testWidgets('a deleted note is not offered', (tester) async {
    final h = await pumpApp(tester, home: const SizedBox());
    final notes = h.container.read(noteRepositoryProvider);
    final source = NoteSearchSource(
      h.container.read(noteSearchRepositoryProvider),
      l10n,
    );
    final n = await h.write(
      () => notes.create(title: 'Gone soon', body: deltaFromPlainText('x')),
    );
    expect(await h.write(() => source.search('gone')), hasLength(1));
    await h.write(() => notes.delete(n.id));
    expect(await h.write(() => source.search('gone')), isEmpty);
  });

  test('the note source is registered and the phase 5 commands exist', () {
    final built = [
      for (final build in defaultSearchSourceBuilders) build,
    ];
    expect(built, isNotEmpty);
    final commands = phase5PaletteCommands(l10n);
    expect(
      commands.map((c) => c.id),
      [
        PaletteCommandIds.goNotes,
        PaletteCommandIds.goReading,
        PaletteCommandIds.goTemplates,
      ],
    );
    expect(
      defaultPaletteCommandBuilders.contains(phase5PaletteCommands),
      isTrue,
    );
    expect(commands.map((c) => c.title),
        ['Go to Notes', 'Open the reading list', 'Open templates']);
  });
}
