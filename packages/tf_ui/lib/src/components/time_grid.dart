/// Time grid, C-31 (week, 3-day and day time grid).
///
/// Hour rows, one column per day, an optional all-day row, energy zone bands,
/// positioned blocks, a current-time line and the interactions that edit them:
/// drag to move, drag the bottom edge to resize, drag empty space to create,
/// tap an empty slot, and a tap-to-place mode for touch and keyboard.
///
/// The grid is data in, callbacks out. It never reads a clock (the caller says
/// which minute is "now"), never packs overlapping blocks (each block carries
/// its lane from the domain's block layout), never formats a date or a time
/// (every string is in the data or in [TfTimeGridLabels]) and never writes
/// anything: a move or resize is reported once, when it ends, and the caller
/// either accepts it by passing new blocks or reverts it by not changing them.
///
/// Columns: the caller decides how many days to pass. [TfTimeGrid.columnsForWidth]
/// gives the standard answer: 7 from 900px, 3 from 560px, otherwise 1.
///
/// Keyboard: Tab reaches each block; Arrow Up/Down moves it by [snapMinutes],
/// Left/Right moves it a day, Shift+Up/Down changes its length, Enter or Space
/// opens it. Place mode makes every half hour of every day a focusable button.
/// The same moves are offered to screen readers as custom actions.
library;

import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart'
    show
        HardwareKeyboard,
        KeyDownEvent,
        KeyEvent,
        KeyRepeatEvent,
        LogicalKeyboardKey;

import '../foundation/density_scope.dart';
import '../foundation/interactive.dart';
import '../foundation/text_measure.dart';
import '../tokens/colors.dart';
import '../tokens/metrics.dart';
import 'block_chip.dart';
import 'energy_band.dart';
import 'now_line.dart';

/// An all-day entry (a dated task without a time).
@immutable
final class TfAllDayItem {
  const TfAllDayItem({
    required this.id,
    required this.title,
    required this.semanticLabel,
    this.color,
  });

  final String id;
  final String title;
  final String semanticLabel;
  final Color? color;
}

/// An energy zone drawn behind a day's blocks.
@immutable
final class TfTimeGridZone {
  const TfTimeGridZone({
    required this.startMinute,
    required this.endMinute,
    required this.level,
    required this.label,
    required this.semanticLabel,
    this.current = false,
    this.conflict = false,
  });

  final int startMinute;
  final int endMinute;
  final TfEnergyLevel level;
  final String label;
  final String semanticLabel;
  final bool current;
  final bool conflict;
}

/// One day column.
@immutable
final class TfTimeGridDay {
  const TfTimeGridDay({
    required this.label,
    required this.semanticLabel,
    this.secondaryLabel,
    this.isToday = false,
    this.blocks = const [],
    this.allDay = const [],
    this.allDayOverflowText,
    this.zones = const [],
    this.nowMinute,
    this.nowLabel,
  });

  /// Header text, for example "Mon 2".
  final String label;
  final String semanticLabel;

  /// Quiet second line of the header, for example "3 tasks, 4h".
  final String? secondaryLabel;
  final bool isToday;
  final List<TfTimeBlock> blocks;
  final List<TfAllDayItem> allDay;

  /// "+2 more", shown when more than two all-day items exist.
  final String? allDayOverflowText;
  final List<TfTimeGridZone> zones;

  /// The minute of day to draw the current-time line at; null when this is not
  /// today or the minute is outside the visible range.
  final int? nowMinute;
  final String? nowLabel;
}

/// Every string the grid shows or speaks.
@immutable
final class TfTimeGridLabels {
  const TfTimeGridLabels({
    required this.gridLabel,
    required this.allDayLabel,
    required this.hourLabel,
    required this.slotLabel,
    required this.moveEarlier,
    required this.moveLater,
    required this.moveToPreviousDay,
    required this.moveToNextDay,
    required this.longer,
    required this.shorter,
  });

  /// Name of the whole grid, for example "Week of 2 November".
  final String gridLabel;
  final String allDayLabel;

  /// "9 AM" or "09:00" for a whole hour 0 to 24.
  final String Function(int hour) hourLabel;

  /// Name of an empty slot in place mode: "Place on Monday at 10:30".
  final String Function(int dayIndex, int minute) slotLabel;

  final String moveEarlier;
  final String moveLater;
  final String moveToPreviousDay;
  final String moveToNextDay;
  final String longer;
  final String shorter;
}

final class TfTimeGrid extends StatefulWidget {
  const TfTimeGrid({
    required this.days,
    required this.labels,
    this.startMinute = 0,
    this.endMinute = 1440,
    this.hourHeight = 56,
    this.snapMinutes = 15,
    this.minBlockMinutes = 15,
    this.initialScrollMinute,
    this.selectedBlockId,
    this.placeMode = false,
    this.onBlockTap,
    this.onBlockMoved,
    this.onBlockResized,
    this.onSlotTap,
    this.onRangeCreated,
    this.onAllDayTap,
    this.scrollController,
    super.key,
  })  : assert(endMinute > startMinute),
        assert(snapMinutes > 0);

  /// 7 columns from 900px, 3 from 560px, otherwise 1 (03 section 6.2).
  static int columnsForWidth(double width) =>
      width >= 900 ? 7 : (width >= 560 ? 3 : 1);

  static const double gutterPadding = TfSpacing.s3;

  final List<TfTimeGridDay> days;
  final TfTimeGridLabels labels;

  /// Visible range in minutes from midnight (06:00 to 22:00 is 360 to 1320).
  final int startMinute;
  final int endMinute;

  /// Pixels per hour at 100% text size. The grid never goes below what the
  /// ambient text scale needs for its hour labels.
  final double hourHeight;
  final int snapMinutes;

  /// Blocks are never resized below this.
  final int minBlockMinutes;

  /// Scroll so this minute is at the top on first build ("jump to now").
  final int? initialScrollMinute;
  final String? selectedBlockId;

  /// Tap-to-place: every half hour becomes a button that calls [onSlotTap].
  final bool placeMode;

  final ValueChanged<String>? onBlockTap;

  /// A move ended: new day index and start minute (length unchanged).
  final void Function(String id, int dayIndex, int startMinute)? onBlockMoved;

  /// A resize ended: new end minute.
  final void Function(String id, int endMinute)? onBlockResized;
  final void Function(int dayIndex, int minute)? onSlotTap;

  /// Dragging empty space ended: the day and the snapped range.
  final void Function(int dayIndex, int startMinute, int endMinute)?
      onRangeCreated;
  final ValueChanged<String>? onAllDayTap;
  final ScrollController? scrollController;

  @override
  State<TfTimeGrid> createState() => _TfTimeGridState();
}

final class _Drag {
  _Drag({
    required this.block,
    required this.resize,
    required this.origin,
    required this.day,
  })  : start = block.startMinute,
        end = block.endMinute;

  final TfTimeBlock block;
  final bool resize;
  final Offset origin;
  final int day;
  int curDay = -1;
  int start;
  int end;
  Offset last = Offset.zero;
}

final class _Create {
  _Create(this.day, this.anchor) : end = anchor;
  final int day;
  final int anchor;
  int end;
}

final class _TfTimeGridState extends State<TfTimeGrid> {
  ScrollController? _ownScroll;
  _Drag? _drag;
  _Create? _create;

  ScrollController get _scroll =>
      widget.scrollController ?? (_ownScroll ??= ScrollController());

  // Layout values for the current build, read by gesture handlers.
  double _ppm = 1;
  double _dayWidth = 1;
  bool _rtl = false;

  @override
  void dispose() {
    _ownScroll?.dispose();
    super.dispose();
  }

  int get _rangeStart => widget.startMinute;
  int get _rangeEnd => widget.endMinute;

  int _snap(num minutes) =>
      (minutes / widget.snapMinutes).round() * widget.snapMinutes;

  int _minuteAt(double dy) => (_rangeStart + _snap(dy / _ppm)).clamp(
        _rangeStart,
        _rangeEnd - widget.snapMinutes,
      );

  // ---- block gestures --------------------------------------------------

  void _startDrag(TfTimeBlock b, int day, Offset p, {required bool resize}) {
    setState(() {
      _drag = _Drag(block: b, resize: resize, origin: p, day: day)
        ..curDay = day
        ..last = p;
    });
  }

  void _updateDrag(Offset p) {
    final d = _drag;
    if (d == null) return;
    final dy = p.dy - d.origin.dy;
    final dMin = _snap(dy / _ppm);
    final b = d.block;
    int start = d.start, end = d.end, day = d.curDay;
    if (d.resize) {
      end = (b.endMinute + dMin).clamp(
        b.startMinute + widget.minBlockMinutes,
        _rangeEnd,
      );
    } else {
      final len = b.durationMinutes;
      start = (b.startMinute + dMin).clamp(
        _rangeStart,
        math.max(_rangeStart, _rangeEnd - len),
      );
      end = start + len;
      final dx = (p.dx - d.origin.dx) / _dayWidth;
      final dDays = dx.round() * (_rtl ? -1 : 1);
      day = (d.day + dDays).clamp(0, widget.days.length - 1);
    }
    d.last = p;
    if (start != d.start || end != d.end || day != d.curDay) {
      setState(() {
        d
          ..start = start
          ..end = end
          ..curDay = day;
      });
    }
  }

  void _endDrag() {
    final d = _drag;
    if (d == null) return;
    setState(() => _drag = null);
    final b = d.block;
    if (d.resize) {
      if (d.end != b.endMinute) widget.onBlockResized?.call(b.id, d.end);
    } else if (d.start != b.startMinute || d.curDay != d.day) {
      widget.onBlockMoved?.call(b.id, d.curDay, d.start);
    }
  }

  // ---- keyboard ----------------------------------------------------------

  void _nudge(TfTimeBlock b, int day, {int minutes = 0, int days = 0}) {
    if (days != 0) {
      final to = (day + days).clamp(0, widget.days.length - 1);
      if (to != day) widget.onBlockMoved?.call(b.id, to, b.startMinute);
      return;
    }
    final len = b.durationMinutes;
    final start = (b.startMinute + minutes)
        .clamp(_rangeStart, math.max(_rangeStart, _rangeEnd - len))
        .toInt();
    if (start != b.startMinute) widget.onBlockMoved?.call(b.id, day, start);
  }

  void _resizeBy(TfTimeBlock b, int minutes) {
    final end = (b.endMinute + minutes).clamp(
      b.startMinute + widget.minBlockMinutes,
      _rangeEnd,
    );
    if (end != b.endMinute) widget.onBlockResized?.call(b.id, end);
  }

  KeyEventResult _onBlockKey(
    TfTimeBlock b,
    int day,
    FocusNode node,
    KeyEvent event,
  ) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (event is KeyRepeatEvent) return KeyEventResult.handled;
      widget.onBlockTap?.call(b.id);
      return KeyEventResult.handled;
    }
    if (!b.editable) return KeyEventResult.ignored;
    final shift = HardwareKeyboard.instance.isShiftPressed;
    final snap = widget.snapMinutes;
    if (key == LogicalKeyboardKey.arrowUp) {
      shift ? _resizeBy(b, -snap) : _nudge(b, day, minutes: -snap);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      shift ? _resizeBy(b, snap) : _nudge(b, day, minutes: snap);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight) {
      final right = key == LogicalKeyboardKey.arrowRight;
      _nudge(b, day, days: (right ? 1 : -1) * (_rtl ? -1 : 1));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Map<CustomSemanticsAction, VoidCallback> _actions(TfTimeBlock b, int day) {
    if (!b.editable) return const {};
    final l = widget.labels;
    final snap = widget.snapMinutes;
    return {
      if (widget.onBlockMoved != null) ...{
        CustomSemanticsAction(label: l.moveEarlier): () =>
            _nudge(b, day, minutes: -snap),
        CustomSemanticsAction(label: l.moveLater): () =>
            _nudge(b, day, minutes: snap),
        if (day > 0)
          CustomSemanticsAction(label: l.moveToPreviousDay): () =>
              _nudge(b, day, days: -1),
        if (day < widget.days.length - 1)
          CustomSemanticsAction(label: l.moveToNextDay): () =>
              _nudge(b, day, days: 1),
      },
      if (widget.onBlockResized != null) ...{
        CustomSemanticsAction(label: l.longer): () => _resizeBy(b, snap),
        CustomSemanticsAction(label: l.shorter): () => _resizeBy(b, -snap),
      },
    };
  }

  // ---- build ---------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    final touch = tfIsTouchPlatform(context);
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    _rtl = Directionality.of(context) == TextDirection.rtl;
    final hourH = math.max(widget.hourHeight, 32 * scale);
    _ppm = hourH / 60;
    final labelStyle = theme.textTheme.bodySmall!;
    final firstHour = (_rangeStart / 60).ceil();
    final lastHour = (_rangeEnd / 60).floor();

    var gutter = 0.0;
    for (var h = firstHour; h <= lastHour; h++) {
      gutter = math.max(
        gutter,
        tfMeasureTextWidth(context, widget.labels.hourLabel(h), labelStyle),
      );
    }
    gutter += TfTimeGrid.gutterPadding * 2;

    final days = widget.days;
    final hasAllDay = days.any((d) => d.allDay.isNotEmpty);
    final total = (_rangeEnd - _rangeStart) * _ppm;

    return Semantics(
      container: true,
      label: widget.labels.gridLabel,
      child: LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth;
          _dayWidth = math.max(1, (width - gutter) / math.max(1, days.length));
          final colW = _dayWidth;

          final Widget header = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: gutter),
              for (final d in days)
                Expanded(
                  child: _DayHeader(day: d, colors: c),
                ),
            ],
          );

          Widget? allDayRow;
          if (hasAllDay) {
            allDayRow = Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: gutter,
                  child: Padding(
                    padding: const EdgeInsets.all(TfSpacing.s2),
                    child: Text(
                      widget.labels.allDayLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: labelStyle,
                    ),
                  ),
                ),
                for (final d in days)
                  Expanded(
                    child: _AllDayCell(
                      day: d,
                      colors: c,
                      onTap: widget.onAllDayTap,
                    ),
                  ),
              ],
            );
          }

          // Tab runs down one day, then to the next (not across a row).
          final body = FocusTraversalGroup(
            policy: OrderedTraversalPolicy(),
            child: SizedBox(
              height: total,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _GridPainter(
                        line: c.borderDivider,
                        firstHour: firstHour,
                        lastHour: lastHour,
                        rangeStart: _rangeStart,
                        ppm: _ppm,
                        gutter: gutter,
                        rtl: _rtl,
                        days: days.length,
                      ),
                    ),
                  ),
                  // Hour labels.
                  for (var h = firstHour; h <= lastHour; h++)
                    if (h * 60 > _rangeStart)
                      PositionedDirectional(
                        start: 0,
                        width: gutter - TfTimeGrid.gutterPadding,
                        top: (h * 60 - _rangeStart) * _ppm -
                            labelStyle.fontSize! * scale * 0.7,
                        child: ExcludeSemantics(
                          child: Text(
                            widget.labels.hourLabel(h),
                            textAlign: TextAlign.end,
                            maxLines: 1,
                            softWrap: false,
                            style: labelStyle,
                          ),
                        ),
                      ),
                  for (var i = 0; i < days.length; i++)
                    PositionedDirectional(
                      start: gutter + i * colW,
                      width: colW,
                      top: 0,
                      height: total,
                      child: FocusTraversalOrder(
                        order: NumericFocusOrder(i.toDouble()),
                        child: FocusTraversalGroup(
                          child: _column(context, i, c, touch),
                        ),
                      ),
                    ),
                  if (_drag != null)
                    PositionedDirectional(
                      start: gutter + _drag!.curDay * colW,
                      width: colW,
                      top: 0,
                      height: total,
                      child: IgnorePointer(
                        child: ExcludeSemantics(
                          child: Stack(
                            children: [
                              _positioned(
                                context,
                                _drag!.curDay,
                                _drag!.block.copyWith(
                                  startMinute: _drag!.start,
                                  endMinute: _drag!.end,
                                ),
                                touch,
                                ghost: true,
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

          // The day header and the all-day row never take more than 60% of
          // the grid's height: with large text in a short space they scroll
          // instead of overflowing, and the hours keep the rest (P3-T18).
          final top = Column(
            mainAxisSize: MainAxisSize.min,
            children: [header, if (allDayRow != null) allDayRow],
          );
          // Tab reads the day header and the all-day row first, then the
          // hours. The hours are scrolled, so their group sits "above" the
          // header geometrically and a reading-order walk would visit the
          // blocks first; naming the order makes it independent of scrolling.
          return FocusTraversalGroup(
            policy: OrderedTraversalPolicy(),
            child: Column(
              children: [
                FocusTraversalOrder(
                  order: const NumericFocusOrder(0),
                  child: FocusTraversalGroup(
                    child: box.maxHeight.isFinite
                        ? ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: box.maxHeight * 0.6,
                            ),
                            child: SingleChildScrollView(child: top),
                          )
                        : top,
                  ),
                ),
                Divider(height: 1, thickness: 1, color: c.borderDivider),
                Expanded(
                  child: FocusTraversalOrder(
                    order: const NumericFocusOrder(1),
                    child: SingleChildScrollView(
                      controller: _initialised(_scroll, hourH),
                      child: body,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  bool _scrolled = false;

  ScrollController _initialised(ScrollController controller, double hourH) {
    if (!_scrolled && widget.initialScrollMinute != null) {
      _scrolled = true;
      final offset =
          (widget.initialScrollMinute! - _rangeStart).clamp(0, 1 << 20) * _ppm;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (controller.hasClients) {
          controller.jumpTo(
            offset.clamp(0, controller.position.maxScrollExtent).toDouble(),
          );
        }
      });
    }
    return controller;
  }

  Widget _column(BuildContext context, int i, TfColorSet c, bool touch) {
    final day = widget.days[i];
    final drag = _drag;
    final create = _create;
    final canCreate = widget.onRangeCreated != null && !touch;

    const slotMinutes = 30;
    final children = <Widget>[
      // Energy zones, behind everything.
      for (final z in day.zones)
        if (z.endMinute > _rangeStart && z.startMinute < _rangeEnd)
          PositionedDirectional(
            start: 0,
            end: 0,
            top: (math.max(z.startMinute, _rangeStart) - _rangeStart) * _ppm,
            height: (math.min(z.endMinute, _rangeEnd) -
                    math.max(z.startMinute, _rangeStart)) *
                _ppm,
            child: TfEnergyBand(
              level: z.level,
              label: z.label,
              semanticLabel: z.semanticLabel,
              current: z.current,
              conflict: z.conflict,
              showLabel: false,
            ),
          ),
      // Empty-space interaction.
      Positioned.fill(
        child: widget.placeMode
            ? Column(
                children: [
                  for (var m = _rangeStart; m < _rangeEnd; m += slotMinutes)
                    SizedBox(
                      height: math.min(slotMinutes, _rangeEnd - m) * _ppm,
                      child: _Slot(
                        label: widget.labels.slotLabel(i, m),
                        onPlace: widget.onSlotTap == null
                            ? null
                            : () => widget.onSlotTap!(i, m),
                        colors: c,
                      ),
                    ),
                ],
              )
            : GestureDetector(
                behavior: HitTestBehavior.opaque,
                // A pointer-only surface (tap or drag on empty time to make a
                // block): an unnamed tap node would only confuse a screen
                // reader, which has the Plan this day and New buttons instead.
                excludeFromSemantics: true,
                onTapUp: widget.onSlotTap == null
                    ? null
                    : (d) =>
                        widget.onSlotTap!(i, _minuteAt(d.localPosition.dy)),
                dragStartBehavior: DragStartBehavior.down,
                onVerticalDragStart: canCreate
                    ? (d) => setState(
                          () => _create =
                              _Create(i, _minuteAt(d.localPosition.dy)),
                        )
                    : null,
                onVerticalDragUpdate: canCreate
                    ? (d) {
                        final cr = _create;
                        if (cr == null) return;
                        setState(() => cr.end = _minuteAt(d.localPosition.dy));
                      }
                    : null,
                onVerticalDragEnd: canCreate
                    ? (_) {
                        final cr = _create;
                        setState(() => _create = null);
                        if (cr == null) return;
                        final a = math.min(cr.anchor, cr.end);
                        var z = math.max(cr.anchor, cr.end);
                        if (z - a < widget.snapMinutes) {
                          z = a + widget.snapMinutes;
                        }
                        widget.onRangeCreated!(i, a, math.min(z, _rangeEnd));
                      }
                    : null,
              ),
      ),
      if (create != null && create.day == i)
        PositionedDirectional(
          start: 2,
          end: 2,
          top: (math.min(create.anchor, create.end) - _rangeStart) * _ppm,
          height:
              math.max(widget.snapMinutes, (create.end - create.anchor).abs()) *
                  _ppm,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.primary.withValues(alpha: 0.12),
                border: Border.all(color: c.primary),
                borderRadius: BorderRadius.circular(TfRadius.sm),
              ),
            ),
          ),
        ),
      for (final b in day.blocks)
        if (b.endMinute > _rangeStart && b.startMinute < _rangeEnd)
          _positioned(context, i, b, touch, faded: drag?.block.id == b.id),
      if (day.nowMinute != null &&
          day.nowMinute! >= _rangeStart &&
          day.nowMinute! <= _rangeEnd)
        PositionedDirectional(
          start: 0,
          end: 0,
          top: (day.nowMinute! - _rangeStart) * _ppm - TfNowLine.dot / 2,
          child: TfNowLine(label: day.nowLabel ?? ''),
        ),
    ];
    return Stack(clipBehavior: Clip.hardEdge, children: children);
  }

  Widget _positioned(
    BuildContext context,
    int day,
    TfTimeBlock b,
    bool touch, {
    bool faded = false,
    bool ghost = false,
  }) {
    final vs = math.max(b.startMinute, _rangeStart);
    final ve = math.min(b.endMinute, _rangeEnd);
    // A short block keeps a finger-sized height on a touch screen (a 25
    // minute block is about 22 px at a phone's hour height); the next block
    // in its lane is drawn over its foot, the title stays readable.
    final height = math.max(
      (ve - vs) * _ppm,
      touch ? TfTouchTarget.android : 20.0,
    );
    final count = ghost ? 1 : b.laneCount;
    final lane = ghost ? 0 : b.lane;
    final span = ghost ? 1 : b.laneSpan;
    final w = _dayWidth;
    final start = w * lane / count;
    final width = math.max(8.0, w * span / count - 2);
    final editable = b.editable;
    final chip = TfBlockChip(
      block: b,
      selected: widget.selectedBlockId == b.id,
      dragging: ghost,
      onTap: widget.onBlockTap == null ? null : () => widget.onBlockTap!(b.id),
      onKey: (node, event) => _onBlockKey(b, day, node, event),
      semanticActions: _actions(b, day),
      longPressToMove: touch,
      onMoveStart: editable && widget.onBlockMoved != null
          ? (p) => _startDrag(b, day, p, resize: false)
          : null,
      onMoveUpdate: _updateDrag,
      onMoveEnd: (_) => _endDrag(),
      onResizeStart: editable && widget.onBlockResized != null
          ? (p) => _startDrag(b, day, p, resize: true)
          : null,
      onResizeUpdate: _updateDrag,
      onResizeEnd: (_) => _endDrag(),
    );
    return PositionedDirectional(
      key: ValueKey('${ghost ? 'ghost' : 'block'}-${b.id}'),
      start: ghost ? start : start + 1,
      width: width,
      top: (vs - _rangeStart) * _ppm,
      height: height - 1,
      // Always wrapped, so the chip keeps its element (and the drag its
      // gesture recognizer) when it fades.
      child: Opacity(opacity: faded ? 0.4 : 1, child: chip),
    );
  }
}

final class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.day, required this.colors});

  final TfTimeGridDay day;
  final TfColorSet colors;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      header: true,
      label: day.semanticLabel,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: TfSpacing.s2,
          vertical: TfSpacing.s2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              day.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.labelLarge,
            ),
            if (day.secondaryLabel != null)
              Text(
                day.secondaryLabel!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.bodySmall,
              ),
            // The short copper rule marks today, and nothing else.
            if (day.isToday)
              Container(
                margin: const EdgeInsets.only(top: TfSpacing.s2),
                width: 24,
                height: 2,
                color: colors.accentFill,
              ),
          ],
        ),
      ),
    );
  }
}

final class _AllDayCell extends StatelessWidget {
  const _AllDayCell({
    required this.day,
    required this.colors,
    required this.onTap,
  });

  final TfTimeGridDay day;
  final TfColorSet colors;
  final ValueChanged<String>? onTap;

  static const int maxShown = 2;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final shown = day.allDay.take(maxShown).toList();
    final more = day.allDay.length - shown.length;
    return Padding(
      padding: const EdgeInsets.all(TfSpacing.s1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: TfSpacing.s1),
              // One named node carrying tap and focus; the interactive layer
              // inside it would otherwise add an unnamed second target.
              child: Semantics(
                container: true,
                button: true,
                label: item.semanticLabel,
                focusable: onTap != null,
                onTap: onTap == null ? null : () => onTap!(item.id),
                excludeSemantics: true,
                child: TfInteractive(
                  onActivate: onTap == null ? null : () => onTap!(item.id),
                  builder: (context, state) => DecoratedBox(
                    decoration: BoxDecoration(
                      color: item.color == null
                          ? colors.surfaceSubtle
                          : Color.alphaBlend(
                              item.color!.withValues(alpha: 0.16),
                              colors.surface,
                            ),
                      borderRadius: BorderRadius.circular(TfRadius.sm),
                      border: BorderDirectional(
                        start: BorderSide(
                          color: item.color ?? colors.borderStrong,
                          width: 3,
                        ),
                      ),
                      boxShadow: tfFocusRing(colors, focused: state.focused),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: TfSpacing.s2,
                        vertical: TfSpacing.s1,
                      ),
                      child: Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.bodyMedium,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (more > 0 && day.allDayOverflowText != null)
            Text(
              day.allDayOverflowText!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.bodySmall,
            ),
        ],
      ),
    );
  }
}

/// One half-hour slot in place mode.
final class _Slot extends StatelessWidget {
  const _Slot({
    required this.label,
    required this.onPlace,
    required this.colors,
  });

  final String label;
  final VoidCallback? onPlace;
  final TfColorSet colors;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: label,
      focusable: onPlace != null,
      onTap: onPlace,
      excludeSemantics: true,
      child: TfInteractive(
        onActivate: onPlace,
        expandHitArea: false,
        builder: (context, state) => DecoratedBox(
          decoration: BoxDecoration(
            color: state.hovered || state.focused
                ? colors.primary.withValues(alpha: 0.10)
                : colors.primary.withValues(alpha: 0.03),
            border: Border.all(color: colors.borderDivider, width: 0.5),
            boxShadow: tfFocusRing(colors, focused: state.focused),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

final class _GridPainter extends CustomPainter {
  _GridPainter({
    required this.line,
    required this.firstHour,
    required this.lastHour,
    required this.rangeStart,
    required this.ppm,
    required this.gutter,
    required this.rtl,
    required this.days,
  });

  final Color line;
  final int firstHour;
  final int lastHour;
  final int rangeStart;
  final double ppm;
  final double gutter;
  final bool rtl;
  final int days;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = line
      ..strokeWidth = 1;
    for (var h = firstHour; h <= lastHour; h++) {
      final y = (h * 60 - rangeStart) * ppm;
      canvas.drawLine(
        Offset(rtl ? 0 : gutter, y),
        Offset(rtl ? size.width - gutter : size.width, y),
        paint,
      );
    }
    final colW = (size.width - gutter) / math.max(1, days);
    for (var i = 0; i <= days; i++) {
      final x = rtl ? size.width - gutter - i * colW : gutter + i * colW;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.line != line ||
      old.ppm != ppm ||
      old.gutter != gutter ||
      old.days != days ||
      old.rtl != rtl ||
      old.rangeStart != rangeStart ||
      old.firstHour != firstHour ||
      old.lastHour != lastHour;
}
