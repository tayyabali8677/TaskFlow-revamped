/// Search field, F-02 item 7. A text field with a leading search icon and a
/// clear button that appears only while there is a value.
library;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../foundation/interactive.dart';
import '../foundation/text_input.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';

/// Search input. [clearLabel] is the accessible name of the clear button.
final class TfSearchField extends StatefulWidget {
  const TfSearchField({
    required this.clearLabel,
    this.controller,
    this.focusNode,
    this.hintText,
    this.semanticLabel,
    this.onChanged,
    this.onSubmitted,
    this.onCleared,
    this.enabled = true,
    this.disabledReason,
    super.key,
  });

  /// Accessible name for the clear button, for example "Clear search".
  final String clearLabel;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hintText;
  final String? semanticLabel;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onCleared;
  final bool enabled;

  /// Why the field is disabled: tooltip on desktop, semantics hint.
  final String? disabledReason;

  @override
  State<TfSearchField> createState() => _TfSearchFieldState();
}

final class _TfSearchFieldState extends State<TfSearchField> {
  TextEditingController? _owned;
  TextEditingController get _controller =>
      widget.controller ?? (_owned ??= TextEditingController());

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
  }

  @override
  void didUpdateWidget(TfSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _owned)?.removeListener(_changed);
      _controller.addListener(_changed);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _owned?.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
    widget.onCleared?.call();
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final showClear = widget.enabled && _controller.text.isNotEmpty;
    return TfTextInput(
      controller: _controller,
      focusNode: widget.focusNode,
      hintText: widget.hintText,
      semanticLabel: widget.semanticLabel,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      enabled: widget.enabled,
      reserveErrorSpace: false,
      disabledReason: widget.disabledReason,
      leading: Icon(
        Symbols.search,
        size: TfIcons.dense,
        color: widget.enabled ? c.textMuted : c.textDisabled,
      ),
      trailing: showClear
          ? _ClearButton(label: widget.clearLabel, onClear: _clear)
          : null,
    );
  }
}

final class _ClearButton extends StatelessWidget {
  const _ClearButton({required this.label, required this.onClear});

  final String label;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return Semantics(
      button: true,
      label: label,
      child: TfInteractive(
        onActivate: onClear,
        builder: (context, state) => DecoratedBox(
          decoration: BoxDecoration(
            color: state.hovered ? c.surfaceSubtle : null,
            borderRadius: BorderRadius.circular(TfRadius.sm),
            boxShadow: tfFocusRing(c, focused: state.focused),
          ),
          child: SizedBox.square(
            dimension: TfSize.xs,
            child: Icon(
              Symbols.close,
              size: TfIcons.inline,
              color: c.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
