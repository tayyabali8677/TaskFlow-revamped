/// Data table, C-27: sortable headers, resizable columns, a frozen first
/// column, row selection and inline editing.
///
/// Presentation only. The caller sorts and filters its rows, builds each cell
/// (so a cell can be a chip, a date label or an editor) and stores column
/// widths; the table reports `onSort`, `onColumnResized`,
/// `onRowSelectionChanged` and `onCellActivated`. Below 1024px the caller
/// shows the card list instead (03 section 6.2); this widget does not shrink
/// itself into one.
///
/// Keyboard: the table is one tab stop. Arrow keys move the focused cell,
/// Home and End go to the row's ends, Space toggles the row's selection,
/// Enter calls `onCellActivated` (the caller turns the cell into an editor by
/// passing it as `editingCell`; while a cell is being edited the table lets
/// every key through to the editor). On a header, Enter sorts and Ctrl plus
/// Left or Right resizes by 16px.
///
/// The table needs a bounded height.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart'
    show
        HardwareKeyboard,
        KeyDownEvent,
        KeyEvent,
        KeyRepeatEvent,
        LogicalKeyboardKey;

import '../foundation/density_scope.dart';
import '../foundation/interactive.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import 'checkbox.dart';

@immutable
final class TfTableColumn {
  const TfTableColumn({
    required this.id,
    required this.label,
    required this.width,
    this.minWidth = 72,
    this.sortable = true,
    this.resizable = true,
    this.numeric = false,
  });

  final String id;
  final String label;
  final double width;
  final double minWidth;
  final bool sortable;
  final bool resizable;

  /// Right-aligned (start-aligned in RTL is the default for text).
  final bool numeric;
}

enum TfSortDirection { none, ascending, descending }

@immutable
final class TfDataTableLabels {
  const TfDataTableLabels({
    required this.tableLabel,
    required this.selectAll,
    required this.selectRow,
    required this.headerLabel,
    required this.widenColumn,
    required this.narrowColumn,
  });

  final String tableLabel;
  final String selectAll;

  /// Name of a row's checkbox, given the row's label.
  final String Function(String rowLabel) selectRow;

  /// Spoken header: "Due, sorted ascending". Gets the column label and
  /// direction.
  final String Function(String column, TfSortDirection direction) headerLabel;
  final String widenColumn;
  final String narrowColumn;
}

typedef TfTableCellBuilder = Widget Function(
  BuildContext context,
  int row,
  int column,
  bool editing,
);

final class TfDataTable extends StatefulWidget {
  const TfDataTable({
    required this.columns,
    required this.rowCount,
    required this.rowId,
    required this.rowLabel,
    required this.cellBuilder,
    required this.labels,
    this.sortColumnId,
    this.sortDirection = TfSortDirection.none,
    this.onSort,
    this.onColumnResized,
    this.selectedRowIds = const {},
    this.onRowSelectionChanged,
    this.onSelectAll,
    this.editingRowId,
    this.editingColumnId,
    this.onCellActivated,
    super.key,
  });

  final List<TfTableColumn> columns;
  final int rowCount;
  final String Function(int row) rowId;

  /// Spoken name of a row (its title).
  final String Function(int row) rowLabel;
  final TfTableCellBuilder cellBuilder;
  final TfDataTableLabels labels;

  final String? sortColumnId;
  final TfSortDirection sortDirection;
  final ValueChanged<String>? onSort;
  final void Function(String columnId, double width)? onColumnResized;

  final Set<String> selectedRowIds;
  final void Function(String rowId, bool selected)? onRowSelectionChanged;
  final ValueChanged<bool>? onSelectAll;

  final String? editingRowId;
  final String? editingColumnId;
  final void Function(String rowId, String columnId)? onCellActivated;

  @override
  State<TfDataTable> createState() => _TfDataTableState();
}

final class _TfDataTableState extends State<TfDataTable> {
  final FocusNode _node = FocusNode(debugLabel: 'TfDataTable');
  final ScrollController _h = ScrollController();
  final ScrollController _v = ScrollController();
  int _row = 0;
  int _col = 0;
  bool _pointerFocus = false;

  static const double checkboxWidth = 44;

  double _rowHeight = 40;

  bool get _selectable => widget.onRowSelectionChanged != null;
  double get _lead => _selectable ? checkboxWidth : 0;

  @override
  void initState() {
    super.initState();
    _node.addListener(() {
      if (!_node.hasFocus) _pointerFocus = false;
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _node.dispose();
    _h.dispose();
    _v.dispose();
    super.dispose();
  }

  bool get _editing => widget.editingRowId != null;

  void _move(int dr, int dc) {
    if (widget.rowCount == 0) return;
    setState(() {
      _row = (_row + dr).clamp(0, widget.rowCount - 1);
      _col = (_col + dc).clamp(0, widget.columns.length - 1);
    });
    _reveal();
  }

  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_v.hasClients) {
        final top = _row * _rowHeight;
        final view = _v.position.viewportDimension;
        if (top < _v.offset) {
          _v.jumpTo(top);
        } else if (top + _rowHeight > _v.offset + view) {
          _v.jumpTo(top + _rowHeight - view);
        }
      }
      if (_h.hasClients && _col > 0) {
        var left = _lead;
        for (var i = 0; i < _col; i++) {
          left += widget.columns[i].width;
        }
        final right = left + widget.columns[_col].width;
        final frozen = _lead + widget.columns.first.width;
        final view = _h.position.viewportDimension;
        if (left - frozen < _h.offset) {
          _h.jumpTo(math.max(0, left - frozen));
        } else if (right > _h.offset + view) {
          _h.jumpTo(right - view);
        }
      }
    });
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (_editing) return KeyEventResult.ignored;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    _pointerFocus = false;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown) {
      _move(1, 0);
    } else if (key == LogicalKeyboardKey.arrowUp) {
      _move(-1, 0);
    } else if (key == LogicalKeyboardKey.arrowRight) {
      _move(0, rtl ? -1 : 1);
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      _move(0, rtl ? 1 : -1);
    } else if (key == LogicalKeyboardKey.home) {
      _move(0, -widget.columns.length);
    } else if (key == LogicalKeyboardKey.end) {
      _move(0, widget.columns.length);
    } else if (key == LogicalKeyboardKey.space) {
      if (!_selectable || widget.rowCount == 0) return KeyEventResult.ignored;
      final id = widget.rowId(_row);
      widget.onRowSelectionChanged!(id, !widget.selectedRowIds.contains(id));
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (widget.rowCount == 0 || widget.onCellActivated == null) {
        return KeyEventResult.ignored;
      }
      widget.onCellActivated!(
        widget.rowId(_row),
        widget.columns[_col].id,
      );
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    _rowHeight = math.max(
      TfDensityScope.controlHeight(context),
      14 * 1.4 * scale + 16,
    );
    final cols = widget.columns;
    final total = _lead + cols.fold<double>(0, (a, b) => a + b.width);
    final focus = _node.hasFocus && !_pointerFocus && !_editing;
    final allSelected =
        widget.rowCount > 0 && widget.selectedRowIds.length >= widget.rowCount;
    final someSelected = widget.selectedRowIds.isNotEmpty && !allSelected;

    return Semantics(
      container: true,
      label: widget.labels.tableLabel,
      child: Focus(
        focusNode: _node,
        onKeyEvent: _onKey,
        child: LayoutBuilder(
          builder: (context, box) {
            final width = math.max(total, box.maxWidth);
            return SingleChildScrollView(
              controller: _h,
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: width,
                height: box.hasBoundedHeight ? box.maxHeight : null,
                child: Column(
                  children: [
                    _headerRow(c, allSelected, someSelected),
                    Divider(height: 1, thickness: 1, color: c.borderDivider),
                    Expanded(
                      child: ListView.builder(
                        controller: _v,
                        itemExtent: _rowHeight,
                        itemCount: widget.rowCount,
                        itemBuilder: (context, r) => _dataRow(c, r, focus),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _headerRow(TfColorSet c, bool all, bool some) {
    final cols = widget.columns;
    final frozen = _Frozen(
      controller: _h,
      color: c.surfaceSubtle,
      child: Row(
        children: [
          if (_selectable)
            SizedBox(
              width: checkboxWidth,
              child: widget.onSelectAll == null
                  ? null
                  : Center(
                      child: _RowCheck(
                        value: all ? true : (some ? null : false),
                        label: widget.labels.selectAll,
                        onChanged: () => widget.onSelectAll!(!all),
                      ),
                    ),
            ),
          if (cols.isNotEmpty) _header(c, cols.first),
        ],
      ),
    );
    return SizedBox(
      height: _rowHeight,
      child: ColoredBox(
        color: c.surfaceSubtle,
        child: Stack(
          children: [
            Row(
              children: [
                SizedBox(width: _lead + (cols.isEmpty ? 0 : cols.first.width)),
                for (var i = 1; i < cols.length; i++) _header(c, cols[i]),
              ],
            ),
            frozen,
          ],
        ),
      ),
    );
  }

  Widget _header(TfColorSet c, TfTableColumn col) {
    final dir = widget.sortColumnId == col.id
        ? widget.sortDirection
        : TfSortDirection.none;
    final theme = Theme.of(context).textTheme;
    final canSort = col.sortable && widget.onSort != null;
    void resize(double by) {
      if (!col.resizable || widget.onColumnResized == null) return;
      widget.onColumnResized!(col.id, math.max(col.minWidth, col.width + by));
    }

    final label = widget.labels.headerLabel(col.label, dir);
    return SizedBox(
      width: col.width,
      child: Focus(
        // Only listens for Ctrl+arrows from the sort control inside it.
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: (node, event) {
          if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
            return KeyEventResult.ignored;
          }
          if (!HardwareKeyboard.instance.isControlPressed) {
            return KeyEventResult.ignored;
          }
          if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
            resize(16);
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
            resize(-16);
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: Stack(
          children: [
            Semantics(
              container: true,
              header: true,
              label: label,
              customSemanticsActions: col.resizable &&
                      widget.onColumnResized != null
                  ? {
                      CustomSemanticsAction(label: widget.labels.widenColumn):
                          () => resize(16),
                      CustomSemanticsAction(label: widget.labels.narrowColumn):
                          () => resize(-16),
                    }
                  : const {},
              excludeSemantics: true,
              child: TfInteractive(
                expandHitArea: false,
                onActivate: canSort ? () => widget.onSort!(col.id) : null,
                builder: (context, state) => DecoratedBox(
                  decoration: BoxDecoration(
                    boxShadow: tfFocusRing(c, focused: state.focused),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: TfSpacing.s4,
                    ),
                    child: Row(
                      mainAxisAlignment: col.numeric
                          ? MainAxisAlignment.end
                          : MainAxisAlignment.start,
                      children: [
                        Flexible(
                          child: Text(
                            col.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.labelLarge!.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        ),
                        if (dir != TfSortDirection.none) ...[
                          const SizedBox(width: TfSpacing.s2),
                          Icon(
                            dir == TfSortDirection.ascending
                                ? TfIcons.arrowUp
                                : TfIcons.arrowDown,
                            size: TfIcons.inline,
                            color: c.textPrimary,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (col.resizable && widget.onColumnResized != null)
              PositionedDirectional(
                end: 0,
                top: 0,
                bottom: 0,
                width: 8,
                child: MouseRegion(
                  cursor: SystemMouseCursors.resizeColumn,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragUpdate: (d) {
                      final rtl =
                          Directionality.of(context) == TextDirection.rtl;
                      resize(rtl ? -d.delta.dx : d.delta.dx);
                    },
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Container(width: 1, color: c.borderDivider),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _dataRow(TfColorSet c, int r, bool tableFocused) {
    final cols = widget.columns;
    final id = widget.rowId(r);
    final selected = widget.selectedRowIds.contains(id);
    final rowColor = selected
        ? Color.alphaBlend(c.primary.withValues(alpha: 0.08), c.surface)
        : c.surface;

    Widget cell(int ci) {
      final col = cols[ci];
      final editing =
          widget.editingRowId == id && widget.editingColumnId == col.id;
      final focused = tableFocused && _row == r && _col == ci;
      return Listener(
        // On pointer down, so the cell is current at once even though a
        // double tap (open the editor) is also listened for.
        onPointerDown: (_) {
          _pointerFocus = true;
          _node.requestFocus();
          setState(() {
            _row = r;
            _col = ci;
          });
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onDoubleTap: widget.onCellActivated == null
              ? null
              : () => widget.onCellActivated!(id, col.id),
          child: SizedBox(
            width: col.width,
            height: _rowHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: c.borderDivider, width: 0.5),
                ),
                boxShadow: tfFocusRing(c, focused: focused),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: TfSpacing.s4),
                child: Align(
                  alignment: col.numeric
                      ? AlignmentDirectional.centerEnd
                      : AlignmentDirectional.centerStart,
                  child: ClipRect(
                      child: widget.cellBuilder(context, r, ci, editing)),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final lead = _selectable
        ? SizedBox(
            width: checkboxWidth,
            child: Center(
              child: _RowCheck(
                value: selected,
                label: widget.labels.selectRow(widget.rowLabel(r)),
                onChanged: () => widget.onRowSelectionChanged!(id, !selected),
              ),
            ),
          )
        : null;

    return Semantics(
      container: true,
      selected: selected,
      child: ColoredBox(
        color: rowColor,
        child: Stack(
          children: [
            Row(
              children: [
                SizedBox(width: _lead + (cols.isEmpty ? 0 : cols.first.width)),
                for (var i = 1; i < cols.length; i++) cell(i),
              ],
            ),
            _Frozen(
              controller: _h,
              color: rowColor,
              child: Row(
                children: [
                  if (lead != null) lead,
                  if (cols.isNotEmpty) cell(0),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pins its child to the start edge of the horizontal viewport.
final class _Frozen extends StatelessWidget {
  const _Frozen({
    required this.controller,
    required this.color,
    required this.child,
  });

  final ScrollController controller;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final offset = controller.hasClients ? controller.offset : 0.0;
        return PositionedDirectional(
          start: offset,
          top: 0,
          bottom: 0,
          child: ColoredBox(color: color, child: child),
        );
      },
    );
  }
}

final class _RowCheck extends StatelessWidget {
  const _RowCheck({
    required this.value,
    required this.label,
    required this.onChanged,
  });

  final bool? value;
  final String label;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      checked: value == true,
      mixed: value == null,
      label: label,
      excludeSemantics: true,
      onTap: onChanged,
      child: TfInteractive(
        activateOnEnter: false,
        skipTraversal: true,
        canRequestFocus: false,
        onActivate: onChanged,
        builder: (context, state) => TfCheckboxBox(
          value: value,
          state: state,
          disabled: false,
          error: false,
        ),
      ),
    );
  }
}
