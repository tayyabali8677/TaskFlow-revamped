/// The wellness hub (S-40): today's mood, last night's sleep, water, steps and
/// gratitude on one page, each loggable without leaving it, each with its own
/// 7-day trend.
///
/// Every card reads its own provider, so a failure in one card is that card's
/// error with its own retry and the others keep working (SI S-40 "per-card
/// isolation"). On a phone the cards stack with today's logging first; wider
/// windows lay them out in two or three columns.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import 'burnout_card.dart';
import 'gratitude_lines.dart';
import 'goals_sheet.dart';
import 'mood_entry.dart';
import 'sleep_entry.dart';
import 'water_steps_widgets.dart';
import 'wellness_actions.dart';
import 'wellness_labels.dart' show WellnessMetric;
import 'wellness_model.dart';
import 'wellness_providers.dart';
import 'wellness_trends.dart';
import 'wellness_widgets.dart';

const double _maxWidth = 1400;

/// Columns of the card grid for a content width.
int hubColumns(double width) => width >= 1100
    ? 3
    : width >= 720
        ? 2
        : 1;

class WellnessHubScreen extends ConsumerStatefulWidget {
  const WellnessHubScreen({super.key});

  @override
  ConsumerState<WellnessHubScreen> createState() => _WellnessHubScreenState();
}

class _WellnessHubScreenState extends ConsumerState<WellnessHubScreen> {
  late final WellnessActions _actions = WellnessActions(context, ref);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    ref.listen(wellnessDaysWindowProvider, (_, next) {
      if (next.hasValue) ref.read(pendingCountsProvider.notifier).settle();
    });

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: ListView(
          key: const ValueKey('wellness-hub'),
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
                    l10n.wellTitle,
                    style: theme.textTheme.headlineLarge,
                  ),
                ),
                Wrap(
                  spacing: TfSpacing.s3,
                  runSpacing: TfSpacing.s3,
                  children: [
                    TfButton.tertiary(
                      label: l10n.wellHabitsLink,
                      onPressed: () => const HabitsRoute().go(context),
                    ),
                    TfButton.secondary(
                      label: l10n.wbrOpen,
                      onPressed: () => const WellbeingReportRoute().go(context),
                    ),
                    TfButton.secondary(
                      label: l10n.wellGoalsButton,
                      onPressed: () => openGoalsSheet(context),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: TfSpacing.s5),
            LayoutBuilder(
              builder: (context, box) {
                final cols = hubColumns(box.maxWidth);
                const gap = TfSpacing.s5;
                final w = (box.maxWidth - gap * (cols - 1)) / cols;
                final cards = <Widget>[
                  MoodCard(today: today, actions: _actions),
                  SleepCard(today: today),
                  WaterCard(today: today, actions: _actions),
                  StepsCard(today: today, actions: _actions),
                  GratitudeCard(today: today),
                  const BurnoutCard(),
                ];
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final card in cards) SizedBox(width: w, child: card),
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

// ── cards ───────────────────────────────────────────────────────────────

T? _onDay<T>(Iterable<T> rows, LocalDate Function(T) dateOf, LocalDate day) {
  for (final r in rows) {
    if (dateOf(r) == day) return r;
  }
  return null;
}

class MoodCard extends ConsumerWidget {
  const MoodCard({super.key, required this.today, required this.actions});

  final LocalDate today;
  final WellnessActions actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final window = ref.watch(moodWindowProvider);
    return WellnessCard(
      title: l10n.wellCardMood,
      action: TfButton.tertiary(
        label: l10n.moodOpen,
        onPressed: () => const MoodRoute().go(context),
      ),
      child: CardBody<List<MoodLogRow>>(
        value: window,
        name: l10n.wellCardMood,
        onRetry: () => ref.invalidate(moodWindowProvider),
        data: (rows) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MoodEntry(
              key: ValueKey('hub-mood-$today'),
              date: today,
              row: _onDay(rows, (r) => r.date, today),
            ),
            const SizedBox(height: TfSpacing.s5),
            Text(
              l10n.wellTrendTitle(hubTrendDays),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: TfSpacing.s3),
            MoodTrend(rows: rows, today: today, days: hubTrendDays),
          ],
        ),
      ),
    );
  }
}

class SleepCard extends ConsumerWidget {
  const SleepCard({super.key, required this.today});

  final LocalDate today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final window = ref.watch(sleepWindowProvider);
    final goal = ref.watch(goalsOrDefaultProvider).sleepMinutes;
    return WellnessCard(
      title: l10n.wellCardSleep,
      action: TfButton.tertiary(
        label: l10n.sleepOpen,
        onPressed: () => const SleepRoute().go(context),
      ),
      child: CardBody<List<SleepLogRow>>(
        value: window,
        name: l10n.wellCardSleep,
        onRetry: () => ref.invalidate(sleepWindowProvider),
        data: (rows) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SleepEntry(
              key: ValueKey('hub-sleep-$today'),
              date: today,
              row: _onDay(rows, (r) => r.date, today),
            ),
            const SizedBox(height: TfSpacing.s5),
            Text(
              l10n.wellTrendTitle(hubTrendDays),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: TfSpacing.s3),
            SleepTrend(
              rows: rows,
              today: today,
              days: hubTrendDays,
              goalMinutes: goal,
            ),
          ],
        ),
      ),
    );
  }
}

class WaterCard extends ConsumerWidget {
  const WaterCard({super.key, required this.today, required this.actions});

  final LocalDate today;
  final WellnessActions actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final window = ref.watch(wellnessDaysWindowProvider);
    final goal = ref.watch(goalsOrDefaultProvider).waterGlasses;
    return WellnessCard(
      title: l10n.wellCardWater,
      action: TfButton.tertiary(
        label: l10n.hydrOpenWater,
        onPressed: () => const WaterStepsRoute().go(context),
      ),
      child: CardBody<List<WellnessDayRow>>(
        value: window,
        name: l10n.wellCardWater,
        onRetry: () => ref.invalidate(wellnessDaysWindowProvider),
        data: (rows) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WaterControl(
              date: today,
              row: _onDay(rows, (r) => r.date, today),
              goal: goal,
              actions: actions,
            ),
            const SizedBox(height: TfSpacing.s5),
            Text(
              l10n.wellTrendTitle(hubTrendDays),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: TfSpacing.s3),
            CountTrend(
              byDay: waterByDay(rows),
              today: today,
              days: hubTrendDays,
              goal: goal,
              metric: WellnessMetric.water,
            ),
          ],
        ),
      ),
    );
  }
}

class StepsCard extends ConsumerWidget {
  const StepsCard({super.key, required this.today, required this.actions});

  final LocalDate today;
  final WellnessActions actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final window = ref.watch(wellnessDaysWindowProvider);
    final goal = ref.watch(goalsOrDefaultProvider).steps;
    return WellnessCard(
      title: l10n.wellCardSteps,
      action: TfButton.tertiary(
        label: l10n.hydrOpenSteps,
        onPressed: () => const WaterStepsRoute().go(context),
      ),
      child: CardBody<List<WellnessDayRow>>(
        value: window,
        name: l10n.wellCardSteps,
        onRetry: () => ref.invalidate(wellnessDaysWindowProvider),
        data: (rows) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StepsControl(
              date: today,
              row: _onDay(rows, (r) => r.date, today),
              goal: goal,
              actions: actions,
            ),
            const SizedBox(height: TfSpacing.s5),
            Text(
              l10n.wellTrendTitle(hubTrendDays),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: TfSpacing.s3),
            CountTrend(
              byDay: stepsByDay(rows),
              today: today,
              days: hubTrendDays,
              goal: goal,
              metric: WellnessMetric.steps,
            ),
          ],
        ),
      ),
    );
  }
}

class GratitudeCard extends ConsumerWidget {
  const GratitudeCard({super.key, required this.today});

  final LocalDate today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final window = ref.watch(gratitudeWindowProvider);
    return WellnessCard(
      title: l10n.wellCardGratitude,
      action: TfButton.tertiary(
        label: l10n.gratOpen,
        onPressed: () => const GratitudeRoute().go(context),
      ),
      child: CardBody<List<GratitudeEntryRow>>(
        value: window,
        name: l10n.wellCardGratitude,
        onRetry: () => ref.invalidate(gratitudeWindowProvider),
        data: (rows) {
          final todays = [
            for (final r in rows)
              if (r.date == today) r,
          ];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                key: const ValueKey('gratitude-status'),
                todays.isEmpty
                    ? l10n.wellGratEmpty
                    : l10n.wellGratCount(todays.length, gratitudeSlots),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: c.textSecondary,
                ),
              ),
              for (final r in todays)
                Padding(
                  padding: const EdgeInsets.only(top: TfSpacing.s2),
                  child: Text(
                    r.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              const SizedBox(height: TfSpacing.s3),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TfButton.primary(
                  label:
                      todays.isEmpty ? l10n.wellGratWrite : l10n.wellGratEdit,
                  onPressed: () => openGratitudeSheet(context, today),
                ),
              ),
              const SizedBox(height: TfSpacing.s5),
              Text(
                l10n.wellTrendTitle(hubTrendDays),
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: TfSpacing.s3),
              GratitudeTrend(rows: rows, today: today, days: hubTrendDays),
            ],
          );
        },
      ),
    );
  }
}
