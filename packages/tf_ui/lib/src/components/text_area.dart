/// Text area, F-02 item 8. Same border, focus and error treatment as the text
/// field (`docs/design/TOKENS.md` section 16); minimum height 96px, growing
/// with its content.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show TextInputFormatter;

import '../foundation/text_input.dart';

/// Multi-line text input.
final class TfTextArea extends StatelessWidget {
  const TfTextArea({
    this.controller,
    this.focusNode,
    this.hintText,
    this.semanticLabel,
    this.onChanged,
    this.enabled = true,
    this.readOnly = false,
    this.hasError = false,
    this.errorText,
    this.reserveErrorSpace = true,
    this.disabledReason,
    this.autofocus = false,
    this.inputFormatters,
    this.contentDirection = false,
    super.key,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hintText;
  final String? semanticLabel;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final bool readOnly;
  final bool hasError;
  final String? errorText;
  final bool reserveErrorSpace;
  final String? disabledReason;
  final bool autofocus;

  /// Run before the field's own single-line filter.
  final List<TextInputFormatter>? inputFormatters;

  /// Lay the text out in the direction of its first strong character.
  final bool contentDirection;

  @override
  Widget build(BuildContext context) => TfTextInput(
        controller: controller,
        focusNode: focusNode,
        hintText: hintText,
        semanticLabel: semanticLabel,
        onChanged: onChanged,
        enabled: enabled,
        readOnly: readOnly,
        hasError: hasError,
        errorText: errorText,
        reserveErrorSpace: reserveErrorSpace,
        disabledReason: disabledReason,
        autofocus: autofocus,
        inputFormatters: inputFormatters,
        contentDirection: contentDirection,
        multiline: true,
      );
}
