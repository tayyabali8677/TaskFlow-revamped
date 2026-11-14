/// The content of the new dashboard widgets (P7-T29): Number, Progress,
/// Countdown, Note, Link and Focus today.
///
/// Each one watches only what it shows and draws its own loading and error
/// state, so one that fails (a provider that throws, a damaged setting) is a
/// small error card in its own place and every other widget carries on.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../di/providers.dart';
import '../../di/url_opener.dart';
import '../../l10n/format_scope.dart';
import '../../l10n/l10n.dart';
import '../focus/focus_stats_providers.dart';
import '../today/today_providers.dart';
import 'dashboard_labels.dart';
import 'dashboard_model.dart';

/// The frame of a new widget: a quiet bordered card with a label heading.
class DashboardCard extends StatelessWidget {
  const DashboardCard({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
            const SizedBox(height: TfSpacing.s3),
            child,
          ],
        ),
      ),
    );
  }
}

/// The body of [item], a new (not built-in) kind.
class DashboardWidgetBody extends ConsumerWidget {
  const DashboardWidgetBody({super.key, required this.item});

  final DashboardItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final config = item.config;
    final name = dashboardKindName(l10n, item.kind);
    final title = config.title ?? name;
    return switch (item.kind) {
      DashboardKind.number => DashboardCard(
          title: title,
          child: _NumberBody(source: config.numberSource),
        ),
      DashboardKind.progress => DashboardCard(
          title: config.title ?? l10n.dashwProgressTitle,
          child: _ProgressBody(style: config.progressStyle),
        ),
      DashboardKind.countdown =>
        DashboardCard(title: title, child: _CountdownBody(config: config)),
      DashboardKind.note =>
        DashboardCard(title: title, child: _NoteBody(config: config)),
      DashboardKind.url =>
        DashboardCard(title: name, child: _UrlBody(config: config)),
      DashboardKind.focus =>
        DashboardCard(title: title, child: const _FocusBody()),
      _ => const SizedBox.shrink(),
    };
  }
}

void _retryToday(WidgetRef ref) {
  ref
    ..invalidate(openDueTasksProvider)
    ..invalidate(completedTodayCountProvider)
    ..invalidate(hasAnyTaskProvider);
}

class _SmallSkeleton extends StatelessWidget {
  const _SmallSkeleton();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: TfSpacing.s3),
        child: Center(
          child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              semanticsLabel: context.l10n.commonLoading,
            ),
          ),
        ),
      );
}

class _NumberBody extends ConsumerWidget {
  const _NumberBody({required this.source});

  final NumberSource source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return ErrorBoundary<TodayData>(
      value: ref.watch(todayDataProvider),
      level: ErrorBoundaryLevel.component,
      reportAs: 'DashboardNumber',
      onRetry: () => _retryToday(ref),
      loading: (_) => const _SmallSkeleton(),
      data: (context, today) {
        final value = switch (source) {
          NumberSource.openTasks =>
            today.overdue.length + today.dueToday.length,
          NumberSource.overdue => today.overdue.length,
          NumberSource.dueToday => today.dueToday.length,
          NumberSource.completedToday => today.completedToday,
        };
        final caption = numberSourceCaption(l10n, source);
        final text = Theme.of(context).textTheme;
        return Semantics(
          container: true,
          label: l10n.dashwNumberSemantics(value, caption),
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Counts tween to a new value (not money: section 17.4).
                TfAnimatedCount(
                  value: value,
                  format: TfFormatScope.of(context).formatInt,
                  style: text.headlineMedium,
                ),
                Text(
                  caption,
                  style: text.bodySmall?.copyWith(
                    color: TfColorSet.of(context).textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProgressBody extends ConsumerWidget {
  const _ProgressBody({required this.style});

  final ProgressStyle style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return ErrorBoundary<TodayData>(
      value: ref.watch(todayDataProvider),
      level: ErrorBoundaryLevel.component,
      reportAs: 'DashboardProgress',
      onRetry: () => _retryToday(ref),
      loading: (_) => const _SmallSkeleton(),
      data: (context, today) {
        final open = today.overdue.length + today.dueToday.length;
        final done = today.completedToday;
        final percent = percentDone(done, open);
        final c = TfColorSet.of(context);
        final text = Theme.of(context).textTheme;
        if (percent == null) {
          return Text(
            l10n.dashwProgressNone,
            style: text.bodyMedium?.copyWith(color: c.textSecondary),
          );
        }
        final summary = l10n.dashwProgressSummary(done, done + open);
        final value = percent / 100;
        final meter = style == ProgressStyle.ring
            ? SizedBox.square(
                dimension: 56,
                child: TfNumberTween(
                  value: value,
                  builder: (context, v) => CircularProgressIndicator(
                    value: v,
                    strokeWidth: 6,
                    color: c.primary,
                    backgroundColor: c.surfaceSubtle,
                  ),
                ),
              )
            : ClipRRect(
                borderRadius: BorderRadius.circular(TfRadius.sm),
                child: TfNumberTween(
                  value: value,
                  builder: (context, v) => LinearProgressIndicator(
                    value: v,
                    minHeight: 8,
                    color: c.primary,
                    backgroundColor: c.surfaceSubtle,
                  ),
                ),
              );
        return Semantics(
          container: true,
          label: l10n.dashwProgressSemantics(percent, summary),
          child: ExcludeSemantics(
            child: style == ProgressStyle.ring
                ? Row(
                    children: [
                      meter,
                      const SizedBox(width: TfSpacing.s4),
                      Expanded(child: Text(summary, style: text.bodyMedium)),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      meter,
                      const SizedBox(height: TfSpacing.s3),
                      Text(summary, style: text.bodyMedium),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

class _CountdownBody extends ConsumerWidget {
  const _CountdownBody({required this.config});

  final DashboardConfig config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final date = config.date;
    if (date == null) {
      return Text(
        l10n.dashwCountdownUnset,
        style: text.bodyMedium?.copyWith(color: c.textSecondary),
      );
    }
    final days = ref.watch(todayProvider).daysUntil(date);
    final figure = days.abs();
    final words = days >= 0
        ? l10n.dashwCountdownDays(figure)
        : l10n.dashwCountdownPast(figure);
    final isToday = days == 0;
    return Semantics(
      container: true,
      label: isToday ? l10n.dashwCountdownToday : '$figure $words',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isToday ? l10n.dashwCountdownToday : '$figure',
              style: text.headlineMedium,
            ),
            if (!isToday)
              Text(
                words,
                style: text.bodySmall?.copyWith(color: c.textSecondary),
              ),
          ],
        ),
      ),
    );
  }
}

class _NoteBody extends StatelessWidget {
  const _NoteBody({required this.config});

  final DashboardConfig config;

  @override
  Widget build(BuildContext context) {
    final body = config.body;
    final text = Theme.of(context).textTheme;
    if (body == null) {
      return Text(
        context.l10n.dashwNoteEmpty,
        style: text.bodyMedium?.copyWith(
          color: TfColorSet.of(context).textSecondary,
        ),
      );
    }
    return Text(body, style: text.bodyMedium);
  }
}

/// A link card: a title and an address, opened outside the app (D-08: no live
/// embed).
class _UrlBody extends ConsumerWidget {
  const _UrlBody({required this.config});

  final DashboardConfig config;

  Future<void> _open(BuildContext context, WidgetRef ref, Uri uri) async {
    final scope = TfOverlayScope.maybeOf(context);
    final l10n = context.l10n;
    final opened = await ref.read(urlOpenerProvider).open(uri);
    if (opened) return;
    scope?.showToast(
      TfToastData(
        message: l10n.dashwUrlFailed,
        dismissLabel: l10n.commonDismiss,
        kind: TfToastKind.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final uri = safeWebAddress(config.url);
    if (uri == null) {
      return Text(
        l10n.dashwUrlInvalid,
        style: text.bodyMedium?.copyWith(color: c.textSecondary),
      );
    }
    final title = config.title ?? uri.host;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: text.titleMedium),
        Text(
          uri.host,
          style: text.bodySmall?.copyWith(color: c.textSecondary),
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: TfSpacing.s3),
        IntrinsicWidth(
          child: TfButton.secondary(
            label: l10n.dashwUrlOpen,
            onPressed: () => _open(context, ref, uri),
          ),
        ),
      ],
    );
  }
}

class _FocusBody extends ConsumerWidget {
  const _FocusBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final totals = ref.watch(focusTodayTotalsProvider);
    final goal = ref.watch(focusGoalProvider).value;
    return ErrorBoundary(
      value: totals,
      level: ErrorBoundaryLevel.component,
      reportAs: 'DashboardFocus',
      onRetry: () => ref.invalidate(focusTodayTotalsProvider),
      loading: (_) => const _SmallSkeleton(),
      data: (context, t) {
        final minutes = t.workSeconds ~/ 60;
        final text = Theme.of(context).textTheme;
        final c = TfColorSet.of(context);
        final line = goal == null || goal <= 0
            ? l10n.dashwFocusMinutes(minutes)
            : l10n.dashwFocusOfGoal(goal);
        return Semantics(
          container: true,
          label: '$minutes $line',
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TfAnimatedCount(
                  value: minutes,
                  format: TfFormatScope.of(context).formatInt,
                  style: text.headlineMedium,
                ),
                Text(
                  line,
                  style: text.bodySmall?.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
