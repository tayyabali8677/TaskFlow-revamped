/// Text field, F-02 item 6. `docs/design/TOKENS.md` section 16: 40px (32
/// compact desktop, 48 on Android), 12px horizontal padding, `radius.md`;
/// focus is a 2px border, error a 1px danger border plus an inline message.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show TextInputFormatter;

import '../foundation/text_input.dart';

/// Single-line text input.
final class TfTextField extends StatelessWidget {
  const TfTextField({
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
    this.inputFormatters,
    this.contentDirection = false,
    this.foldPastedLineBreaks = false,
    super.key,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// Placeholder text. Supplied by the caller.
  final String? hintText;

  /// Accessible name; a visible label usually lives in a `TfFormField`.
  final String? semanticLabel;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final bool readOnly;

  /// Error border without a message (the message lives in a `TfFormField`).
  final bool hasError;

  /// Error message shown under the field; also draws the error border.
  final String? errorText;

  /// Keeps the error line's height so an error never shifts the layout.
  final bool reserveErrorSpace;

  /// Why the field is disabled: tooltip on desktop, semantics hint.
  final String? disabledReason;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final bool autofocus;

  /// Run before the field's own single-line filter.
  final List<TextInputFormatter>? inputFormatters;

  /// Lay the text out in the direction of its first strong character.
  final bool contentDirection;

  /// Keyboard paste folds line breaks into spaces; see `TfTextInput`.
  final bool foldPastedLineBreaks;

  @override
  Widget build(BuildContext context) => TfTextInput(
        controller: controller,
        focusNode: focusNode,
        hintText: hintText,
        semanticLabel: semanticLabel,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        enabled: enabled,
        readOnly: readOnly,
        hasError: hasError,
        errorText: errorText,
        reserveErrorSpace: reserveErrorSpace,
        disabledReason: disabledReason,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        obscureText: obscureText,
        autofocus: autofocus,
        inputFormatters: inputFormatters,
        contentDirection: contentDirection,
        foldPastedLineBreaks: foldPastedLineBreaks,
      );
}
