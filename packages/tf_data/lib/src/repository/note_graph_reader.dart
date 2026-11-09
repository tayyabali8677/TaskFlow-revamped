/// The rows behind the knowledge graph (P7-T16), read in one pass.
///
/// A plain snapshot of ids and titles: the graph itself (edges by the four
/// rules, clustering, layout) is built in `tf_domain`. Nothing is stored; a
/// link in a note's text comes from the derived `note_link_index`, an explicit
/// link from `note_task_links`. Deleted notes and tasks never appear, and a
/// link to one is dropped here so the builder never sees a dangling end.
library;

import 'package:drift/drift.dart';

import '../database.dart';
import 'live_read.dart';

/// One note as the graph needs it.
final class NoteGraphNote {
  const NoteGraphNote({
    required this.id,
    required this.title,
    this.folderId,
    this.tagIds = const {},
    this.taskIds = const {},
  });

  final String id;
  final String title;
  final String? folderId;
  final Set<String> tagIds;

  /// Tasks the note is linked to, by an explicit link or a link in its text.
  final Set<String> taskIds;
}

final class NoteGraphTask {
  const NoteGraphTask({
    required this.id,
    required this.title,
    required this.status,
  });

  final String id;
  final String title;

  /// The stored status name.
  final String status;
}

final class NoteGraphSnapshot {
  const NoteGraphSnapshot({
    required this.notes,
    required this.tasks,
    required this.noteLinks,
  });

  static const NoteGraphSnapshot empty = NoteGraphSnapshot(
    notes: [],
    tasks: [],
    noteLinks: [],
  );

  /// Live notes, sorted by id.
  final List<NoteGraphNote> notes;

  /// Live tasks that at least one note links to, sorted by id.
  final List<NoteGraphTask> tasks;

  /// Note to note links from the text: (from, to).
  final List<({String from, String to})> noteLinks;
}

final class NoteGraphReader {
  NoteGraphReader(this._db);

  final TaskFlowDatabase _db;

  Future<NoteGraphSnapshot> snapshot() async {
    final noteRows = await _db.customSelect(
      'SELECT id, title, folder_id FROM notes WHERE deleted_at IS NULL '
      'ORDER BY id',
      readsFrom: {_db.notes},
    ).get();
    final tagRows = await _db.customSelect(
      'SELECT nt.note_id AS n, nt.tag_id AS t FROM note_tags nt '
      'JOIN tags g ON g.id = nt.tag_id AND g.deleted_at IS NULL '
      'WHERE nt.deleted_at IS NULL',
      readsFrom: {_db.noteTags, _db.tags},
    ).get();
    final explicit = await _db.customSelect(
      'SELECT l.note_id AS n, l.task_id AS t FROM note_task_links l '
      'JOIN tasks k ON k.id = l.task_id AND k.deleted_at IS NULL '
      'WHERE l.deleted_at IS NULL',
      readsFrom: {_db.noteTaskLinks, _db.tasks},
    ).get();
    final inText = await _db.customSelect(
      'SELECT i.source_note_id AS n, i.target_kind AS k, i.target_id AS t '
      'FROM note_link_index i',
      readsFrom: {_db.noteLinkIndex},
    ).get();

    final tags = <String, Set<String>>{};
    for (final r in tagRows) {
      (tags[r.read<String>('n')] ??= {}).add(r.read<String>('t'));
    }
    final liveNotes = {for (final r in noteRows) r.read<String>('id')};
    final taskIds = <String, Set<String>>{};
    void addTask(String note, String task) => (taskIds[note] ??= {}).add(task);
    for (final r in explicit) {
      addTask(r.read<String>('n'), r.read<String>('t'));
    }
    final links = <({String from, String to})>{};
    final textTasks = <(String, String)>[];
    for (final r in inText) {
      final from = r.read<String>('n');
      final to = r.read<String>('t');
      if (!liveNotes.contains(from)) continue;
      if (r.read<String>('k') == 'note') {
        if (liveNotes.contains(to) && from != to) {
          links.add((from: from, to: to));
        }
      } else {
        textTasks.add((from, to));
      }
    }

    // Tasks named in a text link only count when the task is live.
    final wanted = {for (final s in taskIds.values) ...s}
      ..addAll([for (final (_, t) in textTasks) t]);
    final taskRows = wanted.isEmpty
        ? const <QueryRow>[]
        : await _db.customSelect(
            'SELECT id, title, status FROM tasks WHERE deleted_at IS NULL '
            'ORDER BY id',
            readsFrom: {_db.tasks},
          ).get();
    final liveTasks = <String, NoteGraphTask>{
      for (final r in taskRows)
        if (wanted.contains(r.read<String>('id')))
          r.read<String>('id'): NoteGraphTask(
            id: r.read<String>('id'),
            title: r.read<String>('title'),
            status: r.read<String>('status'),
          ),
    };
    for (final (note, task) in textTasks) {
      if (liveTasks.containsKey(task)) addTask(note, task);
    }

    final used = <String>{};
    final notes = [
      for (final r in noteRows)
        () {
          final id = r.read<String>('id');
          final mine = {
            for (final t in taskIds[id] ?? const <String>{})
              if (liveTasks.containsKey(t)) t,
          };
          used.addAll(mine);
          return NoteGraphNote(
            id: id,
            title: r.read<String>('title'),
            folderId: r.read<String?>('folder_id'),
            tagIds: tags[id] ?? const {},
            taskIds: mine,
          );
        }(),
    ];
    final sortedLinks = links.toList()
      ..sort((a, b) {
        final c = a.from.compareTo(b.from);
        return c != 0 ? c : a.to.compareTo(b.to);
      });
    return NoteGraphSnapshot(
      notes: notes,
      tasks: [for (final id in (used.toList()..sort())) liveTasks[id]!],
      noteLinks: sortedLinks,
    );
  }

  /// Live query: re-emits when a note, a tag membership, a link or a task
  /// changes.
  Stream<NoteGraphSnapshot> watchSnapshot() => liveRead(
        _db,
        [
          _db.notes,
          _db.noteTags,
          _db.noteTaskLinks,
          _db.noteLinkIndex,
          _db.tasks,
          _db.tags,
        ],
        snapshot,
      );
}
