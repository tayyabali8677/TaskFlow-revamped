/// Every write the whiteboard makes, one element at a time, with the undo
/// stack, the "Saved" status and the stale-write guard.
///
/// * **Per-element writes.** Each change is its own write of only the columns
///   that changed, so two devices editing different elements (or different
///   fields of one) merge.
/// * **hlc guard.** A move, resize or text edit carries the `hlc` of the row
///   as the person saw it; a row edited elsewhere since throws
///   `ElementChangedElsewhere`, nothing is written, and the element stays where
///   the newer value put it.
/// * **Undo and redo** are in memory only. A reversal is refused when the
///   element changed since (same guard) and says so; it never overwrites a
///   newer value.
/// * **Status.** Saving, saved, or failed with a retry that keeps the edit.
library;

import 'dart:async';
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'whiteboard_model.dart';

enum SaveState { idle, saving, saved, failed }

/// Why a write did not happen, for the message.
enum WbWriteFailure { changedElsewhere, error }

class WhiteboardEngine extends ChangeNotifier {
  WhiteboardEngine(this._repo, this.boardId, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final WhiteboardRepository _repo;
  final String boardId;
  final DateTime Function() _clock;
  final CommandHistory history = CommandHistory();

  SaveState _state = SaveState.idle;
  DateTime? _savedAt;

  /// Writes that failed and can be retried, oldest first. A later success
  /// never clears one of these.
  final List<Future<void> Function()> _failed = [];
  WbWriteFailure? lastFailure;
  Object? lastError;
  bool _disposed = false;

  SaveState get state => _state;
  DateTime? get savedAt => _savedAt;
  bool get canRetry => _failed.isNotEmpty;

  /// Hlc after our own last write, by element id: what an undo expects to find.
  final Map<String, String> _mine = {};

  void _set(SaveState s) {
    _state = s;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Runs one write with the status around it. Returns true when it was
  /// written. A failure keeps [op] for [retry].
  Future<bool> run(Future<void> Function() op) async {
    _set(SaveState.saving);
    try {
      await op();
      _savedAt = _clock();
      if (_failed.isEmpty) {
        lastFailure = null;
        _set(SaveState.saved);
      } else {
        // Another edit is still unsaved: do not say Saved.
        lastFailure = WbWriteFailure.error;
        _set(SaveState.failed);
      }
      return true;
    } on ElementChangedElsewhere catch (e) {
      lastFailure = WbWriteFailure.changedElsewhere;
      lastError = e;
      _set(SaveState.failed);
      return false;
    } on Object catch (e) {
      lastFailure = WbWriteFailure.error;
      lastError = e;
      _failed.add(op);
      _set(SaveState.failed);
      return false;
    }
  }

  /// Runs every failed write again, oldest first; keeps the ones that fail.
  Future<bool> retry() async {
    if (_failed.isEmpty) return false;
    final ops = [..._failed];
    _failed.clear();
    var all = true;
    for (final op in ops) {
      if (!await run(op)) all = false;
    }
    return all;
  }

  // ── creating ───────────────────────────────────────────────────────────

  Future<WbItem?> add({
    required String kind,
    required Rect rect,
    String text = '',
    WbTone tone = WbTone.neutral,
    List<double>? relativePoints,
    String? fromId,
    String? toId,
    String? refKind,
    String? refId,
    bool toBack = false,
    String label = '',
    bool record = true,
  }) async {
    WhiteboardElementRow? row;
    final ok = await run(() async {
      row = await _repo.addElement(
        boardId: boardId,
        kind: kind,
        x: rect.left,
        y: rect.top,
        w: rect.width,
        h: rect.height,
        content: text,
        styleJson: wbStyleJson(tone),
        pointsJson:
            relativePoints == null ? null : encodeStroke(relativePoints),
        fromElementId: fromId,
        toElementId: toId,
        refKind: refKind,
        refId: refId,
      );
      if (toBack) row = await _repo.sendToBack(row!.id);
    });
    if (!ok || row == null) return null;
    _mine[row!.id] = row!.hlc;
    if (record) history.push(_CreateCommand(this, row!.id, label));
    return wbItemOf(row!);
  }

  // ── editing ────────────────────────────────────────────────────────────

  /// Moves elements to new top-left positions in one write. [seen] holds the
  /// hlc each was drawn with.
  Future<bool> move(
    Map<String, Rect> to,
    Map<String, WbItem> seen, {
    String label = '',
  }) async {
    final next = {
      for (final e in to.entries) e.key: (x: e.value.left, y: e.value.top)
    };
    final before = {
      for (final id in to.keys)
        if (seen[id] != null)
          id: (x: seen[id]!.rect.left, y: seen[id]!.rect.top),
    };
    final guards = {for (final id in to.keys) id: _guard(id, seen[id]!.hlc)};
    final ok = await run(() async {
      await _repo.moveElements(next, expectedHlcs: guards);
    });
    if (!ok) return false;
    for (final e in guards.entries) {
      _superseded.putIfAbsent(e.key, () => {}).add(e.value);
    }
    await _remember(to.keys);
    history.push(_MoveCommand(this, before, next, label));
    return true;
  }

  Future<bool> resize(WbItem seen, Rect to, {String label = ''}) async {
    final before = ElementPatch(
      x: Value(seen.rect.left),
      y: Value(seen.rect.top),
      w: Value(seen.rect.width),
      h: Value(seen.rect.height),
    );
    final after = ElementPatch(
      x: Value(to.left),
      y: Value(to.top),
      w: Value(to.width),
      h: Value(to.height),
    );
    final ok = await run(() async {
      await _repo.updateElement(seen.id, after,
          expectedHlc: _guard(seen.id, seen.hlc));
    });
    if (!ok) return false;
    _superseded.putIfAbsent(seen.id, () => {}).add(seen.hlc);
    await _remember([seen.id]);
    history.push(_PatchCommand(this, seen.id, before, after, label));
    return true;
  }

  Future<bool> setText(WbItem seen, String text, {String label = ''}) async {
    if (text == seen.text) return true;
    final before = ElementPatch(content: Value(seen.text));
    final after = ElementPatch(content: Value(text));
    final ok = await run(() async {
      await _repo.updateElement(seen.id, after,
          expectedHlc: _guard(seen.id, seen.hlc));
    });
    if (!ok) return false;
    _superseded.putIfAbsent(seen.id, () => {}).add(seen.hlc);
    await _remember([seen.id]);
    history.push(_PatchCommand(this, seen.id, before, after, label));
    return true;
  }

  Future<bool> setTone(WbItem seen, WbTone tone, {String label = ''}) async {
    if (tone == seen.tone) return true;
    final before = ElementPatch(styleJson: Value(wbStyleJson(seen.tone)));
    final after = ElementPatch(styleJson: Value(wbStyleJson(tone)));
    final ok = await run(() async {
      await _repo.updateElement(seen.id, after,
          expectedHlc: _guard(seen.id, seen.hlc));
    });
    if (!ok) return false;
    _superseded.putIfAbsent(seen.id, () => {}).add(seen.hlc);
    await _remember([seen.id]);
    history.push(_PatchCommand(this, seen.id, before, after, label));
    return true;
  }

  Future<bool> bringToFront(String id) =>
      run(() async => _mine[id] = (await _repo.bringToFront(id)).hlc);

  Future<bool> sendToBack(String id) =>
      run(() async => _mine[id] = (await _repo.sendToBack(id)).hlc);

  // ── deleting ───────────────────────────────────────────────────────────

  /// Deletes [ids] and the connectors attached to them, as one undoable step.
  Future<bool> delete(Set<String> ids, {String label = ''}) async {
    var hlcs = <String, String>{};
    final ok = await run(() async {
      hlcs = await _repo.deleteElementsWithConnectors(ids);
    });
    if (!ok) return false;
    history.push(_DeleteCommand(this, hlcs, label));
    return true;
  }

  Future<void> _remember(Iterable<String> ids) async {
    for (final id in ids) {
      final row = await _repo.findElement(id);
      if (row == null) continue;
      final old = _mine[id];
      if (old != null && old != row.hlc) {
        _superseded.putIfAbsent(id, () => {}).add(old);
      }
      _mine[id] = row.hlc;
    }
  }

  /// Hlcs that one of our own writes replaced, by element id.
  final Map<String, Set<String>> _superseded = {};

  /// The hlc to guard a write with: the one the screen drew, unless our own
  /// later write already replaced it (the stream had not refreshed yet, a
  /// second drag began). A change made elsewhere is neither, so it still
  /// stops the write.
  String _guard(String id, String seen) {
    if (_superseded[id]?.contains(seen) ?? false) return _mine[id] ?? seen;
    return seen;
  }

  // ── what history uses ──────────────────────────────────────────────────

  Future<bool> _guardedPatch(String id, ElementPatch patch) async {
    final expected = _mine[id];
    try {
      await _repo.updateElement(id, patch, expectedHlc: expected);
    } on ElementChangedElsewhere {
      return false;
    }
    await _remember([id]);
    return true;
  }

  Future<bool> _guardedMove(
    Map<String, ({double x, double y})> positions,
  ) async {
    try {
      await _repo.moveElements(
        positions,
        expectedHlcs: {
          for (final id in positions.keys)
            if (_mine[id] != null) id: _mine[id]!,
        },
      );
    } on ElementChangedElsewhere {
      return false;
    }
    await _remember(positions.keys);
    return true;
  }
}

final class _CreateCommand implements HistoryCommand {
  _CreateCommand(this._e, this._id, this.label);

  final WhiteboardEngine _e;
  final String _id;
  String? _deleteHlc;
  @override
  final String label;

  @override
  Future<bool> undo() async {
    final row = await _e._repo.findElement(_id);
    if (row == null || row.hlc != _e._mine[_id]) return false;
    final counts = await _e._repo.deleteElement(_id);
    _deleteHlc = counts.deleteHlc;
    return true;
  }

  @override
  Future<bool> redo() async {
    final hlc = _deleteHlc;
    if (hlc == null) return false;
    try {
      await _e._repo.restoreElement(_id, expectedHlc: hlc);
    } on Object {
      return false;
    }
    await _e._remember([_id]);
    return true;
  }
}

final class _MoveCommand implements HistoryCommand {
  _MoveCommand(this._e, this._before, this._after, this.label);

  final WhiteboardEngine _e;
  final Map<String, ({double x, double y})> _before;
  final Map<String, ({double x, double y})> _after;
  @override
  final String label;

  @override
  Future<bool> undo() => _e._guardedMove(_before);

  @override
  Future<bool> redo() => _e._guardedMove(_after);
}

final class _PatchCommand implements HistoryCommand {
  _PatchCommand(this._e, this._id, this._before, this._after, this.label);

  final WhiteboardEngine _e;
  final String _id;
  final ElementPatch _before;
  final ElementPatch _after;
  @override
  final String label;

  @override
  Future<bool> undo() => _e._guardedPatch(_id, _before);

  @override
  Future<bool> redo() => _e._guardedPatch(_id, _after);
}

final class _DeleteCommand implements HistoryCommand {
  _DeleteCommand(this._e, Map<String, String> hlcs, this.label)
      : _ids = hlcs.keys.toList(),
        _hlcs = hlcs;

  final WhiteboardEngine _e;
  final List<String> _ids;
  Map<String, String> _hlcs;
  @override
  final String label;

  @override
  Future<bool> undo() async {
    try {
      await _e._repo.restoreElements(_hlcs);
    } on Object {
      return false;
    }
    await _e._remember(_ids);
    return true;
  }

  @override
  Future<bool> redo() async {
    try {
      _hlcs = await _e._repo.deleteElements(_ids);
    } on Object {
      return false;
    }
    return true;
  }
}
