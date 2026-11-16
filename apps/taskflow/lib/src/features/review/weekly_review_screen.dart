/// The weekly review (S-31): a structured end-of-week reflection and reset.
///
/// The summary (tasks, habits, focus, mood and sleep, goals) is computed from
/// the week's data on every read; the person writes a reflection and next
/// week's priorities, carries unfinished tasks forward, and completes the
/// review. Everything typed is saved as it is typed, so leaving at any time
/// loses nothing (see `DraftTextArea`). Desktop lays the summary out in two
/// columns with the reflection prominent below; Android stacks the sections
/// with the reflection at the end. The same sections drive the weekly ritual
/// (S-05); decision D-9 makes the two one flow persisted once.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_reporter.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../calendar/calendar_providers.dart' show weekStartProvider;
import '../tasks/task_pickers.dart' show pickDueDate;
import 'past_reviews_panel.dart';
import 'review_actions.dart';
import 'review_labels.dart';
import 'review_providers.dart';
import 'review_sections.dart';

/// Widest the review grows.
const double _maxWidth = 1100;

/// Width from which the summary sits in two columns.
const double _twoColumns = 860;

class WeeklyReviewScreen extends ConsumerStatefulWidget {
  const WeeklyReviewScreen({super.key, this.link});

  final WeeklyReviewRoute? link;

  @override
  ConsumerState<WeeklyReviewScreen> createState() => _WeeklyReviewScreenState();
}

class _WeeklyReviewScreenState extends ConsumerState<WeeklyReviewScreen> {
  late final ReviewActions _actions = ReviewActions(context, ref);
  LocalDate? _monday;
  bool _showPast = false;
  int _epoch = 0;

  /// The key (the Monday inside the week) of the week on screen; weeks
  /// start on the first day the person chose (P17-N3).
  LocalDate _currentMonday(LocalDate today) =>
      _monday ?? _keyOf(widget.link?.week ?? today);

  LocalDate _keyOf(LocalDate date) => WeekRange.containing(
        date,
        weekStart: ref.read(weekStartProvider),
      ).key;

  void _goTo(LocalDate monday) => setState(() => _monday = monday);

  void _report(Object e, StackTrace s) =>
      ref.read(errorReporterProvider).report(e, s, where: 'review.reflection');

  Future<void> _pickWeek(BuildContext anchor, LocalDate today) async {
    final picked = await pickDueDate(
      anchor,
      today: today,
      current: _currentMonday(today),
    );
    final date = picked?.date;
    if (date == null || !mounted) return;
    _goTo(_keyOf(date));
  }

  Future<void> _discard(LocalDate monday) async {
    if (await _actions.discard(monday) && mounted) {
      setState(() => _epoch++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final today = ref.watch(todayProvider);
    final monday = _currentMonday(today);
    final weekStart = ref.watch(weekStartProvider);
    final week = WeekRange.forKey(monday, weekStart: weekStart);
    final row = ref.watch(reviewRowProvider(monday));
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    final thisWeek = _keyOf(today);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: ListView(
          key: const ValueKey('weekly-review'),
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, TfSpacing.s8),
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TfSpacing.s4,
              runSpacing: TfSpacing.s3,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.reviewTitle,
                        style: theme.textTheme.headlineLarge,
                      ),
                    ),
                    Text(
                      l10n.reviewSubtitle,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: TfSpacing.s3,
                  runSpacing: TfSpacing.s3,
                  children: [
                    TfButton.tertiary(
                      label: l10n.reviewOpenRituals,
                      onPressed: () => const RitualRoute().go(context),
                    ),
                    TfButton.tertiary(
                      label:
                          _showPast ? l10n.reviewPastHide : l10n.reviewPastShow,
                      onPressed: () => setState(() => _showPast = !_showPast),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: TfSpacing.s4),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TfSpacing.s2,
              runSpacing: TfSpacing.s2,
              children: [
                TfIconButton(
                  icon: TfIcons.previous,
                  semanticLabel: l10n.reviewPrevWeek,
                  onPressed: () => _goTo(week.previous.key),
                ),
                Builder(
                  builder: (anchor) => TfButton.secondary(
                    label: weekLabel(l10n, week),
                    onPressed: () => unawaited(_pickWeek(anchor, today)),
                  ),
                ),
                TfIconButton(
                  icon: TfIcons.next,
                  semanticLabel: l10n.reviewNextWeek,
                  onPressed: () => _goTo(week.next.key),
                ),
                if (monday != thisWeek)
                  TfButton.tertiary(
                    label: l10n.reviewThisWeek,
                    onPressed: () => _goTo(thisWeek),
                  ),
                _Status(row: row),
              ],
            ),
            if (_showPast) ...[
              const SizedBox(height: TfSpacing.s5),
              PastReviewsPanel(
                onOpen: (m) => setState(() {
                  _monday = m;
                  _showPast = false;
                }),
              ),
            ],
            const SizedBox(height: TfSpacing.s5),
            LayoutBuilder(
              builder: (context, box) {
                final glance = WeekGlanceSection(week: week);
                final habits = HabitsFocusSection(week: week);
                final wellness = WellnessSection(week: week);
                final goals = GoalsSection(week: week);
                final wins = WinsSection(week: week);
                final gaps = GapsSection(
                  week: week,
                  today: today,
                  actions: _actions,
                );
                const gap = SizedBox(height: TfSpacing.s5);
                if (box.maxWidth >= _twoColumns) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            glance,
                            gap,
                            habits,
                            gap,
                            wellness,
                            gap,
                            goals
                          ],
                        ),
                      ),
                      const SizedBox(width: TfSpacing.s5),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [wins, gap, gaps],
                        ),
                      ),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    glance,
                    gap,
                    habits,
                    gap,
                    wellness,
                    gap,
                    goals,
                    gap,
                    wins,
                    gap,
                    gaps,
                  ],
                );
              },
            ),
            const SizedBox(height: TfSpacing.s5),
            _Writing(
              week: week,
              row: row,
              actions: _actions,
              epoch: _epoch,
              onError: _report,
              onRetry: () => ref.invalidate(reviewRowProvider(monday)),
            ),
            const SizedBox(height: TfSpacing.s5),
            _Footer(
              monday: monday,
              row: row,
              actions: _actions,
              onDiscard: () => unawaited(_discard(monday)),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Draft" or "Completed on ..." for the week shown.
class _Status extends StatelessWidget {
  const _Status({required this.row});

  final AsyncValue<WeeklyReviewRow?> row;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final r = row.value;
    final text = r == null
        ? null
        : r.isComplete
            ? l10n.reviewStatusDone(completedOn(r))
            : l10n.reviewStatusDraft;
    if (text == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: TfSpacing.s3),
      child: Text(
        text,
        key: const ValueKey('review-status'),
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: c.textSecondary,
            ),
      ),
    );
  }
}

/// The reflection and the priorities: what the person writes. They wait for
/// the stored review to load so typing can never overwrite what is stored.
class _Writing extends StatelessWidget {
  const _Writing({
    required this.week,
    required this.row,
    required this.actions,
    required this.epoch,
    required this.onError,
    required this.onRetry,
  });

  final WeekRange week;
  final AsyncValue<WeeklyReviewRow?> row;
  final ReviewActions actions;
  final int epoch;
  final void Function(Object, StackTrace) onError;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (!row.hasValue) {
      return ReviewCard(
        title: l10n.reviewReflectionTitle,
        child: row.hasError
            ? TfErrorState.component(
                title: l10n.reviewRowError,
                message: l10n.reviewSectionErrorBody,
                retryLabel: l10n.reviewSectionRetry,
                onRetry: onRetry,
              )
            : TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 2),
      );
    }
    final r = row.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReflectionSection(
          week: week,
          stored: r?.reflection,
          actions: actions,
          epoch: epoch,
          onError: onError,
        ),
        const SizedBox(height: TfSpacing.s5),
        PrioritiesSection(
          week: week,
          stored: r?.nextPriorities ?? const [],
          actions: actions,
        ),
      ],
    );
  }
}

class _Footer extends StatefulWidget {
  const _Footer({
    required this.monday,
    required this.row,
    required this.actions,
    required this.onDiscard,
  });

  final LocalDate monday;
  final AsyncValue<WeeklyReviewRow?> row;
  final ReviewActions actions;
  final VoidCallback onDiscard;

  @override
  State<_Footer> createState() => _FooterState();
}

class _FooterState extends State<_Footer> {
  bool _busy = false;

  Future<void> _complete() async {
    setState(() => _busy = true);
    await widget.actions.complete(widget.monday);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final r = widget.row.value;
    final done = r?.isComplete ?? false;
    return Wrap(
      spacing: TfSpacing.s3,
      runSpacing: TfSpacing.s3,
      children: [
        if (!done)
          TfButton.primary(
            label: l10n.reviewComplete,
            disabledReason: widget.row.hasValue ? null : l10n.commonLoading,
            onPressed: _busy || !widget.row.hasValue
                ? null
                : () => unawaited(_complete()),
          ),
        if (r != null && !done)
          TfButton.tertiary(
            label: l10n.reviewDiscard,
            onPressed: widget.onDiscard,
          ),
      ],
    );
  }
}
