/// Time field and time picker, C-16, O-70.
///
/// A time of day is an `int` of minutes after midnight. The panel is a typed
/// entry box above a list of times at [TfTimePanel.stepMinutes] (default 5),
/// one control for both ways of working:
///
///  * type "9", "930", "9:30pm" and press Enter; the list follows what you
///    type;
///  * or press Up and Down in the box (PageUp and PageDown move an hour) to
///    walk the list, Enter to pick;
///  * on Android the list is the main path and the keyboard stays down until
///    the box is tapped.
///
/// Typed times keep their exact minute ("9:07" is allowed); the 5-minute step
/// only shapes the list. The field and panel hold no locale: the 12 or 24 hour
/// choice and the AM/PM words are parameters.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show KeyDownEvent, KeyRepeatEvent, LogicalKeyboardKey;
import 'package:material_symbols_icons/symbols.dart';

import '../foundation/density_scope.dart';
import '../foundation/duration_parse.dart';
import '../foundation/picker_field.dart';
import '../foundation/text_input.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import 'adaptive_picker.dart';
import 'button.dart';

@immutable
final class TfTimePickerLabels {
  const TfTimePickerLabels({
    required this.entryLabel,
    required this.entryHint,
    required this.invalidMessage,
    required this.clearLabel,
    required this.pickerLabel,
    required this.closeLabel,
    this.amLabel = 'AM',
    this.pmLabel = 'PM',
  });

  /// Accessible name of the typed box, "Time".
  final String entryLabel;

  /// "Type a time, for example 9:30".
  final String entryHint;

  /// Shown when Enter is pressed on text that is not a time.
  final String invalidMessage;

  /// "No time".
  final String clearLabel;
  final String pickerLabel;
  final String closeLabel;
  final String amLabel;
  final String pmLabel;
}

final class TfTimePanel extends StatefulWidget {
  const TfTimePanel({
    required this.labels,
    required this.onPicked,
    this.value,
    this.stepMinutes = 5,
    this.is24Hour = true,
    this.allowClear = true,
    this.autofocus = true,
    this.listHeight = 240,
    super.key,
  }) : assert(stepMinutes > 0 && 60 % stepMinutes == 0);

  final TfTimePickerLabels labels;

  /// Minutes after midnight.
  final int? value;

  /// The list's step; must divide an hour.
  final int stepMinutes;
  final bool is24Hour;

  /// Gets the chosen minutes after midnight, or null for "No time".
  final ValueChanged<int?> onPicked;
  final bool allowClear;

  /// Focus the typed box when built. Skipped on touch platforms so the
  /// keyboard does not cover the list.
  final bool autofocus;
  final double listHeight;

  @override
  State<TfTimePanel> createState() => TfTimePanelState();
}

final class TfTimePanelState extends State<TfTimePanel> {
  late final TextEditingController _text = TextEditingController(
    text: widget.value == null ? '' : _format(widget.value!),
  );
  final ScrollController _scroll = ScrollController();
  late int _highlight = _indexFor(widget.value ?? 9 * 60);
  String? _error;

  /// The minutes after midnight the highlight is on. Public for tests.
  int get highlightedMinutes => _highlight * widget.stepMinutes;

  int get _count => tfMinutesPerDay ~/ widget.stepMinutes;

  int _indexFor(int minutes) =>
      (minutes / widget.stepMinutes).round().clamp(0, _count - 1).toInt();

  String _format(int minutes) => formatTfTime(
        minutes,
        is24Hour: widget.is24Hour,
        amLabel: widget.labels.amLabel,
        pmLabel: widget.labels.pmLabel,
      );

  double _rowHeight(BuildContext context) {
    final base = tfIsTouchPlatform(context)
        ? TfDensity.androidRow
        : TfDensityScope.of(context).desktopRow;
    final line = MediaQuery.textScalerOf(context).scale(14 * 1.4) + 8;
    return line > base ? line : base;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reveal(center: true);
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _reveal({bool center = false}) {
    if (!_scroll.hasClients) return;
    final h = _rowHeight(context);
    final top = _highlight * h;
    final view = _scroll.position.viewportDimension;
    final target = center
        ? top - (view - h) / 2
        : top < _scroll.offset
            ? top
            : top + h > _scroll.offset + view
                ? top + h - view
                : _scroll.offset;
    _scroll.jumpTo(target.clamp(0.0, _scroll.position.maxScrollExtent));
  }

  void _move(int delta) {
    setState(() {
      _highlight = (_highlight + delta).clamp(0, _count - 1).toInt();
      _text.text = _format(highlightedMinutes);
      _text.selection = TextSelection.collapsed(offset: _text.text.length);
      _error = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reveal();
    });
  }

  void _typed(String value) {
    final minutes = parseTfTime(value);
    setState(() {
      _error = null;
      if (minutes != null) _highlight = _indexFor(minutes);
    });
    if (minutes != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _reveal(center: true);
      });
    }
  }

  void _submit(String value) {
    if (value.trim().isEmpty) {
      widget.onPicked(highlightedMinutes);
      return;
    }
    final minutes = parseTfTime(value);
    if (minutes == null) {
      setState(() => _error = widget.labels.invalidMessage);
      return;
    }
    widget.onPicked(minutes);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final hour = 60 ~/ widget.stepMinutes;
    if (key == LogicalKeyboardKey.arrowDown) {
      _move(1);
    } else if (key == LogicalKeyboardKey.arrowUp) {
      _move(-1);
    } else if (key == LogicalKeyboardKey.pageDown) {
      _move(hour);
    } else if (key == LogicalKeyboardKey.pageUp) {
      _move(-hour);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final labels = widget.labels;
    final rowHeight = _rowHeight(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(TfSpacing.s3),
          child: Focus(
            canRequestFocus: false,
            onKeyEvent: _onKey,
            child: TfTextInput(
              controller: _text,
              hintText: labels.entryHint,
              semanticLabel: labels.entryLabel,
              onChanged: _typed,
              onSubmitted: _submit,
              autofocus: widget.autofocus && !tfIsTouchPlatform(context),
              keyboardType: TextInputType.datetime,
              textInputAction: TextInputAction.done,
              errorText: _error,
              reserveErrorSpace: false,
            ),
          ),
        ),
        SizedBox(
          height: widget.listHeight,
          child: ListView.builder(
            controller: _scroll,
            itemExtent: rowHeight,
            itemCount: _count,
            padding: const EdgeInsets.symmetric(horizontal: TfSpacing.s3),
            itemBuilder: (context, i) {
              final minutes = i * widget.stepMinutes;
              final selected = widget.value == minutes;
              final highlighted = i == _highlight;
              final label = _format(minutes);
              return Semantics(
                button: true,
                selected: selected,
                label: label,
                excludeSemantics: true,
                onTap: () => widget.onPicked(minutes),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => widget.onPicked(minutes),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: selected
                            ? c.surfaceSubtle
                            : highlighted
                                ? c.surfaceSubtle.withValues(alpha: 0.6)
                                : null,
                        borderRadius: BorderRadius.circular(TfRadius.sm),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: TfSpacing.s4,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                label,
                                maxLines: 1,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                  color: c.textPrimary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            if (selected)
                              Icon(
                                Symbols.check,
                                size: TfIcons.dense,
                                color: c.textPrimary,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (widget.allowClear)
          Padding(
            padding: const EdgeInsets.all(TfSpacing.s3),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: IntrinsicWidth(
                child: TfButton.tertiary(
                  label: labels.clearLabel,
                  onPressed:
                      widget.value == null ? null : () => widget.onPicked(null),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

final class _TimeResult {
  const _TimeResult(this.minutes);
  final int? minutes;
}

/// The closed time field. Value is minutes after midnight.
final class TfTimeField extends StatefulWidget {
  const TfTimeField({
    required this.value,
    required this.onChanged,
    required this.labels,
    required this.semanticLabel,
    this.hintText,
    this.stepMinutes = 5,
    this.is24Hour = true,
    this.hasError = false,
    this.errorText,
    this.reserveErrorSpace = true,
    this.disabledReason,
    this.focusNode,
    super.key,
  });

  final int? value;

  /// Null disables the field. A null value means "cleared".
  final ValueChanged<int?>? onChanged;
  final TfTimePickerLabels labels;
  final String semanticLabel;
  final String? hintText;
  final int stepMinutes;
  final bool is24Hour;
  final bool hasError;
  final String? errorText;
  final bool reserveErrorSpace;
  final String? disabledReason;
  final FocusNode? focusNode;

  @override
  State<TfTimeField> createState() => _TfTimeFieldState();
}

final class _TfTimeFieldState extends State<TfTimeField> {
  bool _open = false;

  Future<void> _openPicker(BuildContext anchor) async {
    if (_open) return;
    setState(() => _open = true);
    final result = await showTfAdaptivePicker<_TimeResult>(
      context,
      anchor: anchor,
      semanticLabel: widget.labels.pickerLabel,
      closeLabel: widget.labels.closeLabel,
      title: widget.semanticLabel,
      popoverWidth: 240,
      builder: (ctx, close) => TfTimePanel(
        labels: widget.labels,
        value: widget.value,
        stepMinutes: widget.stepMinutes,
        is24Hour: widget.is24Hour,
        onPicked: (m) => close(_TimeResult(m)),
      ),
    );
    if (!mounted) return;
    setState(() => _open = false);
    if (result != null) widget.onChanged?.call(result.minutes);
  }

  @override
  Widget build(BuildContext context) => TfPickerField(
        onOpen: widget.onChanged == null ? null : _openPicker,
        semanticLabel: widget.semanticLabel,
        text: widget.value == null
            ? null
            : formatTfTime(
                widget.value!,
                is24Hour: widget.is24Hour,
                amLabel: widget.labels.amLabel,
                pmLabel: widget.labels.pmLabel,
              ),
        hintText: widget.hintText,
        open: _open,
        hasError: widget.hasError,
        errorText: widget.errorText,
        reserveErrorSpace: widget.reserveErrorSpace,
        disabledReason: widget.disabledReason,
        focusNode: widget.focusNode,
      );
}
