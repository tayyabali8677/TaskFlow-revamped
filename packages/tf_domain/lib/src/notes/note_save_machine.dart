/// The save state machine behind the note editor (S-52).
///
/// S-52 calls unsaved content "the highest-stakes error case in the app": a
/// failed save must be visible, must keep the content in memory, and must
/// offer a retry. Never a silent loss. This machine is that rule, with no UI,
/// no timer and no database in it. The caller injects the clock and the save
/// function, and decides when to call [flush] (a debounce timer, the app going
/// to the background, the editor closing).
///
/// ```
///   idle ──edit──▶ dirty ──flush──▶ saving ──ok──▶ saved
///                    ▲                 │              │
///                    └──edit while─────┤            edit
///                       saving         └──error──▶ failed ──retry──▶ saving
/// ```
///
/// - [content] is always the latest text the user typed, in every state.
/// - An edit during a save does not get lost or coalesced into the in-flight
///   write: when that write finishes the machine is dirty again and
///   [flush] saves the newer text too.
/// - After a failure the machine stays `failed` through further edits, so the
///   banner does not vanish just because the user kept typing. [retry] saves
///   the newest text.
/// - [close] reports whether it is safe to leave. If it is not, the UI shows
///   the unsaved changes dialog and the content is still in memory.
library;

enum NoteSaveStatus { idle, dirty, saving, saved, failed }

/// Thrown by a save function to say a retry cannot help (for example the note
/// was deleted on another device). Any other error is treated as retryable.
class NoteSaveRejected implements Exception {
  const NoteSaveRejected(this.message);
  final String message;

  @override
  String toString() => 'NoteSaveRejected: $message';
}

/// What a failed save looked like.
final class SaveFailure {
  const SaveFailure({
    required this.error,
    required this.attempts,
    required this.retryable,
    required this.at,
  });

  final Object error;

  /// Consecutive failed attempts since the last success.
  final int attempts;
  final bool retryable;
  final DateTime at;
}

/// Writes [content] durably. Throws on failure.
typedef NoteSaveFunction = Future<void> Function(String content);

final class NoteSaveMachine {
  NoteSaveMachine({
    required NoteSaveFunction save,
    DateTime Function()? clock,
    String initialContent = '',
    this.debounce = const Duration(seconds: 2),
  })  : _save = save,
        _clock = clock ?? DateTime.now,
        _content = initialContent,
        _lastSaved = initialContent;

  final NoteSaveFunction _save;
  final DateTime Function() _clock;

  /// How long after the last edit an autosave becomes due.
  final Duration debounce;

  String _content;
  String _lastSaved;
  NoteSaveStatus _status = NoteSaveStatus.idle;
  DateTime? _lastEditAt;
  DateTime? _lastSavedAt;
  SaveFailure? _failure;
  int _attempts = 0;
  Future<bool>? _inFlight;
  final List<void Function(NoteSaveStatus)> _listeners = [];

  /// The latest text, whatever the state.
  String get content => _content;

  /// The last text known to be stored.
  String get lastSavedContent => _lastSaved;

  NoteSaveStatus get status => _status;

  SaveFailure? get failure => _failure;

  DateTime? get lastSavedAt => _lastSavedAt;

  /// Whether there is text that is not stored yet.
  bool get hasUnsavedChanges => _content != _lastSaved;

  /// Safe to leave without losing anything.
  bool get canClose => !hasUnsavedChanges && _status != NoteSaveStatus.saving;

  void addListener(void Function(NoteSaveStatus) listener) =>
      _listeners.add(listener);

  void removeListener(void Function(NoteSaveStatus) listener) =>
      _listeners.remove(listener);

  /// Records new text from the editor.
  void edit(String content) {
    _content = content;
    _lastEditAt = _clock();
    if (_status == NoteSaveStatus.failed) {
      // Stay failed: the banner must not disappear while unsaved text exists.
      if (!hasUnsavedChanges) _setStatus(NoteSaveStatus.saved);
      return;
    }
    if (_status == NoteSaveStatus.saving) return; // handled when it ends
    if (hasUnsavedChanges) {
      _setStatus(NoteSaveStatus.dirty);
    } else {
      _setStatus(
        _lastSavedAt == null ? NoteSaveStatus.idle : NoteSaveStatus.saved,
      );
    }
  }

  /// Whether the debounce has elapsed since the last edit and there is
  /// something to save. A failed machine is not due: it waits for [retry].
  bool isAutosaveDue() {
    if (_status != NoteSaveStatus.dirty) return false;
    final edited = _lastEditAt;
    if (edited == null) return true;
    return !_clock().isBefore(edited.add(debounce));
  }

  /// Saves if [isAutosaveDue].
  Future<bool> autosaveIfDue() async => isAutosaveDue() ? flush() : true;

  /// Saves until everything typed is stored or a save fails. Resolves true
  /// when nothing unsaved remains. Safe to call repeatedly and concurrently:
  /// callers share the in-flight write.
  Future<bool> flush() {
    final running = _inFlight;
    if (running != null) {
      return running.then((ok) => ok && hasUnsavedChanges ? flush() : ok);
    }
    if (!hasUnsavedChanges) {
      if (_status == NoteSaveStatus.failed) _setStatus(NoteSaveStatus.saved);
      return Future.value(true);
    }
    final future = _run();
    _inFlight = future;
    return future.whenComplete(() => _inFlight = null);
  }

  /// Tries again after a failure. Does nothing, and returns false, when the
  /// last failure was not retryable or there was no failure.
  Future<bool> retry() {
    final f = _failure;
    if (_status != NoteSaveStatus.failed || f == null || !f.retryable) {
      return Future.value(false);
    }
    return flush();
  }

  /// Flushes for leaving the editor. True means it is safe to close; false
  /// means unsaved text remains (in [content]) and the UI must ask.
  Future<bool> close() async {
    await flush();
    return canClose;
  }

  Future<bool> _run() async {
    while (hasUnsavedChanges) {
      final snapshot = _content;
      _setStatus(NoteSaveStatus.saving);
      try {
        await _save(snapshot);
      } catch (error) {
        _attempts++;
        _failure = SaveFailure(
          error: error,
          attempts: _attempts,
          retryable: error is! NoteSaveRejected,
          at: _clock(),
        );
        _setStatus(NoteSaveStatus.failed);
        return false;
      }
      _lastSaved = snapshot;
      _lastSavedAt = _clock();
      _attempts = 0;
      _failure = null;
      // Loop: the user may have typed during the write.
    }
    _setStatus(NoteSaveStatus.saved);
    return true;
  }

  void _setStatus(NoteSaveStatus next) {
    if (_status == next) return;
    _status = next;
    for (final listener in List.of(_listeners)) {
      listener(next);
    }
  }
}
