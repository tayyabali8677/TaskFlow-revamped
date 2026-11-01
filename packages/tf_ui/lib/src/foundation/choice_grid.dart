/// A grid of single-choice cells with roving focus: one Tab stop, arrow keys
/// move in two dimensions, Home and End jump, Enter or Space choose. Shared by
/// the colour and icon pickers.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show KeyDownEvent, KeyRepeatEvent, LogicalKeyboardKey;

import 'interactive.dart';

typedef TfChoiceCellBuilder = Widget Function(
  BuildContext context,
  int index,
  bool selected,
  TfInteractionState state,
);

final class TfChoiceGrid extends StatefulWidget {
  const TfChoiceGrid({
    required this.count,
    required this.columns,
    required this.selectedIndex,
    required this.onSelected,
    required this.cellBuilder,
    required this.labelOf,
    this.enabled = true,
    this.autofocus = false,
    this.spacing = 8,
    super.key,
  });

  final int count;
  final int columns;

  /// Null when nothing is chosen; the first cell is then the Tab stop.
  final int? selectedIndex;
  final ValueChanged<int> onSelected;
  final TfChoiceCellBuilder cellBuilder;

  /// The spoken name of cell `i`.
  final String Function(int index) labelOf;
  final bool enabled;
  final bool autofocus;
  final double spacing;

  @override
  State<TfChoiceGrid> createState() => _TfChoiceGridState();
}

final class _TfChoiceGridState extends State<TfChoiceGrid> {
  final List<FocusNode> _nodes = [];

  FocusNode _node(int i) {
    while (_nodes.length <= i) {
      _nodes.add(FocusNode(debugLabel: 'TfChoiceGrid#${_nodes.length}'));
    }
    return _nodes[i];
  }

  int get _tabStop => (widget.selectedIndex ?? 0).clamp(0, widget.count - 1);

  @override
  void initState() {
    super.initState();
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.count > 0) _node(_tabStop).requestFocus();
      });
    }
  }

  @override
  void dispose() {
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final from = _nodes.indexWhere((n) => n.hasFocus);
    if (from < 0) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final last = widget.count - 1;
    int? to;
    if (key == LogicalKeyboardKey.arrowRight) {
      to = from == last ? 0 : from + 1;
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      to = from == 0 ? last : from - 1;
    } else if (key == LogicalKeyboardKey.arrowDown) {
      to = from + widget.columns <= last ? from + widget.columns : null;
    } else if (key == LogicalKeyboardKey.arrowUp) {
      to = from - widget.columns >= 0 ? from - widget.columns : null;
    } else if (key == LogicalKeyboardKey.home) {
      to = 0;
    } else if (key == LogicalKeyboardKey.end) {
      to = last;
    } else {
      return KeyEventResult.ignored;
    }
    if (to != null) _node(to).requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final rows = (widget.count / widget.columns).ceil();
    return Focus(
      canRequestFocus: false,
      onKeyEvent: _onKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var r = 0; r < rows; r++) ...[
            if (r > 0) SizedBox(height: widget.spacing),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var col = 0; col < widget.columns; col++) ...[
                  if (col > 0) SizedBox(width: widget.spacing),
                  if (r * widget.columns + col < widget.count)
                    _cell(context, r * widget.columns + col),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, int i) {
    final selected = i == widget.selectedIndex;
    return Semantics(
      button: true,
      selected: selected,
      enabled: widget.enabled,
      label: widget.labelOf(i),
      excludeSemantics: true,
      onTap: widget.enabled ? () => widget.onSelected(i) : null,
      child: TfInteractive(
        focusNode: _node(i),
        skipTraversal: i != _tabStop,
        onActivate: widget.enabled ? () => widget.onSelected(i) : null,
        builder: (context, state) =>
            widget.cellBuilder(context, i, selected, state),
      ),
    );
  }
}
