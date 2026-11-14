/// The single implementation behind `TfTextField`, `TfSearchField` and
/// `TfTextArea`: a [TextField] inside a [TfInputShell], with an optional
/// leading and trailing widget and a reserved error slot.
library;

import 'dart:ui' show SemanticsValidationResult;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, TextInputFormatter;

import '../components/form_field.dart';
import '../tokens/colors.dart';
import '../tokens/metrics.dart';
import 'density_scope.dart';
import 'disabled_reason.dart';
import 'input_shell.dart';
import 'text_direction.dart';

final class TfTextInput extends StatefulWidget {
  const TfTextInput({
    this.controller,
    this.focusNode,
    this.hintText,
    this.semanticLabel,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.readOnly = false,
    this.hasError = false,
    this.errorText,
    this.reserveErrorSpace = true,
    this.disabledReason,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.autofocus = false,
    this.multiline = false,
    this.inputFormatters,
    this.contentDirection = false,
    this.foldPastedLineBreaks = false,
    this.minHeight,
    this.leading,
    this.trailing,
    super.key,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hintText;
  final String? semanticLabel;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final bool readOnly;
  final bool hasError;
  final String? errorText;
  final bool reserveErrorSpace;
  final String? disabledReason;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final bool autofocus;
  final bool multiline;

  /// Formatters run before the field's own single-line filter.
  final List<TextInputFormatter>? inputFormatters;

  /// Lays the text out in the direction of its first strong character
  /// (Arabic, Urdu, Hebrew run right to left in an English interface). Needs
  /// a [controller]; without one the ambient direction applies.
  final bool contentDirection;

  /// Keyboard paste (Ctrl/Cmd+V, Shift+Insert) turns each run of line breaks
  /// into one space. A single-line field would otherwise drop the breaks and
  /// glue the words ("milk" and "eggs" become "milkeggs"), because Flutter's
  /// own single-line filter runs before any formatter given here. Needs a
  /// [controller].
  final bool foldPastedLineBreaks;
  final double? minHeight;
  final Widget? leading;
  final Widget? trailing;

  @override
  State<TfTextInput> createState() => _TfTextInputState();
}

final class _TfTextInputState extends State<TfTextInput> {
  FocusNode? _ownedNode;
  FocusNode get _node => widget.focusNode ?? (_ownedNode ??= FocusNode());

  @override
  void dispose() {
    _ownedNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    final hasError = widget.hasError || widget.errorText != null;
    final style = theme.textTheme.bodyLarge?.copyWith(
      color: widget.enabled ? c.textPrimary : c.textDisabled,
    );
    final hintStyle = style?.copyWith(color: c.textMuted);
    final vertical = widget.multiline ? TfSpacing.s3 : 0.0;

    Widget field = _buildField(style, hintStyle, null);
    final controller = widget.controller;
    if (widget.contentDirection && controller != null) {
      field = ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (_, value, __) => _buildField(
          style,
          hintStyle,
          tfContentDirection(value.text),
        ),
      );
    }

    if (widget.foldPastedLineBreaks && controller != null) {
      field = Actions(
        actions: {
          PasteTextIntent: CallbackAction<PasteTextIntent>(
            onInvoke: (_) => _pasteFolded(controller),
          ),
        },
        child: field,
      );
    }

    final row = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: TfSpacing.s4,
        vertical: vertical,
      ),
      child: Row(
        crossAxisAlignment: widget.multiline
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          if (widget.leading != null) ...[
            widget.leading!,
            const SizedBox(width: TfSpacing.s3),
          ],
          Expanded(child: field),
          if (widget.trailing != null) ...[
            const SizedBox(width: TfSpacing.s3),
            widget.trailing!,
          ],
        ],
      ),
    );
    return _shell(hasError, row);
  }

  static final RegExp _breaks = RegExp(r'\s*[\r\n\u0085\u2028\u2029]+\s*');

  Future<void> _pasteFolded(TextEditingController controller) async {
    final ClipboardData? data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.isEmpty || widget.readOnly || !widget.enabled) {
      return;
    }
    final folded = text.replaceAll(_breaks, ' ');
    final value = controller.value;
    final selection = value.selection;
    final range = selection.isValid
        ? TextRange(start: selection.start, end: selection.end)
        : TextRange(start: value.text.length, end: value.text.length);
    final replaced = value.replaced(range, folded);
    controller.value = replaced.copyWith(
      selection: TextSelection.collapsed(offset: range.start + folded.length),
    );
    widget.onChanged?.call(controller.text);
  }

  Widget _buildField(
      TextStyle? style, TextStyle? hintStyle, TextDirection? direction) {
    final c = TfColorSet.of(context);
    return TextField(
      textDirection: direction,
      inputFormatters: widget.inputFormatters,
      controller: widget.controller,
      focusNode: _node,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      obscureText: widget.obscureText,
      autofocus: widget.autofocus,
      keyboardType:
          widget.multiline ? TextInputType.multiline : widget.keyboardType,
      textInputAction: widget.textInputAction,
      textAlignVertical: TextAlignVertical.center,
      minLines: widget.multiline ? 3 : 1,
      maxLines: widget.multiline ? null : 1,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      style: style,
      cursorColor: c.textPrimary,
      // A single line fills the shell's height, so the field's own semantics
      // node is as tall as the visible control (the 48 dp touch target of the
      // Android guideline, P9-T07), not just the text line.
      decoration: widget.multiline
          ? InputDecoration.collapsed(
              hintText: widget.hintText,
              hintStyle: hintStyle,
            )
          : InputDecoration(
              isCollapsed: true,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              filled: false,
              hintText: widget.hintText,
              hintStyle: hintStyle,
              constraints: BoxConstraints(
                minHeight: TfDensityScope.controlHeight(context),
              ),
            ),
    );
  }

  Widget _shell(bool hasError, Widget row) {
    final shell = TfInputShell(
      focusNode: _node,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      hasError: hasError,
      height: widget.multiline ? null : TfDensityScope.controlHeight(context),
      minHeight: widget.multiline ? (widget.minHeight ?? 96) : null,
      child: row,
    );

    return tfDisabledReason(
      disabled: !widget.enabled,
      reason: widget.disabledReason,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            label: widget.semanticLabel,
            validationResult: hasError
                ? SemanticsValidationResult.invalid
                : SemanticsValidationResult.none,
            child: shell,
          ),
          if (widget.errorText != null || widget.reserveErrorSpace)
            TfErrorSlot(
              errorText: widget.errorText,
              reserveSpace: widget.reserveErrorSpace,
            ),
        ],
      ),
    );
  }
}
