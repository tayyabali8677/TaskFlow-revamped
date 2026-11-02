/// What the routine screens show, derived from items and their daily values
/// (S-39). Streaks and completion are computed on each read and never stored.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// How far back values are read for a streak.
const int routineStreakLookBackDays = 400;

enum RoutineDayState {
  /// Nothing logged.
  empty,

  /// Something logged, below the target.
  partial,

  /// At or above the target.
  complete,
}

final class RoutineDayCell {
  const RoutineDayCell(this.date, this.state, this.value);

  final LocalDate date;
  final RoutineDayState state;
  final int value;
}

/// One item on one selected day.
final class RoutineItemModel {
  RoutineItemModel._({
    required this.item,
    required this.date,
    required this.today,
    required Map<LocalDate, int> values,
    required this.streak,
  }) : _values = values;

  factory RoutineItemModel.build({
    required RoutineItemRow item,
    required Map<LocalDate, int> values,
    required LocalDate date,
    required LocalDate today,
  }) {
    bool done(LocalDate d) => (values[d] ?? 0) >= item.target;
    // The run of complete days ending on [date]. An unfinished today does not
    // end a run that reached yesterday: the day is not over.
    var day = date;
    if (!done(day) && day == today) day = day.addDays(-1);
    var streak = 0;
    for (var i = 0; i < routineStreakLookBackDays && done(day); i++) {
      streak++;
      day = day.addDays(-1);
    }
    return RoutineItemModel._(
      item: item,
      date: date,
      today: today,
      values: values,
      streak: streak,
    );
  }

  final RoutineItemRow item;

  /// The selected day.
  final LocalDate date;
  final LocalDate today;
  final Map<LocalDate, int> _values;
  final int streak;

  bool get isCounter => item.kind == 'counter';

  /// What is logged on the selected day.
  int get value => _values[date] ?? 0;

  int valueOn(LocalDate d) => _values[d] ?? 0;

  bool get complete => value >= item.target;
  bool get overTarget => value > item.target;

  /// Progress toward the target, 0..1.
  double get fraction =>
      item.target <= 0 ? 0 : (value / item.target).clamp(0, 1).toDouble();

  /// The last [days] days ending on the selected day, oldest first.
  List<RoutineDayCell> history(int days) => [
        for (var i = days - 1; i >= 0; i--) _cell(date.addDays(-i)),
      ];

  RoutineDayCell _cell(LocalDate d) {
    final v = valueOn(d);
    return RoutineDayCell(
      d,
      v >= item.target
          ? RoutineDayState.complete
          : v > 0
              ? RoutineDayState.partial
              : RoutineDayState.empty,
      v,
    );
  }
}

/// The routine of one selected day.
final class RoutineBoard {
  const RoutineBoard({
    required this.date,
    required this.items,
    required this.archived,
  });

  /// Reads items and values for [date] through [repo].
  static Future<RoutineBoard> load(
    RoutineRepository repo,
    LocalDate date,
    LocalDate today,
  ) async {
    final all = await repo.listItems(includeArchived: true);
    final logs = await repo.logsBetween(
      date.addDays(1 - routineStreakLookBackDays),
      date,
    );
    final byItem = <String, Map<LocalDate, int>>{};
    for (final l in logs) {
      (byItem[l.itemId] ??= {})[l.date] = l.value;
    }
    final items = <RoutineItemModel>[];
    final archived = <RoutineItemRow>[];
    for (final item in all) {
      if (item.archived) {
        archived.add(item);
      } else {
        items.add(
          RoutineItemModel.build(
            item: item,
            values: byItem[item.id] ?? const {},
            date: date,
            today: today,
          ),
        );
      }
    }
    return RoutineBoard(date: date, items: items, archived: archived);
  }

  final LocalDate date;
  final List<RoutineItemModel> items;
  final List<RoutineItemRow> archived;

  bool get isEmpty => items.isEmpty && archived.isEmpty;

  int get completeCount => items.where((i) => i.complete).length;

  /// Share of items complete, 0..1; 0 when there are no items.
  double get completion => items.isEmpty ? 0 : completeCount / items.length;
}
