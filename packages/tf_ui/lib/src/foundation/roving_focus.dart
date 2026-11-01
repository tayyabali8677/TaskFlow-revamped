/// Roving focus: a group of controls that is one Tab stop, with the arrow
/// keys (and Home/End) moving focus inside it. Used by tabs and the
/// segmented control; the radio group shares [tfRovingNext].
library;

import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart' show KeyDownEvent, LogicalKeyboardKey;

/// The next enabled index from [from] in direction [delta] (1 or -1),
/// wrapping at the ends. Null when nothing is enabled.
int? tfRovingNext({
  required int from,
  required int delta,
  required int count,
  required bool Function(int index) enabled,
}) {
  if (count <= 0) return null;
  var i = from;
  for (var k = 0; k < count; k++) {
    i = (i + delta) % count;
    if (i < 0) i += count;
    if (enabled(i)) return i;
  }
  return null;
}

/// Owns one [FocusNode] per item and implements the key handling.
final class TfRovingFocus {
  final List<FocusNode> _nodes = [];

  /// The node for item [i], created on demand.
  FocusNode node(int i) {
    while (_nodes.length <= i) {
      _nodes.add(FocusNode(debugLabel: 'TfRoving#${_nodes.length}'));
    }
    return _nodes[i];
  }

  void dispose() {
    for (final n in _nodes) {
      n.dispose();
    }
  }

  /// The one item reachable with Tab: [preferred] if enabled, else the first
  /// enabled item.
  int tabStop({
    required int count,
    required int preferred,
    required bool Function(int index) enabled,
  }) {
    if (preferred >= 0 && preferred < count && enabled(preferred)) {
      return preferred;
    }
    for (var i = 0; i < count; i++) {
      if (enabled(i)) return i;
    }
    return -1;
  }

  /// Left/Right (and Up/Down when [vertical]), Home and End move focus only;
  /// activation stays with Enter or Space on the focused item.
  KeyEventResult onKey(
    KeyEvent event, {
    required int count,
    required bool Function(int index) enabled,
    bool vertical = false,
  }) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final from = _nodes.indexWhere((n) => n.hasFocus);
    if (from < 0 || from >= count) return KeyEventResult.ignored;
    int? target;
    if (key == LogicalKeyboardKey.arrowRight ||
        (vertical && key == LogicalKeyboardKey.arrowDown)) {
      target = tfRovingNext(
        from: from,
        delta: 1,
        count: count,
        enabled: enabled,
      );
    } else if (key == LogicalKeyboardKey.arrowLeft ||
        (vertical && key == LogicalKeyboardKey.arrowUp)) {
      target = tfRovingNext(
        from: from,
        delta: -1,
        count: count,
        enabled: enabled,
      );
    } else if (key == LogicalKeyboardKey.home) {
      target = tfRovingNext(from: -1, delta: 1, count: count, enabled: enabled);
    } else if (key == LogicalKeyboardKey.end) {
      target = tfRovingNext(
        from: count,
        delta: -1,
        count: count,
        enabled: enabled,
      );
    } else {
      return KeyEventResult.ignored;
    }
    if (target != null) node(target).requestFocus();
    return KeyEventResult.handled;
  }
}
