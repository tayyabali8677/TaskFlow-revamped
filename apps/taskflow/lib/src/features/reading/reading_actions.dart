/// Everything the reading list writes (S-57), in one place. Writes go through
/// `ReadingRepository`, which stamps and filters tombstones; a failure is
/// reported by `runWrite` (a toast, never exception text). Moving an item to
/// another status and deleting one offer a guarded Undo (compared by hlc, or
/// refused by the repository); converting to a task is atomic and idempotent
/// in the repository, so a second tap opens the task the first made.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/notes_providers.dart';
import '../../di/url_opener.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../projects/undo_toaster.dart';
import 'rating_dialog.dart';
import 'reading_item_form.dart';

String statusLabel(AppLocalizations l10n, ReadingStatus s) => switch (s) {
      ReadingStatus.toRead => l10n.readingStatusToRead,
      ReadingStatus.reading => l10n.readingStatusReading,
      ReadingStatus.read => l10n.readingStatusRead,
      ReadingStatus.abandoned => l10n.readingStatusAbandoned,
    };

class ReadingActions {
  /// The repository is read once, here: an action ends after the row that
  /// started it may be gone, when `ref` can no longer be used.
  ReadingActions(this.context, this.ref)
      : _repo = ref.read(readingRepositoryProvider),
        _opener = ref.read(urlOpenerProvider);

  /// A context that outlives the rows (the screen's).
  final BuildContext context;
  final WidgetRef ref;

  final ReadingRepository _repo;
  final UrlOpener _opener;

  /// Opens the form to add an item.
  Future<bool> add() async {
    final result = await showReadingItemForm(context);
    if (result == null || !context.mounted) return false;
    return runWrite(
      context,
      ref,
      where: 'reading.create',
      write: () async {
        await _repo.create(
          title: result.title,
          url: result.url,
          notes: result.notes,
          priority: result.priority,
          estMinutes: result.estMinutes,
          tagIds: result.tagIds,
        );
      },
    );
  }

  /// Opens the form on [item]; writes only what changed.
  Future<bool> edit(ReadingItemRow item) async {
    final tags = (await _repo.tagIdsOf(item.id)).toSet();
    if (!context.mounted) return false;
    final result = await showReadingItemForm(context, item: item, tagIds: tags);
    if (result == null || !context.mounted) return false;
    return runWrite(
      context,
      ref,
      where: 'reading.update',
      write: () async {
        await _repo.update(
          item.id,
          title: result.title == item.title
              ? const Value.absent()
              : Value(result.title),
          url:
              result.url == item.url ? const Value.absent() : Value(result.url),
          notes: result.notes == item.notes
              ? const Value.absent()
              : Value(result.notes),
          priority: result.priority == item.priority
              ? const Value.absent()
              : Value(result.priority),
          estMinutes: result.estMinutes == item.estMinutes
              ? const Value.absent()
              : Value(result.estMinutes),
        );
        if (result.tagIds.length != tags.length ||
            !result.tagIds.containsAll(tags)) {
          await _repo.setTags(item.id, result.tagIds);
        }
      },
    );
  }

  /// Moves [item] to [status] with a guarded Undo to where it was.
  Future<bool> moveTo(ReadingItemRow item, ReadingStatus status) async {
    if (item.status == status.dbValue) return true;
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final repo = _repo;
    final from = ReadingStatus.fromDb(item.status);
    final fromRating = item.rating;
    ReadingItemRow? moved;
    final ok = await runWrite(
      context,
      ref,
      where: 'reading.move',
      write: () async => moved = await repo.setStatus(item.id, status),
    );
    if (!ok || moved == null) return ok;
    final hlc = moved!.hlc;
    toaster.show(
      message: l10n.readingMovedToast(statusLabel(l10n, status)),
      debugLabel: 'reading.move',
      undo: UndoGuard.ifUnchanged(
        stillMatches: UndoGuard.sameHlc(
          expected: hlc,
          current: () async => (await repo.find(item.id))?.hlc,
        ),
        undo: () async {
          await repo.setStatus(
            item.id,
            from,
            rating: from == ReadingStatus.read ? fromRating : null,
          );
        },
      ),
    );
    return true;
  }

  /// Asks for an optional rating, then marks [item] read.
  Future<bool> markRead(ReadingItemRow item) async {
    final rating = await showRatingDialog(context, title: item.title);
    if (rating == null || !context.mounted) return false;
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final repo = _repo;
    final from = ReadingStatus.fromDb(item.status);
    ReadingItemRow? moved;
    final ok = await runWrite(
      context,
      ref,
      where: 'reading.markRead',
      write: () async => moved = await repo.setStatus(
        item.id,
        ReadingStatus.read,
        rating: rating.stars,
      ),
    );
    if (!ok || moved == null) return ok;
    final hlc = moved!.hlc;
    toaster.show(
      message: l10n.readingMovedToast(statusLabel(l10n, ReadingStatus.read)),
      debugLabel: 'reading.markRead',
      undo: UndoGuard.ifUnchanged(
        stillMatches: UndoGuard.sameHlc(
          expected: hlc,
          current: () async => (await repo.find(item.id))?.hlc,
        ),
        undo: () async {
          await repo.setStatus(item.id, from);
        },
      ),
    );
    return true;
  }

  /// Opens the item's link. A link that lacks only `https://` gets it; a link
  /// that cannot be opened says so.
  Future<void> open(ReadingItemRow item) async {
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    final fixed = UrlCheck.withScheme(item.url);
    final uri = fixed == null ? null : Uri.tryParse(fixed);
    final openable = uri != null &&
        (UrlCheck.of(fixed) == UrlValidity.valid) &&
        await _opener.open(uri);
    if (!openable) {
      scope?.showToast(
        TfToastData(
          message: l10n.readingLinkFailed,
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.error,
        ),
      );
    }
  }

  /// Makes a task from [item] (or finds the one it already made).
  Future<void> convert(ReadingItemRow item) async {
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    ReadingConversion? result;
    final ok = await runWrite(
      context,
      ref,
      where: 'reading.convert',
      write: () async => result = await _repo.convertToTask(item.id),
    );
    final done = result;
    if (!ok || done == null) return;
    scope?.showToast(
      TfToastData(
        message: done.created
            ? l10n.readingConvertedToast(item.title)
            : l10n.readingConvertedAlready,
        dismissLabel: l10n.commonDismiss,
        actionLabel: l10n.readingOpenTask,
        onAction: () {
          if (context.mounted) TaskDetailRoute(done.task.id).go(context);
        },
      ),
    );
  }

  /// Opens the task [item] was converted into.
  void openTask(ReadingItemRow item) {
    final id = item.convertedTaskId;
    if (id != null && context.mounted) TaskDetailRoute(id).go(context);
  }

  /// Deletes [item] with a guarded Undo.
  Future<bool> delete(ReadingItemRow item) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final repo = _repo;
    SubtreeCounts? result;
    final ok = await runWrite(
      context,
      ref,
      where: 'reading.delete',
      write: () async => result = await repo.delete(item.id),
    );
    if (!ok) return false;
    final hlc = result?.deleteHlc;
    toaster.show(
      message: l10n.readingDeletedToast,
      debugLabel: 'reading.delete',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => hlc != null,
        undo: () => mapRestoreErrors(
          () => repo.restore(item.id, expectedHlc: hlc!),
        ),
      ),
    );
    return true;
  }
}
