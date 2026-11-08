/// Everything the notes screens write, in one place (S-51, S-53).
///
/// All writes go through the note and folder repositories, which stamp and
/// filter tombstones; nothing here touches sync columns or the database. Each
/// action reports a failure through `runWrite` (a toast, never exception
/// text). Deleting a note or a folder and moving a note offer a **guarded**
/// Undo: it runs only if what the action wrote is still as the action left it
/// (compared by hlc, or refused by the repository).
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/notes_providers.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../projects/undo_toaster.dart';

class NotesActions {
  /// The repositories are read once, here: an action ends after the row that
  /// started it is gone, when `ref` can no longer be used.
  NotesActions(this.context, this.ref)
      : _notes = ref.read(noteRepositoryProvider),
        _folders = ref.read(noteFolderRepositoryProvider);

  /// A context that outlives the rows (the screen's).
  final BuildContext context;
  final WidgetRef ref;

  final NoteRepository _notes;
  final NoteFolderRepository _folders;

  String _title(NoteRow note) =>
      note.title.trim().isEmpty ? context.l10n.notesUntitled : note.title;

  /// Creates an empty note in [folderId]; returns its id, or null when the
  /// write failed.
  Future<String?> createNote({String? folderId}) async {
    NoteRow? created;
    final ok = await runWrite(
      context,
      ref,
      where: 'notes.create',
      write: () async => created = await _notes.create(folderId: folderId),
    );
    return ok ? created?.id : null;
  }

  Future<bool> setPinned(NoteRow note, bool pinned) => runWrite(
        context,
        ref,
        where: 'notes.pin',
        write: () async {
          await _notes.pin(note.id, pinned: pinned);
        },
      );

  /// Copies [note] (body, tags, folder) as "<title> (copy)". Returns the
  /// copy's id.
  Future<String?> duplicate(NoteRow note) async {
    final title = context.l10n.notesDuplicateTitle(_title(note));
    NoteRow? copy;
    final ok = await runWrite(
      context,
      ref,
      where: 'notes.duplicate',
      write: () async => copy = await _notes.duplicate(note.id, title: title),
    );
    return ok ? copy?.id : null;
  }

  /// Moves [note] to [folderId] (null: the top level), with a guarded Undo.
  Future<bool> moveNote(
    NoteRow note,
    String? folderId, {
    required String folderName,
  }) async {
    if (note.folderId == folderId) return true;
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final notes = _notes;
    final from = note.folderId;
    NoteRow? moved;
    final ok = await runWrite(
      context,
      ref,
      where: 'notes.move',
      write: () async => moved = await notes.move(note.id, folderId),
    );
    if (!ok || moved == null) return ok;
    final hlc = moved!.hlc;
    toaster.show(
      message: l10n.notesMovedToast(folderName),
      debugLabel: 'notes.move',
      undo: UndoGuard.ifUnchanged(
        stillMatches: UndoGuard.sameHlc(
          expected: hlc,
          current: () async => (await notes.find(note.id))?.hlc,
        ),
        undo: () async {
          // The old folder may be gone meanwhile: the note then goes to the
          // top level rather than the undo failing.
          final back = from != null && await _folders.find(from) != null
              ? from
              : null;
          await notes.move(note.id, back);
        },
      ),
    );
    return true;
  }

  /// Deletes [note] after the person confirmed; offers a guarded Undo.
  Future<bool> deleteNote(NoteRow note) async {
    final l10n = context.l10n;
    final counts = await _notes.deleteCounts(note.id);
    if (!context.mounted) return false;
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.notesDeleteTitle(_title(note)),
      message: l10n.notesDeleteBody,
      confirmLabel: l10n.notesDeleteConfirm,
      cancelLabel: l10n.notesDeleteKeep,
      consequences: [
        TfConsequence(
          label: l10n.notesDeleteVersions,
          count: '${counts.byTable['note_versions'] ?? 0}',
        ),
      ],
    );
    if (!confirmed || !context.mounted) return false;
    final toaster = UndoToaster(context, ref);
    final notes = _notes;
    SubtreeCounts? result;
    final ok = await runWrite(
      context,
      ref,
      where: 'notes.delete',
      write: () async => result = await notes.delete(note.id),
    );
    if (!ok) return false;
    final deleteHlc = result?.deleteHlc;
    toaster.show(
      message: l10n.notesDeletedToast,
      debugLabel: 'notes.delete',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => deleteHlc != null,
        undo: () => mapRestoreErrors(
          () => notes.restore(note.id, expectedHlc: deleteHlc!),
        ),
      ),
    );
    return true;
  }

  // ── folders ─────────────────────────────────────────────────────────────

  Future<NoteFolderData?> createFolder(
    String name, {
    String? parentId,
    String? colour,
  }) async {
    NoteFolderData? created;
    final ok = await runWrite(
      context,
      ref,
      where: 'notes.folderCreate',
      write: () async => created = await _folders.create(
        name: name,
        parentId: parentId,
        colour: colour,
      ),
    );
    return ok ? created : null;
  }

  Future<bool> updateFolder(
    String id, {
    String? name,
    Value<String?> colour = const Value.absent(),
  }) =>
      runWrite(
        context,
        ref,
        where: 'notes.folderUpdate',
        write: () async {
          await _folders.update(
            id,
            name: name == null ? const Value.absent() : Value(name),
            colour: colour,
          );
        },
      );

  /// Moves a folder under [parentId] (null: the top level). A move that would
  /// put a folder inside itself or one of its subfolders is refused with a
  /// message and writes nothing.
  Future<bool> moveFolder(
    FolderTree tree,
    String id,
    String? parentId,
  ) async {
    final l10n = context.l10n;
    if (tree.parentOf(id) == parentId) return true;
    if (!tree.canMove(id, parentId)) {
      TfOverlayScope.maybeOf(context)?.showToast(
        TfToastData(
          message: l10n.notesFolderCycle,
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.error,
        ),
      );
      return false;
    }
    return runWrite(
      context,
      ref,
      where: 'notes.folderMove',
      write: () async {
        await _folders.move(id, parentId);
      },
    );
  }

  /// Moves [id] one place up ([delta] -1) or down (1) among [siblings].
  Future<bool> reorderFolder(
    String? parentId,
    List<String> siblings,
    String id,
    int delta,
  ) {
    final order = [...siblings];
    final from = order.indexOf(id);
    final to = from + delta;
    if (from < 0 || to < 0 || to >= order.length) return Future.value(true);
    order
      ..removeAt(from)
      ..insert(to, id);
    return runWrite(
      context,
      ref,
      where: 'notes.folderReorder',
      write: () => _folders.reorder(parentId, order),
    );
  }

  /// Deletes a folder after a confirmation that says what happens to its
  /// notes (they move to the top level, none is deleted); guarded Undo.
  Future<bool> deleteFolder(
    FolderTree tree,
    NoteFolderData folder, {
    required int noteCount,
  }) async {
    final l10n = context.l10n;
    final subfolders = tree.childrenOf(folder.id).length;
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.notesFolderDeleteTitle(folder.name),
      message: l10n.notesFolderDeleteBody,
      confirmLabel: l10n.notesFolderDeleteConfirm,
      cancelLabel: l10n.notesFolderDeleteKeep,
      consequences: [
        TfConsequence(
          label: l10n.notesFolderDeleteNotesMoved,
          count: '$noteCount',
        ),
        if (subfolders > 0)
          TfConsequence(
            label: l10n.notesFolderDeleteFoldersMoved,
            count: '$subfolders',
          ),
      ],
    );
    if (!confirmed || !context.mounted) return false;
    final toaster = UndoToaster(context, ref);
    final folders = _folders;
    FolderDeleteResult? result;
    final ok = await runWrite(
      context,
      ref,
      where: 'notes.folderDelete',
      write: () async => result = await folders.delete(folder.id),
    );
    if (!ok || result == null) return ok;
    final done = result!;
    toaster.show(
      message: l10n.notesFolderDeletedToast(folder.name),
      debugLabel: 'notes.folderDelete',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => true,
        undo: () => mapRestoreErrors(() => folders.restoreDeleted(done)),
      ),
    );
    return true;
  }
}
