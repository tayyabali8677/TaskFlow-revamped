/// Duration input, C-16 ("Duration input (2h 30m) is distinct from a time of
/// day and needs its own treatment").
///
/// A text box that takes "2h 30m", "90", "1.5h", "2h30", "45m" or "1:30" (see
/// [parseTfDuration]) and shows the canonical "2h 30m" once committed. Enter
/// or leaving the box commits; text that is not a duration keeps the box open
/// with [TfDurationField.invalidMessage] and does not call `onChanged`. Up and
/// Down step by [TfDurationField.stepMinutes]. An empty box means "no value".
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show KeyDownEvent, KeyRepeatEvent, LogicalKeyboardKey;

import '../foundation/duration_parse.dart';
import '../foundation/text_input.dart';

final class TfDurationField extends StatefulWidget {
  const TfDurationField({
    required this.value,
    required this.onChanged,
    required this.invalidMessage,
    required this.semanticLabel,
    this.hintText,
    this.stepMinutes = 15,
    this.hourUnit = 'h',
    this.minuteUnit = 'm',
    this.errorText,
    this.reserveErrorSpace = true,
    this.disabledReason,
    this.focusNode,
    super.key,
  });

  /// Minutes, or null for no value.
  final int? value;

  /// Null disables the field.
  final ValueChanged<int?>? onChanged;

  /// Shown when the text is not a duration.
  final String invalidMessage;
  final String semanticLabel;
  final String? hintText;
  final int stepMinutes;
  final String hourUnit;
  final String minuteUnit;

  /// An error from the caller (for example "more than the project allows");
  /// the parse error is shown when this is null.
  final String? errorText;
  final bool reserveErrorSpace;
  final String? disabledReason;
  final FocusNode? focusNode;

  @override
  State<TfDurationField> createState() => _TfDurationFieldState();
}

final class _TfDurationFieldState extends State<TfDurationField> {
  late final TextEditingController _text =
      TextEditingController(text: _formatted(widget.value));
  FocusNode? _owned;
  String? _parseError;

  FocusNode get _node => widget.focusNode ?? (_owned ??= FocusNode());

  String _formatted(int? minutes) => minutes == null
      ? ''
      : formatTfDuration(
          minutes,
          hourUnit: widget.hourUnit,
          minuteUnit: widget.minuteUnit,
        );

  @override
  void initState() {
    super.initState();
    _node.addListener(_focusChanged);
  }

  @override
  void didUpdateWidget(TfDurationField old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _owned)?.removeListener(_focusChanged);
      _node.addListener(_focusChanged);
    }
    // An outside change (reset, load) replaces the text unless the user is
    // in the middle of typing.
    if (old.value != widget.value && !_node.hasFocus) {
      _text.text = _formatted(widget.value);
      _parseError = null;
    }
  }

  @override
  void dispose() {
    _node.removeListener(_focusChanged);
    _owned?.dispose();
    _text.dispose();
    super.dispose();
  }

  void _focusChanged() {
    if (!_node.hasFocus) _commit();
  }

  void _commit() {
    final raw = _text.text.trim();
    if (raw.isEmpty) {
      setState(() => _parseError = null);
      if (widget.value != null) widget.onChanged?.call(null);
      return;
    }
    final minutes = parseTfDuration(raw);
    if (minutes == null) {
      setState(() => _parseError = widget.invalidMessage);
      return;
    }
    setState(() {
      _parseError = null;
      _text.text = _formatted(minutes);
    });
    if (minutes != widget.value) widget.onChanged?.call(minutes);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (widget.onChanged == null ||
        (event is! KeyDownEvent && event is! KeyRepeatEvent)) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final int delta;
    if (key == LogicalKeyboardKey.arrowUp) {
      delta = widget.stepMinutes;
    } else if (key == LogicalKeyboardKey.arrowDown) {
      delta = -widget.stepMinutes;
    } else {
      return KeyEventResult.ignored;
    }
    final current = parseTfDuration(_text.text) ?? widget.value ?? 0;
    final next = (current + delta).clamp(0, tfDurationMaxMinutes).toInt();
    setState(() {
      _parseError = null;
      _text.text = _formatted(next);
      _text.selection = TextSelection.collapsed(offset: _text.text.length);
    });
    widget.onChanged?.call(next);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Focus(
        canRequestFocus: false,
        onKeyEvent: _onKey,
        child: TfTextInput(
          controller: _text,
          focusNode: _node,
          hintText: widget.hintText,
          semanticLabel: widget.semanticLabel,
          enabled: widget.onChanged != null,
          errorText: widget.errorText ?? _parseError,
          reserveErrorSpace: widget.reserveErrorSpace,
          disabledReason: widget.disabledReason,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.done,
          onChanged: (_) {
            if (_parseError != null) setState(() => _parseError = null);
          },
          onSubmitted: (_) => _commit(),
        ),
      );
}
