/// Colour picker, C-21, O-78: a curated palette of preset swatches (no custom
/// picker in P1).
///
/// The palette is not new colour: every entry is a value that already exists in
/// `docs/design/TOKENS.md` (the copper fill, the semantic fills, the status
/// colours and the priority colours), so a project, area or tag colour is
/// always one of the design's own hues. Colour carries meaning here (it
/// identifies an area or project), which is why it is allowed at all.
///
/// A swatch is drawn on any surface with a thin strong outline, because a dark
/// swatch (navy) on the dark theme's surface would otherwise vanish; the
/// selected swatch also gets a check mark, so selection never relies on colour.
library;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../foundation/choice_grid.dart';
import '../foundation/density_scope.dart';
import '../foundation/interactive.dart';
import '../foundation/picker_field.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import 'adaptive_picker.dart';

/// The palette. Order is the display order, `key` is the stable id an app
/// stores. These are a data palette (entity colours stored by hex), not theme
/// chrome: they keep their values across theme revisions so saved colours
/// still match.
enum TfPaletteColour {
  /// Copper fill, section 3.
  copper('copper', Color(0xFFB87333)),

  /// Info / in-progress blue, sections 4 and 16.1.
  blue('blue', Color(0xFF2563EB)),

  /// Success / completed green, section 16.1.
  green('green', Color(0xFF16A34A)),

  /// Pending amber, section 16.1.
  amber('amber', Color(0xFFC68009)),

  /// On-hold purple, section 16.1.
  purple('purple', Color(0xFF7A5AA8)),

  /// Danger / cancelled red, section 16.1.
  red('red', Color(0xFFDC2626)),

  /// Low priority slate blue, section 16.2.
  slate('slate', Color(0xFF2F5E7A)),

  /// Medium priority olive, section 16.2.
  olive('olive', Color(0xFF6B5E16)),

  /// Not started / disabled border grey, section 16.1.
  grey('grey', Color(0xFF84909D)),

  /// Primary navy, section 1.
  navy('navy', Color(0xFF0F2747));

  const TfPaletteColour(this.key, this.color);

  /// A stable identifier safe to store.
  final String key;
  final Color color;

  static TfPaletteColour? fromKey(String? key) {
    for (final p in values) {
      if (p.key == key) return p;
    }
    return null;
  }

  static TfPaletteColour? fromColor(Color? color) {
    if (color == null) return null;
    for (final p in values) {
      if (p.color.toARGB32() == color.toARGB32()) return p;
    }
    return null;
  }
}

/// A row-and-column grid of swatches.
final class TfColourPicker extends StatelessWidget {
  const TfColourPicker({
    required this.value,
    required this.onChanged,
    required this.nameOf,
    this.columns = 5,
    this.autofocus = false,
    super.key,
  });

  /// The chosen palette entry; null when none (or a colour outside the
  /// palette, which the app imported).
  final TfPaletteColour? value;

  /// Null disables the picker.
  final ValueChanged<TfPaletteColour>? onChanged;

  /// The spoken name of a colour ("Copper"). Supplied by the app.
  final String Function(TfPaletteColour colour) nameOf;
  final int columns;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    const all = TfPaletteColour.values;
    final side = tfIsTouchPlatform(context) ? TfSize.xl : TfSize.m;
    return TfChoiceGrid(
      count: all.length,
      columns: columns,
      selectedIndex: value == null ? null : all.indexOf(value!),
      enabled: onChanged != null,
      autofocus: autofocus,
      labelOf: (i) => nameOf(all[i]),
      onSelected: (i) => onChanged?.call(all[i]),
      cellBuilder: (context, i, selected, state) => Container(
        width: side,
        height: side,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: tfFocusRing(c, focused: state.focused),
        ),
        child: Container(
          width: side - 8,
          height: side - 8,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: all[i].color,
            shape: BoxShape.circle,
            border: Border.all(
              color: state.hovered ? c.borderStrong : c.borderInteractive,
            ),
          ),
          child: selected
              ? Icon(
                  Symbols.check,
                  size: TfIcons.inline,
                  weight: 600,
                  color: TfColorSet.light.surface,
                )
              : null,
        ),
      ),
    );
  }
}

final class _ColourResult {
  const _ColourResult(this.colour);
  final TfPaletteColour colour;
}

/// The closed colour field: a swatch and the colour's name.
final class TfColourField extends StatefulWidget {
  const TfColourField({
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

  final Color? value;

  /// Null disables the field.
  final ValueChanged<TfPaletteColour>? onChanged;
  final String Function(TfPaletteColour colour) nameOf;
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
  State<TfColourField> createState() => _TfColourFieldState();
}

final class _TfColourFieldState extends State<TfColourField> {
  bool _open = false;

  Future<void> _openPicker(BuildContext anchor) async {
    if (_open) return;
    final fromKeyboard =
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    setState(() => _open = true);
    final result = await showTfAdaptivePicker<_ColourResult>(
      context,
      anchor: anchor,
      semanticLabel: widget.pickerLabel,
      closeLabel: widget.closeLabel,
      title: widget.semanticLabel,
      popoverWidth: 280,
      builder: (ctx, close) => Padding(
        padding: const EdgeInsets.all(TfSpacing.s4),
        child: Center(
          child: TfColourPicker(
            value: TfPaletteColour.fromColor(widget.value),
            nameOf: widget.nameOf,
            autofocus: fromKeyboard,
            onChanged: (p) => close(_ColourResult(p)),
          ),
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _open = false);
    if (result != null) widget.onChanged?.call(result.colour);
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final palette = TfPaletteColour.fromColor(widget.value);
    final text = Theme.of(context).textTheme;
    final swatch = widget.value;
    return TfPickerField(
      onOpen: widget.onChanged == null ? null : _openPicker,
      semanticLabel: widget.semanticLabel,
      semanticValue: palette == null ? null : widget.nameOf(palette),
      hintText: widget.hintText,
      content: swatch == null
          ? null
          : Row(
              children: [
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: swatch,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.borderInteractive),
                  ),
                ),
                const SizedBox(width: TfSpacing.s3),
                if (palette != null)
                  Flexible(
                    child: Text(
                      widget.nameOf(palette),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyLarge,
                    ),
                  ),
              ],
            ),
      open: _open,
      hasError: widget.hasError,
      errorText: widget.errorText,
      reserveErrorSpace: widget.reserveErrorSpace,
      disabledReason: widget.disabledReason,
      focusNode: widget.focusNode,
    );
  }
}
