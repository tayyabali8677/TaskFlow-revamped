/// The `flutter_quill` adapter behind `NoteEditorController` (P5-T01
/// decision): the fixture round trip the decision record asks for (every block
/// type built through the controller, serialised, read back by the domain's
/// `NoteDocument`), commands, and real typing through the editor widget into
/// the autosave of the whole editor.
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as q;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/notes_providers.dart';
import 'package:taskflow/src/features/notes/editor/note_editor_controller.dart';
import 'package:taskflow/src/features/notes/editor/note_editor_view.dart';
import 'package:taskflow/src/features/notes/editor/quill_note_editor.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/pump_app.dart';
import 'support/editor_fakes.dart';

QuillNoteEditorController _with(String plainOrDelta) {
  final c = QuillNoteEditorController();
  c.loadDelta(plainOrDelta);
  return c;
}

void main() {
  group('round trip through the controller', () {
    final fixture = jsonEncode([
      {'insert': 'Title'},
      {
        'insert': '\n',
        'attributes': {'header': 1},
      },
      {'insert': 'Plain with '},
      {
        'insert': 'a link',
        'attributes': {'link': 'https://example.com'},
      },
      {'insert': '\nbullet one'},
      {
        'insert': '\n',
        'attributes': {'list': 'bullet'},
      },
      {'insert': 'step one'},
      {
        'insert': '\n',
        'attributes': {'list': 'ordered'},
      },
      {'insert': 'todo'},
      {
        'insert': '\n',
        'attributes': {'list': 'unchecked'},
      },
      {'insert': 'done'},
      {
        'insert': '\n',
        'attributes': {'list': 'checked'},
      },
      {'insert': 'quoted'},
      {
        'insert': '\n',
        'attributes': {'blockquote': true},
      },
      {'insert': 'code()'},
      {
        'insert': '\n',
        'attributes': {'code-block': true},
      },
      {
        'insert': {'divider': 'hr'},
      },
      {'insert': '\nafter\n'},
    ]);

    test('every block type survives load, serialise and read', () {
      final c = _with(fixture);
      final doc = NoteDocument.parse(c.deltaJson);
      final reference = NoteDocument.parse(fixture);
      expect(doc.plainText, reference.plainText);
      expect(
        [for (final b in doc.blocks) b.kind],
        [for (final b in reference.blocks) b.kind],
      );
      expect([for (final h in doc.headings) h.text], ['Title']);
      expect(doc.checklist.done, 1);
      expect(doc.checklist.total, 2);
      expect(doc.blocks.expand((b) => b.hrefs), ['https://example.com']);
      expect(
        doc.blocks.map((b) => b.kind),
        containsAll(<BlockKind>[
          BlockKind.heading,
          BlockKind.bullet,
          BlockKind.ordered,
          BlockKind.checklist,
          BlockKind.quote,
          BlockKind.code,
          BlockKind.divider,
        ]),
      );
      c.dispose();
    });

    test('loading does not report a content change; commands do', () async {
      final c = QuillNoteEditorController();
      var changes = 0;
      c.contentChanges.addListener(() => changes++);
      c.loadDelta(fixture);
      expect(changes, 0);
      await Future<void>.delayed(Duration.zero);
      expect(changes, 0);
      c.toggle(NoteFormat.heading2);
      await Future<void>.delayed(Duration.zero);
      expect(changes, greaterThan(0));
      c.dispose();
    });

    test('toolbar commands write the attributes the reader expects', () {
      for (final (format, kind) in [
        (NoteFormat.heading1, BlockKind.heading),
        (NoteFormat.bullets, BlockKind.bullet),
        (NoteFormat.numbers, BlockKind.ordered),
        (NoteFormat.checklist, BlockKind.checklist),
        (NoteFormat.quote, BlockKind.quote),
        (NoteFormat.code, BlockKind.code),
      ]) {
        final c = _with(
          jsonEncode([
            {'insert': 'line\n'},
          ]),
        );
        expect(c.isActive(format), isFalse);
        c.toggle(format);
        expect(c.isActive(format), isTrue, reason: '$format');
        expect(NoteDocument.parse(c.deltaJson).blocks.first.kind, kind);
        c.toggle(format);
        expect(c.isActive(format), isFalse);
        expect(
          NoteDocument.parse(c.deltaJson).blocks.first.kind,
          BlockKind.paragraph,
        );
        c.dispose();
      }
    });

    test(
      'divider, link cards and a link are written as the reader expects',
      () {
        final c = _with(
          jsonEncode([
            {'insert': 'x\n'},
          ]),
        );
        c.insertCard(NoteCardKind.note, 'n-1');
        c.insertCard(NoteCardKind.task, 't-1');
        c.insertDivider();
        c.applyLink('https://example.org');
        final doc = NoteDocument.parse(c.deltaJson);
        expect(doc.links.noteIds, ['n-1']);
        expect(doc.links.taskIds, ['t-1']);
        expect(doc.blocks.any((b) => b.kind == BlockKind.divider), isTrue);
        expect(
          doc.blocks.expand((b) => b.hrefs),
          contains('https://example.org'),
        );
        c.dispose();
      },
    );

    test('undo and redo follow commands', () {
      final c = _with(
        jsonEncode([
          {'insert': 'line\n'},
        ]),
      );
      expect(c.canUndo, isFalse);
      c.toggle(NoteFormat.quote);
      expect(c.canUndo, isTrue);
      c.undo();
      expect(
        NoteDocument.parse(c.deltaJson).blocks.first.kind,
        BlockKind.paragraph,
      );
      expect(c.canRedo, isTrue);
      c.redo();
      expect(
        NoteDocument.parse(c.deltaJson).blocks.first.kind,
        BlockKind.quote,
      );
      c.dispose();
    });

    test('a body that is not Delta opens as text and is never dropped', () {
      final c = _with('just some words');
      expect(c.plainText, contains('just some words'));
      c.dispose();
    });
  });

  group('typing in the real editor', () {
    testWidgets('typed text reaches the document and is autosaved', (
      tester,
    ) async {
      final h = await pumpApp(
        tester,
        home: const FirstNoteEditor(),
        seed: (s) async {
          await s.container
              .read(noteRepositoryProvider)
              .create(title: 'Real', body: deltaFromPlainText('start'));
        },
      );
      for (var i = 0; i < 5; i++) {
        await h.settle();
        await tester.pumpAndSettle();
      }
      expect(find.byType(q.QuillEditor), findsOneWidget);
      await tester.tap(find.byType(q.QuillEditor));
      await tester.pump();
      // The platform sends the whole value; the editor's value ends with the
      // document's final newline.
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'start and more\n',
          selection: TextSelection.collapsed(offset: 14),
        ),
      );
      await tester.pump();
      await tester.pump(noteAutosaveDelay + const Duration(milliseconds: 100));
      await h.settle();
      final stored = (await h.write(
        () => h.container.read(noteRepositoryProvider).list(),
      ))
          .single;
      expect(NoteDocument.parse(stored.body).plainText, contains('more'));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    });
  });
}
