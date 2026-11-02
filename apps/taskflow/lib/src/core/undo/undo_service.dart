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
///  * it refuses to run when its data changed since (see [UndoGuard]) by
///    throwing [UndoRefused];
///  * it throws on failure. The service reports the error and the toast says
///    the change could not be undone; nothing is ever shown as undone that
///    was not.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../errors/error_reporter.dart';

/// The reversal of one action.
typedef UndoAction = Future<void> Function();

/// Thrown by an undo closure (usually through [UndoGuard]) that decided the
/// data changed since the action, so reversing it could clobber a newer edit.
/// Not an error: the service reports [UndoResult.refused] and nothing is
/// written to the error log.
class UndoRefused implements Exception {
  const UndoRefused([this.kind = UndoRefusal.changed]);

  final UndoRefusal kind;
}

/// Why an undo declined, so the toast can say it precisely.
enum UndoRefusal {
  /// The data changed since (the generic message).
  changed,

  /// A tag with the same name exists now.
  tagNameTaken,

  /// The thing is already back (a second undo): nothing to say.
  gone,
}

/// Guards for undo closures.
abstract final class UndoGuard {
  /// [undo], but only if [stillMatches] says the data is as the action left
  /// it; otherwise throws [UndoRefused] before changing anything.
  static UndoAction ifUnchanged({
    required Future<bool> Function() stillMatches,
    required UndoAction undo,
  }) =>
      () async {
        if (!await stillMatches()) throw const UndoRefused();
        await undo();
      };

  /// A [stillMatches] check for one row: the row's current HLC (null when it
  /// is gone) must equal [expected], the HLC the action stamped on it.
  static Future<bool> Function() sameHlc({
    required String expected,
    required Future<String?> Function() current,
  }) =>
      () async => await current() == expected;

  /// All of [checks] must hold (a bulk action touching several rows).
  static Future<bool> Function() all(
    Iterable<Future<bool> Function()> checks,
  ) =>
      () async {
        for (final check in checks) {
          if (!await check()) return false;
        }
        return true;
      };
}

/// A recorded action. Opaque to callers except for [id].
@immutable
final class UndoEntry {
  const UndoEntry._(this.id, this.debugLabel, this._action, this.validUntil);

  /// Unique within one [UndoService].
  final int id;

  /// Developer label for logs and tests, never shown to the user.
  final String? debugLabel;
  final UndoAction _action;

  /// After this instant the entry cannot be undone.
  final DateTime validUntil;
}

/// How an undo ended.
enum UndoResult {
  /// The closure ran and finished.
  done,

  /// The closure threw. The failure was reported; the entry is gone.
  failed,

  /// The closure declined because the data changed since (see [UndoGuard]).
  /// Nothing was written.
  refused,

  /// The entry outlived its validity and was dropped without running.
  expired,

  /// Nothing to undo: already undone, evicted by the bound, or cleared.
  gone,

  /// Refused because a tag with that name exists now.
  refusedTagNameTaken,
}

/// A bounded stack of undo closures.
class UndoService extends ChangeNotifier {
  UndoService({
    this.capacity = 20,
    this.validity = const Duration(minutes: 10),
    DateTime Function()? clock,
    void Function(Object, StackTrace)? onError,
  })  : assert(capacity > 0),
        _clock = clock ?? DateTime.now,
        _onError = onError;

  /// The most entries kept. Recording one more drops the oldest.
  final int capacity;

  /// How long a new entry stays undoable unless `record` says otherwise. An
  /// hour-old action must not be resurrected by a stray shortcut.
  final Duration validity;
  final DateTime Function() _clock;
  final void Function(Object error, StackTrace stackTrace)? _onError;

  final List<UndoEntry> _stack = [];
  int _nextId = 1;
  bool _disposed = false;

  /// Entries still undoable.
  int get length {
    _pruneExpired();
    return _stack.length;
  }

  bool get canUndo => length > 0;

  /// Whether [entry] is still undoable (recorded, not undone, not expired).
  bool contains(UndoEntry entry) {
    _pruneExpired();
    return _stack.any((e) => e.id == entry.id);
  }

  void _pruneExpired() {
    final now = _clock();
    final before = _stack.length;
    _stack.removeWhere((e) => !now.isBefore(e.validUntil));
    if (_stack.length != before) _notify();
  }

  /// Pushes [action], undoable for [validFor] (default [validity]). Returns the
  /// entry, to hand to [undo].
  UndoEntry record(
    UndoAction action, {
    String? debugLabel,
    Duration? validFor,
  }) {
    _pruneExpired();
    final entry = UndoEntry._(
      _nextId++,
      debugLabel,
      action,
      _clock().add(validFor ?? validity),
    );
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
    if (!_clock().isBefore(taken.validUntil)) return UndoResult.expired;
    try {
      await taken._action();
      return UndoResult.done;
    } on UndoRefused catch (r) {
      return switch (r.kind) {
        UndoRefusal.changed => UndoResult.refused,
        UndoRefusal.tagNameTaken => UndoResult.refusedTagNameTaken,
        UndoRefusal.gone => UndoResult.gone,
      };
    } catch (error, stack) {
      _onError?.call(error, stack);
      return UndoResult.failed;
    }
  }

  /// Undoes the newest entry; [UndoResult.gone] when the stack is empty.
  /// Expired entries are skipped, never run.
  Future<UndoResult> undoLast() {
    _pruneExpired();
    return _stack.isEmpty ? Future.value(UndoResult.gone) : undo(_stack.last);
  }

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
    clock: ref.watch(clockProvider),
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
  Duration? validFor,
  GlobalKey? subject,
}) {
  final scope = TfOverlayScope.maybeOf(context);
  if (scope == null) return null;
  final l10n = context.l10n;
  final service = ref.read(undoServiceProvider);
  final entry =
      service.record(undo, debugLabel: debugLabel, validFor: validFor);
  scope.showToast(
    TfToastData(
      message: message,
      dismissLabel: l10n.commonDismiss,
      actionLabel: l10n.undoAction,
      subject: subject,
      onAction: () {
        unawaited(() async {
          final result = await service.undo(entry);
          showUndoResult(scope, l10n, result);
        }());
      },
    ),
  );
  return entry;
}

/// Tells the user how an undo ended: nothing for [UndoResult.done] when the
/// toast's own button was pressed (the change is its own feedback), and a
/// message for every other outcome.
void showUndoResult(
  TfOverlayController scope,
  AppLocalizations l10n,
  UndoResult result, {
  bool confirmDone = false,
}) {
  final message = switch (result) {
    UndoResult.failed => l10n.undoFailed,
    UndoResult.refused => l10n.undoChanged,
    UndoResult.refusedTagNameTaken => l10n.undoTagNameTaken,
    UndoResult.expired => l10n.undoExpired,
    UndoResult.done => confirmDone ? l10n.undoDone : null,
    UndoResult.gone => null,
  };
  if (message == null) return;
  scope.showToast(
    TfToastData(
      message: message,
      dismissLabel: l10n.commonDismiss,
      kind: switch (result) {
        UndoResult.failed => TfToastKind.error,
        UndoResult.done => TfToastKind.success,
        _ => TfToastKind.warning,
      },
    ),
  );
}
