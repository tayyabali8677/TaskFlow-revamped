/// The notes screen (S-51) with its folders (S-53) on real data: the list, the
/// places, search, pin, move, delete with a guarded Undo, folder create and
/// cycle refusal, the empty, loading and error states, keyboard operation and
/// the layout at 360 px and 2x text on both platforms.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/notes_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/notes/notes_providers.dart';
import 'package:taskflow/src/features/notes/notes_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

NoteRepository _notes(AppHarness h) => h.container.read(noteRepositoryProvider);
NoteFolderRepository _folders(AppHarness h) =>
    h.container.read(noteFolderRepositoryProvider);

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
  double textScale = 1,
  Future<void> Function(NoteRepository notes, NoteFolderRepository folders)?
      seed,
}) async {
  final h = await pumpApp(
    tester,
    home: const NotesScreen(),
    platform: platform,
    size: size,
    textScale: textScale,
    seed: seed == null
        ? null
        : (s) => seed(
              s.container.read(noteRepositoryProvider),
              s.container.read(noteFolderRepositoryProvider),
            ),
  );
  for (var i = 0; i < 6; i++) {
    await h.settle();
    await tester.pumpAndSettle();
  }
  return h;
}

Future<NoteRow> _note(
  NoteRepository notes,
  String title, {
  String text = '',
  String? folderId,
  bool pinned = false,
}) =>
    notes.create(
      title: title,
      body: deltaFromPlainText(text),
      folderId: folderId,
      pinned: pinned,
    );

Finder _menuButton(String title) => find.byWidgetPredicate(
      (w) => w is TfIconButton && w.semanticLabel == 'Actions for $title',
    );

Future<void> _menu(WidgetTester tester, String title, String item) async {
  await tester.tap(_menuButton(title).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

void main() {
  group('the list', () {
    testWidgets('shows notes with excerpt, and the total', (tester) async {
      await _open(tester, seed: (n, f) async {
        await _note(n, 'Plan', text: 'Ship the thing on Friday');
        await _note(n, 'Ideas', text: 'Something else');
      });
      expect(find.text('Plan'), findsWidgets);
      expect(find.textContaining('Ship the thing'), findsWidgets);
      expect(find.text('2 notes'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('pinned notes come first and the Pinned place lists only them',
        (tester) async {
      await _open(tester, seed: (n, f) async {
        await _note(n, 'Plain');
        await _note(n, 'Starred', pinned: true);
      });
      final starred = tester.getTopLeft(find.text('Starred').first).dy;
      final plain = tester.getTopLeft(find.text('Plain').first).dy;
      expect(starred, lessThan(plain));
      await tester.tap(find.text('Pinned').first);
      await tester.pumpAndSettle();
      expect(find.text('Plain'), findsNothing);
      expect(find.text('Starred'), findsWidgets);
      await _unmount(tester);
    });

    testWidgets('search narrows by text', (tester) async {
      await _open(tester, seed: (n, f) async {
        await _note(n, 'Alpha', text: 'groceries and milk');
        await _note(n, 'Beta', text: 'taxes');
      });
      await tester.enterText(
        find.descendant(
          of: find.byType(TfSearchField),
          matching: find.byType(EditableText),
        ),
        'milk',
      );
      await tester.pump();
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Alpha'), findsWidgets);
      expect(find.text('Beta'), findsNothing);
      await _unmount(tester);
    });
  });

  group('actions', () {
    testWidgets('pin from the menu', (tester) async {
      final h = await _open(tester, seed: (n, f) async {
        await _note(n, 'Plan');
      });
      await _menu(tester, 'Plan', 'Pin');
      final all = await h.write(() => _notes(h).list());
      expect(all.single.pinned, isTrue);
      await _unmount(tester);
    });

    testWidgets('duplicate makes a copy with a suffix', (tester) async {
      final h = await _open(tester, seed: (n, f) async {
        await _note(n, 'Plan', text: 'body');
      });
      await _menu(tester, 'Plan', 'Duplicate');
      final all = await h.write(() => _notes(h).list());
      expect(all.map((n) => n.title), containsAll(['Plan', 'Plan (copy)']));
      await _unmount(tester);
    });

    testWidgets('delete asks, deletes, and Undo brings it back',
        (tester) async {
      final h = await _open(tester, seed: (n, f) async {
        await _note(n, 'Plan');
      });
      await _menu(tester, 'Plan', 'Delete');
      expect(find.text('Delete Plan?'), findsOneWidget);
      await tester.tap(find.text('Delete note'));
      await tester.pumpAndSettle();
      expect(await h.write(() => _notes(h).list()), isEmpty);
      expectToast('Note deleted.', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      expect(await h.write(() => _notes(h).list()), hasLength(1));
      await _unmount(tester);
    });

    testWidgets('cancelling delete keeps the note', (tester) async {
      final h = await _open(tester, seed: (n, f) async {
        await _note(n, 'Plan');
      });
      await _menu(tester, 'Plan', 'Delete');
      await tester.tap(find.text('Keep note'));
      await tester.pumpAndSettle();
      expect(await h.write(() => _notes(h).list()), hasLength(1));
      await _unmount(tester);
    });
  });

  group('folders', () {
    testWidgets('a folder lists its notes; an empty folder differs from none',
        (tester) async {
      await _open(tester, seed: (n, f) async {
        final a = await f.create(name: 'Work');
        await f.create(name: 'Vacant');
        await _note(n, 'In work', folderId: a.id);
        await _note(n, 'Loose');
      });
      await tester.tap(find.text('Work').first);
      await tester.pumpAndSettle();
      expect(find.text('In work'), findsWidgets);
      expect(find.text('Loose'), findsNothing);
      await tester.tap(find.text('Vacant').first);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('notes-empty-place')), findsOneWidget);
      expect(find.byKey(const ValueKey('notes-empty-all')), findsNothing);
      await _unmount(tester);
    });

    testWidgets('create a folder through the form', (tester) async {
      final h = await _open(tester);
      await tester.tap(find
          .byWidgetPredicate(
            (w) => w is TfIconButton && w.semanticLabel == 'New folder',
          )
          .first);
      await tester.pumpAndSettle();
      await tester.enterText(
        find
            .descendant(
              of: find.byType(TfTextField),
              matching: find.byType(EditableText),
            )
            .first,
        'Projects',
      );
      await tester.pump();
      await tester.tap(find.text('Create folder'));
      await tester.pumpAndSettle();
      final all = await h.write(() => _folders(h).list());
      expect(all.map((f) => f.name), ['Projects']);
      await _unmount(tester);
    });

    testWidgets('deleting a folder moves its notes to the top level',
        (tester) async {
      final h = await _open(tester, seed: (n, f) async {
        final a = await f.create(name: 'Work');
        await _note(n, 'In work', folderId: a.id);
      });
      await tester.tap(find.bySemanticsLabel('Actions for folder Work').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete folder').last);
      await tester.pumpAndSettle();
      expect(find.text('Notes moved to the top level'), findsOneWidget);
      await tester.tap(find.text('Delete folder').last);
      await tester.pumpAndSettle();
      final notes = await h.write(() => _notes(h).list());
      expect(notes.single.folderId, isNull);
      expect(await h.write(() => _folders(h).list()), isEmpty);
      await _unmount(tester);
    });

    testWidgets('a folder cannot go inside its own subfolder', (tester) async {
      final h = await _open(tester, seed: (n, f) async {
        final a = await f.create(name: 'Outer');
        await f.create(name: 'Inner', parentId: a.id);
      });
      final all = await h.write(() => _folders(h).list());
      final outer = all.firstWhere((f) => f.name == 'Outer');
      final inner = all.firstWhere((f) => f.name == 'Inner');
      final tree = await h.write(() => _folders(h).tree());
      expect(tree.canMove(outer.id, inner.id), isFalse);
      Object? thrown;
      await tester.runAsync(() async {
        try {
          await _folders(h).move(outer.id, inner.id);
        } catch (e) {
          thrown = e;
        }
      });
      expect(thrown, isA<ArgumentError>());
      await _unmount(tester);
    });
  });

  group('empty, loading and error', () {
    testWidgets('no notes explains and offers the first one', (tester) async {
      final h = await _open(tester);
      expect(find.byKey(const ValueKey('notes-empty-all')), findsOneWidget);
      await tester.tap(find.text('Write your first note'));
      await tester.pumpAndSettle();
      expect(await h.write(() => _notes(h).list()), hasLength(1));
      await _unmount(tester);
    });

    testWidgets('loading shows a skeleton', (tester) async {
      final never = Completer<List<NoteRow>>();
      await pumpApp(
        tester,
        home: const NotesScreen(),
        overrides: [
          notesListProvider.overrideWith(
            (ref, view) => Stream<List<NoteRow>>.fromFuture(never.future),
          ),
        ],
      );
      expect(find.byKey(const ValueKey('notes-loading')), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('an error offers a retry and no exception text',
        (tester) async {
      var attempts = 0;
      await pumpApp(
        tester,
        home: const NotesScreen(),
        overrides: [
          notesListProvider.overrideWith((ref, view) {
            attempts++;
            return Stream<List<NoteRow>>.error(StateError('db is gone'));
          }),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.text('Notes could not be loaded'), findsOneWidget);
      expect(find.textContaining('db is gone'), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(attempts, greaterThan(1));
      await _unmount(tester);
    });

    testWidgets('a failing folder tree leaves the notes visible',
        (tester) async {
      final h = await pumpApp(
        tester,
        home: const NotesScreen(),
        overrides: [
          noteFoldersProvider.overrideWith(
            (ref) => Stream<List<NoteFolderData>>.error(StateError('x')),
          ),
        ],
        seed: (s) async {
          await _note(s.container.read(noteRepositoryProvider), 'Survivor');
        },
      );
      for (var i = 0; i < 4; i++) {
        await h.settle();
      }
      await tester.pumpAndSettle();
      expect(find.text('Survivor'), findsWidgets);
      expect(find.text('The folders could not be loaded.'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('keyboard', () {
    testWidgets('a note row opens in the pane from the keyboard',
        (tester) async {
      await _open(tester, seed: (n, f) async {
        await _note(n, 'Plan', text: 'Body text here');
      });
      // Tab until the row has focus, then Enter.
      for (var i = 0; i < 30; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final focus = FocusManager.instance.primaryFocus;
        final ctx = focus?.context;
        if (ctx != null &&
            find
                .descendant(
                    of: find.byKey(const ValueKey('notes-list')),
                    matching: find.byWidget(ctx.widget))
                .evaluate()
                .isNotEmpty) {
          break;
        }
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('note-pane')), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('layout', () {
    for (final platform in TfPlatformKind.values) {
      testWidgets('360 px wide at 2x text, ${platform.name}', (tester) async {
        await _open(
          tester,
          platform: platform,
          size: const Size(360, 740),
          textScale: 2,
          seed: (n, f) async {
            final a = await f.create(name: 'A rather long folder name');
            for (var i = 0; i < 6; i++) {
              await _note(
                n,
                'A long note title number $i for wrapping',
                text: 'Text ' * 40,
                folderId: i.isEven ? a.id : null,
              );
            }
          },
        );
        for (var i = 0; i < 3; i++) {
          await tester.drag(
              find.byType(Scrollable).first, const Offset(0, -300));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        await tester.tap(find.text('Folders').first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('folder-tree')), findsOneWidget);
        await _unmount(tester);
      });
    }
  });
}
