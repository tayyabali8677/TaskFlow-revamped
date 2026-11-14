/// The Gantt chart (S-33, and the Timeline mode of S-07): a frozen label
/// column, a scrolling day/week/month/quarter axis, bars from start to due with
/// a progress fill, a today line, dependency arrows and the critical path.
///
/// Reaching every action without a pointer: each bar is a focus stop.
/// Left and right move it a day, shift plus left and right change its last
/// day, alt plus left and right its first day, Enter opens the task, and the
/// same moves are screen-reader actions. Tapping a label opens the sheet with
/// two date fields, the touch route (no dragging needed).
///
/// Only the rows that intersect the scroll window are built, so 500 bars cost
/// what is on screen.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/shortcuts/shortcut_registry.dart';
import '../../../l10n/l10n.dart';
import '../task_display.dart' show statusTone;
import 'gantt_model.dart';

const double _headerHeight = 52;
const double _barHeight = 22;
const double _handleWidth = 10;

/// Reports a bar moved to [next]; resolves true when it was written.
typedef GanttReschedule = Future<bool> Function(
  GanttBar bar,
  TimelineSpan next,
);

class GanttChart extends StatefulWidget {
  const GanttChart({
    required this.model,
    required this.scale,
    required this.today,
    required this.bucketLabel,
    required this.onOpen,
    required this.onReschedule,
    required this.onLabelTap,
    required this.onToggleGroup,
    this.compact = false,
    super.key,
  });

  final GanttModel model;
  final TimelineScale scale;
  final LocalDate today;

  /// The text of an axis column or heading, per the locale.
  final String Function(TimeBucket bucket, {required bool heading}) bucketLabel;
  final void Function(String taskId) onOpen;
  final GanttReschedule onReschedule;

  /// The label of a task was tapped: the reschedule sheet.
  final void Function(GanttBar bar) onLabelTap;
  final void Function(String groupKey) onToggleGroup;

  /// Phone width: two-line labels, a narrower label column.
  final bool compact;

  @override
  State<GanttChart> createState() => _GanttChartState();
}

class _GanttChartState extends State<GanttChart> {
  final ScrollController _h = ScrollController();
  final ScrollController _v = ScrollController();
  final Map<String, TimelineSpan> _preview = {};
  final Map<String, FocusNode> _focus = {};
  bool _positioned = false;

  double get _labelWidth => widget.compact ? 116 : 208;
  double get _rowHeight => widget.compact ? 52 : 38;

  @override
  void dispose() {
    _h.dispose();
    _v.dispose();
    for (final n in _focus.values) {
      n.dispose();
    }
    super.dispose();
  }

  FocusNode _nodeFor(String id) => _focus.putIfAbsent(
        id,
        () => FocusNode(debugLabel: 'gantt-bar-$id'),
      );

  TimelineAxis _axis() => TimelineAxis.covering(
        widget.model.dates,
        widget.scale,
        today: widget.today,
      );

  Future<void> _commit(GanttBar drawn, TimelineSpan next, String hlc) async {
    // The hlc the person saw when the gesture began, not the latest one: an
    // edit that lands mid-drag must make the write refuse.
    final bar = drawn.withHlc(hlc);
    if (next == bar.span) {
      setState(() => _preview.remove(bar.id));
      return;
    }
    setState(() => _preview[bar.id] = next);
    bool ok = false;
    try {
      ok = await widget.onReschedule(bar, next);
    } finally {
      // On success the data stream redraws the bar where it now belongs; on
      // failure the preview is dropped and the bar is where it was.
      if (mounted) setState(() => _preview.remove(bar.id));
    }
    if (!ok && mounted) _nodeFor(bar.id).requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final model = widget.model;
    final c = TfColorSet.of(context);
    final axis = _axis();
    final contentWidth = _labelWidth + axis.width;
    final rowCount = model.rows.length;
    final totalHeight = rowCount * _rowHeight;
    final rowOf = <String, int>{
      for (var i = 0; i < model.rows.length; i++)
        if (model.rows[i] case GanttTaskRow(:final bar)) bar.id: i,
    };

    return LayoutBuilder(
      builder: (context, box) {
        if (!_positioned) {
          _positioned = true;
          // Open with today in view, just right of the frozen labels.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !_h.hasClients) return;
            final target = axis.xOf(widget.today) - 2 * widget.scale.pxPerDay;
            _h.jumpTo(
              target.clamp(0, _h.position.maxScrollExtent).toDouble(),
            );
          });
        }
        final bodyHeight = math.max(0.0, box.maxHeight - _headerHeight);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: _headerHeight,
              child: ClipRect(
                child: AnimatedBuilder(
                  animation: _h,
                  builder: (context, _) {
                    final off = _h.hasClients ? _h.offset : 0.0;
                    return Transform.translate(
                      offset: Offset(-off, 0),
                      child: OverflowBox(
                        alignment: Alignment.topLeft,
                        minWidth: contentWidth,
                        maxWidth: contentWidth,
                        child: CustomPaint(
                          size: Size(contentWidth, _headerHeight),
                          painter: _HeaderPainter(
                            axis: axis,
                            left: _labelWidth,
                            colors: c,
                            labelOf: widget.bucketLabel,
                            textStyle: Theme.of(context).textTheme.labelSmall!,
                            direction: Directionality.of(context),
                            textScaler: MediaQuery.textScalerOf(context),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            SizedBox(
              height: bodyHeight,
              child: SingleChildScrollView(
                controller: _h,
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: contentWidth,
                  height: bodyHeight,
                  child: SingleChildScrollView(
                    controller: _v,
                    child: SizedBox(
                      width: contentWidth,
                      height: math.max(totalHeight, bodyHeight),
                      child: AnimatedBuilder(
                        animation: Listenable.merge([_h, _v]),
                        builder: (context, _) => _body(
                          context,
                          axis,
                          rowOf,
                          bodyHeight,
                          contentWidth,
                          totalHeight,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _body(
    BuildContext context,
    TimelineAxis axis,
    Map<String, int> rowOf,
    double bodyHeight,
    double contentWidth,
    double totalHeight,
  ) {
    final model = widget.model;
    final c = TfColorSet.of(context);
    final hOff = _h.hasClients ? _h.offset : 0.0;
    final vOff = _v.hasClients ? _v.offset : 0.0;
    final first = math.max(0, (vOff / _rowHeight).floor() - 1);
    final last = math.min(
      model.rows.length - 1,
      ((vOff + bodyHeight) / _rowHeight).ceil() + 1,
    );
    final spanOf = {
      for (final e in model.bars.entries)
        e.key: _preview[e.key] ?? e.value.span,
    };

    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned.fill(
          child: ExcludeSemantics(
            child: CustomPaint(
              painter: _BodyPainter(
                axis: axis,
                left: _labelWidth,
                rowHeight: _rowHeight,
                today: widget.today,
                arcs: model.arcs,
                critical: model.critical,
                rowOf: rowOf,
                spanOf: spanOf,
                colors: c,
                barHeight: _barHeight,
                showWeekends: widget.scale == TimelineScale.day,
                rows: model.rows.length,
              ),
            ),
          ),
        ),
        for (var i = first; i <= last; i++)
          if (i >= 0 && i < model.rows.length)
            ..._rowWidgets(context, i, model.rows[i], axis, hOff, spanOf),
      ],
    );
  }

  List<Widget> _rowWidgets(
    BuildContext context,
    int index,
    GanttRow row,
    TimelineAxis axis,
    double hOff,
    Map<String, TimelineSpan> spanOf,
  ) {
    final c = TfColorSet.of(context);
    final top = index * _rowHeight;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    switch (row) {
      case GanttGroupRow():
        return [
          Positioned(
            left: 0,
            top: top,
            width: _labelWidth + axis.width,
            height: _rowHeight,
            child: ExcludeSemantics(
              child: ColoredBox(color: c.surfaceSubtle.withValues(alpha: 0.6)),
            ),
          ),
          Positioned(
            left: hOff,
            top: top,
            width: _labelWidth,
            height: _rowHeight,
            child: Semantics(
              button: true,
              expanded: !row.collapsed,
              label: l10n.ganttGroupLabel(row.count, row.label),
              onTap: () => widget.onToggleGroup(row.key),
              excludeSemantics: true,
              child: InkWell(
                key: ValueKey('gantt-group-${row.key}'),
                onTap: () => widget.onToggleGroup(row.key),
                child: ExcludeSemantics(
                  child: Container(
                    color: c.surface,
                    padding: const EdgeInsets.symmetric(
                      horizontal: TfSpacing.s3,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          row.collapsed
                              ? Icons.chevron_right
                              : Icons.expand_more,
                          size: TfIcons.dense,
                          color: c.textSecondary,
                        ),
                        const SizedBox(width: TfSpacing.s2),
                        Expanded(
                          child: Text(
                            row.label,
                            maxLines: widget.compact ? 2 : 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ];
      case GanttTaskRow(:final bar):
        final span = spanOf[bar.id]!;
        final geo = axis.barOf(span);
        final tone = statusTone(bar.status);
        final color = tone.colorFor(c.brightness);
        final critical = widget.model.critical.contains(bar.id);
        final dragging = _preview.containsKey(bar.id);
        final barLeft = _labelWidth + geo.left;
        return [
          Positioned(
            left: barLeft,
            top: top + (_rowHeight - _barHeight) / 2,
            width: math.max(geo.width, _handleWidth * 2),
            height: _barHeight,
            child: _BarView(
              key: ValueKey('gantt-bar-${bar.id}'),
              bar: bar,
              span: span,
              color: color,
              outline: critical ? c.dangerFill : null,
              dragging: dragging,
              focusNode: _nodeFor(bar.id),
              axis: axis,
              label: l10n.ganttBarLabel(
                bar.title,
                widget.bucketLabel(
                  TimeBucket(TimeUnit.day, span.start, span.start),
                  heading: false,
                ),
                widget.bucketLabel(
                  TimeBucket(TimeUnit.day, span.end, span.end),
                  heading: false,
                ),
              ),
              critical: critical,
              onPreview: (next) => setState(() => _preview[bar.id] = next),
              onCommit: (next, hlc) => unawaited(_commit(bar, next, hlc)),
              onOpen: () => widget.onOpen(bar.id),
            ),
          ),
          Positioned(
            left: hOff,
            top: top,
            width: _labelWidth,
            height: _rowHeight,
            child: Semantics(
              button: true,
              label: l10n.ganttReschedule,
              value: bar.title,
              onTap: () => widget.onLabelTap(bar),
              excludeSemantics: true,
              child: InkWell(
                key: ValueKey('gantt-label-${bar.id}'),
                onTap: () => widget.onLabelTap(bar),
                child: ExcludeSemantics(
                  child: Container(
                    decoration: BoxDecoration(
                      color: c.surface,
                      border: BorderDirectional(
                        end: BorderSide(color: c.borderDivider),
                      ),
                    ),
                    padding: const EdgeInsetsDirectional.only(
                      start: TfSpacing.s5,
                      end: TfSpacing.s3,
                    ),
                    alignment: AlignmentDirectional.centerStart,
                    child: Row(
                      children: [
                        Icon(
                          TfIcons.status[tone],
                          size: TfIcons.inline,
                          color: color,
                        ),
                        const SizedBox(width: TfSpacing.s2),
                        Expanded(
                          child: Text(
                            bar.title,
                            maxLines: widget.compact ? 2 : 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ];
    }
  }
}

/// One bar: drag the body to move, drag an end to stretch, or use the keys.
class _BarView extends StatefulWidget {
  const _BarView({
    required this.bar,
    required this.span,
    required this.color,
    required this.outline,
    required this.dragging,
    required this.focusNode,
    required this.axis,
    required this.label,
    required this.critical,
    required this.onPreview,
    required this.onCommit,
    required this.onOpen,
    super.key,
  });

  final GanttBar bar;
  final TimelineSpan span;
  final Color color;
  final Color? outline;
  final bool dragging;
  final FocusNode focusNode;
  final TimelineAxis axis;
  final String label;
  final bool critical;
  final void Function(TimelineSpan next) onPreview;
  final void Function(TimelineSpan next, String hlc) onCommit;
  final VoidCallback onOpen;

  @override
  State<_BarView> createState() => _BarViewState();
}

enum _Grab { body, start, end }

class _BarViewState extends State<_BarView> {
  TimelineSpan? _origin;
  String? _originHlc;
  double _dx = 0;
  _Grab _grab = _Grab.body;

  TimelineSpan _apply(TimelineSpan base, _Grab grab, int days) {
    switch (grab) {
      case _Grab.body:
        return shiftSpan(base, days);
      case _Grab.start:
        return resizeSpanStart(base, base.start.addDays(days));
      case _Grab.end:
        return resizeSpanEnd(base, base.end.addDays(days));
    }
  }

  void _begin(_Grab grab) {
    _origin = widget.span;
    _originHlc = widget.bar.hlc;
    _dx = 0;
    _grab = grab;
    widget.focusNode.requestFocus();
  }

  void _update(double delta) {
    final origin = _origin;
    if (origin == null) return;
    _dx += delta;
    widget.onPreview(_apply(origin, _grab, widget.axis.daysFor(_dx)));
  }

  void _end() {
    final origin = _origin;
    if (origin == null) return;
    _origin = null;
    widget.onCommit(
      _apply(origin, _grab, widget.axis.daysFor(_dx)),
      _originHlc ?? widget.bar.hlc,
    );
  }

  void _step(_Grab grab, int days) => widget.onCommit(
        _apply(widget.span, grab, days),
        widget.bar.hlc,
      );

  KeyEventResult _key(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final k = e.logicalKey;
    final kb = HardwareKeyboard.instance;
    int dir = 0;
    if (k == LogicalKeyboardKey.arrowLeft) dir = -1;
    if (k == LogicalKeyboardKey.arrowRight) dir = 1;
    if (dir != 0 && AppShortcutRegistry.ganttBar.matches(e)) {
      if (kb.isShiftPressed) {
        _step(_Grab.end, dir);
      } else if (kb.isAltPressed) {
        _step(_Grab.start, dir);
      } else {
        _step(_Grab.body, dir);
      }
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter) {
      widget.onOpen();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final focused = widget.focusNode.hasFocus;
    final span = widget.span;
    final resizable = span.resizable;
    final bar = widget.bar;
    return Semantics(
      container: true,
      label: widget.label,
      value: widget.critical ? l10n.ganttBarCritical : null,
      focusable: true,
      onTap: widget.onOpen,
      customSemanticsActions: {
        CustomSemanticsAction(label: l10n.ganttActionEarlier): () =>
            _step(_Grab.body, -1),
        CustomSemanticsAction(label: l10n.ganttActionLater): () =>
            _step(_Grab.body, 1),
        if (resizable) ...{
          CustomSemanticsAction(label: l10n.ganttActionLonger): () =>
              _step(_Grab.end, 1),
          CustomSemanticsAction(label: l10n.ganttActionShorter): () =>
              _step(_Grab.end, -1),
        },
      },
      child: Focus(
        focusNode: widget.focusNode,
        onKeyEvent: _key,
        onFocusChange: (_) => setState(() {}),
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                // The bar's own Semantics carries label, tap and the custom
                // actions; a second unnamed tap/scroll node would duplicate it.
                excludeFromSemantics: true,
                // Count the drag from the touch, not from where the slop
                // ended: at week scale the slop alone is a whole day.
                dragStartBehavior: DragStartBehavior.down,
                onTap: () {
                  widget.focusNode.requestFocus();
                  widget.onOpen();
                },
                onHorizontalDragStart: (_) => _begin(_Grab.body),
                onHorizontalDragUpdate: (d) => _update(d.delta.dx),
                onHorizontalDragEnd: (_) => _end(),
                onHorizontalDragCancel: _end,
                child: ExcludeSemantics(
                  child: MouseRegion(
                    cursor: SystemMouseCursors.grab,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: widget.color.withValues(alpha: 0.28),
                        borderRadius: BorderRadius.circular(TfRadius.sm),
                        border: Border.all(
                          color: focused
                              ? c.focusRing
                              : (widget.outline ?? widget.color),
                          width: focused || widget.outline != null ? 2 : 1,
                        ),
                      ),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: FractionallySizedBox(
                          widthFactor: bar.progress,
                          heightFactor: 1,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: widget.color.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(TfRadius.sm),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (resizable) ...[
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                width: _handleWidth,
                child: _Handle(
                  keyName: 'start',
                  onStart: () => _begin(_Grab.start),
                  onUpdate: _update,
                  onEnd: _end,
                ),
              ),
              PositionedDirectional(
                end: 0,
                top: 0,
                bottom: 0,
                width: _handleWidth,
                child: _Handle(
                  keyName: 'end',
                  onStart: () => _begin(_Grab.end),
                  onUpdate: _update,
                  onEnd: _end,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Handle extends StatelessWidget {
  const _Handle({
    required this.keyName,
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
  });

  final String keyName;
  final VoidCallback onStart;
  final void Function(double dx) onUpdate;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: MouseRegion(
          cursor: SystemMouseCursors.resizeLeftRight,
          child: GestureDetector(
            key: ValueKey('gantt-handle-$keyName'),
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onHorizontalDragStart: (_) => onStart(),
            onHorizontalDragUpdate: (d) => onUpdate(d.delta.dx),
            onHorizontalDragEnd: (_) => onEnd(),
            onHorizontalDragCancel: onEnd,
          ),
        ),
      );
}

// ── painters ──────────────────────────────────────────────────────────────

final class _HeaderPainter extends CustomPainter {
  _HeaderPainter({
    required this.axis,
    required this.left,
    required this.colors,
    required this.labelOf,
    required this.textStyle,
    required this.direction,
    required this.textScaler,
  });

  final TimelineAxis axis;
  final double left;
  final TfColorSet colors;
  final String Function(TimeBucket, {required bool heading}) labelOf;
  final TextStyle textStyle;
  final TextDirection direction;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = colors.borderDivider
      ..strokeWidth = 1;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = colors.surface,
    );
    final half = size.height / 2;
    void text(String s, double x, double y, double maxWidth, Color color) {
      final tp = TextPainter(
        text: TextSpan(text: s, style: textStyle.copyWith(color: color)),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: math.max(8, maxWidth));
      tp.paint(canvas, Offset(x, y + (half - tp.height) / 2));
    }

    for (final b in axis.headings) {
      final x = left + axis.xOf(_clamp(b.start));
      final w = b.days * axis.pxPerDay;
      canvas.drawLine(Offset(x, 0), Offset(x, half), line);
      text(labelOf(b, heading: true), x + 6, 0, math.max(24, w - 8),
          colors.textSecondary);
    }
    canvas.drawLine(Offset(0, half), Offset(size.width, half), line);
    for (final b in axis.labels) {
      final x = left + axis.xOf(_clamp(b.start));
      canvas.drawLine(Offset(x, half), Offset(x, size.height), line);
      text(labelOf(b, heading: false), x + 4, half, b.days * axis.pxPerDay - 6,
          colors.textMuted);
    }
    canvas.drawLine(
      Offset(0, size.height - 0.5),
      Offset(size.width, size.height - 0.5),
      line,
    );
    canvas.drawLine(Offset(left, 0), Offset(left, size.height), line);
  }

  LocalDate _clamp(LocalDate d) => d.isBefore(axis.start) ? axis.start : d;

  @override
  bool shouldRepaint(_HeaderPainter old) =>
      old.axis.start != axis.start ||
      old.axis.end != axis.end ||
      old.axis.scale != axis.scale ||
      old.colors != colors ||
      old.textScaler != textScaler;
}

final class _BodyPainter extends CustomPainter {
  _BodyPainter({
    required this.axis,
    required this.left,
    required this.rowHeight,
    required this.today,
    required this.arcs,
    required this.critical,
    required this.rowOf,
    required this.spanOf,
    required this.colors,
    required this.barHeight,
    required this.showWeekends,
    required this.rows,
  });

  final TimelineAxis axis;
  final double left;
  final double rowHeight;
  final LocalDate today;
  final List<GraphArc> arcs;
  final Set<String> critical;
  final Map<String, int> rowOf;
  final Map<String, TimelineSpan> spanOf;
  final TfColorSet colors;
  final double barHeight;
  final bool showWeekends;
  final int rows;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = colors.borderDivider.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    if (showWeekends) {
      final shade = Paint()
        ..color = colors.surfaceSubtle.withValues(alpha: 0.5);
      for (final b in axis.labels) {
        if (b.start.weekday >= 6) {
          canvas.drawRect(
            Rect.fromLTWH(
              left + axis.xOf(b.start),
              0,
              axis.pxPerDay,
              size.height,
            ),
            shade,
          );
        }
      }
    }
    for (final b in axis.labels) {
      final x = left + axis.xOf(b.start);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var i = 1; i <= rows; i++) {
      canvas.drawLine(
        Offset(0, i * rowHeight),
        Offset(size.width, i * rowHeight),
        grid,
      );
    }

    // Arrows, blocker end to blocked start.
    final normal = Paint()
      ..color = colors.textMuted
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final hot = Paint()
      ..color = colors.dangerFill
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final a in arcs) {
      final r1 = rowOf[a.from];
      final r2 = rowOf[a.to];
      final s1 = spanOf[a.from];
      final s2 = spanOf[a.to];
      if (r1 == null || r2 == null || s1 == null || s2 == null) continue;
      final paint =
          critical.contains(a.from) && critical.contains(a.to) ? hot : normal;
      final x1 = left + axis.xOf(s1.end) + axis.pxPerDay;
      final x2 = left + axis.xOf(s2.start);
      final y1 = r1 * rowHeight + rowHeight / 2;
      final y2 = r2 * rowHeight + rowHeight / 2;
      final mid = math.max(x1 + 8, math.min(x2 - 8, x1 + 8));
      final path = Path()
        ..moveTo(x1, y1)
        ..lineTo(mid, y1)
        ..lineTo(mid, y2)
        ..lineTo(x2, y2);
      canvas.drawPath(path, paint);
      final head = Path()
        ..moveTo(x2, y2)
        ..relativeLineTo(-6, -4)
        ..relativeLineTo(0, 8)
        ..close();
      canvas.drawPath(head, paint..style = PaintingStyle.fill);
      paint.style = PaintingStyle.stroke;
    }

    // Today: the only copper rule.
    if (!today.isBefore(axis.start) && !today.isAfter(axis.end)) {
      final x = left + axis.xOf(today) + axis.pxPerDay / 2;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        Paint()
          ..color = colors.copperFill
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_BodyPainter old) => true;
}
