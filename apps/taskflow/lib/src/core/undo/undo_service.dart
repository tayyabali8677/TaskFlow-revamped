/// Undo for destructive and bulk actions (03 section 2.4: a toast with Undo,
/// never over its subject).
///
/// A screen performs the write, then calls [UndoService.record] with a closure
/// that reverses it (a repository call: untombstone, restore the old values).
/// The closure runs at most once, however it is reached (the toast button, a
/// keyboard shortcut later), and the stack is bounded so a long session does
/// not keep every closure alive.
///
/// Rules a closure must follow:
///  * it goes through repositories, so the reversal is itself stamped and
///    synced like any edit;
///  * it checks whether the data still matches what the action produced if a
///    stale undo could clobber a newer edit (the repositories' conflict
///    behaviour is the reference);
///  * it throws on failure. The service reports the error and the toast says
///    the change could not be undone; nothing is ever shown as undone that
///    was not.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../errors/error_reporter.dart';

/// The reversal of one action.
typedef UndoAction = Future<void> Function();

/// A recorded action. Opaque to callers except for [id].
@immutable
final class UndoEntry {
  const UndoEntry._(this.id, this.debugLabel, this._action);

  /// Unique within one [UndoService].
  final int id;

  /// Developer label for logs and tests, never shown to the user.
  final String? debugLabel;
  final UndoAction _action;
}

/// How an undo ended.
enum UndoResult {
  /// The closure ran and finished.
  done,

  /// The closure threw. The failure was reported; the entry is gone.
  failed,

  /// Nothing to undo: already undone, evicted by the bound, or cleared.
  gone,
}

/// A bounded stack of undo closures.
class UndoService extends ChangeNotifier {
  UndoService({this.capacity = 20, void Function(Object, StackTrace)? onError})
      : assert(capacity > 0),
        _onError = onError;

  /// The most entries kept. Recording one more drops the oldest.
  final int capacity;
  final void Function(Object error, StackTrace stackTrace)? _onError;

  final List<UndoEntry> _stack = [];
  int _nextId = 1;
  bool _disposed = false;

  int get length => _stack.length;
  bool get canUndo => _stack.isNotEmpty;

  /// Whether [entry] is still undoable.
  bool contains(UndoEntry entry) => _stack.any((e) => e.id == entry.id);

  /// Pushes [action]. Returns the entry, to hand to [undo].
  UndoEntry record(UndoAction action, {String? debugLabel}) {
    final entry = UndoEntry._(_nextId++, debugLabel, action);
    _stack.add(entry);
    if (_stack.length > capacity) {
      _stack.removeRange(0, _stack.length - capacity);
    }
    _notify();
    return entry;
  }

  /// Runs the reversal of [entry]. The entry leaves the stack first, so a
  /// second call (a double tap, the toast and a shortcut) is [UndoResult.gone].
  Future<UndoResult> undo(UndoEntry entry) async {
    final index = _stack.indexWhere((e) => e.id == entry.id);
    if (index < 0) return UndoResult.gone;
    final taken = _stack.removeAt(index);
    _notify();
    try {
      await taken._action();
      return UndoResult.done;
    } catch (error, stack) {
      _onError?.call(error, stack);
      return UndoResult.failed;
    }
  }

  /// Undoes the newest entry; [UndoResult.gone] when the stack is empty.
  Future<UndoResult> undoLast() =>
      _stack.isEmpty ? Future.value(UndoResult.gone) : undo(_stack.last);

  /// Forgets everything (sign-out, restore from backup: the closures would
  /// refer to rows that no longer exist).
  void clear() {
    if (_stack.isEmpty) return;
    _stack.clear();
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stack.clear();
    super.dispose();
  }
}

/// The app's undo stack. One per scope, so a restore that rebuilds the scope
/// also drops stale closures.
final undoServiceProvider = Provider<UndoService>((ref) {
  final reporter = ref.watch(errorReporterProvider);
  final service = UndoService(
    onError: (error, stack) => reporter.report(error, stack, where: 'undo'),
  );
  ref.onDispose(service.dispose);
  return service;
});

/// Shows a toast with Undo for an action that has just been performed.
///
/// Call it after the write succeeded. [undo] is recorded on the shared
/// [UndoService]; the toast's button runs it and, if it throws, replaces the
/// toast with an error toast. The entry outlives the toast (it stays undoable
/// until the stack bound drops it), so a shortcut can still reach it.
///
/// Returns the entry, or null when no `TfOverlayScope` is mounted.
UndoEntry? showUndoToast(
  BuildContext context,
  WidgetRef ref, {
  required String message,
  required UndoAction undo,
  String? debugLabel,
  GlobalKey? subject,
}) {
  final scope = TfOverlayScope.maybeOf(context);
  if (scope == null) return null;
  final l10n = context.l10n;
  final service = ref.read(undoServiceProvider);
  final entry = service.record(undo, debugLabel: debugLabel);
  scope.showToast(
    TfToastData(
      message: message,
      dismissLabel: l10n.commonDismiss,
      actionLabel: l10n.undoAction,
      subject: subject,
      onAction: () {
        unawaited(() async {
          final result = await service.undo(entry);
          if (result == UndoResult.failed) {
            scope.showToast(
              TfToastData(
                message: l10n.undoFailed,
                dismissLabel: l10n.commonDismiss,
                kind: TfToastKind.error,
              ),
            );
          }
        }());
      },
    ),
  );
  return entry;
}
