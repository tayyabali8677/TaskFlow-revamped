/// The facts behind the personal records and the yearly wrapped (S-76): what
/// was done and when, read from the stored rows. Nothing is stored; every
/// figure is derived from these by tf_domain's `personalRecords` and
/// `yearlyWrapped`.
library;

import 'package:tf_domain/tf_domain.dart';

import '../database.dart';

/// Completed tasks, finished focus work and habit ticks, as plain facts.
final class ProgressHistory {
  const ProgressHistory({
    required this.tasks,
    required this.focus,
    required this.habits,
  });

  final List<TaskDoneFact> tasks;
  final List<FocusDoneFact> focus;
  final List<HabitDoneFact> habits;

  bool get isEmpty => tasks.isEmpty && focus.isEmpty && habits.isEmpty;

  /// The years with any fact, newest first.
  List<int> get years {
    final out = <int>{
      for (final t in tasks) t.date.year,
      for (final f in focus) f.date.year,
      for (final h in habits) h.date.year,
    };
    return out.toList()..sort((a, b) => b.compareTo(a));
  }
}

final class ProgressHistoryReader {
  ProgressHistoryReader(this._db);

  final TaskFlowDatabase _db;

  Future<ProgressHistory> read() async {
    final tasks = await _db.customSelect(
      'SELECT completed_at FROM tasks WHERE deleted_at IS NULL '
      "AND status = 'completed' AND completed_at IS NOT NULL",
      readsFrom: {_db.tasks},
    ).get();
    final focus = await _db.customSelect(
      'SELECT local_date, actual_seconds FROM focus_sessions '
      "WHERE deleted_at IS NULL AND kind = 'work' AND completed = 1",
      readsFrom: {_db.focusSessions},
    ).get();
    final habits = await _db.customSelect(
      'SELECT habit_id, date FROM habit_completions WHERE deleted_at IS NULL',
      readsFrom: {_db.habitCompletions},
    ).get();
    return ProgressHistory(
      tasks: [
        for (final r in tasks)
          () {
            final at = DateTime.fromMillisecondsSinceEpoch(
                r.read<int>('completed_at'));
            return TaskDoneFact(
              date: LocalDate(at.year, at.month, at.day),
              hour: at.hour,
            );
          }(),
      ],
      focus: [
        for (final r in focus)
          if (LocalDate.tryParse(r.read<String>('local_date')) case final day?)
            FocusDoneFact(
              date: day,
              minutes: (r.read<int>('actual_seconds') / 60).round(),
            ),
      ],
      habits: [
        for (final r in habits)
          if (LocalDate.tryParse(r.read<String>('date')) case final day?)
            HabitDoneFact(habitId: r.read<String>('habit_id'), date: day),
      ],
    );
  }
}
