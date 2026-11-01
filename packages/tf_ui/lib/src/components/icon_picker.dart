/// Icon picker, C-22, O-77: a small curated grid of outline icons for projects
/// and areas (`TfIcons.projectIcons`, `docs/design/TOKENS.md` section 18.5).
///
/// P1 deliberately has no emoji grid and no free search: the set is small
/// enough to scan, every glyph is already part of the app's icon language, and
/// the stored value is a stable key (`"folder"`), not a code point.
library;

import 'package:flutter/material.dart';

import '../foundation/choice_grid.dart';
import '../foundation/density_scope.dart';
import '../foundation/interactive.dart';
import '../foundation/picker_field.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import 'adaptive_picker.dart';

/// The grid of icons.
final class TfIconPicker extends StatelessWidget {
  const TfIconPicker({
    required this.value,
    required this.onChanged,
    required this.nameOf,
    this.columns = 6,
    this.autofocus = false,
    super.key,
  });

  /// A key of `TfIcons.projectIcons`, or null.
  final String? value;

  /// Null disables the picker.
  final ValueChanged<String>? onChanged;

  /// The spoken name of an icon key ("Folder"). Supplied by the app.
  final String Function(String key) nameOf;
  final int columns;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final keys = TfIcons.projectIcons.keys.toList();
    final side = tfIsTouchPlatform(context) ? TfSize.xl : TfSize.m;
    return TfChoiceGrid(
      count: keys.length,
      columns: columns,
      selectedIndex: value == null ? null : keys.indexOf(value!),
      enabled: onChanged != null,
      autofocus: autofocus,
      spacing: TfSpacing.s2,
      labelOf: (i) => nameOf(keys[i]),
      onSelected: (i) => onChanged?.call(keys[i]),
      cellBuilder: (context, i, selected, state) => Container(
        width: side,
        height: side,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? c.primary
              : state.hovered
                  ? c.surfaceSubtle
                  : null,
          borderRadius: BorderRadius.circular(TfRadius.md),
          boxShadow: tfFocusRing(c, focused: state.focused),
        ),
        child: Icon(
          TfIcons.projectIcons[keys[i]],
          size: TfIcons.standard,
          fill: selected ? TfIcons.activeFill : TfIcons.defaultFill,
          weight: selected ? TfIcons.activeWeight : TfIcons.defaultWeight,
          color: selected ? c.onPrimary : c.textSecondary,
        ),
      ),
    );
  }
}

final class _IconResult {
  const _IconResult(this.key);
  final String key;
}

/// The closed icon field: the icon and its name.
final class TfIconField extends StatefulWidget {
  const TfIconField({
    required this.value,
    required this.onChanged,
    required this.nameOf,
    required this.semanticLabel,
    required this.pickerLabel,
    required this.closeLabel,
    this.hintText,
    this.hasError = false,
    this.errorText,
    this.reserveErrorSpace = true,
    this.disabledReason,
    this.focusNode,
    super.key,
  });

  final String? value;

  /// Null disables the field.
  final ValueChanged<String>? onChanged;
  final String Function(String key) nameOf;
  final String semanticLabel;
  final String pickerLabel;
  final String closeLabel;
  final String? hintText;
  final bool hasError;
  final String? errorText;
  final bool reserveErrorSpace;
  final String? disabledReason;
  final FocusNode? focusNode;

  @override
  State<TfIconField> createState() => _TfIconFieldState();
}

final class _TfIconFieldState extends State<TfIconField> {
  bool _open = false;

  Future<void> _openPicker(BuildContext anchor) async {
    if (_open) return;
    final fromKeyboard =
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    setState(() => _open = true);
    final result = await showTfAdaptivePicker<_IconResult>(
      context,
      anchor: anchor,
      semanticLabel: widget.pickerLabel,
      closeLabel: widget.closeLabel,
      title: widget.semanticLabel,
      popoverWidth: 320,
      builder: (ctx, close) => Padding(
        padding: const EdgeInsets.all(TfSpacing.s4),
        child: Center(
          child: TfIconPicker(
            value: widget.value,
            nameOf: widget.nameOf,
            autofocus: fromKeyboard,
            onChanged: (k) => close(_IconResult(k)),
          ),
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _open = false);
    if (result != null) widget.onChanged?.call(result.key);
  }

  @override
  Widget build(BuildContext context) {
    final icon =
        widget.value == null ? null : TfIcons.projectIcons[widget.value];
    return TfPickerField(
      onOpen: widget.onChanged == null ? null : _openPicker,
      semanticLabel: widget.semanticLabel,
      text: icon == null ? null : widget.nameOf(widget.value!),
      hintText: widget.hintText,
      leadingIcon: icon,
      open: _open,
      hasError: widget.hasError,
      errorText: widget.errorText,
      reserveErrorSpace: widget.reserveErrorSpace,
      disabledReason: widget.disabledReason,
      focusNode: widget.focusNode,
    );
  }
}
