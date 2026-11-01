/// An Undo toast that survives the widget which started the action.
///
/// Archiving, moving or deleting an item removes its row, so the menu button
/// (and the `WidgetRef` it holds) is gone by the time the write returns.
/// `showUndoToast` reads the ref and the context at that moment; this captures
/// what the toast needs up front (the overlay, the localisations, the undo
/// stack) and shows it later.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqlite3/sqlite3.dart' show SqliteException;
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/undo/undo_service.dart';
import '../../l10n/l10n.dart';

class UndoToaster {
  UndoToaster(BuildContext context, WidgetRef ref)
      : _scope = TfOverlayScope.maybeOf(context),
        _l10n = context.l10n,
        _service = ref.read(undoServiceProvider);

  final TfOverlayController? _scope;
  final AppLocalizations _l10n;
  final UndoService _service;

  /// Records [undo] and shows [message] with an Undo button.
  void show({
    required String message,
    required UndoAction undo,
    String? debugLabel,
  }) {
    final scope = _scope;
    if (scope == null) return;
    final entry = _service.record(undo, debugLabel: debugLabel);
    scope.showToast(
      TfToastData(
        message: message,
        dismissLabel: _l10n.commonDismiss,
        actionLabel: _l10n.undoAction,
        onAction: () {
          unawaited(() async {
            final result = await _service.undo(entry);
            showUndoResult(scope, _l10n, result);
          }());
        },
      ),
    );
  }
}

/// Undoes a soft delete of [table]/[id] through [TombstoneService.restore],
/// pinned to [deleteHlc] (what the delete stamped). Wrapped in
/// [UndoGuard.ifUnchanged]: a row edited or deleted again since, or one whose
/// parent is still deleted, makes the undo decline with the localised "it
/// changed" message instead of failing or reviving an orphan.
UndoAction guardedRestore(
  TombstoneService tombstones,
  String table,
  String id, {
  required String? deleteHlc,
  bool unlinkDeadParents = false,
  Future<void> Function()? after,
  Future<void> Function()? inTransaction,
}) {
  return UndoGuard.ifUnchanged(
    stillMatches: () async => deleteHlc != null,
    undo: () async {
      await mapRestoreErrors(
        () => tombstones.restore(
          table,
          id,
          expectedHlc: deleteHlc!,
          unlinkDeadParents: unlinkDeadParents,
          inTransaction: inTransaction,
        ),
      );
      await after?.call();
    },
  );
}

/// Runs a restore, turning its expected refusals into [UndoRefused]: a changed
/// row, a dead parent, a uniqueness clash (including one only the database
/// notices) and a second restore of a row that is already back.
Future<void> mapRestoreErrors(Future<Object?> Function() restore) async {
  try {
    await restore();
  } on RestoreRefused catch (e) {
    throw UndoRefused(_refusalKind(e.reason));
  } on RestoreBlocked {
    throw const UndoRefused();
  } on SqliteException catch (e) {
    // The transaction rolled back, nothing changed.
    if (e.resultCode == 19) throw const UndoRefused();
    rethrow;
  } on StateError {
    throw const UndoRefused(UndoRefusal.gone);
  }
}

UndoRefusal _refusalKind(RestoreRefusalReason reason) => switch (reason) {
      RestoreRefusalReason.tagNameTaken => UndoRefusal.tagNameTaken,
      _ => UndoRefusal.changed,
    };
