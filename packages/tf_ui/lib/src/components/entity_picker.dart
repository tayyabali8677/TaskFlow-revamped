/// Entity picker (combobox), C-18, O-71 to O-76: one searchable single- or
/// multi-select list used for projects, tags, priorities and statuses.
///
/// The items are plain [TfEntityOption] value objects the app passes in; this
/// file knows nothing about projects or tags (and never imports `tf_data`).
///
///  * [TfEntityPickerPanel]: search box above a list; Up and Down move the
///    highlight while the cursor stays in the box, Enter picks (or toggles, in
///    multi mode), Escape closes. With `onCreate`, a "Create ..." row appears
///    when nothing matches exactly, which is how the tag picker makes tags
///    inline.
///  * [TfEntityPicker]: the closed field; the panel opens as a popover on
///    desktop and a sheet on Android.
///
/// Every string comes from [TfEntityPickerLabels].
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show HardwareKeyboard, KeyDownEvent, KeyRepeatEvent, LogicalKeyboardKey;
import 'package:material_symbols_icons/symbols.dart';

import '../foundation/density_scope.dart';
import '../foundation/fold_text.dart';
import '../foundation/picker_field.dart';
import '../foundation/text_input.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import 'adaptive_picker.dart';
import 'button.dart';
import 'chip.dart';
import 'skeleton.dart';

/// One choice. Plain data: no behaviour, no domain types.
@immutable
final class TfEntityOption<T> {
  const TfEntityOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.color,
    this.icon,
    this.iconColor,
    this.trailingText,
    this.enabled = true,
  });

  /// A priority choice: its filled arrow glyph in the priority colour.
  factory TfEntityOption.priority(
    T value,
    TfPriorityLevel level,
    String label,
  ) =>
      TfEntityOption(
        value: value,
        label: label,
        icon: TfIcons.priority[level],
        iconColor: level,
      );

  /// A status choice: its filled glyph in the status colour.
  factory TfEntityOption.status(T value, TfStatusTone tone, String label) =>
      TfEntityOption(
        value: value,
        label: label,
        icon: TfIcons.status[tone],
        iconColor: tone,
      );

  final T value;
  final String label;

  /// A second line (an area under a project, a balance under an account).
  final String? subtitle;

  /// A colour dot before the label (project or tag colour).
  final Color? color;

  /// A glyph before the label. [iconColor] is a [TfPriorityLevel] or
  /// [TfStatusTone], a [Color], or null for the muted text colour.
  final IconData? icon;
  final Object? iconColor;

  /// Right-aligned text, for example a task count.
  final String? trailingText;
  final bool enabled;
}

@immutable
final class TfEntityPickerLabels {
  const TfEntityPickerLabels({
    required this.searchHint,
    required this.searchLabel,
    required this.noResults,
    required this.emptyOptions,
    required this.pickerLabel,
    required this.closeLabel,
    required this.loadingLabel,
    required this.doneLabel,
    this.clearLabel,
    this.createLabel,
    this.createFailed,
    this.createExists,
    this.moreLabel,
  });

  final String searchHint;

  /// Accessible name of the search box.
  final String searchLabel;

  /// Shown when a search matches nothing and nothing can be created.
  final String noResults;

  /// Shown when there are no options at all.
  final String emptyOptions;
  final String pickerLabel;
  final String closeLabel;
  final String loadingLabel;

  /// The multi-select panel's "Done" action.
  final String doneLabel;

  /// The single-select "None" row; null hides it.
  final String? clearLabel;

  /// "Create tag “x”". Required to offer creation.
  final String Function(String query)? createLabel;

  /// Shown when `onCreate` throws or returns null.
  final String? createFailed;

  /// Shown instead of the Create row when the typed name already exists in a
  /// different case or letter variant: "A tag called x already exists".
  final String Function(String query)? createExists;

  /// Accessible name of a "+3 more" chip.
  final String Function(int count)? moreLabel;
}

/// The search box and list.
final class TfEntityPickerPanel<T> extends StatefulWidget {
  const TfEntityPickerPanel({
    required this.options,
    required this.selected,
    required this.labels,
    required this.onChanged,
    this.multiple = false,
    this.onDone,
    this.searchable = true,
    this.onCreate,
    this.loading = false,
    this.onQueryChanged,
    this.filter,
    this.autofocus = true,
    this.maxListHeight = 280,
    super.key,
  });

  final List<TfEntityOption<T>> options;

  /// Values chosen now. One at most unless [multiple].
  final List<T> selected;
  final TfEntityPickerLabels labels;

  /// Single mode: a one-item list for the choice, or an empty list for "None".
  /// Multi mode: the full selection after each toggle.
  final ValueChanged<List<T>> onChanged;
  final bool multiple;

  /// Multi mode: the Done button.
  final VoidCallback? onDone;
  final bool searchable;

  /// Creates an entity named [name] and returns it, or null when it failed.
  /// Needs `labels.createLabel`.
  final Future<TfEntityOption<T>?> Function(String name)? onCreate;

  /// Shows a skeleton instead of rows (options still loading).
  final bool loading;

  /// For an app that searches itself (a database query): called on each
  /// change. The built-in filter still runs on [options].
  final ValueChanged<String>? onQueryChanged;

  /// Replaces the built-in case-insensitive "contains" match.
  final bool Function(TfEntityOption<T> option, String query)? filter;
  final bool autofocus;
  final double maxListHeight;

  @override
  State<TfEntityPickerPanel<T>> createState() => TfEntityPickerPanelState<T>();
}

final class TfEntityPickerPanelState<T> extends State<TfEntityPickerPanel<T>> {
  final TextEditingController _query = TextEditingController();
  final ScrollController _scroll = ScrollController();
  late List<T> _selected = List.of(widget.selected);
  final List<TfEntityOption<T>> _created = [];
  int _highlight = 0;
  bool _creating = false;
  String? _error;

  /// The highlighted row's index. Public for tests.
  int get highlightIndex => _highlight;

  String get _q => _query.text.trim();

  List<TfEntityOption<T>> get _all => [...widget.options, ..._created];

  List<TfEntityOption<T>> get _matches {
    if (_q.isEmpty) return _all;
    final q = tfFoldText(_q);
    return [
      for (final o in _all)
        if (widget.filter?.call(o, _q) ?? tfFoldText(o.label).contains(q)) o,
    ];
  }

  /// A new name that equals an existing one once case, accents and Arabic and
  /// Persian letter variants are folded away ("Urgent" and "urgent", "كتاب" and
  /// "کتاب"): offering to create it would make a near-duplicate.
  bool get _clash {
    if (widget.onCreate == null || widget.labels.createLabel == null) {
      return false;
    }
    if (_q.isEmpty) return false;
    final folded = tfFoldText(_q);
    return _all.any((o) => tfFoldText(o.label) == folded);
  }

  bool get _canCreate =>
      widget.onCreate != null &&
      widget.labels.createLabel != null &&
      _q.isNotEmpty &&
      !_clash;

  bool get _showClear =>
      !widget.multiple &&
      widget.labels.clearLabel != null &&
      _q.isEmpty &&
      _selected.isNotEmpty;

  /// Row kinds in display order: clear, matches, create.
  int get _rowCount =>
      (_showClear ? 1 : 0) + _matches.length + (_canCreate ? 1 : 0);

  double _rowHeight(BuildContext context, {required bool twoLines}) {
    final base = tfIsTouchPlatform(context)
        ? TfDensity.androidRow
        : TfDensityScope.of(context).desktopRow;
    final scaler = MediaQuery.textScalerOf(context);
    final lines = twoLines ? 2 : 1;
    final content =
        scaler.scale(14 * 1.4) * lines + (twoLines ? 0 : 0) + TfSpacing.s3;
    return content > base ? content : base;
  }

  @override
  void didUpdateWidget(TfEntityPickerPanel<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_highlight >= _rowCount) _highlight = (_rowCount - 1).clamp(0, 1 << 30);
  }

  @override
  void dispose() {
    _query.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _move(int delta) {
    final n = _rowCount;
    if (n == 0) return;
    setState(() => _highlight = (_highlight + delta + n) % n);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reveal();
    });
  }

  void _reveal() {
    if (!_scroll.hasClients) return;
    final h = _rowHeight(context, twoLines: _hasSubtitle);
    final top = _highlight * h + TfSpacing.s2;
    final view = _scroll.position.viewportDimension;
    final target = top < _scroll.offset
        ? top
        : top + h > _scroll.offset + view
            ? top + h - view
            : _scroll.offset;
    _scroll.jumpTo(target.clamp(0.0, _scroll.position.maxScrollExtent));
  }

  bool get _hasSubtitle => _all.any((o) => o.subtitle != null);

  void _activate(int index) {
    var i = index;
    if (_showClear) {
      if (i == 0) {
        _clear();
        return;
      }
      i--;
    }
    final matches = _matches;
    if (i < matches.length) {
      _choose(matches[i]);
    } else if (_canCreate) {
      _create();
    }
  }

  void _clear() {
    setState(() => _selected = []);
    widget.onChanged(const []);
  }

  void _choose(TfEntityOption<T> option) {
    if (!option.enabled) return;
    if (widget.multiple) {
      setState(() {
        _selected = _selected.contains(option.value)
            ? [
                for (final v in _selected)
                  if (v != option.value) v,
              ]
            : [..._selected, option.value];
      });
      widget.onChanged(List.of(_selected));
    } else {
      setState(() => _selected = [option.value]);
      widget.onChanged([option.value]);
    }
  }

  Future<void> _create() async {
    if (_creating) return;
    final name = _q;
    setState(() {
      _creating = true;
      _error = null;
    });
    TfEntityOption<T>? made;
    try {
      made = await widget.onCreate!(name);
    } on Object {
      made = null;
    }
    if (!mounted) return;
    setState(() {
      _creating = false;
      if (made == null) {
        _error = widget.labels.createFailed;
      } else {
        _created.add(made);
        _query.clear();
        widget.onQueryChanged?.call('');
        _highlight = 0;
      }
    });
    if (made != null) _choose(made);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown) {
      _move(1);
    } else if (key == LogicalKeyboardKey.arrowUp) {
      _move(-1);
    } else if (key == LogicalKeyboardKey.pageDown) {
      _move(5);
    } else if (key == LogicalKeyboardKey.pageUp) {
      _move(-5);
    } else if (HardwareKeyboard.instance.isControlPressed &&
        (key == LogicalKeyboardKey.end || key == LogicalKeyboardKey.home)) {
      // Plain Home and End belong to the text box; Ctrl moves the list.
      final n = _rowCount;
      if (n == 0) return KeyEventResult.handled;
      setState(() => _highlight = key == LogicalKeyboardKey.end ? n - 1 : 0);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _reveal();
      });
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  Color? _iconColour(TfColorSet c, Object? token) => switch (token) {
        final TfPriorityLevel p => p.colorFor(c.brightness),
        final TfStatusTone s => s.colorFor(c.brightness),
        final Color color => color,
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final labels = widget.labels;
    final matches = _matches;
    final twoLines = _hasSubtitle;
    final rowHeight = _rowHeight(context, twoLines: twoLines);

    Widget row({
      required int i,
      required Widget leading,
      required String label,
      String? subtitle,
      String? trailingText,
      required bool selected,
      required bool enabled,
      required VoidCallback onTap,
      bool showCheck = false,
    }) {
      final highlighted = i == _highlight;
      return SizedBox(
        height: rowHeight,
        child: Semantics(
          button: true,
          selected: selected,
          enabled: enabled,
          label: subtitle == null ? label : '$label, $subtitle',
          excludeSemantics: true,
          onTap: enabled ? onTap : null,
          child: MouseRegion(
            cursor:
                enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
            onEnter: enabled ? (_) => setState(() => _highlight = i) : null,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: enabled ? onTap : null,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: highlighted
                      ? c.surfaceSubtle
                      : selected
                          ? c.surfaceSubtle.withValues(alpha: 0.6)
                          : null,
                  borderRadius: BorderRadius.circular(TfRadius.sm),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: TfSpacing.s4),
                  child: Row(
                    children: [
                      leading,
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodyMedium?.copyWith(
                                color: enabled ? c.textPrimary : c.textDisabled,
                              ),
                            ),
                            if (subtitle != null)
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      if (trailingText != null) ...[
                        const SizedBox(width: TfSpacing.s3),
                        Text(trailingText, style: text.bodySmall),
                      ],
                      if (selected && showCheck) ...[
                        const SizedBox(width: TfSpacing.s3),
                        Icon(
                          Symbols.check,
                          size: TfIcons.dense,
                          color: c.textPrimary,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget leadingFor(TfEntityOption<T> o, bool selected) {
      final children = <Widget>[];
      if (widget.multiple) {
        children.add(
          Icon(
            selected ? Symbols.check_box : Symbols.check_box_outline_blank,
            fill: selected ? 1 : 0,
            size: TfIcons.standard,
            color: selected ? c.primary : c.borderStrong,
          ),
        );
      }
      if (o.color != null) {
        children.add(
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: o.color,
              shape: BoxShape.circle,
              border: Border.all(color: c.borderStrong, width: 0.5),
            ),
          ),
        );
      }
      if (o.icon != null) {
        children.add(
          Icon(
            o.icon,
            size: TfIcons.inline,
            fill: TfIcons.activeFill,
            color: _iconColour(c, o.iconColor) ?? c.textMuted,
          ),
        );
      }
      return Padding(
        padding: EdgeInsetsDirectional.only(
            end: children.isEmpty ? 0 : TfSpacing.s3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(width: TfSpacing.s3),
              children[i],
            ],
          ],
        ),
      );
    }

    // Rows are built lazily: a picker over thousands of tags must only build
    // what is on screen. Every row has the same height, so scrolling to the
    // highlight is arithmetic.
    Widget? special;
    if (widget.loading) {
      special = Padding(
        padding: const EdgeInsets.all(TfSpacing.s3),
        child: TfSkeletonList(semanticLabel: labels.loadingLabel, rows: 3),
      );
    } else if (_rowCount == 0 && !_clash) {
      special = Padding(
        padding: const EdgeInsets.all(TfSpacing.s4),
        child: Text(
          _q.isEmpty ? labels.emptyOptions : labels.noResults,
          style: text.bodyMedium?.copyWith(color: c.textMuted),
        ),
      );
    }
    final clearCount = _showClear ? 1 : 0;
    final createCount = _canCreate ? 1 : 0;
    final clashCount = _clash && labels.createExists != null ? 1 : 0;
    final itemCount = clearCount + matches.length + createCount + clashCount;

    Widget itemAt(int k) {
      if (k < clearCount) {
        return row(
          i: k,
          leading: const SizedBox.shrink(),
          label: labels.clearLabel!,
          selected: false,
          enabled: true,
          onTap: _clear,
        );
      }
      final m = k - clearCount;
      if (m < matches.length) {
        final o = matches[m];
        final selected = _selected.contains(o.value);
        return row(
          i: k,
          leading: leadingFor(o, selected),
          label: o.label,
          subtitle: o.subtitle,
          trailingText: o.trailingText,
          selected: selected,
          enabled: o.enabled,
          showCheck: !widget.multiple,
          onTap: () => _choose(o),
        );
      }
      if (createCount == 1 && m == matches.length) {
        return row(
          i: k,
          leading: Padding(
            padding: const EdgeInsetsDirectional.only(end: TfSpacing.s3),
            child: Icon(Symbols.add, size: TfIcons.dense, color: c.copperText),
          ),
          label: labels.createLabel!(_q),
          selected: false,
          enabled: !_creating,
          onTap: _create,
        );
      }
      // The clash note: not a row, never highlighted.
      return SizedBox(
        height: rowHeight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: TfSpacing.s4),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              labels.createExists!(_q),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall?.copyWith(color: c.textMuted),
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.searchable)
          Padding(
            padding: const EdgeInsets.all(TfSpacing.s3),
            child: Focus(
              canRequestFocus: false,
              onKeyEvent: _onKey,
              child: TfTextInput(
                controller: _query,
                hintText: labels.searchHint,
                semanticLabel: labels.searchLabel,
                autofocus: widget.autofocus && !tfIsTouchPlatform(context),
                textInputAction: TextInputAction.done,
                reserveErrorSpace: false,
                errorText: _error,
                leading: Icon(
                  Symbols.search,
                  size: TfIcons.dense,
                  color: c.textMuted,
                ),
                onChanged: (v) {
                  setState(() {
                    _highlight = 0;
                    _error = null;
                  });
                  widget.onQueryChanged?.call(v.trim());
                },
                onSubmitted: (_) {
                  if (_rowCount > 0) _activate(_highlight);
                },
              ),
            ),
          ),
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: widget.maxListHeight),
            child: special != null
                ? ListView(
                    controller: _scroll,
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: TfSpacing.s3,
                      vertical: TfSpacing.s2,
                    ),
                    children: [special],
                  )
                : ListView.builder(
                    controller: _scroll,
                    shrinkWrap: true,
                    itemExtent: rowHeight,
                    itemCount: itemCount,
                    padding: const EdgeInsets.symmetric(
                      horizontal: TfSpacing.s3,
                      vertical: TfSpacing.s2,
                    ),
                    itemBuilder: (context, k) => itemAt(k),
                  ),
          ),
        ),
        if (widget.multiple && widget.onDone != null)
          Padding(
            padding: const EdgeInsets.all(TfSpacing.s3),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IntrinsicWidth(
                child: TfButton.primary(
                  label: labels.doneLabel,
                  onPressed: widget.onDone,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

final class _EntityResult<T> {
  const _EntityResult(this.values);
  final List<T> values;
}

/// The closed picker field. Build the single-choice form with
/// [TfEntityPicker.single] and the multi-choice form (tags) with
/// [TfEntityPicker.multiple].
final class TfEntityPicker<T> extends StatefulWidget {
  const TfEntityPicker.single({
    required this.options,
    required T? value,
    required ValueChanged<T?>? onChanged,
    required this.labels,
    required this.semanticLabel,
    this.hintText,
    this.searchable = true,
    this.onCreate,
    this.loading = false,
    this.onQueryChanged,
    this.hasError = false,
    this.errorText,
    this.reserveErrorSpace = true,
    this.disabledReason,
    this.focusNode,
    super.key,
  })  : multiple = false,
        _values = const [],
        _single = value,
        _onSingle = onChanged,
        _onMulti = null;

  const TfEntityPicker.multiple({
    required this.options,
    required List<T> values,
    required ValueChanged<List<T>>? onChanged,
    required this.labels,
    required this.semanticLabel,
    this.hintText,
    this.searchable = true,
    this.onCreate,
    this.loading = false,
    this.onQueryChanged,
    this.hasError = false,
    this.errorText,
    this.reserveErrorSpace = true,
    this.disabledReason,
    this.focusNode,
    super.key,
  })  : multiple = true,
        _values = values,
        _single = null,
        _onSingle = null,
        _onMulti = onChanged;

  final List<TfEntityOption<T>> options;
  final bool multiple;
  final List<T> _values;
  final T? _single;
  final ValueChanged<T?>? _onSingle;
  final ValueChanged<List<T>>? _onMulti;
  final TfEntityPickerLabels labels;
  final String semanticLabel;
  final String? hintText;
  final bool searchable;
  final Future<TfEntityOption<T>?> Function(String name)? onCreate;
  final bool loading;
  final ValueChanged<String>? onQueryChanged;
  final bool hasError;
  final String? errorText;
  final bool reserveErrorSpace;
  final String? disabledReason;
  final FocusNode? focusNode;

  @override
  State<TfEntityPicker<T>> createState() => _TfEntityPickerState<T>();
}

final class _TfEntityPickerState<T> extends State<TfEntityPicker<T>> {
  bool _open = false;

  /// Options created while the panel was open, kept so their chips can show.
  final List<TfEntityOption<T>> _created = [];

  List<T> get _selected => widget.multiple
      ? widget._values
      : (widget._single == null ? const [] : [widget._single as T]);

  bool get _enabled =>
      widget.multiple ? widget._onMulti != null : widget._onSingle != null;

  TfEntityOption<T>? _optionFor(T value) {
    for (final o in [...widget.options, ..._created]) {
      if (o.value == value) return o;
    }
    return null;
  }

  Future<void> _openPicker(BuildContext anchor) async {
    if (_open) return;
    setState(() => _open = true);
    final result = await showTfAdaptivePicker<_EntityResult<T>>(
      context,
      anchor: anchor,
      semanticLabel: widget.labels.pickerLabel,
      closeLabel: widget.labels.closeLabel,
      title: widget.semanticLabel,
      builder: (ctx, close) => TfEntityPickerPanel<T>(
        options: widget.options,
        selected: _selected,
        labels: widget.labels,
        multiple: widget.multiple,
        searchable: widget.searchable,
        loading: widget.loading,
        onQueryChanged: widget.onQueryChanged,
        onCreate: widget.onCreate == null
            ? null
            : (name) async {
                final made = await widget.onCreate!(name);
                if (made != null) _created.add(made);
                return made;
              },
        onChanged: (values) {
          if (widget.multiple) {
            widget._onMulti?.call(values);
          } else {
            close(_EntityResult<T>(values));
          }
        },
        onDone: widget.multiple ? () => close() : null,
      ),
    );
    if (!mounted) return;
    setState(() => _open = false);
    if (!widget.multiple && result != null) {
      widget._onSingle?.call(
        result.values.isEmpty ? null : result.values.first,
      );
    }
    // Multi mode reported every toggle live, so there is nothing to apply.
  }

  @override
  Widget build(BuildContext context) {
    final labels = widget.labels;
    final selected = _selected;
    Widget? content;
    String? text;
    String? spoken;
    if (selected.isNotEmpty) {
      if (widget.multiple) {
        const shown = 3;
        spoken = [
          for (final v in selected) _optionFor(v)?.label ?? '',
        ].where((l) => l.isNotEmpty).join(', ');
        final chips = <Widget>[];
        for (final v in selected.take(shown)) {
          final o = _optionFor(v);
          if (o == null) continue;
          chips.add(TfChip(label: o.label, color: o.color));
        }
        if (selected.length > shown) {
          chips.add(
            Semantics(
              label: labels.moreLabel?.call(selected.length - shown),
              child: TfChip(label: '+${selected.length - shown}'),
            ),
          );
        }
        text = null;
        content = Wrap(
          spacing: TfSpacing.s2,
          runSpacing: TfSpacing.s2,
          children: chips,
        );
      } else {
        text = _optionFor(selected.first)?.label;
      }
    }
    return TfPickerField(
      onOpen: _enabled ? _openPicker : null,
      semanticLabel: widget.semanticLabel,
      text: text,
      content: content,
      semanticValue: spoken,
      hintText: widget.hintText,
      open: _open,
      hasError: widget.hasError,
      errorText: widget.errorText,
      reserveErrorSpace: widget.reserveErrorSpace,
      disabledReason: widget.disabledReason,
      focusNode: widget.focusNode,
    );
  }
}
