/// Task row, C-25 and C-55: the highest-traffic component in the app.
///
/// One row shows a checkbox, a title (two lines, then an ellipsis) and a line
/// of optional metadata: priority glyph, due label, project chip, up to three
/// tags and "+n", subtask progress, estimate, recurrence, reminder. A pin sits
/// at the end of the title. Every piece is optional and none can push the row
/// past its width: metadata wraps to a new line and long text is ellipsised.
///
/// Platform behaviour (03 section 7.1):
///  * desktop: the row is one Tab stop; Enter opens, Space completes; the
///    action buttons appear on hover and on focus and are reachable by Tab
///    once shown;
///  * Android: no hover. An overflow button is always visible, long-press
///    reports `onLongPress`, and an optional swipe from each edge runs
///    [startSwipe] and [endSwipe]. The overflow menu is the tap alternative to
///    every swipe (the app lists the same actions in it).
///
/// The row is controlled and holds no data: completing, opening and swiping
/// are callbacks, and every string (including the spoken summary) is passed in.
/// Priority is drawn as a glyph whose shape carries the level, so it is
/// distinguishable without colour (C-63).
library;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart' show KeyDownEvent, LogicalKeyboardKey;

import '../foundation/density_scope.dart';
import '../foundation/motion_widgets.dart';
import '../foundation/text_direction.dart';
import '../foundation/text_measure.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';
import 'button.dart';
import 'checkbox.dart';
import 'chip.dart';
import 'due_label.dart';
import 'skeleton.dart';
import 'strike_sweep.dart';

/// Where a dragged row would land.
enum TfTaskRowDrop { none, above, below }

/// A tag on a row.
@immutable
final class TfTaskRowTag {
  const TfTaskRowTag(this.label, {this.color});

  final String label;
  final Color? color;
}

/// A hover action (desktop) such as "Schedule" or "Delete".
@immutable
final class TfTaskRowAction {
  const TfTaskRowAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;

  /// Accessible name and tooltip.
  final String label;
  final VoidCallback onPressed;
}

/// Row width from which a compact row shows tags at all.
const double _compactTagsWidth = 900;

enum TfSwipeTone { success, info, danger }

/// A swipe action (Android). [onTriggered] runs when the swipe passes its
/// threshold; the row springs back and the app decides what changes, so the
/// list always shows the true state.
@immutable
final class TfSwipeAction {
  const TfSwipeAction({
    required this.label,
    required this.icon,
    required this.onTriggered,
    this.tone = TfSwipeTone.success,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTriggered;
  final TfSwipeTone tone;
}

final class TfTaskRow extends StatefulWidget {
  const TfTaskRow({
    required this.title,
    required this.completed,
    required this.onToggleComplete,
    required this.checkboxLabel,
    this.semanticLabel,
    this.completedLabel,
    this.onOpen,
    this.priority,
    this.priorityLabel,
    this.dueKind = TfDueKind.none,
    this.dueText,
    this.dueAbsoluteText,
    this.projectName,
    this.projectColor,
    this.tags = const [],
    this.maxTags = 3,
    this.tagsMoreLabel,
    this.subtaskDone,
    this.subtaskTotal,
    this.subtaskLabel,
    this.estimateText,
    this.recurrenceLabel,
    this.reminderLabel,
    this.pinnedLabel,
    this.selected = false,
    this.dragging = false,
    this.drop = TfTaskRowDrop.none,
    this.dragHandle,
    this.actions = const [],
    this.moreLabel,
    this.onMore,
    this.onLongPress,
    this.startSwipe,
    this.endSwipe,
    this.focusNode,
    super.key,
  }) : assert(
          priority == null || priorityLabel != null,
          'a priority glyph needs its spoken name',
        );

  final String title;
  final bool completed;

  /// Null disables the checkbox.
  final ValueChanged<bool>? onToggleComplete;

  /// Accessible name of the checkbox, "Complete Pay rent".
  final String checkboxLabel;

  /// Replaces the composed spoken description. By default the row reads: title,
  /// status ([completedLabel] when done), priority, due text and date, project,
  /// tags, subtasks, estimate, recurrence, reminder, pinned.
  final String? semanticLabel;

  /// "Completed": spoken after the title of a finished task, so status is not
  /// only a tick.
  final String? completedLabel;

  /// Enter, a click and a tap. Null makes the row inert.
  final VoidCallback? onOpen;

  final TfPriorityLevel? priority;

  /// "High priority". Required with [priority].
  final String? priorityLabel;
  final TfDueKind dueKind;
  final String? dueText;
  final String? dueAbsoluteText;
  final String? projectName;
  final Color? projectColor;
  final List<TfTaskRowTag> tags;

  /// How many tags show before "+n".
  final int maxTags;

  /// Spoken form of "+n", for example "4 more tags". Gets the hidden count.
  final String Function(int hidden)? tagsMoreLabel;
  final int? subtaskDone;
  final int? subtaskTotal;

  /// "2 of 5 subtasks done".
  final String? subtaskLabel;

  /// "1h 30m".
  final String? estimateText;

  /// Non-null shows the recurrence icon; the text is its tooltip and name.
  final String? recurrenceLabel;

  /// Non-null shows the reminder icon.
  final String? reminderLabel;

  /// Non-null shows the pin.
  final String? pinnedLabel;
  final bool selected;
  final bool dragging;
  final TfTaskRowDrop drop;

  /// A drag handle the app supplies (for example wrapped in a
  /// `ReorderableDragStartListener`). Hidden until hover or focus on desktop.
  final Widget? dragHandle;

  /// Desktop hover actions, left to right.
  final List<TfTaskRowAction> actions;

  /// Android overflow button (always visible) and its name.
  final String? moreLabel;
  final VoidCallback? onMore;
  final VoidCallback? onLongPress;

  /// Swipe left-to-right and right-to-left (Android). Left-to-right is
  /// conventionally "complete".
  final TfSwipeAction? startSwipe;
  final TfSwipeAction? endSwipe;
  final FocusNode? focusNode;

  @override
  State<TfTaskRow> createState() => TfTaskRowState();
}

final class TfTaskRowState extends State<TfTaskRow> {
  final Key _dismissKey = UniqueKey();
  FocusNode? _owned;
  bool _hovered = false;
  bool _pointerFocus = false;
  bool _pressed = false;

  FocusNode get _node => widget.focusNode ?? (_owned ??= FocusNode());

  /// Whether the hover actions are showing. Public for tests.
  bool get actionsRevealed => _hovered || _node.hasFocus;

  @override
  void initState() {
    super.initState();
    _node.addListener(_changed);
  }

  @override
  void didUpdateWidget(TfTaskRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _owned)?.removeListener(_changed);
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

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    // Keys typed into a focused descendant (an action button) stay with it.
    if (!node.hasPrimaryFocus) return KeyEventResult.ignored;
    if (_pointerFocus) setState(() => _pointerFocus = false);
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (widget.onOpen == null) return KeyEventResult.ignored;
      widget.onOpen!();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space) {
      final toggle = widget.onToggleComplete;
      if (toggle == null) return KeyEventResult.ignored;
      toggle(!widget.completed);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _setPressed(bool value) {
    if (_pressed != value && mounted) setState(() => _pressed = value);
  }

  void _tap() {
    if (!_node.hasFocus) {
      _pointerFocus = true;
      _node.requestFocus();
    }
    widget.onOpen?.call();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => _build(context, box.maxWidth),
      );

  Widget _build(BuildContext context, double rowWidth) {
    final w = widget;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final motion = TfMotion.of(context);
    final touch = tfIsTouchPlatform(context);
    final compact = TfDensityScope.of(context) == TfDensity.compact;
    final focused = _node.hasFocus && !_pointerFocus;
    final revealed = !touch && actionsRevealed;

    final titleStyle = (compact ? text.bodyMedium : text.bodyLarge)!.copyWith(
      color: w.completed ? c.textMuted : c.textPrimary,
    );
    final checkSide = touch ? TfTouchTarget.android : TfTouchTarget.desktop;
    final lineHeight =
        MediaQuery.textScalerOf(context).scale(titleStyle.fontSize ?? 16) *
            (titleStyle.height ?? 1.4);
    final titleTop = ((checkSide - lineHeight) / 2).clamp(0.0, 24.0);
    final verticalPad = touch || compact ? 0.0 : TfSpacing.s2;

    final meta = _metaItems(context, c, text);

    Widget content = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        TfSpacing.s3,
        verticalPad,
        touch ? 0 : TfSpacing.s3,
        verticalPad,
      ),
      child: Row(
        crossAxisAlignment:
            compact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          if (w.dragHandle != null)
            Opacity(
              opacity: touch || revealed || w.dragging ? 1 : 0,
              child: w.dragHandle,
            ),
          TfCheckboxBare(
            value: w.completed,
            onChanged: w.onToggleComplete,
            semanticLabel: w.checkboxLabel,
            skipTraversal: true,
          ),
          const SizedBox(width: TfSpacing.s2),
          Expanded(
            // The row's own label says all of this; reading the pieces too
            // would say everything twice.
            child: ExcludeSemantics(
              child: LayoutBuilder(
                builder: (context, box) {
                  if (compact) {
                    return _compactLine(
                      context,
                      c,
                      text,
                      titleStyle,
                      box.maxWidth,
                      rowWidth,
                      checkSide,
                    );
                  }
                  final titleRow = Padding(
                    padding: EdgeInsets.only(top: titleTop),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: AnimatedDefaultTextStyle(
                            duration: motion.fast,
                            style: titleStyle,
                            child: TfStrikeSweep(
                              struck: w.completed,
                              color: c.textMuted,
                              child: TfBidiText(
                                w.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                        if (w.priority != null) ...[
                          const SizedBox(width: TfSpacing.s3),
                          Padding(
                            padding: const EdgeInsets.only(top: TfSpacing.s2),
                            child: Icon(
                              TfIcons.priority[w.priority!],
                              size: TfIcons.inline,
                              fill: TfIcons.activeFill,
                              color: _priorityColour(c),
                            ),
                          ),
                        ],
                        if (w.pinnedLabel != null) ...[
                          const SizedBox(width: TfSpacing.s3),
                          Padding(
                            padding: const EdgeInsets.only(top: TfSpacing.s2),
                            child: Icon(
                              TfIcons.pin,
                              fill: TfIcons.activeFill,
                              size: TfIcons.inline,
                              color: c.copperText,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                  if (meta.isEmpty) return titleRow;
                  final metaWrap = Wrap(
                    spacing: TfSpacing.s4,
                    runSpacing: TfSpacing.s2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: meta,
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      titleRow,
                      Padding(
                        padding: EdgeInsets.only(
                          top: TfSpacing.s1,
                          bottom: compact ? TfSpacing.s2 : TfSpacing.s3,
                        ),
                        child: metaWrap,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          if (!touch && w.actions.isNotEmpty)
            SizedBox(
              width:
                  w.actions.length * TfDensityScope.controlHeight(context) + 2,
            ),
          if (touch && w.onMore != null)
            TfIconButton(
              icon: TfIcons.more,
              semanticLabel: w.moreLabel ?? '',
              onPressed: w.onMore,
            ),
        ],
      ),
    );

    // Hover actions float over the end of the first line.
    if (!touch && w.actions.isNotEmpty) {
      content = Stack(
        children: [
          content,
          PositionedDirectional(
            end: TfSpacing.s3,
            top: verticalPad,
            // Hidden buttons stay focusable on purpose: Tab onto one makes the
            // row focus-within, which reveals them, so keyboard users never
            // meet an invisible control.
            child: IgnorePointer(
              ignoring: !revealed,
              child: Opacity(
                opacity: revealed ? 1 : 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(TfRadius.md),
                    border: Border.all(color: c.borderDivider),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final a in w.actions)
                        TfIconButton(
                          icon: a.icon,
                          semanticLabel: a.label,
                          tooltip: a.label,
                          onPressed: a.onPressed,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    final Color? fill = w.dragging
        ? c.surface
        : w.selected
            ? c.selected
            : _hovered
                ? c.surfaceSubtle.withValues(alpha: 0.6)
                : null;

    Widget row = AnimatedContainer(
      duration: motion.fast,
      curve: motion.standard,
      decoration: BoxDecoration(
        color: fill,
        boxShadow: w.dragging ? TfElevation.medium : null,
        border: Border(
          bottom: BorderSide(color: c.borderDivider),
        ),
      ),
      foregroundDecoration: BoxDecoration(
        border: BorderDirectional(
          top: w.drop == TfTaskRowDrop.above
              ? BorderSide(color: c.focusRing, width: TfFocusRing.width)
              : BorderSide.none,
          bottom: w.drop == TfTaskRowDrop.below
              ? BorderSide(color: c.focusRing, width: TfFocusRing.width)
              : BorderSide.none,
          start: focused
              ? BorderSide(color: c.focusRing, width: TfFocusRing.width)
              : BorderSide.none,
        ),
      ),
      child: content,
    );

    row = MouseRegion(
      cursor: w.onOpen == null ? MouseCursor.defer : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // The row's Semantics below already carries tap and long press with
        // the spoken label; a second, unnamed tap node would be a duplicate.
        excludeFromSemantics: true,
        onTap: w.onOpen == null ? null : _tap,
        onTapDown: w.onOpen == null ? null : (_) => _setPressed(true),
        onTapUp: w.onOpen == null ? null : (_) => _setPressed(false),
        onTapCancel: w.onOpen == null ? null : () => _setPressed(false),
        onLongPress: w.onLongPress,
        // A full-width row shrinks by less than a button does (a 0.97 scale
        // would move its edges by several pixels).
        child: TfPressScale(
          pressed: _pressed,
          scale: tfPressedScaleRow,
          child: row,
        ),
      ),
    );

    if (touch && (w.startSwipe != null || w.endSwipe != null)) {
      row = Dismissible(
        key: _dismissKey,
        direction: w.startSwipe != null && w.endSwipe != null
            ? DismissDirection.horizontal
            : w.startSwipe != null
                ? DismissDirection.startToEnd
                : DismissDirection.endToStart,
        dismissThresholds: const {
          DismissDirection.startToEnd: 0.35,
          DismissDirection.endToStart: 0.35,
        },
        background: _SwipeBackground(
          action: w.startSwipe,
          alignment: AlignmentDirectional.centerStart,
        ),
        secondaryBackground: _SwipeBackground(
          action: w.endSwipe,
          alignment: AlignmentDirectional.centerEnd,
        ),
        confirmDismiss: (direction) async {
          final action = direction == DismissDirection.startToEnd
              ? w.startSwipe
              : w.endSwipe;
          action?.onTriggered();
          // Never remove the row here: the data stream decides what changes.
          return false;
        },
        child: row,
      );
    }

    final customActions = <CustomSemanticsAction, VoidCallback>{
      for (final a in w.actions)
        CustomSemanticsAction(label: a.label): a.onPressed,
      if (w.startSwipe != null)
        CustomSemanticsAction(label: w.startSwipe!.label):
            w.startSwipe!.onTriggered,
      if (w.endSwipe != null)
        CustomSemanticsAction(label: w.endSwipe!.label):
            w.endSwipe!.onTriggered,
    };

    // A group of its own: reading-order traversal would otherwise sort the hover
    // buttons (which sit a few pixels into the next row's band) after the next
    // row, and Tab would skip them. Inside the group the order is the tree's:
    // the row, then its actions.
    return FocusTraversalGroup(
      policy: WidgetOrderTraversalPolicy(),
      child: Focus(
        focusNode: _node,
        onKeyEvent: _onKey,
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          label: w.semanticLabel ?? _spoken(),
          selected: w.selected,
          onTap: w.onOpen,
          onLongPress: w.onLongPress,
          customSemanticsActions: customActions,
          child: row,
        ),
      ),
    );
  }

  String _spoken() {
    final w = widget;
    return [
      w.title,
      if (w.completed && w.completedLabel != null) w.completedLabel!,
      if (w.priorityLabel != null) w.priorityLabel!,
      if (w.dueText != null) w.dueText!,
      if (w.dueAbsoluteText != null) w.dueAbsoluteText!,
      if (w.projectName != null) w.projectName!,
      for (final t in w.tags) t.label,
      if (w.subtaskLabel != null) w.subtaskLabel!,
      if (w.estimateText != null) w.estimateText!,
      if (w.recurrenceLabel != null) w.recurrenceLabel!,
      if (w.reminderLabel != null) w.reminderLabel!,
      if (w.pinnedLabel != null) w.pinnedLabel!,
    ].join(', ');
  }

  /// Priority is carried by the glyph's shape. Only the two urgent levels also
  /// take their semantic colour; the rest stay muted so a list of tasks is not
  /// a list of coloured arrows.
  Color _priorityColour(TfColorSet c) {
    final level = widget.priority!;
    return level == TfPriorityLevel.veryHigh || level == TfPriorityLevel.high
        ? level.colorIn(c)
        : c.textMuted;
  }

  /// The compact row: one line, always. The title takes what the metadata
  /// leaves; when space is short the metadata drops pieces in a fixed order
  /// (reminder, recurrence, estimate, subtask count, tags beyond the first,
  /// project) and only then does the title ellipsise. Tags do not show under
  /// [_compactTagsWidth].
  Widget _compactLine(
    BuildContext context,
    TfColorSet c,
    TextTheme text,
    TextStyle titleStyle,
    double width,
    double rowWidth,
    double checkSide,
  ) {
    final w = widget;
    final motion = TfMotion.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final muted = text.bodyMedium?.copyWith(color: c.textMuted);
    final label = text.labelLarge!;
    final bodyStyle = text.bodyMedium!;
    double textW(String t, TextStyle st) => tfMeasureTextWidth(context, t, st);
    double chipW(String t, double max, bool dot) {
      final raw = textW(t, label) + 2 * TfSpacing.s4 + 2 + (dot ? 16 : 0);
      return raw > max ? max : raw;
    }

    const gap = TfSpacing.s3;
    final tagsAllowed = rowWidth >= _compactTagsWidth && w.tags.isNotEmpty;
    final hasDue = w.dueKind != TfDueKind.none || w.dueText != null;
    final hasSub = w.subtaskTotal != null && w.subtaskTotal! > 0;

    // Fixed trailing cluster: priority glyph and pin.
    final trailingW = (w.priority != null ? 16 + gap : 0) +
        (w.pinnedLabel != null ? 16 + gap : 0);

    // Candidate levels from richest to poorest.
    final levels = <({
      bool bell,
      bool recurrence,
      bool estimate,
      bool subtasks,
      int tags,
      bool project,
    })>[];
    var bell = w.reminderLabel != null;
    var rec = w.recurrenceLabel != null;
    var est = w.estimateText != null;
    var sub = hasSub;
    var tags = tagsAllowed ? w.tags.length.clamp(0, w.maxTags) : 0;
    var project = w.projectName != null;
    void push() => levels.add((
          bell: bell,
          recurrence: rec,
          estimate: est,
          subtasks: sub,
          tags: tags,
          project: project,
        ));
    push();
    if (bell) {
      bell = false;
      push();
    }
    if (rec) {
      rec = false;
      push();
    }
    if (est) {
      est = false;
      push();
    }
    if (sub) {
      sub = false;
      push();
    }
    if (tags > 1) {
      tags = 1;
      push();
    }
    if (project) {
      project = false;
      push();
    }

    double widthOf(
        ({
          bool bell,
          bool recurrence,
          bool estimate,
          bool subtasks,
          int tags,
          bool project,
        }) l) {
      final parts = <double>[];
      if (hasDue) {
        parts.add(
          16 + (w.dueText != null ? 4 + textW(w.dueText!, bodyStyle) : 0),
        );
      }
      if (l.project) {
        parts.add(chipW(w.projectName!, 160, w.projectColor != null));
      }
      for (var i = 0; i < l.tags; i++) {
        parts.add(chipW(w.tags[i].label, 120, w.tags[i].color != null));
      }
      if (tagsAllowed && w.tags.length > l.tags) {
        parts.add(textW('+${w.tags.length - l.tags}', bodyStyle));
      }
      if (l.subtasks) {
        parts.add(16 +
            4 +
            textW('${w.subtaskDone ?? 0}/${w.subtaskTotal}', bodyStyle));
      }
      if (l.estimate) parts.add(16 + 4 + textW(w.estimateText!, bodyStyle));
      if (l.recurrence) parts.add(16);
      if (l.bell) parts.add(16);
      if (parts.isEmpty) return 0;
      return parts.fold<double>(0, (a, b) => a + b) + gap * (parts.length - 1);
    }

    final titleMin =
        [textW(w.title, titleStyle), 120.0].reduce((a, b) => a < b ? a : b);
    final room = width - trailingW - titleMin - gap - 8;
    var chosen = levels.last;
    for (final l in levels) {
      if (widthOf(l) <= room) {
        chosen = l;
        break;
      }
    }

    final items = <Widget>[];
    void add(Widget item) => items.add(item);
    if (hasDue) {
      add(
        Flexible(
          child: TfDueLabel(
            kind: w.dueKind,
            text: w.dueText,
            absoluteText: w.dueAbsoluteText,
          ),
        ),
      );
    }
    if (chosen.project) {
      add(TfChip(label: w.projectName!, color: w.projectColor, maxWidth: 160));
    }
    for (var i = 0; i < chosen.tags; i++) {
      add(TfChip(
          label: w.tags[i].label, color: w.tags[i].color, maxWidth: 120));
    }
    if (tagsAllowed && w.tags.length > chosen.tags) {
      add(
        Semantics(
          label: w.tagsMoreLabel?.call(w.tags.length - chosen.tags),
          child: Text('+${w.tags.length - chosen.tags}', style: muted),
        ),
      );
    }
    if (chosen.subtasks) {
      add(
        _MetaIcon(
          icon: TfIcons.subtask,
          text: '${w.subtaskDone ?? 0}/${w.subtaskTotal}',
          style: muted,
          colour: c.textMuted,
        ),
      );
    }
    if (chosen.estimate) {
      add(
        _MetaIcon(
          icon: TfIcons.estimate,
          text: w.estimateText,
          style: muted,
          colour: c.textMuted,
        ),
      );
    }
    if (chosen.recurrence) {
      add(_MetaIcon(
          icon: TfIcons.recurring, style: muted, colour: c.textMuted));
    }
    if (chosen.bell) {
      add(_MetaIcon(icon: TfIcons.reminder, style: muted, colour: c.textMuted));
    }

    // Every compact row is the same height, with or without chips: the tallest
    // thing any row could hold at this text size.
    final chipH =
        scaler.scale(label.fontSize! * label.height!) + 2 * TfSpacing.s1 + 2;
    final minH = [
      checkSide,
      scaler.scale(titleStyle.fontSize! * titleStyle.height!),
      chipH < TfChip.height ? TfChip.height : chipH,
    ].reduce((a, b) => a > b ? a : b);

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minH),
      child: Row(
        children: [
          Expanded(
            child: AnimatedDefaultTextStyle(
              duration: motion.fast,
              style: titleStyle,
              child: TfStrikeSweep(
                struck: w.completed,
                color: c.textMuted,
                child: TfBidiText(
                  w.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
          if (items.isNotEmpty) ...[
            const SizedBox(width: gap),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: (width - trailingW - titleMin - gap).clamp(
                  0.0,
                  double.infinity,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) const SizedBox(width: gap),
                    items[i],
                  ],
                ],
              ),
            ),
          ],
          if (w.priority != null) ...[
            const SizedBox(width: gap),
            Icon(
              TfIcons.priority[w.priority!],
              size: TfIcons.inline,
              fill: TfIcons.activeFill,
              color: _priorityColour(c),
            ),
          ],
          if (w.pinnedLabel != null) ...[
            const SizedBox(width: gap),
            Icon(
              TfIcons.pin,
              fill: TfIcons.activeFill,
              size: TfIcons.inline,
              color: c.copperText,
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _metaItems(BuildContext context, TfColorSet c, TextTheme text) {
    final w = widget;
    final items = <Widget>[];
    final muted = text.bodyMedium?.copyWith(color: c.textMuted);

    if (w.dueKind != TfDueKind.none || w.dueText != null) {
      items.add(
        TfDueLabel(
          kind: w.dueKind,
          text: w.dueText,
          absoluteText: w.dueAbsoluteText,
        ),
      );
    }
    if (w.projectName != null) {
      items.add(
        TfChip(label: w.projectName!, color: w.projectColor, maxWidth: 160),
      );
    }
    for (final t in w.tags.take(w.maxTags)) {
      items.add(TfChip(label: t.label, color: t.color, maxWidth: 120));
    }
    if (w.tags.length > w.maxTags) {
      items.add(
        Semantics(
          label: w.tagsMoreLabel?.call(w.tags.length - w.maxTags),
          child: Text('+${w.tags.length - w.maxTags}', style: muted),
        ),
      );
    }
    if (w.subtaskTotal != null && w.subtaskTotal! > 0) {
      items.add(
        _MetaIcon(
          icon: TfIcons.subtask,
          text: '${w.subtaskDone ?? 0}/${w.subtaskTotal}',
          style: muted,
          colour: c.textMuted,
        ),
      );
    }
    if (w.estimateText != null) {
      items.add(
        _MetaIcon(
          icon: TfIcons.estimate,
          text: w.estimateText,
          style: muted,
          colour: c.textMuted,
        ),
      );
    }
    if (w.recurrenceLabel != null) {
      items.add(
        _MetaIcon(icon: TfIcons.recurring, style: muted, colour: c.textMuted),
      );
    }
    if (w.reminderLabel != null) {
      items.add(
        _MetaIcon(icon: TfIcons.reminder, style: muted, colour: c.textMuted),
      );
    }
    return items;
  }
}

final class _MetaIcon extends StatelessWidget {
  const _MetaIcon({
    required this.icon,
    required this.style,
    required this.colour,
    this.text,
  });

  final IconData icon;
  final String? text;
  final TextStyle? style;
  final Color colour;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: TfIcons.inline, color: colour),
          if (text != null) ...[
            const SizedBox(width: TfSpacing.s2),
            Flexible(
              child: Text(
                text!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
          ],
        ],
      );
}

final class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({required this.action, required this.alignment});

  final TfSwipeAction? action;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final a = action;
    if (a == null) return const SizedBox.shrink();
    final c = TfColorSet.of(context);
    final (bg, fg) = switch (a.tone) {
      TfSwipeTone.success => (c.successSoft, c.successText),
      TfSwipeTone.info => (c.infoSoft, c.infoText),
      TfSwipeTone.danger => (c.dangerSoft, c.dangerText),
    };
    return Container(
      color: bg,
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: TfSpacing.s5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(a.icon, color: fg, size: TfIcons.standard),
          const SizedBox(width: TfSpacing.s3),
          Flexible(
            child: Text(
              a.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  Theme.of(context).textTheme.labelLarge?.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

/// The loading state of a task row: same height and shape, so the list does not
/// jump when data arrives. Never a spinner.
final class TfTaskRowSkeleton extends StatelessWidget {
  const TfTaskRowSkeleton({
    required this.semanticLabel,
    this.twoLines = true,
    this.animate = true,
    super.key,
  });

  final String semanticLabel;
  final bool twoLines;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return TfSkeleton(
      semanticLabel: semanticLabel,
      animate: animate,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: TfSpacing.s3,
          vertical: TfSpacing.s3,
        ),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.borderDivider)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.all(TfSpacing.s2),
              child: TfSkeletonBlock(width: 20, height: 20),
            ),
            const SizedBox(width: TfSpacing.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: TfSpacing.s2),
                  const TfSkeletonBlock(height: 12),
                  if (twoLines) ...[
                    const SizedBox(height: TfSpacing.s3),
                    const FractionallySizedBox(
                      widthFactor: 0.4,
                      alignment: AlignmentDirectional.centerStart,
                      child: TfSkeletonBlock(height: 10),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
