/// Time block chip, the calendar block of C-31 (`F-03` "calendar block").
///
/// Draws one scheduled block: a leading colour rule, the title, the time range
/// and small markers (recurring, focus session, completed). Colour means
/// something: the project or area colour, or neutral when [TfTimeBlock.color]
/// is null (`docs/design/README.md`, "arbitrary hues"). The chip holds no
/// scheduling logic; the time grid owns geometry and the caller owns the data.
///
/// Interaction is supplied by the owner: [onTap], the move gestures, the
/// resize handle and [onKey]. States: default, hover, focus, selected,
/// dragging, completed.
library;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;

import '../foundation/density_scope.dart';
import '../foundation/interactive.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';

/// What a block stands for. A focus session is always neutral.
enum TfBlockKind { task, recurring, focusSession }

/// One block on a day. Positions are minutes from midnight; [lane],
/// [laneCount] and [laneSpan] come from the domain's block layout.
@immutable
final class TfTimeBlock {
  const TfTimeBlock({
    required this.id,
    required this.title,
    required this.startMinute,
    required this.endMinute,
    required this.semanticLabel,
    this.timeText,
    this.color,
    this.kind = TfBlockKind.task,
    this.lane = 0,
    this.laneCount = 1,
    this.laneSpan = 1,
    this.completed = false,
    this.editable = true,
  })  : assert(endMinute >= startMinute),
        assert(laneCount >= 1),
        assert(laneSpan >= 1);

  final String id;
  final String title;
  final int startMinute;
  final int endMinute;

  /// Spoken summary: title, time range, project, state.
  final String semanticLabel;

  /// Drawn under the title when there is room ("9:00 to 10:30").
  final String? timeText;

  /// The project or area colour; null is neutral.
  final Color? color;
  final TfBlockKind kind;
  final int lane;
  final int laneCount;
  final int laneSpan;
  final bool completed;

  /// False for blocks the user cannot move or resize (a focus session).
  final bool editable;

  int get durationMinutes => endMinute - startMinute;

  TfTimeBlock copyWith({int? startMinute, int? endMinute}) => TfTimeBlock(
        id: id,
        title: title,
        startMinute: startMinute ?? this.startMinute,
        endMinute: endMinute ?? this.endMinute,
        semanticLabel: semanticLabel,
        timeText: timeText,
        color: color,
        kind: kind,
        lane: lane,
        laneCount: laneCount,
        laneSpan: laneSpan,
        completed: completed,
        editable: editable,
      );
}

final class TfBlockChip extends StatefulWidget {
  const TfBlockChip({
    required this.block,
    this.selected = false,
    this.dragging = false,
    this.onTap,
    this.onKey,
    this.focusNode,
    this.onMoveStart,
    this.onMoveUpdate,
    this.onMoveEnd,
    this.longPressToMove = false,
    this.onResizeStart,
    this.onResizeUpdate,
    this.onResizeEnd,
    this.semanticActions = const {},
    this.autofocus = false,
    super.key,
  });

  final TfTimeBlock block;
  final bool selected;
  final bool dragging;
  final VoidCallback? onTap;

  /// Key handling while the chip has focus (arrow keys move, Shift resizes).
  final KeyEventResult Function(FocusNode node, KeyEvent event)? onKey;
  final FocusNode? focusNode;

  /// Global pointer positions of a move drag. On touch ([longPressToMove])
  /// the drag starts after a long press so scrolling keeps working.
  final ValueChanged<Offset>? onMoveStart;
  final ValueChanged<Offset>? onMoveUpdate;
  final ValueChanged<Offset>? onMoveEnd;
  final bool longPressToMove;

  /// A drag on the bottom handle. The handle is drawn only when these are set
  /// and the platform has a pointer.
  final ValueChanged<Offset>? onResizeStart;
  final ValueChanged<Offset>? onResizeUpdate;
  final ValueChanged<Offset>? onResizeEnd;

  /// Screen-reader actions that stand in for dragging ("Move 15 minutes
  /// later"). The labels are the caller's.
  final Map<CustomSemanticsAction, VoidCallback> semanticActions;
  final bool autofocus;

  @override
  State<TfBlockChip> createState() => _TfBlockChipState();
}

final class _TfBlockChipState extends State<TfBlockChip> {
  FocusNode? _owned;
  bool _hovered = false;
  bool _pointerFocus = false;

  FocusNode get _node => widget.focusNode ?? (_owned ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _node.addListener(_changed);
  }

  @override
  void didUpdateWidget(TfBlockChip old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _owned)?.removeListener(_changed);
      _node.addListener(_changed);
    }
  }

  @override
  void dispose() {
    _node.removeListener(_changed);
    _owned?.dispose();
    super.dispose();
  }

  void _changed() {
    if (!_node.hasFocus) _pointerFocus = false;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    final b = widget.block;
    final touch = tfIsTouchPlatform(context);
    final focused = _node.hasFocus && !_pointerFocus;
    final accent = b.color ?? c.borderStrong;
    final tint = b.color == null
        ? (widget.selected ? c.borderDivider : c.surfaceSubtle)
        : Color.alphaBlend(
            b.color!.withValues(alpha: widget.selected ? 0.28 : 0.16),
            c.surface,
          );
    final titleStyle = theme.textTheme.labelLarge!.copyWith(
      color: b.completed ? c.textMuted : c.textPrimary,
      decoration: b.completed ? TextDecoration.lineThrough : null,
      height: 1.2,
    );
    final timeStyle = theme.textTheme.bodySmall!.copyWith(
      color: c.textSecondary,
      height: 1.2,
    );

    final marker = switch (b.kind) {
      TfBlockKind.recurring => TfIcons.recurring,
      TfBlockKind.focusSession => TfIcons.estimate,
      TfBlockKind.task => null,
    };

    final body = DecoratedBox(
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(TfRadius.sm),
        border: Border.all(
          color: widget.selected || _hovered ? c.borderStrong : c.borderDivider,
        ),
        boxShadow: [
          ...?tfFocusRing(c, focused: focused),
          if (widget.dragging) ...TfElevation.medium,
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(TfRadius.sm),
        child: Row(
          children: [
            SizedBox(
              width: 4,
              child: ColoredBox(
                color: accent,
                child: const SizedBox.expand(),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: TfSpacing.s2 + 2,
                  vertical: TfSpacing.s1 + 1,
                ),
                // Whatever does not fit is clipped, never an overflow error.
                child: OverflowBox(
                  alignment: AlignmentDirectional.topStart,
                  maxHeight: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          if (marker != null) ...[
                            Icon(marker,
                                size: TfIcons.inline, color: c.textSecondary),
                            const SizedBox(width: TfSpacing.s2),
                          ],
                          Expanded(
                            child: Text(
                              b.title,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: titleStyle,
                            ),
                          ),
                        ],
                      ),
                      if (b.timeText != null)
                        Text(
                          b.timeText!,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: timeStyle,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final canMove = b.editable && widget.onMoveStart != null;
    final canResize = b.editable && widget.onResizeStart != null && !touch;

    Widget chip = Stack(
      fit: StackFit.expand,
      children: [
        body,
        if (canResize)
          PositionedDirectional(
            start: 0,
            end: 0,
            bottom: 0,
            height: 8,
            child: MouseRegion(
              cursor: SystemMouseCursors.resizeUpDown,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                dragStartBehavior: DragStartBehavior.down,
                onVerticalDragStart: (d) =>
                    widget.onResizeStart!(d.globalPosition),
                onVerticalDragUpdate: (d) =>
                    widget.onResizeUpdate?.call(d.globalPosition),
                onVerticalDragEnd: (d) => widget.onResizeEnd?.call(Offset.zero),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    width: 20,
                    height: 3,
                    margin: const EdgeInsets.only(bottom: 2),
                    decoration: BoxDecoration(
                      color: c.borderStrong.withValues(
                        alpha: _hovered || focused ? 1 : 0,
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    // Pointer gestures. On desktop a pan moves; on touch a long press moves.
    Offset last = Offset.zero;
    chip = GestureDetector(
      behavior: HitTestBehavior.opaque,
      // Measure a drag from where the pointer went down, not from where the
      // touch slop was crossed, so the block follows the pointer exactly.
      dragStartBehavior: DragStartBehavior.down,
      onTap: () {
        if (!_node.hasFocus) {
          _pointerFocus = true;
          _node.requestFocus();
        }
        widget.onTap?.call();
      },
      onPanStart: canMove && !widget.longPressToMove
          ? (d) {
              last = d.globalPosition;
              widget.onMoveStart!(d.globalPosition);
            }
          : null,
      onPanUpdate: canMove && !widget.longPressToMove
          ? (d) {
              last = d.globalPosition;
              widget.onMoveUpdate?.call(d.globalPosition);
            }
          : null,
      onPanEnd: canMove && !widget.longPressToMove
          ? (d) => widget.onMoveEnd?.call(last)
          : null,
      onLongPressStart: canMove && widget.longPressToMove
          ? (d) => widget.onMoveStart!(d.globalPosition)
          : null,
      onLongPressMoveUpdate: canMove && widget.longPressToMove
          ? (d) => widget.onMoveUpdate?.call(d.globalPosition)
          : null,
      onLongPressEnd: canMove && widget.longPressToMove
          ? (d) => widget.onMoveEnd?.call(d.globalPosition)
          : null,
      child: chip,
    );

    return Semantics(
      container: true,
      button: true,
      selected: widget.selected,
      label: b.semanticLabel,
      onTap: widget.onTap,
      customSemanticsActions: widget.semanticActions,
      excludeSemantics: true,
      child: MouseRegion(
        cursor:
            widget.onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Focus(
          focusNode: _node,
          autofocus: widget.autofocus,
          onKeyEvent: (node, event) {
            if (_pointerFocus) setState(() => _pointerFocus = false);
            return widget.onKey?.call(node, event) ?? KeyEventResult.ignored;
          },
          child: chip,
        ),
      ),
    );
  }
}
