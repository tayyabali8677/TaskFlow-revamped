/// The weekly wellbeing report (S-45): a week's mood, sleep, water, steps and
/// gratitude, each against the week before, with the burnout indicator.
///
/// Computed from the logs on each read, nothing stored. A week, or a part of
/// it, with no logs says what is missing instead of showing a zero: a zero
/// would read as a bad week when it is only an unlogged one.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../calendar/calendar_labels.dart' show dateTimeOf;
import '../tasks/form/form_labels.dart';
import 'burnout_card.dart';
import 'wellbeing_model.dart';
import 'wellbeing_providers.dart';
import 'wellness_labels.dart';
import 'wellness_widgets.dart';

const double _maxWidth = 1200;

/// Columns of the report grid for a content width.
int reportColumns(double width) => width >= 1000 ? 2 : 1;

class WellbeingReportScreen extends ConsumerWidget {
  const WellbeingReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(todayProvider);
    final thisWeek = WellbeingWeek.of(today);
    final week = WellbeingWeek.of(ref.watch(reportDayProvider) ?? today);
    final report = ref.watch(wellbeingReportProvider(week));
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: ListView(
          key: const ValueKey('wellbeing-report'),
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, TfSpacing.s8),
          children: [
            TfPageHeader(
              title: l10n.wbrTitle,
              backLabel: l10n.wellTitle,
              onBack: () => goBackOr(context, const WellnessRoute()),
            ),
            const SizedBox(height: TfSpacing.s4),
            _WeekNavigator(
              week: week,
              thisWeek: thisWeek,
              today: today,
              onChanged: (day) => ref
                  .read(reportDayProvider.notifier)
                  .goTo(WellbeingWeek.of(day) == thisWeek ? null : day),
            ),
            const SizedBox(height: TfSpacing.s5),
            report.when(
              skipLoadingOnReload: true,
              loading: () => TfSkeletonList(
                semanticLabel: l10n.commonLoading,
                rows: 4,
                twoLines: true,
              ),
              error: (e, _) => TfErrorState.component(
                title: l10n.wbrLoadErrorTitle,
                message: l10n.wbrLoadError,
                retryLabel: l10n.wellRetry,
                onRetry: () => ref.invalidate(wellbeingReportProvider(week)),
              ),
              data: (data) => _Body(report: data),
            ),
          ],
        ),
      ),
    );
  }
}

/// Previous and next week, a date field that picks any day (its week opens),
/// and a way back to this week.
class _WeekNavigator extends StatelessWidget {
  const _WeekNavigator({
    required this.week,
    required this.thisWeek,
    required this.today,
    required this.onChanged,
  });

  final WellbeingWeek week;
  final WellbeingWeek thisWeek;
  final LocalDate today;
  final ValueChanged<LocalDate> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // A week of this year leaves the year out, so the whole range fits the
    // field on a phone; any other week names its year.
    final thisYear =
        week.monday.year == today.year && week.sunday.year == today.year;
    final label = thisYear
        ? l10n.wbrWeekLabelThisYear(
            dateTimeOf(week.monday),
            dateTimeOf(week.sunday),
          )
        : l10n.wbrWeekLabel(dateTimeOf(week.monday), dateTimeOf(week.sunday));
    // The arrows stay beside the date field at any width: the field gives way
    // (up to 280) instead of pushing the next arrow onto a second line.
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: TfSpacing.s2,
      runSpacing: TfSpacing.s2,
      children: [
        // The row takes the width it is offered (up to the field's 280 and
        // the two arrows), so on a phone the field is as wide as it can be
        // and the whole week, year included, stays readable.
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280 + 2 * 48),
          child: Row(
            children: [
              TfIconButton(
                icon: TfIcons.previous,
                semanticLabel: l10n.wbrPrevWeek,
                onPressed: () => onChanged(week.previous.monday),
              ),
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 280),
                  child: TfDateField(
                    value: toTfDate(week.monday),
                    displayText: label,
                    semanticLabel: l10n.wbrWeekField,
                    labels: datePickerLabels(context),
                    today: tfToday(today),
                    maxDate: toTfDate(today),
                    reserveErrorSpace: false,
                    onChanged: (d) {
                      final next = fromTfDate(d);
                      if (next != null) onChanged(next);
                    },
                  ),
                ),
              ),
              TfIconButton(
                icon: TfIcons.next,
                semanticLabel: l10n.wbrNextWeek,
                onPressed: week.next.monday > today
                    ? null
                    : () => onChanged(week.next.monday),
              ),
            ],
          ),
        ),
        if (week != thisWeek)
          TfButton.tertiary(
            label: l10n.wbrThisWeek,
            onPressed: () => onChanged(today),
          ),
      ],
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.report});

  final WellbeingReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final cur = report.current;
    if (cur.isEmpty) {
      return Column(
        key: const ValueKey('report-empty'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfEmptyState.firstUse(
            title: l10n.wbrEmptyTitle,
            message: l10n.wbrEmptyBody,
            actionLabel: l10n.wbrEmptyAction,
            onAction: () => const WellnessRoute().go(context),
          ),
          const SizedBox(height: TfSpacing.s5),
          Semantics(
            header: true,
            child: Text(
              l10n.wbrMissingTitle,
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: TfSpacing.s2),
          for (final part in report.missing)
            Padding(
              padding: const EdgeInsets.only(top: TfSpacing.s1),
              child: Text(
                _missingText(l10n, part),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ),
          const SizedBox(height: TfSpacing.s5),
          const BurnoutCard(),
        ],
      );
    }
    final cards = <Widget>[
      _MoodSection(report: report),
      _SleepSection(report: report),
      _CountsSection(report: report),
      _GratitudeSection(report: report),
      const BurnoutCard(),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final cols = reportColumns(box.maxWidth);
        const gap = TfSpacing.s5;
        final w = (box.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (final card in cards) SizedBox(width: w, child: card)],
        );
      },
    );
  }
}

String _missingText(AppLocalizations l10n, WellbeingPart part) =>
    switch (part) {
      WellbeingPart.mood => l10n.wbrMissingMood,
      WellbeingPart.sleep => l10n.wbrMissingSleep,
      WellbeingPart.water => l10n.wbrMissingWater,
      WellbeingPart.steps => l10n.wbrMissingSteps,
      WellbeingPart.gratitude => l10n.wbrMissingGratitude,
    };

/// A figure with its comparison to last week. [format] writes a value;
/// [tolerance] is the change below which two weeks read as the same.
class _Figure extends StatelessWidget {
  const _Figure({
    required this.label,
    required this.comparison,
    required this.format,
    required this.tolerance,
    this.deltaFormat,
    this.missing,
  });

  final String label;
  final Comparison comparison;
  final String Function(double value) format;
  final double tolerance;

  /// Writes a change; [format] when null.
  final String Function(double value)? deltaFormat;

  /// Said instead of a figure when this week has none.
  final String? missing;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final current = comparison.current;
    if (current == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelLarge),
          Text(
            missing ?? l10n.wellNone,
            style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
          ),
        ],
      );
    }
    final delta = comparison.delta;
    final vs = comparison.previousMissing
        ? l10n.wbrNoPrevious
        : delta == null || delta.abs() < tolerance
            ? l10n.wbrSame
            : delta > 0
                ? l10n.wbrUp((deltaFormat ?? format)(delta))
                : l10n.wbrDown((deltaFormat ?? format)(-delta));
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: l10n.wbrFigureLabel(label, format(current), vs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(format(current), style: theme.textTheme.titleMedium),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
          Text(
            vs,
            style: theme.textTheme.bodySmall?.copyWith(color: c.textMuted),
          ),
        ],
      ),
    );
  }
}

Widget _figures(List<Widget> children) => Wrap(
      spacing: TfSpacing.s6,
      runSpacing: TfSpacing.s4,
      children: children,
    );

class _MoodSection extends StatelessWidget {
  const _MoodSection({required this.report});

  final WellbeingReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cur = report.current;
    final week = report.week;
    return WellnessCard(
      title: l10n.wellCardMood,
      action: TfButton.tertiary(
        label: l10n.moodOpen,
        onPressed: () => const MoodRoute().go(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (cur.moodDays > 0) ...[
            TrendLineChart(
              values: cur.moodSeries,
              min: 1,
              max: 5,
              minLabel: '1',
              maxLabel: '5',
              startLabel: l10n.wellChartDate(dateTimeOf(week.monday)),
              endLabel: l10n.wellChartDate(dateTimeOf(week.sunday)),
              semanticLabel: l10n.moodChartLabel(
                7,
                cur.moodAverage!.toStringAsFixed(1),
                cur.moodDays,
              ),
            ),
            const SizedBox(height: TfSpacing.s4),
          ],
          _figures([
            _Figure(
              label: l10n.wbrMoodAverage,
              comparison: report.mood,
              format: (v) => l10n.moodAverageValue(v.toStringAsFixed(1)),
              deltaFormat: (v) => v.toStringAsFixed(1),
              tolerance: 0.05,
              missing: l10n.wbrMissingMood,
            ),
            if (cur.moodDays > 0)
              StatText(
                value: l10n.wbrDaysLogged(cur.moodDays),
                label: l10n.wbrDaysLoggedLabel,
              ),
          ]),
        ],
      ),
    );
  }
}

class _SleepSection extends StatelessWidget {
  const _SleepSection({required this.report});

  final WellbeingReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final cur = report.current;
    final week = report.week;
    final spread = cur.sleepConsistencyMinutes;
    return WellnessCard(
      title: l10n.wellCardSleep,
      action: TfButton.tertiary(
        label: l10n.sleepOpen,
        onPressed: () => const SleepRoute().go(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (cur.sleepNights > 0) ...[
            DayBarsChart(
              values: cur.sleepSeries,
              max: cur.sleepSeries.whereType<double>().fold<double>(
                    480,
                    (a, b) => a > b ? a : b,
                  ),
              color: metricColour(c, WellnessMetric.sleep),
              startLabel: l10n.wellChartDate(dateTimeOf(week.monday)),
              endLabel: l10n.wellChartDate(dateTimeOf(week.sunday)),
              semanticLabel: l10n.sleepChartLabel(
                7,
                durationText(l10n, cur.sleepAverageMinutes!.round()),
                cur.sleepNights,
              ),
            ),
            const SizedBox(height: TfSpacing.s4),
          ],
          _figures([
            _Figure(
              label: l10n.wbrSleepAverage,
              comparison: report.sleep,
              format: (v) => durationText(l10n, v.round()),
              tolerance: 0.5,
              missing: l10n.wbrMissingSleep,
            ),
            if (cur.sleepNights > 0) ...[
              StatText(
                value: durationText(l10n, cur.sleepTotalMinutes!),
                label: l10n.wbrSleepTotal,
              ),
              StatText(
                value: spread == null
                    ? l10n.sleepConsistencyNeedsTwo
                    : durationText(l10n, spread.round()),
                label: l10n.sleepStatConsistency,
              ),
            ],
          ]),
        ],
      ),
    );
  }
}

class _CountsSection extends StatelessWidget {
  const _CountsSection({required this.report});

  final WellbeingReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return WellnessCard(
      title: l10n.wbrCountsTitle,
      action: TfButton.tertiary(
        label: l10n.hydrOpen,
        onPressed: () => const WaterStepsRoute().go(context),
      ),
      child: _figures([
        _Figure(
          label: l10n.wbrWaterAverage,
          comparison: report.water,
          format: (v) => l10n.wbrGlasses(v.toStringAsFixed(1)),
          tolerance: 0.05,
          missing: l10n.wbrMissingWater,
        ),
        _Figure(
          label: l10n.wbrStepsAverage,
          comparison: report.steps,
          format: (v) => groupedNumber(context, v.round()),
          tolerance: 0.5,
          missing: l10n.wbrMissingSteps,
        ),
      ]),
    );
  }
}

class _GratitudeSection extends StatelessWidget {
  const _GratitudeSection({required this.report});

  final WellbeingReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final cur = report.current;
    final prev = report.previous;
    return WellnessCard(
      title: l10n.wellCardGratitude,
      action: TfButton.tertiary(
        label: l10n.gratOpen,
        onPressed: () => const GratitudeRoute().go(context),
      ),
      child: cur.gratitudeLines == 0
          ? Text(
              l10n.wbrMissingGratitude,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: TfColorSet.of(context).textSecondary,
              ),
            )
          : _figures([
              StatText(
                value: l10n.wbrLines(cur.gratitudeLines),
                label: l10n.wbrGratitudeLines,
              ),
              StatText(
                value: l10n.wbrDaysLogged(cur.gratitudeDays),
                label: l10n.wbrDaysLoggedLabel,
              ),
              if (prev.gratitudeLines > 0)
                StatText(
                  value: l10n.wbrLines(prev.gratitudeLines),
                  label: l10n.wbrLastWeek,
                ),
            ]),
    );
  }
}
