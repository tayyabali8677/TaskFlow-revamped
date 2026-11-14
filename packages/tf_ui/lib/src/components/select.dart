/// Select / dropdown, F-02 item 12. `docs/design/TOKENS.md` section 16: a
/// 40px field (12px padding, `radius.md`); the open list uses
/// `elevation.medium`. On Android the options open in a bottom sheet instead
/// of a floating menu (CI-INV C-17, OVR section 7.4).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show KeyUpEvent, LogicalKeyboardKey;
import 'package:material_symbols_icons/symbols.dart';

import '../foundation/density_scope.dart';
import '../foundation/disabled_reason.dart';
import '../foundation/input_shell.dart';
import '../foundation/interactive.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';
import 'form_field.dart';

/// One option of a [TfSelect].
@immutable
final class TfSelectOption<T> {
  const TfSelectOption({
    required this.value,
    required this.label,
    this.enabled = true,
    this.disabledReason,
  });

  final T value;
  final String label;
  final bool enabled;
  final String? disabledReason;
}

final class TfSelect<T> extends StatefulWidget {
  const TfSelect({
    required this.options,
    required this.value,
    required this.onChanged,
    required this.emptyMessage,
    this.hintText,
    this.semanticLabel,
    this.sheetTitle,
    this.hasError = false,
    this.errorText,
    this.reserveErrorSpace = true,
    this.disabledReason,
    this.focusNode,
    super.key,
  });

  final List<TfSelectOption<T>> options;
  final T? value;

  /// Null disables the select.
  final ValueChanged<T>? onChanged;

  /// Shown instead of rows when [options] is empty. Supplied by the caller.
  final String emptyMessage;
  final String? hintText;
  final String? semanticLabel;

  /// Heading of the Android bottom sheet.
  final String? sheetTitle;
  final bool hasError;
  final String? errorText;
  final bool reserveErrorSpace;
  final String? disabledReason;
  final FocusNode? focusNode;

  @override
  State<TfSelect<T>> createState() => TfSelectState<T>();
}

/// Public so tests can read [isOpen].
final class TfSelectState<T> extends State<TfSelect<T>> {
  final OverlayPortalController _portal = OverlayPortalController();
  final LayerLink _link = LayerLink();
  final Object _tapGroup = Object();
  FocusNode? _ownedNode;
  late List<GlobalKey> _rowKeys;
  bool _open = false;
  int _highlight = -1;
  double _width = 0;

  FocusNode get _node => widget.focusNode ?? (_ownedNode ??= FocusNode());

  bool get isOpen => _open;
  bool get _enabled => widget.onChanged != null;

  @override
  void initState() {
    super.initState();
    _rowKeys = _makeKeys();
  }

  @override
  void didUpdateWidget(TfSelect<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.options.length != widget.options.length) {
      _rowKeys = _makeKeys();
    }
  }

  List<GlobalKey> _makeKeys() =>
      List.generate(widget.options.length, (_) => GlobalKey());

  @override
  void dispose() {
    _ownedNode?.dispose();
    super.dispose();
  }

  int get _selectedIndex =>
      widget.options.indexWhere((o) => o.value == widget.value);

  int _step(int from, int delta) {
    final n = widget.options.length;
    if (n == 0) return -1;
    var i = from;
    for (var k = 0; k < n; k++) {
      i = (i + delta) % n;
      if (i < 0) i += n;
      if (widget.options[i].enabled) return i;
    }
    return -1;
  }

  void _openMenu() {
    if (!_enabled || _open) return;
    if (tfIsTouchPlatform(context)) {
      _openSheet();
      return;
    }
    final box = context.findRenderObject() as RenderBox?;
    _width = box?.size.width ?? 240;
    setState(() {
      _open = true;
      final selected = _selectedIndex;
      _highlight = selected >= 0 && widget.options[selected].enabled
          ? selected
          : _step(-1, 1);
    });
    _portal.show();
    _scrollToHighlight();
  }

  void _close() {
    if (!_open) return;
    _portal.hide();
    setState(() => _open = false);
    _node.requestFocus();
  }

  void _toggle() => _open ? _close() : _openMenu();

  void _choose(int index) {
    if (index < 0 || index >= widget.options.length) return;
    final option = widget.options[index];
    if (!option.enabled) return;
    _close();
    widget.onChanged?.call(option.value);
  }

  void _activate() {
    if (_open) {
      _choose(_highlight);
    } else {
      _openMenu();
    }
  }

  void _moveHighlight(int delta) {
    setState(() => _highlight = _step(_highlight, delta));
    _scrollToHighlight();
  }

  void _scrollToHighlight() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_highlight < 0 || _highlight >= _rowKeys.length) return;
      final ctx = _rowKeys[_highlight].currentContext;
      if (ctx != null) Scrollable.ensureVisible(ctx);
    });
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || !_enabled) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (!_open) {
      if (key == LogicalKeyboardKey.arrowDown ||
          key == LogicalKeyboardKey.arrowUp) {
        _openMenu();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      _moveHighlight(1);
    } else if (key == LogicalKeyboardKey.arrowUp) {
      _moveHighlight(-1);
    } else if (key == LogicalKeyboardKey.home) {
      setState(() => _highlight = _step(-1, 1));
    } else if (key == LogicalKeyboardKey.end) {
      setState(() => _highlight = _step(0, -1));
    } else if (key == LogicalKeyboardKey.escape) {
      _close();
    } else if (key == LogicalKeyboardKey.tab) {
      // Let focus move on, but do not leave the list floating.
      _portal.hide();
      setState(() => _open = false);
      return KeyEventResult.ignored;
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  Future<void> _openSheet() async {
    final c = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    setState(() => _open = true);
    final result = await showModalBottomSheet<T>(
      context: context,
      backgroundColor: c.surface,
      showDragHandle: false,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(TfRadius.lg)),
      ),
      sheetAnimationStyle: AnimationStyle(
        duration: motion.slow,
        reverseDuration: motion.slow,
        curve: motion.emphasized,
      ),
      builder: (sheetContext) => _OptionSheet<T>(
        title: widget.sheetTitle,
        options: widget.options,
        value: widget.value,
        emptyMessage: widget.emptyMessage,
      ),
    );
    if (!mounted) return;
    setState(() => _open = false);
    _node.requestFocus();
    if (result != null) widget.onChanged?.call(result);
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final selected = _selectedIndex;
    final hasValue = selected >= 0;
    final label = hasValue ? widget.options[selected].label : widget.hintText;
    final hasError = widget.hasError || widget.errorText != null;

    final field = TapRegion(
      groupId: _tapGroup,
      onTapOutside: (_) => _close(),
      child: CompositedTransformTarget(
        link: _link,
        child: Focus(
          canRequestFocus: false,
          onKeyEvent: _onKey,
          child: Semantics(
            button: true,
            enabled: _enabled,
            expanded: _open,
            label: widget.semanticLabel,
            value: label,
            // One node for the control (see picker_field.dart).
            focusable: _enabled,
            onTap: _enabled ? _activate : null,
            onFocus: _enabled ? _node.requestFocus : null,
            excludeSemantics: true,
            child: TfInteractive(
              focusNode: _node,
              onActivate: _enabled ? _activate : null,
              builder: (context, state) => TfInputShell(
                focusNode: _node,
                enabled: _enabled,
                hasError: hasError,
                height: TfDensityScope.controlHeight(context),
                onTap: _toggle,
                cursor: _enabled
                    ? SystemMouseCursors.click
                    : SystemMouseCursors.forbidden,
                child: ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: TfSpacing.s4,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            label ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodyLarge?.copyWith(
                              color: !_enabled
                                  ? c.textDisabled
                                  : hasValue
                                      ? c.textPrimary
                                      : c.textMuted,
                            ),
                          ),
                        ),
                        const SizedBox(width: TfSpacing.s3),
                        Icon(
                          _open ? Symbols.expand_less : Symbols.expand_more,
                          size: TfIcons.standard,
                          color: _enabled ? c.textSecondary : c.textDisabled,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return tfDisabledReason(
      disabled: !_enabled,
      reason: widget.disabledReason,
      child: OverlayPortal(
        controller: _portal,
        overlayChildBuilder: _buildMenu,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            field,
            if (widget.errorText != null || widget.reserveErrorSpace)
              TfErrorSlot(
                errorText: widget.errorText,
                reserveSpace: widget.reserveErrorSpace,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenu(BuildContext context) {
    final c = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final rowHeight = TfDensityScope.controlHeight(this.context);
    final options = widget.options;
    final direction = Directionality.of(this.context);
    return Positioned(
      left: 0,
      top: 0,
      child: CompositedTransformFollower(
        link: _link,
        // The menu hangs from the field's start edge, which is its right edge
        // in Urdu and Arabic.
        targetAnchor: AlignmentDirectional.bottomStart.resolve(direction),
        followerAnchor: AlignmentDirectional.topStart.resolve(direction),
        offset: const Offset(0, TfSpacing.s2),
        child: TapRegion(
          groupId: _tapGroup,
          child: SizedBox(
            width: _width,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: motion.base,
              curve: motion.standard,
              builder: (context, t, child) => Opacity(opacity: t, child: child),
              child: Material(
                type: MaterialType.transparency,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(TfRadius.md),
                    border: Border.all(color: c.borderDivider),
                    boxShadow: TfElevation.medium,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.all(TfSpacing.s2),
                      children: [
                        if (options.isEmpty)
                          _EmptyRow(
                            message: widget.emptyMessage,
                            height: rowHeight,
                          ),
                        for (var i = 0; i < options.length; i++)
                          _OptionRow(
                            key: _rowKeys[i],
                            option: options[i],
                            selected: i == _selectedIndex,
                            highlighted: i == _highlight,
                            height: rowHeight,
                            onHover: () => setState(() => _highlight = i),
                            onTap: () => _choose(i),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _EmptyRow extends StatelessWidget {
  const _EmptyRow({required this.message, required this.height});

  final String message;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return Container(
      height: height,
      alignment: AlignmentDirectional.centerStart,
      padding: const EdgeInsets.symmetric(horizontal: TfSpacing.s4),
      child: Text(
        message,
        style:
            Theme.of(context).textTheme.bodyLarge?.copyWith(color: c.textMuted),
      ),
    );
  }
}

final class _OptionRow<T> extends StatelessWidget {
  const _OptionRow({
    required this.option,
    required this.selected,
    required this.height,
    required this.onTap,
    this.highlighted = false,
    this.onHover,
    super.key,
  });

  final TfSelectOption<T> option;
  final bool selected;
  final bool highlighted;
  final double height;
  final VoidCallback onTap;
  final VoidCallback? onHover;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final enabled = option.enabled;
    final row = Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: option.label,
      excludeSemantics: true,
      onTap: enabled ? onTap : null,
      child: MouseRegion(
        onEnter: enabled ? (_) => onHover?.call() : null,
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? onTap : null,
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: TfSpacing.s4),
            decoration: BoxDecoration(
              color: selected
                  ? c.surfaceSubtle
                  : highlighted
                      ? c.surfaceSubtle.withValues(alpha: 0.6)
                      : null,
              borderRadius: BorderRadius.circular(TfRadius.sm),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    option.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: enabled ? c.textPrimary : c.textDisabled,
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
    );
    return tfDisabledReason(
      disabled: !enabled,
      reason: option.disabledReason,
      child: row,
    );
  }
}

final class _OptionSheet<T> extends StatelessWidget {
  const _OptionSheet({
    required this.title,
    required this.options,
    required this.value,
    required this.emptyMessage,
  });

  final String? title;
  final List<TfSelectOption<T>> options;
  final T? value;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TfSpacing.s5,
                TfSpacing.s5,
                TfSpacing.s5,
                TfSpacing.s3,
              ),
              child: Text(title!, style: text.titleLarge),
            ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(TfSpacing.s3),
              children: [
                if (options.isEmpty)
                  _EmptyRow(message: emptyMessage, height: TfSize.xl),
                for (final option in options)
                  _OptionRow<T>(
                    option: option,
                    selected: option.value == value,
                    height: TfSize.xl,
                    onTap: () => Navigator.of(context).pop(option.value),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
