/// Adversarial audit of the note editor: text another device wrote while the
/// person typed, switching notes while one is still loading, and bodies the
/// rich text surface must open without crashing or rewriting.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as q;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/di/notes_providers.dart';
import 'package:taskflow/src/features/notes/editor/note_editor_providers.dart';
import 'package:taskflow/src/features/notes/editor/note_link_policy.dart';
import 'package:taskflow/src/features/notes/editor/note_editor_view.dart';
import 'package:taskflow/src/features/notes/editor/quill_note_editor.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../features/notes/support/editor_fakes.dart';
import '../support/pump_app.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

NoteRepository _notes(AppHarness h) => h.container.read(noteRepositoryProvider);

/// A store whose load of a chosen note waits for the test.
class _GatedStore implements NoteEditorStore {
  _GatedStore(this.inner);
  final NoteEditorStore inner;
  final Map<String, Completer<void>> gates = {};

  @override
  Future<NoteRow?> load(String id) async {
    await gates[id]?.future;
    return inner.load(id);
  }

  @override
  Future<void> save(
    String id, {
    required String title,
    required String body,
    VersionReason reason = VersionReason.autosave,
    String? baseBody,
  }) =>
      inner.save(id,
          title: title, body: body, reason: reason, baseBody: baseBody);
}

/// Shows the editor for whatever [id] holds.
class _Host extends StatelessWidget {
  const _Host(this.id);
  final ValueNotifier<String?> id;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String?>(
        valueListenable: id,
        builder: (context, value, _) =>
            value == null ? const SizedBox() : NoteEditorView(noteId: value),
      );
}

void main() {
  group('a stored change the person never saw', () {
    testWidgets(
        'text that arrived while typing is kept in the history when the '
        'autosave replaces it', (tester) async {
      PlainTestEditorController? made;
      final id = ValueNotifier<String?>(null);
      final h = await pumpApp(
        tester,
        home: _Host(id),
        overrides: [
          noteEditorControllerFactoryProvider.overrideWithValue(
            () => made = PlainTestEditorController(),
          ),
        ],
        seed: (s) async {
          final repo = s.container.read(noteRepositoryProvider);
          final n = await repo.create(
              title: 'Plan', body: deltaFromPlainText('shared start'));
          // Some history already exists (the first save of any note takes a
          // version), as it does for every note that was ever edited.
          await repo.saveBody(n.id, deltaFromPlainText('shared start.'));
        },
      );
      final noteId = (await h.write(() => _notes(h).list())).single.id;
      id.value = noteId;
      await h.settle();
      await tester.pump();

      made!.type('shared start, and what I typed');
      await tester.pump();
      // Another device's edit is applied by the sync store: the row changes,
      // no version is written, the clock moves on.
      await h.write(() async {
        final stamp =
            h.container.read(syncContextProvider).requireValue.stamp();
        await h.db.withCaptureSuspended(
          () => h.db.customStatement(
            'UPDATE notes SET body = ?, hlc = ?, updated_at = ?, '
            'last_device_id = ? WHERE id = ?',
            [
              deltaFromPlainText('written on the phone'),
              stamp.hlcSql,
              stamp.updatedAt,
              stamp.deviceSql,
              noteId,
            ],
          ),
        );
      });
      await tester.pump(noteAutosaveDelay + const Duration(milliseconds: 100));
      await h.settle();

      final stored = (await h.write(() => _notes(h).find(noteId)))!;
      expect(NoteDocument.parse(stored.body).plainText,
          'shared start, and what I typed',
          reason: 'typed text wins');
      final versions = await h.write(
        () => h.container.read(noteVersionRepositoryProvider).list(noteId),
      );
      expect(
        versions.map((v) => NoteDocument.parse(v.body).plainText),
        contains('written on the phone'),
        reason: 'the other device\'s text must stay restorable',
      );
      await _unmount(tester);
    });
  });

  group('text left in the editor after a failed save', () {
    testWidgets(
        'the editor closing makes one more attempt instead of '
        'dropping it', (tester) async {
      PlainTestEditorController? made;
      FlakyStore? flaky;
      final id = ValueNotifier<String?>(null);
      final h = await pumpApp(
        tester,
        home: _Host(id),
        overrides: [
          noteEditorStoreProvider.overrideWith(
            (ref) => flaky = FlakyStore(
              RepositoryNoteEditorStore(ref.watch(noteRepositoryProvider)),
            ),
          ),
          noteEditorControllerFactoryProvider.overrideWithValue(
            () => made = PlainTestEditorController(),
          ),
        ],
        seed: (s) async {
          await s.container
              .read(noteRepositoryProvider)
              .create(title: 'Plan', body: deltaFromPlainText('start'));
        },
      );
      final noteId = (await h.write(() => _notes(h).list())).single.id;
      id.value = noteId;
      await h.settle();
      await tester.pump();

      flaky!.failOn.add(1); // a busy database, once
      made!.type('start and what I typed');
      await tester.pump(noteAutosaveDelay + const Duration(milliseconds: 100));
      await h.settle();
      expect(find.byKey(const ValueKey('editor-save-failed')), findsOneWidget);

      // The person clicks another note: this editor goes away.
      id.value = null;
      await tester.pump();
      await h.settle();

      final stored = (await h.write(() => _notes(h).find(noteId)))!;
      expect(
          NoteDocument.parse(stored.body).plainText, 'start and what I typed');
      await _unmount(tester);
    });
  });

  group('deleting from the editor', () {
    testWidgets('text typed a moment ago comes back with Undo', (tester) async {
      PlainTestEditorController? made;
      final id = ValueNotifier<String?>(null);
      final h = await pumpApp(
        tester,
        home: _Host(id),
        overrides: [
          noteEditorControllerFactoryProvider.overrideWithValue(
            () => made = PlainTestEditorController(),
          ),
        ],
        seed: (s) async {
          await s.container
              .read(noteRepositoryProvider)
              .create(title: 'Plan', body: deltaFromPlainText('start'));
        },
      );
      final noteId = (await h.write(() => _notes(h).list())).single.id;
      id.value = noteId;
      await h.settle();
      await tester.pump();

      made!.type('start and a paragraph I just wrote');
      await tester.pump(const Duration(milliseconds: 10));
      await tester.tap(find.bySemanticsLabel('Note actions').first);
      await tester.pump(const Duration(milliseconds: 10));
      await tester.tap(find.text('Delete'));
      await h.settle();
      await tester.tap(find.text('Delete note'));
      await h.settle();
      expect(await h.write(() => _notes(h).find(noteId)), isNull);
      await tester.tap(find.text('Undo'));
      await h.settle();

      final back = (await h.write(() => _notes(h).find(noteId)))!;
      expect(NoteDocument.parse(back.body).plainText,
          'start and a paragraph I just wrote');
      await _unmount(tester);
    });
  });

  group('switching notes', () {
    testWidgets('two switches while the first is still loading end on the last',
        (tester) async {
      PlainTestEditorController? made;
      _GatedStore? store;
      final id = ValueNotifier<String?>(null);
      final h = await pumpApp(
        tester,
        home: _Host(id),
        overrides: [
          noteEditorStoreProvider.overrideWith(
            (ref) => store = _GatedStore(
              RepositoryNoteEditorStore(ref.watch(noteRepositoryProvider)),
            ),
          ),
          noteEditorControllerFactoryProvider.overrideWithValue(
            () => made = PlainTestEditorController(),
          ),
        ],
        seed: (s) async {
          final repo = s.container.read(noteRepositoryProvider);
          await repo.create(title: 'A', body: deltaFromPlainText('text a'));
          await repo.create(title: 'B', body: deltaFromPlainText('text b'));
          await repo.create(title: 'C', body: deltaFromPlainText('text c'));
        },
      );
      final all = await h.write(() => _notes(h).list());
      String idOf(String title) => all.firstWhere((n) => n.title == title).id;
      id.value = idOf('A');
      await h.settle();
      await tester.pump();
      expect(made!.text, 'text a');

      // B's read is slow (a real device under load) and the host moves on to
      // C before it returns.
      final gate = Completer<void>();
      store!.gates[idOf('B')] = gate;
      id.value = idOf('B');
      await tester.pump();
      id.value = idOf('C');
      await tester.pump();
      gate.complete();
      await h.settle();
      await h.settle();

      expect(made!.text, 'text c',
          reason: 'the editor must show the note the host asked for last');
      // Typing now must land in C, never in B.
      made!.type('typed into c');
      await tester.pump(noteAutosaveDelay + const Duration(milliseconds: 100));
      await h.settle();
      final after = await h.write(() => _notes(h).list());
      String bodyOf(String title) => NoteDocument.parse(
            after.firstWhere((n) => n.title == title).body,
          ).plainText;
      expect(bodyOf('B'), 'text b');
      expect(bodyOf('C'), 'typed into c');
      await _unmount(tester);
    });
  });

  group('links in the text', () {
    test('only web and mail addresses are opened', () {
      for (final bad in [
        'javascript:alert(1)',
        ' JavaScript:alert(1)',
        'https://javascript:alert(1)',
        'file:///C:/Windows/System32/calc.exe',
        'data:text/html,<script>1</script>',
        'vbscript:msgbox',
        'ms-msdt:/id',
        'tel:+123',
        'http://',
        'https://exa mple.com',
        '',
        '   ',
      ]) {
        expect(openableNoteLink(bad), isNull, reason: bad);
      }
      expect(openableNoteLink('https://example.com/a')!.host, 'example.com');
      expect(openableNoteLink(' example.com/page ')!.scheme, 'https');
      expect(openableNoteLink('mailto:a@b.co')!.scheme, 'mailto');
    });
  });

  group('the rich text surface', () {
    Future<q.QuillEditor> mount(
      WidgetTester tester,
      QuillNoteEditorController c,
    ) async {
      await pumpApp(
        tester,
        home: Builder(
          builder: (context) => c.buildEditor(
            context,
            placeholder: 'p',
            semanticLabel: 's',
            cardBuilder: (_, __, ___) => const SizedBox(),
          ),
        ),
      );
      await tester.pump();
      return tester.widget<q.QuillEditor>(find.byType(q.QuillEditor));
    }

    testWidgets('an embed this build has no builder for does not crash it', (
      tester,
    ) async {
      final unknown = jsonEncode([
        {'insert': 'before '},
        {
          'insert': {'image': 'https://example.com/a.png'},
        },
        {'insert': ' after\n'},
      ]);
      final c = QuillNoteEditorController()..loadDelta(unknown);
      await mount(tester, c);
      expect(tester.takeException(), isNull);
      // Nothing is dropped: the embed is still in the document.
      expect(c.deltaJson, contains('image'));
      c.dispose();
      await tester.pumpWidget(const SizedBox());
    });

    test('a Delta without its final newline opens as its text', () {
      final c = QuillNoteEditorController()
        ..loadDelta(jsonEncode([
          {'insert': 'hello'},
        ]));
      expect(c.plainText, 'hello',
          reason: 'valid for NoteDocument, so it must not open as raw JSON');
      c.dispose();
    });

    test('an empty list of ops opens as an empty note', () {
      final c = QuillNoteEditorController()..loadDelta('[]');
      expect(c.plainText, isEmpty);
      c.dispose();
    });
  });
}
