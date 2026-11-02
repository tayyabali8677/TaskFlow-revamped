/// Live data of the Gratitude, Water and steps and Weekly report screens, and
/// of the burnout card (S-43 to S-45).
///
/// The report and the burnout indicator are computed from the logs each time
/// any of them changes; nothing is stored.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/life_providers.dart';
import '../../di/providers.dart';
import '../../di/time_providers.dart';
import 'wellbeing_model.dart';
import 'wellness_providers.dart';

/// Emits whenever any of [sources] does (and carries their errors).
///
/// Lets one provider recompute from several tables: the tables' own streams
/// say when something changed, the provider then reads what it needs.
Stream<void> anyChange(List<Stream<Object?>> sources) {
  final subscriptions = <StreamSubscription<Object?>>[];
  // The controller lives as long as the provider's subscription; cancelling
  // the subscription cancels every source (below).
  // ignore: close_sinks
  late final StreamController<void> controller;
  controller = StreamController<void>(
    onListen: () {
      for (final s in sources) {
        subscriptions.add(
          s.listen((_) => controller.add(null), onError: controller.addError),
        );
      }
    },
    onCancel: () async {
      for (final s in subscriptions) {
        await s.cancel();
      }
    },
  );
  return controller.stream;
}

// ── the day or week a screen shows ──────────────────────────────────────

final gratitudeDateProvider =
    NotifierProvider<WellnessDateNotifier, LocalDate?>(
        WellnessDateNotifier.new);

final waterStepsDateProvider =
    NotifierProvider<WellnessDateNotifier, LocalDate?>(
        WellnessDateNotifier.new);

/// A day inside the week the report shows; null means this week.
final reportDayProvider = NotifierProvider<WellnessDateNotifier, LocalDate?>(
    WellnessDateNotifier.new);

// ── report ──────────────────────────────────────────────────────────────

/// The report of [week], live: this week's logs against the week before.
final wellbeingReportProvider = StreamProvider.autoDispose
    .family<WellbeingReport, WellbeingWeek>((ref, week) {
  final mood = ref.watch(moodRepositoryProvider);
  final sleep = ref.watch(sleepRepositoryProvider);
  final days = ref.watch(wellnessDayRepositoryProvider);
  final gratitude = ref.watch(gratitudeRepositoryProvider);
  final from = week.previous.monday;
  final to = week.sunday;
  return anyChange([
    mood.watchBetween(from, to),
    sleep.watchBetween(from, to),
    days.watchBetween(from, to),
    gratitude.watchBetween(from, to),
  ]).asyncMap(
    (_) async => WellbeingReport.build(
      week,
      moods: await mood.between(from, to),
      sleeps: await sleep.between(from, to),
      days: await days.between(from, to),
      gratitude: await gratitude.between(from, to),
    ),
  );
});

// ── burnout ─────────────────────────────────────────────────────────────

/// The burnout indicator as of today, live. Reads overdue tasks, the last 7
/// days of mood and sleep, and the last 14 days of focus sessions.
final burnoutProvider = StreamProvider.autoDispose<BurnoutIndicator>((ref) {
  final today = ref.watch(todayProvider);
  final tasks = ref.watch(taskRepositoryProvider);
  final mood = ref.watch(moodRepositoryProvider);
  final sleep = ref.watch(sleepRepositoryProvider);
  final focus = ref.watch(focusSessionRepositoryProvider);
  final week = today.addDays(-6);
  final fortnight = today.addDays(-13);
  return anyChange([
    tasks.watchDueOrOverdue(today),
    mood.watchBetween(week, today),
    sleep.watchBetween(week, today),
    focus.watchRange(fortnight, today),
  ]).asyncMap((_) async {
    final due = await tasks.listDueOrOverdue(today);
    final overdue = [
      for (final t in due)
        if (t.dueDate != null && t.dueDate! < today) t,
    ].length;
    final totals = await focus.totalsByDay(fortnight, today);
    bool worked(FocusDayTotals t) => t.workSeconds > 0;
    return BurnoutIndicator.build(
      overdue: overdue,
      moods: await mood.between(week, today),
      sleeps: await sleep.between(week, today),
      focusDays: [
        for (final e in totals.entries)
          if (e.key >= week && worked(e.value)) e.key,
      ].length,
      focusTracked: totals.values.any(worked),
    );
  });
});

// ── gratitude: search and a random past line ────────────────────────────

/// Lines whose text contains the query, newest first. A blank query has none.
final gratitudeSearchProvider = FutureProvider.autoDispose
    .family<List<GratitudeEntryRow>, String>((ref, query) {
  // Re-run when any line changes.
  ref.watch(gratitudeWindowProvider);
  return ref.watch(gratitudeRepositoryProvider).search(query);
});

/// The source of randomness for "a random past entry". Overridden in tests.
final gratitudeRandomProvider = Provider<math.Random>((ref) => math.Random());
