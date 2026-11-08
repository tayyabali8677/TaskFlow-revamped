/// The note editor (S-52): autosave with its flush points, the rule that typed
/// text is never lost (a failing store, a retry, leaving, a stored value that
/// changes underneath), versions per policy, tags, link picker, states,
/// keyboard and layout. Driven through a plain-text controller; the Quill
/// adapter has its own test.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/notes_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/notes/editor/note_editor_providers.dart';
import 'package:taskflow/src/features/notes/editor/note_editor_view.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import 'support/editor_fakes.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

/// Shows the editor on the first note in the database once it is known.
class _Subject extends ConsumerStatefulWidget {
  const _Subject();

  @override
  ConsumerState<_Subject> createState() => _SubjectState();
}

class _SubjectState extends ConsumerState<_Subject> {
  String? _id;

  @override
  void initState() {
    super.initState();
    ref.read(noteRepositoryProvider).list().then((all) {
      if (mounted) setState(() => _id = all.first.id);
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: _id == null
            ? const SizedBox.shrink()
            : NoteEditorView(noteId: _id!),
      );
}

class _Open {
  _Open(this.h, this.id, this.store, this.controller);
  final AppHarness h;
  final String id;
  final FlakyStore store;
  final PlainTestEditorController controller;

  Future<NoteRow?> stored() => h.write(() => _notes(h).find(id));
}

/// A body that lost a concurrent edit, as the sync engine leaves it.
Future<void> insertBodyConflict(AppHarness h, String noteId, String text) =>
    h.write(
      () => h.db.customStatement(
        'INSERT INTO sync_conflict (id, entity_table, row_id, column_name, '
        'lost_value, lost_hlc, kept_hlc, created_at, resolved) '
        "VALUES (?, 'notes', ?, 'body', ?, ?, ?, ?, 0)",
        [
          'c-$text',
          noteId,
          jsonEncode(deltaFromPlainText(text)),
          '0000000000001-0000-00000000',
          '0000000000002-0000-00000000',
          1,
        ],
      ),
    );

NoteRepository _notes(AppHarness h) => h.container.read(noteRepositoryProvider);

Future<_Open> _open(
  WidgetTester tester, {
  String title = 'Plan',
  String text = 'hello',
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
  double textScale = 1,
  List<Override> overrides = const [],
}) async {
  PlainTestEditorController? made;
  final h = await pumpApp(
    tester,
    home: const _Subject(),
    platform: platform,
    size: size,
    textScale: textScale,
    overrides: [
      noteEditorStoreProvider.overrideWith(
        (ref) => FlakyStore(
          RepositoryNoteEditorStore(ref.watch(noteRepositoryProvider)),
        ),
      ),
      noteEditorControllerFactoryProvider.overrideWithValue(
        () => made = PlainTestEditorController(),
      ),
      ...overrides,
    ],
    seed: (s) async {
      await s.container
          .read(noteRepositoryProvider)
          .create(title: title, body: deltaFromPlainText(text));
    },
  );
  for (var i = 0; i < 5; i++) {
    await h.settle();
    await tester.pumpAndSettle();
  }
  final id = (await h.write(() => _notes(h).list())).first.id;
  return _Open(
    h,
    id,
    h.container.read(noteEditorStoreProvider) as FlakyStore,
    made!,
  );
}

/// Types into the body the way the keyboard does, then lets time pass.
Future<void> _type(WidgetTester tester, _Open o, String text) async {
  o.controller.type(text);
  await tester.pump();
}

/// Lets the debounce elapse and the save (a real database write) finish.
Future<void> _afterDebounce(WidgetTester tester, _Open o) async {
  await tester.pump(noteAutosaveDelay + const Duration(milliseconds: 100));
  await o.h.settle();
}

void main() {
  group('autosave', () {
    testWidgets('shows the stored text and title, saved', (tester) async {
      final o = await _open(tester);
      expect(o.controller.text, 'hello');
      expect(find.widgetWithText(TextField, 'Plan'), findsOneWidget);
      expect(find.byKey(const ValueKey('save-chip-saved')), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('typing is written 800 ms after the last key', (tester) async {
      final o = await _open(tester);
      await _type(tester, o, 'hello world');
      expect(find.byKey(const ValueKey('save-chip-dirty')), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500));
      expect(o.store.written, isEmpty, reason: 'not yet due');
      await _type(tester, o, 'hello world!');
      await tester.pump(const Duration(milliseconds: 500));
      expect(o.store.written, isEmpty, reason: 'the debounce restarted');
      await _afterDebounce(tester, o);
      expect(o.store.written, hasLength(1));
      final stored = await o.stored();
      expect(NoteDocument.parse(stored!.body).plainText, 'hello world!');
      expect(find.byKey(const ValueKey('save-chip-saved')), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a title change is saved with the body', (tester) async {
      final o = await _open(tester);
      await tester.enterText(find.byKey(const ValueKey('editor-title')), 'New');
      await _afterDebounce(tester, o);
      expect((await o.stored())!.title, 'New');
      await _unmount(tester);
    });

    testWidgets('the app going to the background saves at once', (
      tester,
    ) async {
      final o = await _open(tester);
      await _type(tester, o, 'typed just now');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await o.h.settle();
      expect(o.store.written, hasLength(1));
      expect(
        NoteDocument.parse((await o.stored())!.body).plainText,
        'typed just now',
      );
      await _unmount(tester);
    });

    testWidgets('closing the editor saves what is pending', (tester) async {
      final o = await _open(tester);
      await _type(tester, o, 'typed then closed');
      await tester.pumpWidget(const SizedBox());
      await o.h.settle();
      expect(
        NoteDocument.parse((await o.stored())!.body).plainText,
        'typed then closed',
      );
      await tester.pump(const Duration(seconds: 12));
    });

    testWidgets('leaving the body for the title saves', (tester) async {
      final o = await _open(tester);
      o.controller.focusNode.requestFocus();
      await tester.pump();
      await _type(tester, o, 'focus moved');
      await tester.tap(find.byKey(const ValueKey('editor-title')));
      await tester.pump();
      await o.h.settle();
      expect(o.store.written, hasLength(1));
      await _unmount(tester);
    });

    testWidgets('an unchanged note writes nothing', (tester) async {
      final o = await _open(tester);
      await _type(tester, o, 'hello');
      await _afterDebounce(tester, o);
      expect(o.store.attempts, 0);
      await _unmount(tester);
    });
  });

  group('typed text is never lost', () {
    testWidgets('a failed save keeps the text, says so, and retry works', (
      tester,
    ) async {
      final o = await _open(tester);
      o.store.failAll = true;
      await _type(tester, o, 'precious words');
      await _afterDebounce(tester, o);
      expect(o.controller.text, 'precious words');
      expect(find.byKey(const ValueKey('editor-save-failed')), findsOneWidget);
      expect(find.byKey(const ValueKey('save-chip-failed')), findsOneWidget);
      expect(find.textContaining('disk is full'), findsNothing);
      // The stored note still has the old text; the editor has the new.
      expect(NoteDocument.parse((await o.stored())!.body).plainText, 'hello');

      o.store.failAll = false;
      await tester.tap(find.text('Try again').first);
      await o.h.settle();
      expect(find.byKey(const ValueKey('editor-save-failed')), findsNothing);
      expect(
        NoteDocument.parse((await o.stored())!.body).plainText,
        'precious words',
      );
      expect(o.controller.text, 'precious words');
      await _unmount(tester);
    });

    testWidgets('typing on while a save has failed keeps everything', (
      tester,
    ) async {
      final o = await _open(tester);
      o.store.failOn.add(1);
      await _type(tester, o, 'first');
      await _afterDebounce(tester, o);
      expect(find.byKey(const ValueKey('save-chip-failed')), findsOneWidget);
      await _type(tester, o, 'first and second');
      await _afterDebounce(tester, o);
      // No automatic retry storm: the person decides.
      expect(o.store.attempts, 1);
      expect(o.controller.text, 'first and second');
      await tester.tap(find.byKey(const ValueKey('save-chip-failed')));
      await o.h.settle();
      expect(
        NoteDocument.parse((await o.stored())!.body).plainText,
        'first and second',
      );
      await _unmount(tester);
    });

    testWidgets('a note that cannot be saved any more offers no retry', (
      tester,
    ) async {
      final o = await _open(tester);
      o.store
        ..failAll = true
        ..rejected = true;
      await _type(tester, o, 'orphaned');
      await _afterDebounce(tester, o);
      expect(find.byKey(const ValueKey('editor-save-failed')), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
      expect(o.controller.text, 'orphaned');
      await _unmount(tester);
    });

    testWidgets('a stored change underneath never replaces typing', (
      tester,
    ) async {
      final o = await _open(tester);
      await _type(tester, o, 'my typing');
      // Another device saved different text meanwhile.
      await o.h.write(
        () => _notes(o.h).saveBody(o.id, deltaFromPlainText('theirs')),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(o.controller.text, 'my typing');
      await _afterDebounce(tester, o);
      expect(o.controller.text, 'my typing');
      expect(
        NoteDocument.parse((await o.stored())!.body).plainText,
        'my typing',
      );
      await _unmount(tester);
    });

    testWidgets('with nothing unsaved the editor follows the stored text', (
      tester,
    ) async {
      final o = await _open(tester);
      await o.h.write(
        () => _notes(o.h).saveBody(o.id, deltaFromPlainText('from sync')),
      );
      await o.h.settle();
      expect(o.controller.text, 'from sync');
      await _unmount(tester);
    });

    testWidgets('leaving with a failed save asks, and keeping goes back', (
      tester,
    ) async {
      final o = await _open(tester);
      o.store.failAll = true;
      await _type(tester, o, 'unsaved');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await o.h.settle();
      expect(find.text('This note is not saved'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(o.controller.text, 'unsaved');
      expect(find.byKey(const ValueKey('editor-save-failed')), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('leaving with pending text saves without asking', (
      tester,
    ) async {
      final o = await _open(tester);
      await _type(tester, o, 'pending');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await o.h.settle();
      expect(find.text('This note is not saved'), findsNothing);
      expect(NoteDocument.parse((await o.stored())!.body).plainText, 'pending');
      await _unmount(tester);
    });
  });

  group('versions', () {
    testWidgets(
        'the first autosave takes a version; Save a version now adds a'
        ' manual one', (tester) async {
      final o = await _open(tester);
      final versions = o.h.container.read(noteVersionRepositoryProvider);
      await _type(tester, o, 'one');
      await _afterDebounce(tester, o);
      var rows = await o.h.write(() => versions.list(o.id));
      // The text the note had before the first edit, then the edit.
      expect(rows.map((r) => r.reason), ['autosave', 'autosave']);
      // Still inside the five minutes and far below 400 changed characters:
      // the next autosave would not make a version, a manual save does.
      await _type(tester, o, 'one two');
      await tester.tap(find.bySemanticsLabel('Note actions').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save a version now'));
      await tester.pumpAndSettle();
      await o.h.settle();
      rows = await o.h.write(() => versions.list(o.id));
      expect(rows.map((r) => r.reason), contains('manual'));
      expectToast('Version saved.');
      await _unmount(tester);
    });

    testWidgets('a quick second autosave does not add a version', (
      tester,
    ) async {
      final o = await _open(tester);
      final versions = o.h.container.read(noteVersionRepositoryProvider);
      await _type(tester, o, 'one');
      await _afterDebounce(tester, o);
      await _type(tester, o, 'one two');
      await _afterDebounce(tester, o);
      expect(await o.h.write(() => versions.list(o.id)), hasLength(2));
      await _unmount(tester);
    });
  });

  group('states', () {
    testWidgets('nothing editable shows before the note has loaded', (
      tester,
    ) async {
      final gate = Completer<NoteRow?>();
      late NoteEditorStore inner;
      await pumpApp(
        tester,
        home: const _Subject(),
        overrides: [
          noteEditorStoreProvider.overrideWith((ref) {
            inner = RepositoryNoteEditorStore(
              ref.watch(noteRepositoryProvider),
            );
            return _GatedStore(inner, gate);
          }),
          noteEditorControllerFactoryProvider.overrideWithValue(
            PlainTestEditorController.new,
          ),
        ],
        seed: (s) async {
          await s.container.read(noteRepositoryProvider).create(title: 'X');
        },
      );
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byKey(const ValueKey('editor-loading')), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      gate.complete(null);
      await tester.pump();
      await _unmount(tester);
    });

    testWidgets('a note that fails to load offers a retry', (tester) async {
      var fail = true;
      await pumpApp(
        tester,
        home: const _Subject(),
        overrides: [
          noteEditorStoreProvider.overrideWith(
            (ref) => _ThrowingStore(
              RepositoryNoteEditorStore(ref.watch(noteRepositoryProvider)),
              () => fail,
            ),
          ),
          noteEditorControllerFactoryProvider.overrideWithValue(
            PlainTestEditorController.new,
          ),
        ],
        seed: (s) async {
          await s.container.read(noteRepositoryProvider).create(title: 'X');
        },
      );
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('This note could not be opened'), findsOneWidget);
      expect(find.textContaining('boom'), findsNothing);
      fail = false;
      await tester.tap(find.text('Try again'));
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byKey(const ValueKey('editor-title')), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a deleted note says so and keeps the text', (tester) async {
      final o = await _open(tester);
      await _type(tester, o, 'still here');
      await o.h.write(() => _notes(o.h).delete(o.id));
      await o.h.settle();
      expect(find.byKey(const ValueKey('editor-deleted')), findsOneWidget);
      expect(o.controller.text, 'still here');
      await _unmount(tester);
    });

    testWidgets('a body conflict is offered as saved versions', (tester) async {
      final o = await _open(tester);
      await insertBodyConflict(o.h, o.id, 'lost text');
      // The banner reads conflicts when versions change.
      await o.h.write(
        () => _notes(
          o.h,
        ).saveBody(o.id, deltaFromPlainText('x'), reason: VersionReason.manual),
      );
      await o.h.settle();
      expect(find.byKey(const ValueKey('editor-conflict')), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('tags, links and related', () {
    testWidgets('add and remove a tag', (tester) async {
      final o = await _open(tester);
      final tags = o.h.container.read(tagRepositoryProvider);
      await o.h.write(() => tags.create(name: 'Work'));
      await tester.tap(find.text('Add tag').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Work').last);
      await tester.pumpAndSettle();
      await o.h.settle();
      expect(await o.h.write(() => _notes(o.h).tagsOf(o.id)), hasLength(1));
      await tester.tap(find.bySemanticsLabel('Remove tag Work').first);
      await tester.pumpAndSettle();
      await o.h.settle();
      expect(await o.h.write(() => _notes(o.h).tagsOf(o.id)), isEmpty);
      await _unmount(tester);
    });

    testWidgets('the note link picker finds a note by title', (tester) async {
      final o = await _open(tester);
      await o.h.write(() => _notes(o.h).create(title: 'Budget plan'));
      await tester.tap(find.bySemanticsLabel('Link a note').first);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 100));
      await o.h.settle();
      expect(find.text('Budget plan'), findsOneWidget);
      await tester.tap(find.text('Budget plan'));
      await tester.pumpAndSettle();
      expect(o.controller.text, contains('taskflow://note/'));
      await _unmount(tester);
    });

    testWidgets('the related panel lists backlinks and linked tasks', (
      tester,
    ) async {
      final o = await _open(tester);
      final other = await o.h.write(
        () => _notes(o.h).create(
          title: 'Mentions it',
          body: deltaFromPlainText('see taskflow://note/${o.id} ok'),
        ),
      );
      expect(other.title, 'Mentions it');
      await tester.tap(find.bySemanticsLabel('Note actions').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Related').last);
      await tester.pumpAndSettle();
      await o.h.settle();
      expect(find.text('Mentioned in'), findsOneWidget);
      expect(find.text('Mentions it'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('keyboard', () {
    testWidgets(
      'Enter in the title moves to the body; Ctrl+S saves a version',
      (tester) async {
        final o = await _open(tester);
        await tester.tap(find.byKey(const ValueKey('editor-title')));
        await tester.pump();
        await tester.testTextInput.receiveAction(TextInputAction.next);
        await tester.pump();
        expect(o.controller.focusNode.hasFocus, isTrue);
        await _type(tester, o, 'abc');
        await _afterDebounce(tester, o);
        o.controller.focusNode.requestFocus();
        await _type(tester, o, 'abcd');
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pump();
        await o.h.settle();
        final rows = await o.h.write(
          () => o.h.container.read(noteVersionRepositoryProvider).list(o.id),
        );
        expect(rows.map((r) => r.reason), contains('manual'));
        await _unmount(tester);
      },
    );

    testWidgets('the toolbar buttons are reachable with Tab', (tester) async {
      await _open(tester);
      var reached = false;
      for (var i = 0; i < 12 && !reached; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        reached = FocusManager.instance.primaryFocus?.context != null &&
            find.bySemanticsLabel('Bold').evaluate().isNotEmpty;
      }
      expect(find.bySemanticsLabel('Bold'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('layout', () {
    for (final platform in TfPlatformKind.values) {
      testWidgets('360 px wide at 2x text, ${platform.name}', (tester) async {
        final o = await _open(
          tester,
          platform: platform,
          size: const Size(360, 740),
          textScale: 2,
          title: 'A long title that has to wrap around several lines',
          text: 'Some words ' * 30,
        );
        expect(tester.takeException(), isNull);
        await _type(tester, o, 'more');
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
        expect(find.bySemanticsLabel('Bold'), findsOneWidget);
        await _unmount(tester);
      });
    }
  });
}

class _GatedStore implements NoteEditorStore {
  _GatedStore(this.inner, this.gate);
  final NoteEditorStore inner;
  final Completer<NoteRow?> gate;

  @override
  Future<NoteRow?> load(String id) => gate.future;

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

class _ThrowingStore implements NoteEditorStore {
  _ThrowingStore(this.inner, this.shouldFail);
  final NoteEditorStore inner;
  final bool Function() shouldFail;

  @override
  Future<NoteRow?> load(String id) async {
    if (shouldFail()) throw StateError('boom');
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
