/// Popover and context menu, C-46, O-61 to O-69.
///
/// One list of [TfMenuEntry]s, three presentations:
///  * [showTfMenu]: a popover anchored to a widget (dropdown, overflow);
///  * [showTfContextMenu]: at the pointer on desktop, and a bottom sheet on
///    touch, because the Android equivalent of right-click is long-press
///    opening a sheet (03 section 7.1);
///  * [showTfMenuSheet]: the same list as a sheet, for sort and group-by on
///    Android.
///
/// [TfContextMenuRegion] wires right-click, long-press and the Menu key or
/// Shift+F10 to [showTfContextMenu] for any child.
///
/// Keyboard: Up and Down move (wrapping), Home and End jump, Enter or Space
/// choose, Right opens a submenu and Left goes back out, Escape closes and
/// Tab closes. A disabled item stays focusable so it can say why it is
/// disabled (03 section 4.4). A submenu replaces the list in place, with a back
/// row on top, which works the same in a popover and in a sheet.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show KeyDownEvent, KeyRepeatEvent, LogicalKeyboardKey;
import 'package:material_symbols_icons/symbols.dart';

import '../foundation/density_scope.dart';
import '../foundation/disabled_reason.dart';
import '../foundation/interactive.dart';
import '../foundation/roving_focus.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';
import 'overlay_scope.dart';
import 'sheet.dart';

sealed class TfMenuEntry {
  const TfMenuEntry();
}

/// A choosable row.
final class TfMenuItem extends TfMenuEntry {
  const TfMenuItem({
    required this.label,
    this.onSelected,
    this.icon,
    this.shortcut,
    this.checked,
    this.destructive = false,
    this.submenu,
    this.disabledReason,
  });

  final String label;

  /// Runs after the menu has closed. Null with no [submenu] means disabled.
  final VoidCallback? onSelected;
  final IconData? icon;

  /// A shortcut label such as "Ctrl+D", shown on desktop only.
  final String? shortcut;

  /// Non-null shows a checkmark column; true draws the check.
  final bool? checked;

  /// Danger colour. The label still says what it does, so colour is not the
  /// only signal.
  final bool destructive;

  /// Entries shown when this row is opened.
  final List<TfMenuEntry>? submenu;

  /// Why a disabled item is disabled (tooltip, and the semantics hint).
  final String? disabledReason;

  bool get enabled => onSelected != null || submenu != null;
}

final class TfMenuDivider extends TfMenuEntry {
  const TfMenuDivider();
}

/// A popover anchored to [anchor] (default: [context]'s own box), below it
/// and start-aligned, flipping above when there is no room. Resolves after the
/// menu closed and, if an item was chosen, after its `onSelected` ran.
Future<void> showTfMenu(
  BuildContext context, {
  required List<TfMenuEntry> entries,
  required String semanticLabel,
  BuildContext? anchor,
}) {
  final box = (anchor ?? context).findRenderObject();
  final rect = box is RenderBox && box.attached
      ? box.localToGlobal(Offset.zero) & box.size
      : Rect.zero;
  return _showPopover(
    context,
    entries: entries,
    semanticLabel: semanticLabel,
    anchorRect: rect,
  );
}

/// A menu at [position] (global): a popover on desktop, a sheet on touch.
Future<void> showTfContextMenu(
  BuildContext context, {
  required List<TfMenuEntry> entries,
  required String semanticLabel,
  required Offset position,
  required String sheetDismissLabel,
  String? sheetTitle,
}) {
  if (tfIsTouchPlatform(context)) {
    return showTfMenuSheet(
      context,
      entries: entries,
      semanticLabel: semanticLabel,
      dismissLabel: sheetDismissLabel,
      title: sheetTitle,
    );
  }
  return _showPopover(
    context,
    entries: entries,
    semanticLabel: semanticLabel,
    anchorRect: position & Size.zero,
  );
}

/// The menu as a bottom sheet with 48px rows.
Future<void> showTfMenuSheet(
  BuildContext context, {
  required List<TfMenuEntry> entries,
  required String semanticLabel,
  required String dismissLabel,
  String? title,
}) async {
  final chosen = await showTfSheet<TfMenuItem>(
    context,
    dismissLabel: dismissLabel,
    title: title,
    builder: (ctx) => _MenuList(
      entries: entries,
      semanticLabel: semanticLabel,
      onChosen: (item) => Navigator.of(ctx).pop(item),
      onClose: () => Navigator.of(ctx).maybePop(),
      forceTouchRows: true,
    ),
  );
  chosen?.onSelected?.call();
}

Future<void> _showPopover(
  BuildContext context, {
  required List<TfMenuEntry> entries,
  required String semanticLabel,
  required Rect anchorRect,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  final density = TfDensityScope.of(context);
  final motion = TfMotion.of(context);
  final chosen = await tfPushOverlay<TfMenuItem>(
    context,
    () => RawDialogRoute<TfMenuItem>(
      barrierDismissible: true,
      barrierLabel: semanticLabel,
      barrierColor: Colors.transparent,
      // Dropdown and context menu: base, standard (TOKENS 17.3).
      transitionDuration: motion.base,
      pageBuilder: (ctx, _, __) => themes.wrap(
        TfDensityScope(
          density: density,
          child: TfDismissOnEscape(
            child: CustomSingleChildLayout(
              delegate: _MenuLayout(
                anchor: anchorRect,
                padding: MediaQuery.paddingOf(ctx),
              ),
              child: _MenuList(
                entries: entries,
                semanticLabel: semanticLabel,
                onChosen: (item) => Navigator.of(ctx).pop(item),
                onClose: () => Navigator.of(ctx).maybePop(),
                popover: true,
              ),
            ),
          ),
        ),
      ),
      // Fade with a rise of a few pixels; reduced motion fades only.
      transitionBuilder: (ctx, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: motion.standard,
          reverseCurve: motion.exit,
        );
        return FadeTransition(
          opacity: curved,
          child: motion.allowsMovement
              ? AnimatedBuilder(
                  animation: curved,
                  child: child,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(0, (1 - curved.value) * 6),
                    child: child,
                  ),
                )
              : child,
        );
      },
    ),
  );
  chosen?.onSelected?.call();
}

final class _MenuLayout extends SingleChildLayoutDelegate {
  const _MenuLayout({required this.anchor, required this.padding});

  final Rect anchor;
  final EdgeInsets padding;

  static const double _edge = TfSpacing.s3;
  static const double _gap = TfSpacing.s2;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: constraints.maxWidth - 2 * _edge,
        maxHeight: constraints.maxHeight - padding.vertical - 2 * _edge,
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    var x = anchor.left;
    if (x + childSize.width > size.width - _edge) {
      x = anchor.right - childSize.width;
    }
    x = x.clamp(_edge, size.width - _edge - childSize.width);
    final isPointer = anchor.isEmpty;
    final below = isPointer ? anchor.top : anchor.bottom + _gap;
    final top = padding.top + _edge;
    final limit = size.height - padding.bottom - _edge;
    var y = below;
    if (y + childSize.height > limit) {
      final above = isPointer
          ? anchor.top - childSize.height
          : anchor.top - _gap - childSize.height;
      y = above >= top ? above : limit - childSize.height;
    }
    y = y.clamp(
        top, limit - childSize.height < top ? top : limit - childSize.height);
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_MenuLayout oldDelegate) =>
      anchor != oldDelegate.anchor || padding != oldDelegate.padding;
}

final class _Level {
  const _Level(this.title, this.entries);

  final String? title;
  final List<TfMenuEntry> entries;
}

final class _MenuList extends StatefulWidget {
  const _MenuList({
    required this.entries,
    required this.semanticLabel,
    required this.onChosen,
    required this.onClose,
    this.popover = false,
    this.forceTouchRows = false,
  });

  final List<TfMenuEntry> entries;
  final String semanticLabel;
  final ValueChanged<TfMenuItem> onChosen;
  final VoidCallback onClose;
  final bool popover;
  final bool forceTouchRows;

  @override
  State<_MenuList> createState() => _MenuListState();
}

final class _MenuListState extends State<_MenuList> {
  final TfRovingFocus _roving = TfRovingFocus();
  final FocusNode _root = FocusNode(debugLabel: 'TfMenu');
  late final List<_Level> _levels = [_Level(null, widget.entries)];

  _Level get _level => _levels.last;

  /// Number of focusable rows at the current level (back row included).
  int get _rowCount =>
      (_levels.length > 1 ? 1 : 0) +
      _level.entries.whereType<TfMenuItem>().length;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Opened from the keyboard: land on the first row. Opened with a
      // pointer: keep focus on the list so Escape and arrows work without a
      // ring appearing on a row nobody asked for.
      if (FocusManager.instance.highlightMode ==
          FocusHighlightMode.traditional) {
        _roving.node(0).requestFocus();
      } else {
        _root.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _roving.dispose();
    _root.dispose();
    super.dispose();
  }

  void _open(TfMenuItem item) {
    setState(() => _levels.add(_Level(item.label, item.submenu!)));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _roving.node(1).requestFocus();
    });
  }

  void _back() {
    if (_levels.length < 2) return;
    final from = _levels[_levels.length - 1].title;
    setState(_levels.removeLast);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final index = _level.entries
          .whereType<TfMenuItem>()
          .toList()
          .indexWhere((i) => i.label == from);
      _roving
          .node(index < 0 ? 0 : index + (_levels.length > 1 ? 1 : 0))
          .requestFocus();
    });
  }

  void _choose(TfMenuItem item) {
    if (item.submenu != null) {
      _open(item);
    } else if (item.onSelected != null) {
      widget.onChosen(item);
    }
    // A disabled item does nothing; its reason is on its tooltip and hint.
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final count = _rowCount;
    if (key == LogicalKeyboardKey.tab) {
      widget.onClose();
      return KeyEventResult.handled;
    }
    final focused = List.generate(count, (i) => i)
        .where((i) => _roving.node(i).hasFocus)
        .toList();
    if (focused.isEmpty) {
      if (key == LogicalKeyboardKey.arrowDown ||
          key == LogicalKeyboardKey.home) {
        _roving.node(0).requestFocus();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.end) {
        _roving.node(count - 1).requestFocus();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    final index = focused.first;
    final offset = _levels.length > 1 ? 1 : 0;
    final item = index - offset >= 0
        ? _level.entries.whereType<TfMenuItem>().elementAtOrNull(index - offset)
        : null;
    if (key == LogicalKeyboardKey.arrowRight) {
      if (item?.submenu != null) _open(item!);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      _back();
      return KeyEventResult.handled;
    }
    return _roving.onKey(
      event,
      count: count,
      enabled: (_) => true,
      vertical: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final touch = tfIsTouchPlatform(context) || widget.forceTouchRows;
    final rowHeight =
        touch ? TfDensity.androidRow : TfDensityScope.of(context).desktopRow;
    final items = _level.entries;
    final hasLeading = items.any(
      (e) => e is TfMenuItem && (e.icon != null || e.checked != null),
    );
    var row = _levels.length > 1 ? 1 : 0;

    final children = <Widget>[
      if (_levels.length > 1)
        _MenuRow(
          focusNode: _roving.node(0),
          height: rowHeight,
          leading: Symbols.arrow_back,
          hasLeading: true,
          label: _level.title!,
          onActivate: _back,
        ),
      for (final e in items)
        switch (e) {
          TfMenuDivider() => Padding(
              padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
              child: Divider(height: 1, thickness: 1, color: c.borderDivider),
            ),
          final TfMenuItem item => _MenuRow(
              focusNode: _roving.node(row++),
              height: rowHeight,
              label: item.label,
              leading: item.checked == true ? Symbols.check : item.icon,
              hasLeading: hasLeading,
              checked: item.checked,
              shortcut: touch ? null : item.shortcut,
              destructive: item.destructive,
              hasSubmenu: item.submenu != null,
              disabled: !item.enabled,
              disabledReason: item.disabledReason,
              onActivate: () => _choose(item),
            ),
        },
    ];

    final list = Focus(
      focusNode: _root,
      onKeyEvent: _onKey,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: widget.semanticLabel,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
    if (!widget.popover) {
      return Padding(
        padding: const EdgeInsets.only(bottom: TfSpacing.s3),
        child: list,
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 200, maxWidth: 280),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(TfRadius.md),
          border: Border.all(color: c.borderDivider),
          boxShadow: TfElevation.medium,
        ),
        child: Material(
          color: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
            child: SingleChildScrollView(child: IntrinsicWidth(child: list)),
          ),
        ),
      ),
    );
  }
}

final class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.focusNode,
    required this.height,
    required this.label,
    required this.onActivate,
    this.leading,
    this.hasLeading = false,
    this.checked,
    this.shortcut,
    this.destructive = false,
    this.hasSubmenu = false,
    this.disabled = false,
    this.disabledReason,
  });

  final FocusNode focusNode;
  final double height;
  final String label;
  final IconData? leading;
  final bool hasLeading;
  final bool? checked;
  final String? shortcut;
  final bool destructive;
  final bool hasSubmenu;
  final bool disabled;
  final String? disabledReason;
  final VoidCallback onActivate;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    final tone = disabled
        ? c.textDisabled
        : destructive
            ? c.dangerText
            : c.textPrimary;
    Widget row = Semantics(
      button: true,
      enabled: !disabled,
      checked: checked,
      expanded: hasSubmenu ? false : null,
      child: TfInteractive(
        focusNode: focusNode,
        // A disabled row still takes focus so it can explain itself.
        onActivate: onActivate,
        expandHitArea: false,
        cursor: disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
        builder: (context, state) => AnimatedContainer(
          duration: TfMotion.of(context).fast,
          constraints: BoxConstraints(minHeight: height),
          padding: const EdgeInsets.symmetric(
            horizontal: TfSpacing.s4,
            vertical: TfSpacing.s2,
          ),
          decoration: BoxDecoration(
            color: state.pressed || state.focused
                ? c.surfaceSubtle
                : state.hovered
                    ? c.surfaceSubtle.withValues(alpha: 0.6)
                    : null,
            border: state.focused
                ? Border.all(color: c.focusRing, width: TfFocusRing.width)
                : null,
          ),
          child: Row(
            children: [
              if (hasLeading) ...[
                SizedBox(
                  width: TfIcons.dense,
                  child: leading == null
                      ? null
                      : Icon(
                          leading,
                          size: TfIcons.dense,
                          color: tone,
                        ),
                ),
                const SizedBox(width: TfSpacing.s4),
              ],
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(color: tone),
                ),
              ),
              if (shortcut != null) ...[
                const SizedBox(width: TfSpacing.s5),
                Text(
                  shortcut!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: disabled ? c.textDisabled : c.textMuted,
                  ),
                ),
              ],
              if (hasSubmenu) ...[
                const SizedBox(width: TfSpacing.s3),
                Icon(TfIcons.chevronRight, size: TfIcons.dense, color: tone),
              ],
            ],
          ),
        ),
      ),
    );
    if (disabled) {
      row =
          tfDisabledReason(disabled: true, reason: disabledReason, child: row);
    }
    return row;
  }
}

/// Opens [entries] on right-click, long-press (a sheet on touch) and the Menu
/// key or Shift+F10 (at the child's centre). The child keeps its own taps.
final class TfContextMenuRegion extends StatelessWidget {
  const TfContextMenuRegion({
    required this.entries,
    required this.semanticLabel,
    required this.sheetDismissLabel,
    required this.child,
    this.sheetTitle,
    super.key,
  });

  final List<TfMenuEntry> entries;
  final String semanticLabel;
  final String sheetDismissLabel;
  final String? sheetTitle;
  final Widget child;

  void _open(BuildContext context, Offset position) => showTfContextMenu(
        context,
        entries: entries,
        semanticLabel: semanticLabel,
        position: position,
        sheetDismissLabel: sheetDismissLabel,
        sheetTitle: sheetTitle,
      );

  void _openAtCentre(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox) return;
    _open(context, box.localToGlobal(box.size.center(Offset.zero)));
  }

  @override
  Widget build(BuildContext context) {
    final touch = tfIsTouchPlatform(context);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.contextMenu): () =>
            _openAtCentre(context),
        const SingleActivator(LogicalKeyboardKey.f10, shift: true): () =>
            _openAtCentre(context),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onSecondaryTapUp:
            touch ? null : (d) => _open(context, d.globalPosition),
        onLongPressStart:
            touch ? (d) => _open(context, d.globalPosition) : null,
        child: child,
      ),
    );
  }
}
