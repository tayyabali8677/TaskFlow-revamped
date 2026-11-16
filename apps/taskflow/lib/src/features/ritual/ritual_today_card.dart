/// The rituals' entry on Today: three quiet links, each saying where that
/// ritual stands (not started, a draft to resume, done).
///
/// It reads only the stored ritual rows, so Today does not import anything of
/// the ritual feature but this widget. While the rows load, or if they fail,
/// the links still work with their plain names: Today must not gain a second
/// error state because of an optional feature.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../calendar/calendar_providers.dart' show weekStartProvider;
import '../review/review_providers.dart';
import 'evening_flow.dart';
import 'morning_flow.dart';
import 'ritual_providers.dart';

class RitualTodayCard extends ConsumerWidget {
  const RitualTodayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final morning =
        ref.watch(ritualRowProvider((kind: morningKind, date: today))).value;
    final evening =
        ref.watch(ritualRowProvider((kind: eveningKind, date: today))).value;
    final review = ref
        .watch(reviewRowProvider(
          WeekRange.containing(today, weekStart: ref.watch(weekStartProvider))
              .key,
        ))
        .value;

    String label(String name, String resume, String done, RitualLogRow? r) =>
        r == null
            ? name
            : r.isComplete
                ? done
                : resume;

    return KeyedSubtree(
      key: const ValueKey('ritual-today'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.ritualTodayTitle,
              style: theme.textTheme.labelLarge,
            ),
          ),
          const SizedBox(height: TfSpacing.s2),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s2,
            children: [
              TfButton.tertiary(
                label: label(
                  l10n.ritualTodayMorning,
                  l10n.ritualTodayMorningResume,
                  l10n.ritualTodayMorningDone,
                  morning,
                ),
                onPressed: () =>
                    const RitualRoute(kind: RitualKind.morning).go(context),
              ),
              TfButton.tertiary(
                label: label(
                  l10n.ritualTodayEvening,
                  l10n.ritualTodayEveningResume,
                  l10n.ritualTodayEveningDone,
                  evening,
                ),
                onPressed: () =>
                    const RitualRoute(kind: RitualKind.evening).go(context),
              ),
              TfButton.tertiary(
                label: review == null
                    ? l10n.ritualTodayWeekly
                    : review.isComplete
                        ? l10n.ritualTodayWeeklyDone
                        : l10n.ritualTodayWeeklyResume,
                onPressed: () => const WeeklyReviewRoute().go(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
