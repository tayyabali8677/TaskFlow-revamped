/// Live data of the schedule (S-20): the rules from `recurrenceSeriesProvider`
/// folded into days. A completed, skipped or moved occurrence changes the
/// rule's overrides, the stream emits again and the day list follows.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/providers.dart';
import '../recurrence/occurrence_providers.dart';
import 'schedule_model.dart';

/// What the schedule shows, and whether any repeating task exists at all (so
/// "no repeating tasks" and "nothing in the next 30 days" read differently).
final class ScheduleData {
  const ScheduleData({required this.days, required this.ruleCount});

  final List<ScheduleDay> days;
  final int ruleCount;

  bool get hasRules => ruleCount > 0;
  int get occurrenceCount => days.fold(0, (n, d) => n + d.items.length);
}

final scheduleProvider = Provider.autoDispose<AsyncValue<ScheduleData>>((ref) {
  final series = ref.watch(recurrenceSeriesProvider);
  final LocalDate today = ref.watch(todayProvider);
  return series.whenData(
    (s) => ScheduleData(
      days: scheduleFor(series: s, today: today),
      ruleCount: s.length,
    ),
  );
});
