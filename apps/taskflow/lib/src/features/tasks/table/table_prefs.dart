/// The table's header sort and column widths, remembered per device (03
/// section 5): they live in `device_preferences` through the
/// `ViewStateStore`, next to the list's own view state, and survive a restart.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/view_state/view_state_store.dart';
import '../task_list_state.dart' show tasksViewStateScreen;
import 'table_model.dart';

@immutable
final class TablePrefs {
  const TablePrefs({this.sort = TableSort.none, this.widths = const {}});

  final TableSort sort;

  /// Stored widths by column id; a missing one uses the column's default.
  final Map<String, double> widths;

  TablePrefs copyWith({TableSort? sort, Map<String, double>? widths}) =>
      TablePrefs(sort: sort ?? this.sort, widths: widths ?? this.widths);
}

const String _sortField = 'table.sort';
const String _widthsField = 'table.widths';

/// Loads once, then shows every change at once and writes it back (debounced
/// by the store, so a drag costs one write).
class TablePrefsController extends AsyncNotifier<TablePrefs> {
  late ViewStateStore _store;

  @override
  Future<TablePrefs> build() async {
    _store = await ref.watch(viewStateStoreProvider.future);
    final sort = await _store.readField(tasksViewStateScreen, _sortField);
    final widths = await _store.readField(tasksViewStateScreen, _widthsField);
    return TablePrefs(
      sort: TableSort.decode(sort),
      widths: decodeWidths(widths),
    );
  }

  TablePrefs get _current => state.requireValue;

  /// A click on [column]'s header.
  void clickHeader(TableColumn column) {
    if (!state.hasValue) return;
    final next = _current.sort.after(column);
    state = AsyncData(_current.copyWith(sort: next));
    _store.writeField(
      tasksViewStateScreen,
      _sortField,
      next.isNone ? null : next.encode(),
    );
  }

  void setWidth(TableColumn column, double width) {
    if (!state.hasValue) return;
    final clamped = width.clamp(column.minWidth, tableMaxColumnWidth);
    final next = {..._current.widths, column.id: clamped};
    state = AsyncData(_current.copyWith(widths: next));
    _store.writeField(tasksViewStateScreen, _widthsField, encodeWidths(next));
  }
}

final tablePrefsProvider =
    AsyncNotifierProvider<TablePrefsController, TablePrefs>(
  TablePrefsController.new,
);
