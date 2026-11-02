/// State and live data of the daily plan (S-06).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/providers.dart';
import '../../di/time_providers.dart';

/// The day being planned. Lives in a provider so leaving the screen and
/// coming back finds the same day.
class PlanDateNotifier extends Notifier<LocalDate> {
  @override
  LocalDate build() => ref.read(todayProvider);

  void goTo(LocalDate date) => state = date;
}

final planDateProvider =
    NotifierProvider<PlanDateNotifier, LocalDate>(PlanDateNotifier.new);

/// Open tasks due on [date] or flagged for it that have no start time yet:
/// the plan's candidates, live.
final unscheduledProvider =
    StreamProvider.autoDispose.family<List<TaskRow>, LocalDate>(
  (ref, date) =>
      ref.watch(schedulingRepositoryProvider).watchUnscheduledFor(date),
);
