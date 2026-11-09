/// An undo and redo stack for a canvas (P7-T15), kept in memory only.
///
/// A command knows how to reverse and repeat itself against the data. A
/// reversal may be refused (the item was changed elsewhere since): the command
/// then drops out of the stack instead of overwriting the newer value.
library;

/// One undoable step.
abstract interface class HistoryCommand {
  /// What the step did, for a message ("Move note").
  String get label;

  /// Reverses the step. False when it must not (the data moved on): nothing
  /// was written.
  Future<bool> undo();

  /// Repeats the step. False when it must not.
  Future<bool> redo();
}

enum HistoryOutcome { done, refused, failed, nothing }

/// The stack. [capacity] steps are kept; the oldest fall off.
final class CommandHistory {
  CommandHistory({this.capacity = 100}) : assert(capacity > 0);

  final int capacity;
  final List<HistoryCommand> _undo = [];
  final List<HistoryCommand> _redo = [];

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  int get undoDepth => _undo.length;
  int get redoDepth => _redo.length;
  String? get nextUndoLabel => _undo.isEmpty ? null : _undo.last.label;
  String? get nextRedoLabel => _redo.isEmpty ? null : _redo.last.label;

  /// Records a step that has just been done. Clears the redo side.
  void push(HistoryCommand command) {
    _undo.add(command);
    _redo.clear();
    if (_undo.length > capacity) _undo.removeAt(0);
  }

  /// Reverses the latest step. A thrown error leaves the step where it was
  /// (the person can try again); a refusal drops it.
  Future<HistoryOutcome> undo() async {
    if (_undo.isEmpty) return HistoryOutcome.nothing;
    final command = _undo.last;
    final bool ok;
    try {
      ok = await command.undo();
    } on Object {
      return HistoryOutcome.failed;
    }
    _undo.remove(command);
    if (!ok) return HistoryOutcome.refused;
    _redo.add(command);
    return HistoryOutcome.done;
  }

  Future<HistoryOutcome> redo() async {
    if (_redo.isEmpty) return HistoryOutcome.nothing;
    final command = _redo.last;
    final bool ok;
    try {
      ok = await command.redo();
    } on Object {
      return HistoryOutcome.failed;
    }
    _redo.remove(command);
    if (!ok) return HistoryOutcome.refused;
    _undo.add(command);
    return HistoryOutcome.done;
  }

  void clear() {
    _undo.clear();
    _redo.clear();
  }
}
