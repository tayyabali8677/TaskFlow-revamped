/// Parsed token chip, C-71: the chips quick capture shows as natural language
/// is parsed.
///
/// States: detected (offered, not yet accepted), confirmed, rejected (the text
/// stays in the title) and ambiguous (needs a choice). Types: date, time,
/// priority, project, tag, estimate and recurrence. The type is carried by its
/// glyph and the state by a second glyph and by text styling, never by colour
/// alone.
///
/// Interaction, all supplied by the caller: [onPrimary] confirms a detected
/// token, restores a rejected one, or opens the choice for an ambiguous one;
/// [onReject] removes a token (Delete or Backspace while focused, or the x).
/// The chip knows nothing about parsing.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show KeyDownEvent, LogicalKeyboardKey;

import '../foundation/density_scope.dart';
import '../foundation/interactive.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';

enum TfTokenType { date, time, priority, project, tag, estimate, recurrence }

enum TfTokenState { detected, confirmed, rejected, ambiguous }

final class TfParsedTokenChip extends StatefulWidget {
  const TfParsedTokenChip({
    required this.type,
    required this.state,
    required this.label,
    required this.semanticLabel,
    this.onPrimary,
    this.onReject,
    this.rejectLabel,
    this.maxWidth = 240,
    this.focusNode,
    super.key,
  });

  final TfTokenType type;
  final TfTokenState state;

  /// The parsed value as shown ("Tomorrow", "p1", "Website relaunch").
  final String label;

  /// Spoken: type, value and state, for example "Date, tomorrow, detected.
  /// Press Enter to accept, Delete to remove."
  final String semanticLabel;
  final VoidCallback? onPrimary;
  final VoidCallback? onReject;

  /// Accessible name of the x ("Remove date").
  final String? rejectLabel;
  final double maxWidth;
  final FocusNode? focusNode;

  static IconData iconFor(TfTokenType type) => switch (type) {
        TfTokenType.date => TfIcons.dueDate,
        TfTokenType.time => TfIcons.timeOfDay,
        TfTokenType.priority => TfIcons.priorityFlag,
        TfTokenType.project => TfIcons.project,
        TfTokenType.tag => TfIcons.tag,
        TfTokenType.estimate => TfIcons.estimate,
        TfTokenType.recurrence => TfIcons.recurring,
      };

  @override
  State<TfParsedTokenChip> createState() => _TfParsedTokenChipState();
}

final class _TfParsedTokenChipState extends State<TfParsedTokenChip> {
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
    final style = Theme.of(context).textTheme.labelLarge!;
    final touch = tfIsTouchPlatform(context);
    final state = widget.state;
    final focused = _node.hasFocus && !_pointerFocus;
    final rejected = state == TfTokenState.rejected;

    final Color fill = switch (state) {
      TfTokenState.detected => c.surface,
      TfTokenState.confirmed => c.infoSoft,
      TfTokenState.rejected => c.surfaceSubtle,
      TfTokenState.ambiguous => c.warningSoft,
    };
    final Color border = switch (state) {
      TfTokenState.detected => c.borderInteractive,
      TfTokenState.confirmed => c.infoFill,
      TfTokenState.rejected => c.borderDivider,
      TfTokenState.ambiguous => c.warningFill,
    };
    final Color text = rejected ? c.textMuted : c.textPrimary;
    final IconData? stateGlyph = switch (state) {
      TfTokenState.detected => null,
      TfTokenState.confirmed => TfIcons.check,
      TfTokenState.rejected => null,
      TfTokenState.ambiguous => TfIcons.expandMore,
    };

    final canReject = widget.onReject != null && !rejected;

    final chip = DecoratedBox(
      decoration: BoxDecoration(
        color: _hovered && widget.onPrimary != null
            ? Color.alphaBlend(c.primary.withValues(alpha: 0.05), fill)
            : fill,
        borderRadius: BorderRadius.circular(TfSize.s / 2),
        border: Border.all(color: focused ? c.focusRing : border),
        boxShadow: tfFocusRing(c, focused: focused),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: touch ? TfTouchTarget.android : TfSize.s,
          maxWidth: widget.maxWidth,
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: TfSpacing.s4,
            end: TfSpacing.s3,
            top: TfSpacing.s1,
            bottom: TfSpacing.s1,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                TfParsedTokenChip.iconFor(widget.type),
                size: TfIcons.inline,
                color: rejected ? c.textMuted : c.textSecondary,
              ),
              const SizedBox(width: TfSpacing.s2),
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: style.copyWith(
                    color: text,
                    decoration: rejected ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              if (stateGlyph != null) ...[
                const SizedBox(width: TfSpacing.s2),
                Icon(stateGlyph, size: TfIcons.inline, color: c.textSecondary),
              ],
              if (canReject) ...[
                const SizedBox(width: TfSpacing.s2),
                _Remove(
                  label: widget.rejectLabel ?? '',
                  onTap: widget.onReject!,
                  expand: touch,
                ),
              ],
            ],
          ),
        ),
      ),
    );

    return Semantics(
      container: true,
      button: widget.onPrimary != null,
      label: widget.semanticLabel,
      onTap: widget.onPrimary,
      onDismiss: canReject ? widget.onReject : null,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: widget.onPrimary == null
            ? MouseCursor.defer
            : SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Focus(
          focusNode: _node,
          onKeyEvent: (node, event) {
            if (event is! KeyDownEvent) return KeyEventResult.ignored;
            if (_pointerFocus) setState(() => _pointerFocus = false);
            final key = event.logicalKey;
            if ((key == LogicalKeyboardKey.enter ||
                    key == LogicalKeyboardKey.space) &&
                widget.onPrimary != null) {
              widget.onPrimary!();
              return KeyEventResult.handled;
            }
            if ((key == LogicalKeyboardKey.delete ||
                    key == LogicalKeyboardKey.backspace) &&
                canReject) {
              widget.onReject!();
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onPrimary == null
                ? null
                : () {
                    _pointerFocus = true;
                    _node.requestFocus();
                    widget.onPrimary!();
                  },
            child: chip,
          ),
        ),
      ),
    );
  }
}

final class _Remove extends StatelessWidget {
  const _Remove({
    required this.label,
    required this.onTap,
    required this.expand,
  });

  final String label;
  final VoidCallback onTap;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: expand ? TfTouchTarget.android : TfIcons.inline + 4,
        height: expand ? TfTouchTarget.android : TfIcons.inline + 4,
        child: Tooltip(
          message: label,
          child: Icon(TfIcons.close, size: TfIcons.inline, color: c.textMuted),
        ),
      ),
    );
  }
}
