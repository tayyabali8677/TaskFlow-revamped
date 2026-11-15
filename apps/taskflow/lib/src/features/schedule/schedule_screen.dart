/// The schedule (S-20): what the repeating tasks will put on each of the next
/// 30 days.
///
/// Rows are the same `OccurrenceRow` the Tasks list and Today use, so complete,
/// skip, move and "put back" are the guarded writes of `OccurrenceActions`
/// (a failed write is reverted on screen, Undo only runs while the occurrence
/// is as the change left it). Days with nothing are not listed. The list is
/// lazy: a flat list of day headers and rows built on demand.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../../shell/page_column.dart';
import '../recurrence/occurrence_model.dart';
import '../recurrence/occurrence_providers.dart';
import '../recurrence/occurrence_row.dart';
import '../recurrence/recurrence_form.dart';
import 'schedule_model.dart';
import 'schedule_providers.dart';

/// One line of the flat list.
sealed class _Line {
  const _Line();
}

final class _DayLine extends _Line {
  const _DayLine(this.day, this.count);

  final LocalDate day;
  final int count;
}

final class _ItemLine extends _Line {
  const _ItemLine(this.item);

  final OccurrenceItem item;
}

List<_Line> _flatten(List<ScheduleDay> days) => [
      for (final d in days) ...[
        _DayLine(d.day, d.items.length),
        for (final i in d.items) _ItemLine(i),
      ],
    ];

class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    final data = ref.watch(scheduleProvider);

    final header = Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: TfSpacing.s3,
            children: [
              TfIconButton(
                icon: TfIcons.back,
                semanticLabel: l10n.schedBack,
                onPressed: () => goBackOr(context, const TasksRoute()),
              ),
              Semantics(
                header: true,
                child: Text(
                  l10n.schedTitle,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(
            l10n.schedIntro(scheduleDays),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: TfSpacing.s3),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s2,
            children: [
              IntrinsicWidth(
                child: TfButton.secondary(
                  key: const ValueKey('schedule-rules'),
                  label: l10n.recurrenceTitle,
                  onPressed: () => const RecurrenceRoute().go(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return PageColumn(
      child: ErrorBoundary<ScheduleData>(
        value: data,
        reportAs: 'ScheduleScreen',
        onRetry: () => ref.invalidate(recurrenceSeriesProvider),
        onBack: () => goBackOr(context, const TasksRoute()),
        loading: (context) => ListView(
          padding: EdgeInsets.all(gutter),
          children: [
            header,
            TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 5),
          ],
        ),
        data: (context, schedule) {
          if (!schedule.hasRules) {
            return ListView(
              key: const ValueKey('schedule'),
              padding: EdgeInsets.all(gutter),
              children: [
                header,
                TfEmptyState.firstUse(
                  icon: TfIcons.recurring,
                  title: l10n.schedEmptyNoRulesTitle,
                  message: l10n.schedEmptyNoRules,
                  actionLabel: l10n.rruleListNew,
                  onAction: () => openRecurrenceForm(context),
                ),
              ],
            );
          }
          if (schedule.days.isEmpty) {
            return ListView(
              key: const ValueKey('schedule'),
              padding: EdgeInsets.all(gutter),
              children: [
                header,
                TfEmptyState.allDone(
                  icon: TfIcons.dueDate,
                  title: l10n.schedEmptyWindowTitle,
                  message: l10n.schedEmptyWindow(scheduleDays),
                  actionLabel: l10n.recurrenceTitle,
                  onAction: () => const RecurrenceRoute().go(context),
                ),
              ],
            );
          }
          final lines = _flatten(schedule.days);
          return CustomScrollView(
            key: const ValueKey('schedule'),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, 0),
                sliver: SliverToBoxAdapter(child: header),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(gutter, 0, gutter, TfSpacing.s8),
                sliver: SliverList.builder(
                  itemCount: lines.length,
                  itemBuilder: (context, i) => switch (lines[i]) {
                    final _DayLine d => _DayHeader(
                        key: ValueKey('schedule-day-${d.day}'),
                        day: d.day,
                        count: d.count,
                      ),
                    final _ItemLine r => OccurrenceRow(
                        key: ValueKey('schedule-occ-${r.item.key}'),
                        item: r.item,
                      ),
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DayHeader extends ConsumerWidget {
  const _DayHeader({super.key, required this.day, required this.count});

  final LocalDate day;
  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final today = ref.watch(todayProvider);
    final locale = Localizations.localeOf(context).toString();
    final label = day == today
        ? l10n.schedToday
        : day == today.addDays(1)
            ? l10n.schedTomorrow
            : DateFormat.yMMMEd(locale)
                .format(DateTime(day.year, day.month, day.day));
    return Semantics(
      header: true,
      child: Container(
        margin: const EdgeInsets.only(top: TfSpacing.s4),
        padding: const EdgeInsets.symmetric(vertical: TfSpacing.s3),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.borderDivider)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: text.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: TfSpacing.s3),
            Text(
              l10n.schedDayCount(count),
              style: text.bodySmall?.copyWith(color: c.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
