/// Radio button, F-02 item 10. `docs/design/TOKENS.md` section 16: a 20px
/// full-round control. Use [TfRadioGroup] to share one selection, to disable
/// the whole group at once, and for keyboard behaviour: the group is a single
/// tab stop, and the arrow keys move focus and select, wrapping at the ends
/// and skipping disabled radios.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show KeyDownEvent, LogicalKeyboardKey;

import '../foundation/disabled_reason.dart';
import '../foundation/interactive.dart';
import '../foundation/roving_focus.dart';
import '../foundation/selection_row.dart';
import '../tokens/colors.dart';
import '../tokens/motion.dart';

/// A radio's registration with its group, in tree order.
final class _RadioEntry {
  _RadioEntry(this.node);

  final FocusNode node;
  Object? value;
  bool enabled = true;
  VoidCallback? select;
}

abstract interface class _RadioRegistry {
  void register(_RadioEntry e);
  void unregister(_RadioEntry e);
  bool isTabStop(_RadioEntry e);
}

final class _RadioScope extends InheritedWidget {
  const _RadioScope({
    required this.group,
    required this.groupValue,
    required this.onChanged,
    required super.child,
  });

  final _RadioRegistry group;
  final Object? groupValue;
  final ValueChanged<Object?>? onChanged;

  @override
  bool updateShouldNotify(_RadioScope oldWidget) =>
      groupValue != oldWidget.groupValue || onChanged != oldWidget.onChanged;
}

/// Shares one selection between the [TfRadio]s below it. A null [onChanged]
/// disables every radio in the group.
final class TfRadioGroup<T> extends StatefulWidget {
  const TfRadioGroup({
    required this.groupValue,
    required this.onChanged,
    required this.children,
    this.semanticLabel,
    this.spacing = 0,
    super.key,
  });

  final T? groupValue;
  final ValueChanged<T>? onChanged;
  final List<Widget> children;

  /// Names the group for assistive technology.
  final String? semanticLabel;
  final double spacing;

  @override
  State<TfRadioGroup<T>> createState() => _TfRadioGroupState<T>();
}

final class _TfRadioGroupState<T> extends State<TfRadioGroup<T>>
    implements _RadioRegistry {
  final List<_RadioEntry> _entries = [];

  @override
  void register(_RadioEntry e) {
    if (!_entries.contains(e)) _entries.add(e);
  }

  @override
  void unregister(_RadioEntry e) => _entries.remove(e);

  bool get _groupEnabled => widget.onChanged != null;

  /// The one radio reachable with Tab: the selected one, else the first
  /// enabled one.
  @override
  bool isTabStop(_RadioEntry e) {
    if (!_groupEnabled || !e.enabled) return false;
    final enabled = _entries.where((x) => x.enabled).toList();
    final selected = enabled.where((x) => x.value == widget.groupValue);
    if (selected.isNotEmpty) return identical(selected.first, e);
    return enabled.isNotEmpty && identical(enabled.first, e);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || !_groupEnabled) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final int delta;
    if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowRight) {
      delta = 1;
    } else if (key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.arrowLeft) {
      delta = -1;
    } else {
      return KeyEventResult.ignored;
    }
    final from = _entries.indexWhere((e) => e.node.hasFocus);
    if (from < 0) return KeyEventResult.ignored;
    final next = tfRovingNext(
      from: from,
      delta: delta,
      count: _entries.length,
      enabled: (i) => _entries[i].enabled,
    );
    if (next != null && next != from) {
      _entries[next].node.requestFocus();
      _entries[next].select?.call();
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => _RadioScope(
        group: this,
        groupValue: widget.groupValue,
        onChanged:
            widget.onChanged == null ? null : (v) => widget.onChanged!(v as T),
        child: Semantics(
          container: true,
          label: widget.semanticLabel,
          child: Focus(
            canRequestFocus: false,
            onKeyEvent: _onKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: widget.spacing,
              children: widget.children,
            ),
          ),
        ),
      );
}

/// A labelled radio. Inside a [TfRadioGroup] the group supplies the selection;
/// on its own pass [groupValue] and [onChanged].
final class TfRadio<T> extends StatefulWidget {
  const TfRadio({
    required this.value,
    required this.label,
    this.groupValue,
    this.onChanged,
    this.enabled = true,
    this.disabledReason,
    this.focusNode,
    super.key,
  });

  final T value;

  /// Always required: a radio without a label is not accessible.
  final String label;
  final T? groupValue;
  final ValueChanged<T>? onChanged;

  /// Disables just this radio, for example an unavailable choice.
  final bool enabled;
  final String? disabledReason;
  final FocusNode? focusNode;

  @override
  State<TfRadio<T>> createState() => _TfRadioState<T>();
}

final class _TfRadioState<T> extends State<TfRadio<T>> {
  FocusNode? _owned;
  late final _RadioEntry _entry = _RadioEntry(
    widget.focusNode ?? (_owned ??= FocusNode()),
  );
  _RadioRegistry? _group;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = context.dependOnInheritedWidgetOfExactType<_RadioScope>();
    if (!identical(_group, scope?.group)) {
      _group?.unregister(_entry);
      _group = scope?.group;
      _group?.register(_entry);
    }
  }

  @override
  void dispose() {
    _group?.unregister(_entry);
    _owned?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_RadioScope>();
    final Object? group = scope != null ? scope.groupValue : widget.groupValue;
    final ValueChanged<Object?>? change = scope != null
        ? scope.onChanged
        : (widget.onChanged == null ? null : (v) => widget.onChanged!(v as T));
    final c = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final disabled = change == null || !widget.enabled;
    final selected = group == widget.value;

    _entry
      ..value = widget.value
      ..enabled = !disabled
      ..select = disabled ? null : () => change(widget.value);
    final tabStop = scope == null ? true : scope.group.isTabStop(_entry);

    return tfDisabledReason(
      disabled: disabled,
      reason: widget.disabledReason,
      child: Semantics(
        checked: selected,
        inMutuallyExclusiveGroup: true,
        enabled: !disabled,
        child: TfInteractive(
          focusNode: _entry.node,
          skipTraversal: !tabStop,
          activateOnEnter: false,
          onActivate: disabled ? null : () => change(widget.value),
          builder: (context, state) => TfSelectionRow(
            label: widget.label,
            disabled: disabled,
            control: AnimatedContainer(
              duration: motion.fast,
              curve: motion.standard,
              width: _size,
              height: _size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: disabled
                    ? c.surfaceSubtle
                    : state.hovered && !selected
                        ? c.surfaceSubtle
                        : c.surface,
                border: Border.all(
                  color: disabled
                      ? c.borderDivider
                      : selected
                          ? c.primary
                          : state.hovered
                              ? c.borderStrong
                              : c.borderInteractive,
                  width: selected && !disabled ? _selectedBorder : 1,
                ),
                boxShadow: tfFocusRing(c, focused: state.focused),
              ),
              child: AnimatedContainer(
                duration: motion.fast,
                curve: motion.standard,
                width: selected ? _dot : 0,
                height: selected ? _dot : 0,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: disabled ? c.textDisabled : c.primary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static const double _size = 20;
  static const double _dot = 8;
  static const double _selectedBorder = 2;
}
