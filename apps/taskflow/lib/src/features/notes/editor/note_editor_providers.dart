/// What the note editor reads and writes (S-52), behind small seams.
///
/// The editor never holds a repository. It talks to a [NoteEditorStore] so a
/// test can make the Nth save fail, and builds its rich text surface through
/// [noteEditorControllerFactoryProvider] so the package can be swapped (or a
/// lighter controller used in tests).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../di/notes_providers.dart';
import '../../../di/providers.dart';
import '../../../di/url_opener.dart';
import '../notes_providers.dart';
import 'note_editor_controller.dart';
import 'note_link_policy.dart';
import 'quill_note_editor.dart';

/// Reads and writes one note for the editor.
abstract class NoteEditorStore {
  /// The note, or null when it does not exist (or was deleted).
  Future<NoteRow?> load(String id);

  /// Writes title and body in one transaction. Throws on failure. A missing
  /// note throws [NoteSaveRejected]: a retry cannot help.
  ///
  /// [baseBody] is the stored body the text was built on. If the stored body
  /// is something else by now (another device's edit arrived), that text is
  /// kept as a version before it is replaced.
  Future<void> save(
    String id, {
    required String title,
    required String body,
    VersionReason reason = VersionReason.autosave,
    String? baseBody,
  });
}

final class RepositoryNoteEditorStore implements NoteEditorStore {
  RepositoryNoteEditorStore(this._notes);

  final NoteRepository _notes;

  @override
  Future<NoteRow?> load(String id) => _notes.find(id);

  @override
  Future<void> save(
    String id, {
    required String title,
    required String body,
    VersionReason reason = VersionReason.autosave,
    String? baseBody,
  }) async {
    if (await _notes.find(id) == null) {
      throw const NoteSaveRejected('The note no longer exists.');
    }
    await _notes.saveBody(
      id,
      body,
      title: title,
      reason: reason,
      baseBody: baseBody,
    );
  }
}

final noteEditorStoreProvider = Provider<NoteEditorStore>(
  (ref) => RepositoryNoteEditorStore(ref.watch(noteRepositoryProvider)),
);

final noteEditorControllerFactoryProvider =
    Provider<NoteEditorControllerFactory>(
  (ref) => () => QuillNoteEditorController(
        onOpenLink: (url) {
          final uri = openableNoteLink(url);
          if (uri != null) unawaited(ref.read(urlOpenerProvider).open(uri));
        },
      ),
);

/// Body conflicts of a note that were not kept as versions yet, live enough
/// for a banner (re-read when the note changes).
final noteBodyConflictsProvider = FutureProvider.autoDispose
    .family<List<NoteBodyConflict>, String>((ref, id) {
  ref.watch(noteVersionsProvider(id));
  return ref.watch(noteVersionRepositoryProvider).conflictsOf(id);
});

/// A note's saved versions, newest first, live.
final noteVersionsProvider =
    StreamProvider.autoDispose.family<List<NoteVersionRow>, String>(
  (ref, id) => ref.watch(noteVersionRepositoryProvider).watchList(id),
);

/// What a note links to and what links to it.
final class NoteRelated {
  const NoteRelated({
    required this.backlinks,
    required this.outgoing,
    required this.tasks,
  });

  final List<NoteRow> backlinks;
  final List<NoteRow> outgoing;
  final List<TaskRow> tasks;

  bool get isEmpty => backlinks.isEmpty && outgoing.isEmpty && tasks.isEmpty;
}

final noteRelatedProvider =
    FutureProvider.autoDispose.family<NoteRelated, String>((ref, id) async {
  // Re-read after any note changes: a save changes the links.
  ref.watch(allNotesProvider);
  final repo = ref.watch(noteLinkRepositoryProvider);
  final backlinks = await repo.backlinksOfNote(id);
  final outgoing = await repo.outgoingNotes(id);
  // Explicit links and `taskflow://task/<id>` text links, live tasks only.
  final taskRepo = ref.watch(taskRepositoryProvider);
  final tasks = <TaskRow>[
    for (final taskId in await repo.linkedTaskIds(id))
      if (await taskRepo.find(taskId) case final t?) t,
  ];
  return NoteRelated(
    backlinks: backlinks,
    outgoing: outgoing,
    tasks: tasks,
  );
});

/// The title of a task a link card points at; null when it is gone.
final linkedTaskTitleProvider =
    FutureProvider.autoDispose.family<String?, String>((ref, id) async {
  final task = await ref.watch(taskRepositoryProvider).find(id);
  return task?.title;
});
