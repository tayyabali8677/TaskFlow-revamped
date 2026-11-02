/// Pure model of the Tasks table (S-07 Table): its columns, how rows sort, and
/// how the sort and the column widths are written to the device's
/// preferences. No widgets, no providers.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart' show TfSortDirection;

import '../board/board_model.dart' show boardStatuses;

/// The table's columns, in order. The id is what is stored; never rename one.
enum TableColumn {
  title('title', 280, 160, sortable: true),
  project('project', 160, 96, sortable: true),
  tags('tags', 200, 96, sortable: false),
  priority('priority', 130, 96, sortable: true),
  due('due', 140, 96, sortable: true),
  estimate('estimate', 110, 80, sortable: true, numeric: true),
  status('status', 150, 110, sortable: true),
  subtasks('subtasks', 120, 80, sortable: false);

  const TableColumn(
    this.id,
    this.defaultWidth,
    this.minWidth, {
    required this.sortable,
    this.numeric = false,
  });

  final String id;
  final double defaultWidth;
  final double minWidth;
  final bool sortable;
  final bool numeric;

  static TableColumn? fromId(String id) {
    for (final c in values) {
      if (c.id == id) return c;
    }
    return null;
  }
}

/// Widest a column may be dragged to.
const double tableMaxColumnWidth = 640;

/// The width the table uses for [column] given what is stored.
double tableWidthOf(TableColumn column, Map<String, double> stored) =>
    (stored[column.id] ?? column.defaultWidth).clamp(
      column.minWidth,
      tableMaxColumnWidth,
    );

/// The header sort: one column and a direction, or none (the list's own order
/// stands).
@immutable
final class TableSort {
  const TableSort(this.column, this.direction);

  static const TableSort none = TableSort(null, TfSortDirection.none);

  final TableColumn? column;
  final TfSortDirection direction;

  bool get isNone => column == null || direction == TfSortDirection.none;

  /// What clicking [column]'s header does: a new column sorts ascending, the
  /// same one goes descending, then back to none.
  TableSort after(TableColumn clicked) {
    if (column != clicked || direction == TfSortDirection.none) {
      return TableSort(clicked, TfSortDirection.ascending);
    }
    if (direction == TfSortDirection.ascending) {
      return TableSort(clicked, TfSortDirection.descending);
    }
    return none;
  }

  String encode() => isNone ? '' : '${column!.id}:${direction.name}';

  /// Reads a stored value; anything unknown (an older or newer build) is none.
  static TableSort decode(String? raw) {
    if (raw == null || raw.isEmpty) return none;
    final parts = raw.split(':');
    if (parts.length != 2) return none;
    final column = TableColumn.fromId(parts[0]);
    if (column == null || !column.sortable) return none;
    for (final d in [TfSortDirection.ascending, TfSortDirection.descending]) {
      if (d.name == parts[1]) return TableSort(column, d);
    }
    return none;
  }

  @override
  bool operator ==(Object other) =>
      other is TableSort &&
      other.column == column &&
      other.direction == direction;

  @override
  int get hashCode => Object.hash(column, direction);
}

String encodeWidths(Map<String, double> widths) => jsonEncode({
      for (final e in widths.entries)
        e.key: double.parse(e.value.toStringAsFixed(1)),
    });

/// Reads stored widths; unknown columns, non-numbers and out-of-range values
/// are dropped, so a damaged value never breaks the table.
Map<String, double> decodeWidths(String? raw) {
  if (raw == null || raw.isEmpty) return const {};
  try {
    final data = jsonDecode(raw);
    if (data is! Map) return const {};
    final out = <String, double>{};
    for (final e in data.entries) {
      final column = TableColumn.fromId('${e.key}');
      final v = e.value;
      if (column == null || v is! num || v.isNaN || v.isInfinite) continue;
      out[column.id] = v.toDouble().clamp(column.minWidth, tableMaxColumnWidth);
    }
    return out;
  } on FormatException {
    return const {};
  }
}

/// [rows] ordered by [sort]. A task with no value for the sorted field goes
/// last in either direction; ties keep the order given (a stable sort).
List<TaskRow> sortTableRows(
  List<TaskRow> rows,
  TableSort sort, {
  required Map<String, String> projectNames,
  String Function(String text)? fold,
}) {
  if (sort.isNone) return rows;
  final sign = sort.direction == TfSortDirection.descending ? -1 : 1;
  final folded = fold ?? (String t) => t.toLowerCase();
  // Missing values sort last whichever way the column runs.
  int byNullable<T extends Comparable<Object>>(T? a, T? b) {
    if (a == null && b == null) return 0;
    if (a == null) return 1;
    if (b == null) return -1;
    return sign * a.compareTo(b);
  }

  final order = {
    for (var i = 0; i < boardStatuses.length; i++) boardStatuses[i]: i
  };
  int compare(TaskRow a, TaskRow b) {
    switch (sort.column!) {
      case TableColumn.title:
        return sign * folded(a.title).compareTo(folded(b.title));
      case TableColumn.project:
        final pa = a.projectId == null ? null : projectNames[a.projectId];
        final pb = b.projectId == null ? null : projectNames[b.projectId];
        return byNullable<String>(
          pa == null ? null : folded(pa),
          pb == null ? null : folded(pb),
        );
      case TableColumn.priority:
        return sign * a.priority.rank.compareTo(b.priority.rank);
      case TableColumn.due:
        return byNullable<String>(
          a.dueDate?.toString(),
          b.dueDate?.toString(),
        );
      case TableColumn.estimate:
        return byNullable<int>(
          (a.estimateMinutes ?? 0) > 0 ? a.estimateMinutes : null,
          (b.estimateMinutes ?? 0) > 0 ? b.estimateMinutes : null,
        );
      case TableColumn.status:
        return sign * order[a.status]!.compareTo(order[b.status]!);
      case TableColumn.tags:
      case TableColumn.subtasks:
        return 0;
    }
  }

  // List.sort is not stable; index breaks ties.
  final indexed = [for (var i = 0; i < rows.length; i++) (i, rows[i])];
  indexed.sort((x, y) {
    final c = compare(x.$2, y.$2);
    return c != 0 ? c : x.$1.compareTo(y.$1);
  });
  return [for (final e in indexed) e.$2];
}
