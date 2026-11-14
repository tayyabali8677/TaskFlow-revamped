/// The closed state shared by every picker field (date, time, project, tag):
/// a select-shaped box that shows the current value or a hint and opens its
/// picker on click, Enter, Space or Arrow Down.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show KeyDownEvent, LogicalKeyboardKey;
import 'package:material_symbols_icons/symbols.dart';

import '../components/form_field.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import 'density_scope.dart';
import 'disabled_reason.dart';
import 'input_shell.dart';
import 'interactive.dart';

final class TfPickerField extends StatelessWidget {
  const TfPickerField({
    required this.onOpen,
    required this.semanticLabel,
    this.text,
    this.hintText,
    this.content,
    this.semanticValue,
    this.leadingIcon,
    this.trailing,
    this.open = false,
    this.hasError = false,
    this.errorText,
    this.reserveErrorSpace = true,
    this.disabledReason,
    this.focusNode,
    super.key,
  });

  /// Called with the field's own context, so the picker can anchor to it.
  /// Null disables the field.
  final void Function(BuildContext anchor)? onOpen;

  /// The accessible name of the field ("Due date").
  final String semanticLabel;

  /// The value as text. Null shows [hintText].
  final String? text;
  final String? hintText;

  /// Replaces [text] with a custom value display (chips).
  final Widget? content;

  /// What a screen reader says as the value when [content] is shown.
  final String? semanticValue;
  final IconData? leadingIcon;

  /// Placed before the open/close chevron, for example a clear button.
  final Widget? trailing;

  /// Whether the picker is currently open (chevron and semantics).
  final bool open;
  final bool hasError;
  final String? errorText;
  final bool reserveErrorSpace;
  final String? disabledReason;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final enabled = onOpen != null;
    final hasError = this.hasError || errorText != null;
    return tfDisabledReason(
      disabled: !enabled,
      reason: disabledReason,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _Box(
            field: this,
            enabled: enabled,
            hasError: hasError,
          ),
          if (errorText != null || reserveErrorSpace)
            TfErrorSlot(errorText: errorText, reserveSpace: reserveErrorSpace),
        ],
      ),
    );
  }
}

final class _Box extends StatefulWidget {
  const _Box({
    required this.field,
    required this.enabled,
    required this.hasError,
  });

  final TfPickerField field;
  final bool enabled;
  final bool hasError;

  @override
  State<_Box> createState() => _BoxState();
}

final class _BoxState extends State<_Box> {
  FocusNode? _owned;
  FocusNode get _node => widget.field.focusNode ?? (_owned ??= FocusNode());

  @override
  void dispose() {
    _owned?.dispose();
    super.dispose();
  }

  void _open() => widget.field.onOpen?.call(context);

  @override
  Widget build(BuildContext context) {
    final f = widget.field;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final hasValue = f.text != null || f.content != null;
    return Focus(
      canRequestFocus: false,
      onKeyEvent: (node, event) {
        if (widget.enabled &&
            event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.arrowDown) {
          _open();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Semantics(
        button: true,
        enabled: widget.enabled,
        expanded: f.open,
        label: f.semanticLabel,
        value: f.text ?? f.semanticValue ?? f.hintText,
        // One node for the control: the label, the value, tap and focus. The
        // inner interactive layer would otherwise surface a second, unnamed
        // tap target (labeledTapTargetGuideline, P9-T07).
        focusable: widget.enabled,
        onTap: widget.enabled ? _open : null,
        onFocus: widget.enabled ? _node.requestFocus : null,
        excludeSemantics: true,
        child: TfInteractive(
          focusNode: _node,
          onActivate: widget.enabled ? _open : null,
          builder: (context, state) => TfInputShell(
            focusNode: _node,
            enabled: widget.enabled,
            hasError: widget.hasError,
            minHeight: TfDensityScope.controlHeight(context),
            onTap: _open,
            cursor: widget.enabled
                ? SystemMouseCursors.click
                : SystemMouseCursors.forbidden,
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: TfSpacing.s4,
                  vertical: TfSpacing.s2,
                ),
                child: Row(
                  children: [
                    if (f.leadingIcon != null) ...[
                      Icon(
                        f.leadingIcon,
                        size: TfIcons.dense,
                        color: widget.enabled ? c.textMuted : c.textDisabled,
                      ),
                      const SizedBox(width: TfSpacing.s3),
                    ],
                    Expanded(
                      child: f.content ??
                          Text(
                            f.text ?? f.hintText ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodyLarge?.copyWith(
                              color: !widget.enabled
                                  ? c.textDisabled
                                  : hasValue
                                      ? c.textPrimary
                                      : c.textMuted,
                            ),
                          ),
                    ),
                    if (f.trailing != null) ...[
                      const SizedBox(width: TfSpacing.s3),
                      f.trailing!,
                    ],
                    const SizedBox(width: TfSpacing.s3),
                    Icon(
                      f.open ? Symbols.expand_less : Symbols.expand_more,
                      size: TfIcons.standard,
                      color: widget.enabled ? c.textSecondary : c.textDisabled,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
