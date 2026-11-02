/// The P5 tables (schema v7): notes with folders, versions, tags and task
/// links; the reading list; templates with their items; and the local-only
/// link index. (`notes_fts`, the search index, is an FTS5 virtual table and is
/// created by raw SQL in `database.dart`; Drift cannot declare one.)
///
/// The rules of `tables.dart` and `tables_p4.dart` apply unchanged:
/// synchronisable children are `ON DELETE RESTRICT` with `COLLATE BINARY` on
/// every id and reference, uniqueness among live rows is a partial index in
/// `database.dart`, and derived values are never columns (word count, excerpt,
/// backlink count, link count: Class 3, computed from the body by tf_domain).
///
/// **Soft references.** `note_folders.parent_id`, `notes.folder_id` and
/// `reading_items.converted_task_id` are plain nullable ids with NO foreign
/// key, for the reason recorded as P4-D1: the sync store applies a batch with
/// foreign keys deferred, and only cascading edges are held back until their
/// parent arrives, so a restrict key to a row that has not arrived yet (made
/// on a third device) would fail the whole batch at commit; it would also
/// stop the garbage collector purging a tombstone that a concurrent write
/// still names. Readers treat a reference to a missing or deleted row as "no
/// reference" (a note in a deleted folder is at the root), and a folder cycle
/// built by two devices is broken by `FolderTree`, which every reader uses.
library;

import 'package:drift/drift.dart';

import 'converters.dart';
import 'sync_columns.dart';

// ─── Notes ────────────────────────────────────────────────────────────────

/// A folder of notes. Class 1. Collapse state is a per-device preference, not
/// a column. Deleting a folder moves its notes to the root and its child
/// folders up to its own parent, then tombstones the folder alone
/// (`NoteFolderRepository.delete`).
@DataClassName('NoteFolderData')
class NoteFolders extends Table with SyncColumns {
  TextColumn get name => text()();

  /// The folder this one sits in; null is the root. A soft reference (see the
  /// library comment).
  TextColumn get parentId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();

  TextColumn get icon => text().nullable()();
  TextColumn get colour => text().nullable()();

  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  List<String> get customConstraints => [
        'CHECK (position >= 0)',
        'CHECK (parent_id IS NULL OR parent_id <> id)',
      ];
}

/// A note. Class 1 for the metadata, with [body] as a Class 6 long-text
/// column: two devices editing the body keep the later write and the loser
/// lands in `sync_conflict` (never lost).
@DataClassName('NoteRow')
class Notes extends Table with SyncColumns {
  /// The folder; null is the root. A soft reference.
  TextColumn get folderId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();

  TextColumn get title => text().withDefault(const Constant(''))();

  TextColumn get icon => text().nullable()();
  TextColumn get colour => text().nullable()();
  BoolColumn get pinned => boolean().withDefault(const Constant(false))();

  /// The document, stored as [bodyFormat] says (`delta_v1`: Delta JSON, read
  /// by `NoteDocument`). Class 6.
  TextColumn get body =>
      text().withDefault(const Constant('[{"insert":"\\n"}]'))();

  TextColumn get bodyFormat => text().withDefault(const Constant('delta_v1'))();

  /// Wall-clock millis the note was created at (display).
  IntColumn get createdAt => integer()();

  @override
  List<String> get customConstraints => ["CHECK (body_format <> '')"];
}

/// A snapshot of a note (history, S-54). Class 2: append-only. A person
/// deleting a version is a tombstone; the content columns never change after
/// the append.
@DataClassName('NoteVersionRow')
class NoteVersions extends Table with SyncColumns {
  TextColumn get noteId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES notes(id) ON DELETE RESTRICT')();

  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get body => text()();
  TextColumn get bodyFormat => text().withDefault(const Constant('delta_v1'))();

  /// Wall-clock millis the snapshot was taken at.
  IntColumn get savedAt => integer()();

  /// `autosave`, `manual`, `pre_restore` or `conflict_loser`
  /// (`VersionReason.dbValue`).
  TextColumn get reason => text()();

  @override
  List<String> get customConstraints => [
        "CHECK (reason IN ('autosave', 'manual', 'pre_restore', "
            "'conflict_loser'))",
        'CHECK (saved_at >= 0)',
      ];
}

/// A tag on a note. Class 5 membership; id `noteTagId`.
@DataClassName('NoteTagRow')
class NoteTags extends Table with SyncColumns {
  TextColumn get noteId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES notes(id) ON DELETE RESTRICT')();
  TextColumn get tagId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES tags(id) ON DELETE RESTRICT')();
}

/// "This note is about that task". Class 5 membership; id `noteTaskLinkId`.
/// Links found in the body (`taskflow://task/<id>`) are NOT rows here: they
/// are derived (`note_link_index`). A row here is a link the person made on
/// purpose, and it follows the task (a deleted task takes its links with it).
@DataClassName('NoteTaskLinkRow')
class NoteTaskLinks extends Table with SyncColumns {
  TextColumn get noteId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES notes(id) ON DELETE RESTRICT')();
  TextColumn get taskId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES tasks(id) ON DELETE RESTRICT')();
}

/// What each note's body points at, rebuilt from the bodies by
/// `NoteIndexer` (the backlink index). LOCAL-ONLY: derived, never synced and
/// never backed up. No foreign key and no tracking columns on purpose; rows
/// of a note that no longer exists are removed by the indexer.
@DataClassName('NoteLinkIndexRow')
class NoteLinkIndex extends Table {
  TextColumn get sourceNoteId =>
      text().customConstraint('NOT NULL COLLATE BINARY')();

  /// `note` or `task`.
  TextColumn get targetKind => text()();

  TextColumn get targetId =>
      text().customConstraint('NOT NULL COLLATE BINARY')();

  @override
  Set<Column<Object>> get primaryKey => {sourceNoteId, targetKind, targetId};

  @override
  List<String> get customConstraints =>
      ["CHECK (target_kind IN ('note', 'task'))"];
}

// ─── Reading list ─────────────────────────────────────────────────────────

/// Something to read. Class 1. The URL is stored raw and may be invalid: the
/// screen flags it, the database does not refuse it (SI S-57).
@DataClassName('ReadingItemRow')
class ReadingItems extends Table with SyncColumns {
  TextColumn get title => text()();
  TextColumn get url => text().nullable()();

  /// Class 6 long text.
  TextColumn get notes => text().nullable()();

  /// `to_read`, `reading`, `read` or `abandoned`.
  TextColumn get status => text().withDefault(const Constant('to_read'))();

  TextColumn get priority => text().map(const PriorityConverter()).nullable()();

  IntColumn get estMinutes => integer().nullable()();

  /// 1 to 5 once read.
  IntColumn get rating => integer().nullable()();

  IntColumn get addedAt => integer()();

  /// Wall-clock millis of the last status change (when it was finished, once
  /// the status is `read`); null until the status first changes.
  IntColumn get statusChangedAt => integer().nullable()();

  /// The task made from this item. A soft reference (see the library
  /// comment): the id of a task that has since been deleted still reads as
  /// "was converted", the screen then offers nothing to open.
  TextColumn get convertedTaskId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();

  @override
  List<String> get customConstraints => [
        "CHECK (status IN ('to_read', 'reading', 'read', 'abandoned'))",
        'CHECK (est_minutes IS NULL OR est_minutes >= 0)',
        'CHECK (rating IS NULL OR (rating >= 1 AND rating <= 5))',
      ];
}

/// A tag on a reading item. Class 5 membership; id `readingItemTagId`.
@DataClassName('ReadingItemTagRow')
class ReadingItemTags extends Table with SyncColumns {
  TextColumn get readingItemId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES reading_items(id) ON DELETE RESTRICT')();
  TextColumn get tagId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES tags(id) ON DELETE RESTRICT')();
}

// ─── Templates ────────────────────────────────────────────────────────────

/// A template of tasks, a project or a note. Class 1.
///
/// The built-in ones are rows too, with a deterministic id derived from their
/// key (`builtinTemplateId`) and `is_builtin` set: every device that seeds them
/// writes the same rows, which merge to the same content. The repository never
/// edits or deletes a built-in (duplicate it to change it).
@DataClassName('TemplateRow')
class Templates extends Table with SyncColumns {
  /// `task`, `project` or `note`.
  TextColumn get kind => text()();

  TextColumn get name => text()();
  TextColumn get emoji => text().nullable()();

  /// Class 6 long text.
  TextColumn get description => text().nullable()();

  TextColumn get category => text().nullable()();
  TextColumn get defaultPriority =>
      text().map(const PriorityConverter()).nullable()();
  IntColumn get estimatedDays => integer().nullable()();

  /// A note template's document (Class 6), stored as [bodyFormat] says.
  /// Null for task and project templates.
  TextColumn get body => text().nullable()();
  TextColumn get bodyFormat => text().withDefault(const Constant('delta_v1'))();

  BoolColumn get isBuiltin => boolean().withDefault(const Constant(false))();

  /// The stable key of a built-in (`weekly-review`), null for custom ones.
  TextColumn get builtinKey => text().nullable()();

  @override
  List<String> get customConstraints => [
        "CHECK (kind IN ('task', 'project', 'note'))",
        'CHECK (estimated_days IS NULL OR estimated_days >= 0)',
        'CHECK (is_builtin = 0 OR builtin_key IS NOT NULL)',
        "CHECK (body_format <> '')",
      ];
}

/// One task or milestone of a template. Class 1. Built-in items have the
/// deterministic id `builtinTemplateItemId`.
@DataClassName('TemplateItemRow')
class TemplateItems extends Table with SyncColumns {
  TextColumn get templateId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES templates(id) ON DELETE RESTRICT')();

  /// `task` or `milestone`.
  TextColumn get itemKind => text().withDefault(const Constant('task'))();

  TextColumn get title => text()();

  /// Days after the start date the item is due.
  IntColumn get dayOffset => integer().withDefault(const Constant(0))();

  TextColumn get priority => text().map(const PriorityConverter()).nullable()();
  IntColumn get estimateMinutes => integer().nullable()();
  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  List<String> get customConstraints => [
        "CHECK (item_kind IN ('task', 'milestone'))",
        'CHECK (day_offset >= 0)',
        'CHECK (estimate_minutes IS NULL OR estimate_minutes >= 0)',
        'CHECK (position >= 0)',
      ];
}
