/// Version history (S-54): the line diff, the panel's list and preview, a
/// reversible restore (restoring twice returns the original), delete with a
/// guarded Undo, texts that lost a concurrent edit offered for keeping, the
/// loading, empty and error states, keyboard and the layout at 360 px and 2x
/// text on both platforms.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/notes_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/notes/editor/note_editor_providers.dart';
import 'package:taskflow/src/features/notes/versions/text_diff.dart';
import 'package:taskflow/src/features/notes/versions/version_history_panel.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

NoteRepository _notes(AppHarness h) => h.container.read(noteRepositoryProvider);
NoteVersionRepository _versions(AppHarness h) =>
    h.container.read(noteVersionRepositoryProvider);

String _text(NoteRow? n) => NoteDocument.parse(n!.body).plainText;

class _Subject extends StatefulWidget {
  const _Subject();

  @override
  State<_Subject> createState() => _SubjectState();
}

/// Reads the first note's id from the database through the app's own provider.
class _SubjectState extends State<_Subject> {
  String? _id;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_id != null) return;
    final container = ProviderScope.containerOf(context);
    container.read(noteRepositoryProvider).list().then((all) {
      if (mounted) setState(() => _id = all.first.id);
    });
  }

  @override
  Widget build(BuildContext context) => _id == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.all(8),
          child: VersionHistoryPanel(noteId: _id!),
        );
}

/// Seeds a note "Plan" with versions: v1 "alpha", v2 "alpha\nbeta"
/// (manual), and the note itself now saying "alpha\nbeta\ngamma".
Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
  double textScale = 1,
  bool seed = true,
}) async {
  final h = await pumpApp(
    tester,
    home: const _Subject(),
    platform: platform,
    size: size,
    textScale: textScale,
    seed: (s) async {
      final notes = s.container.read(noteRepositoryProvider);
      final versions = s.container.read(noteVersionRepositoryProvider);
      final n = await notes.create(
        title: 'Plan',
        body: deltaFromPlainText('alpha'),
      );
      if (!seed) return;
      await versions.snapshot(n.id, reason: VersionReason.autosave);
      await notes.saveBody(n.id, deltaFromPlainText('alpha\nbeta'));
      await versions.snapshot(n.id, reason: VersionReason.manual);
      await notes.saveBody(n.id, deltaFromPlainText('alpha\nbeta\ngamma'));
    },
  );
  for (var i = 0; i < 5; i++) {
    await h.settle();
    await tester.pumpAndSettle();
  }
  return h;
}

void main() {
  group('line diff', () {
    test('identical texts have no changes', () {
      expect(hasChanges(diffLines('a\nb', 'a\nb')), isFalse);
    });

    test('additions, removals and unchanged lines in order', () {
      expect(diffLines('a\nb\nc', 'a\nx\nc\nd').map((l) => l.toString()), [
        ' a',
        '-b',
        '+x',
        ' c',
        '+d',
      ]);
    });

    test('from nothing and to nothing', () {
      expect(diffLines('', 'a\nb').map((l) => l.kind), [
        DiffKind.added,
        DiffKind.added,
      ]);
      expect(diffLines('a', '').map((l) => l.kind), [DiffKind.removed]);
      expect(diffLines('', ''), isEmpty);
    });

    test('moved and repeated lines still produce a minimal edit script', () {
      final lines = diffLines('a\nb\na\nb', 'b\na\nb\na');
      expect(lines.where((l) => l.kind != DiffKind.same), hasLength(2));
    });

    test('applying the diff to the first text gives the second', () {
      const from = 'one\ntwo\nthree\nfour\nfive';
      const to = 'one\n2\nthree\nfive\nsix';
      final rebuilt = diffLines(
        from,
        to,
      ).where((l) => l.kind != DiffKind.removed).map((l) => l.text).join('\n');
      expect(rebuilt, to);
    });

    test('a huge middle is reported coarsely instead of freezing', () {
      final a = List.generate(3000, (i) => 'a$i').join('\n');
      final b = List.generate(3000, (i) => 'b$i').join('\n');
      final out = diffLines(a, b);
      expect(out.where((l) => l.kind == DiffKind.removed), hasLength(3000));
      expect(out.where((l) => l.kind == DiffKind.added), hasLength(3000));
    });
  });

  group('the panel', () {
    testWidgets('lists versions with their reasons and previews the newest', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Saved while writing'), findsWidgets);
      expect(find.text('Saved by you'), findsWidgets);
      expect(find.byKey(const ValueKey('version-diff')), findsOneWidget);
      // The newest version is "alpha, beta"; the note now also has "gamma".
      expect(find.text('gamma'), findsWidgets);
      await _unmount(tester);
    });

    testWidgets('comparing with another version shows that difference', (
      tester,
    ) async {
      await _open(tester);
      await tester.tap(find.text('The current note').first);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('9:00').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Against another version the lines differ (or, for the same text,
      // say so): either way the comparison is shown, not the current note.
      expect(
        find.byKey(const ValueKey('version-diff')).evaluate().isNotEmpty ||
            find.byKey(const ValueKey('version-same')).evaluate().isNotEmpty,
        isTrue,
      );
      expect(find.text('The current note'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('no versions yet explains what makes one', (tester) async {
      await _open(tester, seed: false);
      expect(find.byKey(const ValueKey('versions-empty')), findsOneWidget);
      expect(find.text('No saved versions yet'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('loading shows a skeleton', (tester) async {
      final never = Completer<List<NoteVersionRow>>();
      await pumpApp(
        tester,
        home: const _Subject(),
        overrides: [
          noteVersionsProvider.overrideWith(
            (ref, id) => Stream<List<NoteVersionRow>>.fromFuture(never.future),
          ),
        ],
        seed: (s) async {
          await s.container.read(noteRepositoryProvider).create(title: 'X');
        },
      );
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byKey(const ValueKey('versions-loading')), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('an error offers a retry and no exception text', (
      tester,
    ) async {
      var attempts = 0;
      await pumpApp(
        tester,
        home: const _Subject(),
        overrides: [
          noteVersionsProvider.overrideWith((ref, id) {
            attempts++;
            return Stream<List<NoteVersionRow>>.error(StateError('db is gone'));
          }),
        ],
        seed: (s) async {
          await s.container.read(noteRepositoryProvider).create(title: 'X');
        },
      );
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('Versions could not be loaded'), findsOneWidget);
      expect(find.textContaining('db is gone'), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(attempts, greaterThan(1));
      await _unmount(tester);
    });
  });

  group('restore', () {
    testWidgets(
        'restoring keeps what was there as a version, and restoring'
        ' that returns the original', (tester) async {
      final h = await _open(tester);
      final id = (await h.write(() => _notes(h).list())).first.id;
      // Select the oldest ("alpha") and restore it.
      await tester.tap(find.text('Saved while writing').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore').first);
      await tester.pumpAndSettle();
      expect(find.text('Restore this version?'), findsOneWidget);
      await tester.tap(find.text('Restore version'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(_text(await h.write(() => _notes(h).find(id))), 'alpha');
      final rows = await h.write(() => _versions(h).list(id));
      final pre = rows.firstWhere((r) => r.reason == 'pre_restore');
      expect(NoteDocument.parse(pre.body).plainText, 'alpha\nbeta\ngamma');
      expectToast('Version restored. The previous text is in the history.');

      // Restoring the pre-restore version puts the original text back.
      await h.write(() => _versions(h).restore(pre.id));
      expect(
        _text(await h.write(() => _notes(h).find(id))),
        'alpha\nbeta\ngamma',
      );
      await _unmount(tester);
    });

    testWidgets('cancelling the confirmation changes nothing', (tester) async {
      final h = await _open(tester);
      final id = (await h.write(() => _notes(h).list())).first.id;
      await tester.tap(find.text('Restore').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(
        _text(await h.write(() => _notes(h).find(id))),
        'alpha\nbeta\ngamma',
      );
      await _unmount(tester);
    });
  });

  group('delete and conflicts', () {
    testWidgets('deleting a version can be undone', (tester) async {
      final h = await _open(tester);
      final id = (await h.write(() => _notes(h).list())).first.id;
      expect(await h.write(() => _versions(h).list(id)), hasLength(2));
      await tester.tap(find.text('Delete version').first);
      await tester.pumpAndSettle();
      await h.settle();
      expect(await h.write(() => _versions(h).list(id)), hasLength(1));
      expectToast('Version deleted.', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(await h.write(() => _versions(h).list(id)), hasLength(2));
      await _unmount(tester);
    });

    testWidgets('a text that lost an edit is offered and can be kept', (
      tester,
    ) async {
      final h = await _open(tester);
      final id = (await h.write(() => _notes(h).list())).first.id;
      await h.write(
        () => h.db.customStatement(
          'INSERT INTO sync_conflict (id, entity_table, row_id, column_name, '
          'lost_value, lost_hlc, kept_hlc, created_at, resolved) '
          "VALUES ('c1', 'notes', ?, 'body', ?, ?, ?, 5, 0)",
          [
            id,
            jsonEncode(deltaFromPlainText('theirs')),
            '0000000000001-0000-00000000',
            '0000000000002-0000-00000000',
          ],
        ),
      );
      // The panel re-reads conflicts when the versions change.
      await h.write(
        () => _versions(h).snapshot(id, reason: VersionReason.manual),
      );
      await h.settle();
      expect(find.text('From another device, not kept yet'), findsWidgets);
      await tester.tap(find.text('Keep as a version').first);
      await tester.pumpAndSettle();
      await h.settle();
      final rows = await h.write(() => _versions(h).list(id));
      expect(rows.map((r) => r.reason), contains('conflict_loser'));
      expect(find.text('From another device'), findsWidgets);
      await _unmount(tester);
    });
  });

  group('keyboard', () {
    testWidgets('a version row opens its preview with Enter', (tester) async {
      await _open(tester);
      for (var i = 0; i < 12; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('version-preview')), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('layout', () {
    for (final platform in TfPlatformKind.values) {
      testWidgets(
        '360 px wide at 2x text, ${platform.name}: list then preview',
        (tester) async {
          await _open(
            tester,
            platform: platform,
            size: const Size(360, 740),
            textScale: 2,
          );
          expect(find.byKey(const ValueKey('versions-list')), findsOneWidget);
          expect(find.byKey(const ValueKey('version-preview')), findsNothing);
          await tester.tap(find.text('Saved by you').first);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byKey(const ValueKey('version-preview')), findsOneWidget);
          await tester.tap(find.text('Back to the list'));
          await tester.pumpAndSettle();
          expect(find.byKey(const ValueKey('versions-list')), findsOneWidget);
          expect(tester.takeException(), isNull);
          await _unmount(tester);
        },
      );
    }
  });
}
