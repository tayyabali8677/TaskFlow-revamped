/// Month grid, C-31 (month variant).
///
/// A week-per-row grid of day cells. The caller passes the cells in display
/// order (a multiple of 7, already including the days of the neighbouring
/// months) and every string. What a cell shows degrades with its width:
///
///  * wide: the day number, then up to as many item titles as the height holds
///    and an overflow line,
///  * medium: the day number and a count line ("3 tasks"),
///  * narrow: the day number and up to three dots.
///
/// Density is a 0 to 4 level the caller derives; it tints the cell and is also
/// spoken through the cell's semantics label, so it is never colour alone.
/// Keyboard: arrow keys move the focus between cells, Enter or Space selects,
/// Page Up and Page Down ask for the previous or next month.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show KeyDownEvent, KeyEvent, KeyRepeatEvent, LogicalKeyboardKey;

import '../foundation/interactive.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';

@immutable
final class TfMonthItem {
  const TfMonthItem({required this.title, this.color, this.completed = false});

  final String title;
  final Color? color;
  final bool completed;
}

@immutable
final class TfMonthCell {
  const TfMonthCell({
    required this.dayText,
    required this.semanticLabel,
    this.inMonth = true,
    this.isToday = false,
    this.disabled = false,
    this.overdue = false,
    this.density = 0,
    this.countText,
    this.items = const [],
    this.overflowText,
    this.isDropTarget = false,
  }) : assert(density >= 0 && density <= 4);

  /// "14".
  final String dayText;

  /// Spoken: full date, count, density, overdue.
  final String semanticLabel;
  final bool inMonth;
  final bool isToday;
  final bool disabled;

  /// A marker for overdue work on the day.
  final bool overdue;

  /// 0 (empty) to 4 (heaviest).
  final int density;

  /// "3 tasks". Null when the day is empty.
  final String? countText;
  final List<TfMonthItem> items;

  /// "+2 more", shown after the titles that fit.
  final String? overflowText;

  /// A drag is hovering this day.
  final bool isDropTarget;
}

@immutable
final class TfMonthGridLabels {
  const TfMonthGridLabels({
    required this.gridLabel,
    required this.weekdays,
    required this.overdueLabel,
  });

  final String gridLabel;

  /// Seven short weekday names in column order (the grid asserts it).
  final List<String> weekdays;

  /// Names the overdue marker for screen readers and tooltips.
  final String overdueLabel;
}

final class TfMonthGrid extends StatefulWidget {
  const TfMonthGrid({
    required this.cells,
    required this.labels,
    this.selectedIndex,
    this.onSelect,
    this.onPreviousMonth,
    this.onNextMonth,
    this.onItemDropped,
    this.minRowHeight = 72,
    super.key,
  }) : assert(cells.length % 7 == 0);

  /// Cell width from which titles are shown.
  static const double titlesFrom = 112;

  /// Cell width from which a count line is shown instead of dots.
  static const double countFrom = 56;

  final List<TfMonthCell> cells;
  final TfMonthGridLabels labels;
  final int? selectedIndex;
  final ValueChanged<int>? onSelect;
  final VoidCallback? onPreviousMonth;
  final VoidCallback? onNextMonth;

  /// A dragged object (any `Draggable` data) was dropped on a cell. The
  /// caller decides what moving means; a tap alternative is the caller's.
  final void Function(int cellIndex, Object data)? onItemDropped;
  final double minRowHeight;

  @override
  State<TfMonthGrid> createState() => _TfMonthGridState();
}

final class _TfMonthGridState extends State<TfMonthGrid> {
  final FocusNode _node = FocusNode(debugLabel: 'TfMonthGrid');
  int _focusIndex = 0;
  bool _pointerFocus = false;

  @override
  void initState() {
    super.initState();
    assert(widget.labels.weekdays.length == 7);
    _focusIndex = widget.selectedIndex ?? _firstToday() ?? 0;
    _node.addListener(_changed);
  }

  int? _firstToday() {
    final i = widget.cells.indexWhere((c) => c.isToday);
    return i < 0 ? null : i;
  }

  @override
  void dispose() {
    _node.removeListener(_changed);
    _node.dispose();
    super.dispose();
  }

  void _changed() {
    if (!_node.hasFocus) _pointerFocus = false;
    if (mounted) setState(() {});
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (_pointerFocus) _pointerFocus = false;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final key = event.logicalKey;
    var delta = 0;
    if (key == LogicalKeyboardKey.arrowRight) delta = rtl ? -1 : 1;
    if (key == LogicalKeyboardKey.arrowLeft) delta = rtl ? 1 : -1;
    if (key == LogicalKeyboardKey.arrowDown) delta = 7;
    if (key == LogicalKeyboardKey.arrowUp) delta = -7;
    if (delta != 0) {
      setState(() {
        _focusIndex = (_focusIndex + delta).clamp(0, widget.cells.length - 1);
      });
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.home || key == LogicalKeyboardKey.end) {
      final row = _focusIndex ~/ 7 * 7;
      setState(
        () => _focusIndex = key == LogicalKeyboardKey.home ? row : row + 6,
      );
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.pageUp && widget.onPreviousMonth != null) {
      widget.onPreviousMonth!();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.pageDown && widget.onNextMonth != null) {
      widget.onNextMonth!();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.numpadEnter) {
      _select(_focusIndex);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _select(int i) {
    if (widget.cells[i].disabled) return;
    widget.onSelect?.call(i);
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context).textTheme;
    final rows = widget.cells.length ~/ 7;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final focus = _node.hasFocus && !_pointerFocus;
    final index = math.min(_focusIndex, math.max(0, widget.cells.length - 1));

    return Semantics(
      container: true,
      label: widget.labels.gridLabel,
      child: Focus(
        focusNode: _node,
        onKeyEvent: _onKey,
        child: LayoutBuilder(
          builder: (context, box) {
            final cellW = box.maxWidth / 7;
            // Height: the row minimum grows with text size; with a bounded
            // height the rows share it equally.
            final rowMin = widget.minRowHeight * math.max(1, scale * 0.8);
            final bounded = box.hasBoundedHeight;
            return Column(
              children: [
                // Every cell's spoken label carries its full date.
                ExcludeSemantics(
                  child: Row(
                    children: [
                      for (final w in widget.labels.weekdays)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: TfSpacing.s2,
                            ),
                            child: Text(
                              w,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.bodySmall,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                for (var r = 0; r < rows; r++)
                  _row(context, r, cellW, rowMin, bounded, c, focus, index),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context,
    int r,
    double cellW,
    double rowMin,
    bool bounded,
    TfColorSet c,
    bool focus,
    int focusIndex,
  ) {
    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: rowMin),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var k = 0; k < 7; k++)
            Expanded(
              child: _Cell(
                cell: widget.cells[r * 7 + k],
                width: cellW,
                colors: c,
                overdueLabel: widget.labels.overdueLabel,
                onDrop: widget.onItemDropped == null
                    ? null
                    : (data) => widget.onItemDropped!(r * 7 + k, data),
                selected: widget.selectedIndex == r * 7 + k,
                focused: focus && focusIndex == r * 7 + k,
                onTap: () {
                  _pointerFocus = true;
                  _node.requestFocus();
                  setState(() => _focusIndex = r * 7 + k);
                  _select(r * 7 + k);
                },
              ),
            ),
        ],
      ),
    );
    return bounded ? Expanded(child: row) : IntrinsicHeight(child: row);
  }
}

final class _Cell extends StatelessWidget {
  const _Cell({
    required this.cell,
    required this.width,
    required this.colors,
    required this.overdueLabel,
    required this.onDrop,
    required this.selected,
    required this.focused,
    required this.onTap,
  });

  final TfMonthCell cell;
  final double width;
  final TfColorSet colors;
  final String overdueLabel;
  final void Function(Object data)? onDrop;
  final bool selected;
  final bool focused;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    final theme = Theme.of(context).textTheme;
    final Color fill = selected
        ? c.primary.withValues(alpha: 0.10)
        : cell.density == 0
            ? (cell.inMonth ? c.surface : c.background)
            : Color.alphaBlend(
                c.primary.withValues(alpha: 0.03 + 0.04 * cell.density),
                c.surface,
              );
    final textColor = cell.disabled
        ? c.textDisabled
        : cell.inMonth
            ? c.textPrimary
            : c.textMuted;
    final wide = width >= TfMonthGrid.titlesFrom;
    final medium = width >= TfMonthGrid.countFrom;

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      enabled: !cell.disabled,
      label: cell.semanticLabel,
      excludeSemantics: true,
      onTap: cell.disabled ? null : onTap,
      child: MouseRegion(
        cursor: cell.disabled
            ? SystemMouseCursors.forbidden
            : SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: cell.disabled ? null : onTap,
          child: DragTarget<Object>(
            onWillAcceptWithDetails: (_) => onDrop != null && !cell.disabled,
            onAcceptWithDetails: (d) => onDrop?.call(d.data),
            builder: (context, candidates, _) => DecoratedBox(
              decoration: BoxDecoration(
                color: fill,
                border: Border.all(
                  color: cell.isDropTarget || candidates.isNotEmpty
                      ? c.primary
                      : c.borderDivider,
                  width: cell.isDropTarget || candidates.isNotEmpty ? 2 : 0.5,
                ),
                boxShadow: tfFocusRing(c, focused: focused),
              ),
              child: Padding(
                padding: const EdgeInsets.all(TfSpacing.s2),
                child: ClipRect(
                  child: OverflowBox(
                    alignment: AlignmentDirectional.topStart,
                    maxHeight: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                cell.dayText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.labelLarge!.copyWith(
                                  color: textColor,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            if (cell.overdue) ...[
                              const SizedBox(width: TfSpacing.s2),
                              Tooltip(
                                message: overdueLabel,
                                child: Icon(
                                  TfIcons.overdue,
                                  size: TfIcons.inline,
                                  color: c.dangerText,
                                ),
                              ),
                            ],
                            // The copper rule marks today.
                            Expanded(
                              child: Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: cell.isToday
                                    ? Container(
                                        width: 14,
                                        height: 2,
                                        color: c.accentFill,
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ),
                          ],
                        ),
                        if (wide)
                          for (final item
                              in cell.items.take(_titlesThatFit(context)))
                            _Title(item: item, colors: c)
                        else if (medium && cell.countText != null)
                          Text(
                            cell.countText!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.bodySmall,
                          )
                        else if (!medium && cell.items.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: TfSpacing.s2),
                            child: Row(
                              children: [
                                for (final item in cell.items.take(3))
                                  Container(
                                    width: 6,
                                    height: 6,
                                    margin: const EdgeInsetsDirectional.only(
                                      end: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: item.color ?? c.borderStrong,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        if (wide &&
                            cell.overflowText != null &&
                            cell.items.length > _titlesThatFit(context))
                          Text(
                            cell.overflowText!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Titles shown on a wide cell. Three keeps rows a sensible height; the
  /// remainder is the caller's overflow text.
  int _titlesThatFit(BuildContext context) => 3;
}

final class _Title extends StatelessWidget {
  const _Title({required this.item, required this.colors});

  final TfMonthItem item;
  final TfColorSet colors;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: TfSpacing.s1),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            margin: const EdgeInsetsDirectional.only(end: TfSpacing.s2),
            decoration: BoxDecoration(
              color: item.color ?? colors.borderStrong,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.bodyMedium!.copyWith(
                color: item.completed ? colors.textMuted : colors.textPrimary,
                decoration: item.completed ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
