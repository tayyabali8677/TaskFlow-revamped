/// Water and steps (S-44): today's water against its goal and today's steps
/// against theirs, each with a ring, the way to change it, and 7-day bars.
///
/// Past days can be edited with the date navigator. Steps are typed: there is
/// no health platform behind them (SI S-44 note). With nothing logged the rings
/// are empty and the goal is shown, so the zero state says what to aim for.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import 'day_navigator.dart';
import 'goals_sheet.dart';
import 'water_steps_widgets.dart';
import 'wellbeing_providers.dart';
import 'wellness_actions.dart';
import 'wellness_labels.dart';
import 'wellness_model.dart';
import 'wellness_providers.dart';
import 'wellness_trends.dart';
import 'wellness_widgets.dart';

const double _maxWidth = 1100;

class WaterStepsScreen extends ConsumerStatefulWidget {
  const WaterStepsScreen({super.key});

  @override
  ConsumerState<WaterStepsScreen> createState() => _WaterStepsScreenState();
}

class _WaterStepsScreenState extends ConsumerState<WaterStepsScreen> {
  late final WellnessActions _actions = WellnessActions(context, ref);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final date = ref.watch(waterStepsDateProvider) ?? today;
    final day = ref.watch(wellnessOnDayProvider(date));
    final window = ref.watch(wellnessDaysWindowProvider);
    final goals = ref.watch(goalsOrDefaultProvider);
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    ref.listen(wellnessOnDayProvider(date), (_, next) {
      if (next.hasValue) ref.read(pendingCountsProvider.notifier).settle();
    });

    Widget card({
      required String title,
      required Widget control,
      required Widget Function(List<WellnessDayRow> rows) trend,
    }) =>
        WellnessCard(
          title: title,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CardBody<WellnessDayRow?>(
                value: day,
                name: title,
                onRetry: () => ref.invalidate(wellnessOnDayProvider(date)),
                data: (row) => control,
              ),
              const SizedBox(height: TfSpacing.s5),
              Text(
                l10n.wellTrendTitle(hubTrendDays),
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: TfSpacing.s3),
              CardBody<List<WellnessDayRow>>(
                value: window,
                name: title,
                onRetry: () => ref.invalidate(wellnessDaysWindowProvider),
                data: trend,
              ),
            ],
          ),
        );

    final row = day.value;
    final cards = [
      card(
        title: l10n.wellCardWater,
        control: WaterControl(
          date: date,
          row: row,
          goal: goals.waterGlasses,
          actions: _actions,
        ),
        trend: (rows) => CountTrend(
          byDay: waterByDay(rows),
          today: today,
          days: hubTrendDays,
          goal: goals.waterGlasses,
          metric: WellnessMetric.water,
        ),
      ),
      card(
        title: l10n.wellCardSteps,
        control: StepsControl(
          key: ValueKey('steps-$date'),
          date: date,
          row: row,
          goal: goals.steps,
          actions: _actions,
        ),
        trend: (rows) => CountTrend(
          byDay: stepsByDay(rows),
          today: today,
          days: hubTrendDays,
          goal: goals.steps,
          metric: WellnessMetric.steps,
        ),
      ),
    ];

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: ListView(
          key: const ValueKey('water-steps'),
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, TfSpacing.s8),
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TfSpacing.s4,
              runSpacing: TfSpacing.s3,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.hydrTitle,
                    style: theme.textTheme.headlineLarge,
                  ),
                ),
                Wrap(
                  spacing: TfSpacing.s3,
                  runSpacing: TfSpacing.s3,
                  children: [
                    TfButton.tertiary(
                      label: l10n.wellTitle,
                      onPressed: () => goBackOr(context, const WellnessRoute()),
                    ),
                    TfButton.secondary(
                      label: l10n.hydrGoals,
                      onPressed: () => openGoalsSheet(context),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: TfSpacing.s4),
            DayNavigator(
              date: date,
              today: today,
              fieldLabel: l10n.hydrDateField,
              onChanged: (d) => ref
                  .read(waterStepsDateProvider.notifier)
                  .goTo(d == today ? null : d),
            ),
            const SizedBox(height: TfSpacing.s5),
            LayoutBuilder(
              builder: (context, box) {
                final wide = box.maxWidth >= 720;
                if (!wide) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      cards[0],
                      const SizedBox(height: TfSpacing.s5),
                      cards[1],
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: cards[0]),
                    const SizedBox(width: TfSpacing.s5),
                    Expanded(child: cards[1]),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
