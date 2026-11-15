/// The logbook (S-14): the tasks the person completed, newest first, grouped
/// under the local day they finished them.
///
/// Read only: it lists `tasks.completed_at` and changes nothing. The list is
/// lazy (`SliverList.builder` over one flat list of day headers and rows), so
/// a long history builds only the rows on screen, and the query itself is paged
/// (see `logbook_providers.dart`). A row opens the task.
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
import '../projects/projects_providers.dart';
import 'logbook_model.dart';
import 'logbook_providers.dart';

class LogbookScreen extends ConsumerWidget {
  const LogbookScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    final data = ref.watch(logbookProvider);
    final hasMore = ref.watch(logbookHasMoreProvider);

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
                semanticLabel: l10n.logbookBack,
                onPressed: () => goBackOr(context, const TasksRoute()),
              ),
              Semantics(
                header: true,
                child: Text(
                  l10n.logbookTitle,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(
            l10n.logbookIntro,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );

    return PageColumn(
      child: ErrorBoundary<LogbookData>(
        value: data,
        reportAs: 'LogbookScreen',
        onRetry: () => ref.invalidate(logbookRowsProvider),
        onBack: () => goBackOr(context, const TasksRoute()),
        loading: (context) => ListView(
          padding: EdgeInsets.all(gutter),
          children: [
            header,
            TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 6),
          ],
        ),
        data: (context, logbook) {
          if (logbook.isEmpty) {
            return ListView(
              key: const ValueKey('logbook'),
              padding: EdgeInsets.all(gutter),
              children: [
                header,
                TfEmptyState.firstUse(
                  icon: TfIcons.dueDone,
                  title: l10n.logbookEmptyTitle,
                  message: l10n.logbookEmptyBody,
                  actionLabel: l10n.logbookEmptyAction,
                  onAction: () => const TasksRoute().go(context),
                ),
              ],
            );
          }
          final entries = logbook.entries;
          return CustomScrollView(
            key: const ValueKey('logbook'),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, 0),
                sliver: SliverToBoxAdapter(child: header),
              ),
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: gutter),
                sliver: SliverList.builder(
                  itemCount: entries.length,
                  itemBuilder: (context, i) => switch (entries[i]) {
                    final LogbookDayHeader h => _DayHeader(
                        key: ValueKey('logbook-day-${h.day}'),
                        header: h,
                      ),
                    final LogbookTaskEntry t => _TaskRow(
                        key: ValueKey('logbook-task-${t.task.id}'),
                        entry: t,
                      ),
                  },
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                    gutter, TfSpacing.s4, gutter, TfSpacing.s7),
                sliver: SliverToBoxAdapter(
                  child: hasMore
                      ? Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: IntrinsicWidth(
                            child: TfButton.secondary(
                              key: const ValueKey('logbook-more'),
                              label: l10n.logbookLoadMore,
                              onPressed: () => ref
                                  .read(logbookLimitProvider.notifier)
                                  .more(),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// "Today", "Yesterday" or the date, then how many tasks that day.
String dayLabel(BuildContext context, LocalDate day, LocalDate today) {
  final l10n = context.l10n;
  if (day == today) return l10n.logbookToday;
  if (day == today.addDays(-1)) return l10n.logbookYesterday;
  final locale = Localizations.localeOf(context).toString();
  return DateFormat.yMMMEd(locale)
      .format(DateTime(day.year, day.month, day.day));
}

class _DayHeader extends ConsumerWidget {
  const _DayHeader({super.key, required this.header});

  final LogbookDayHeader header;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final today = ref.watch(todayProvider);
    final label = dayLabel(context, header.day, today);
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
              l10n.logbookDayCount(header.count),
              style: text.bodySmall?.copyWith(color: c.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskRow extends ConsumerWidget {
  const _TaskRow({super.key, required this.entry});

  final LogbookTaskEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final task = entry.task;
    final locale = Localizations.localeOf(context).toString();
    final time = DateFormat.jm(locale).format(entry.completedAt);
    final projects = ref.watch(projectsAllProvider).value;
    final projectId = task.projectId;
    final project = projectId == null
        ? null
        : projects?.where((p) => p.id == projectId).firstOrNull;
    final detail = project == null
        ? l10n.logbookDoneAt(time)
        : l10n.logbookDoneAtIn(time, project.name);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.borderDivider)),
      ),
      child: TfInteractive(
        onActivate: () => TaskDetailRoute(task.id).go(context),
        builder: (context, interaction) => Semantics(
          button: true,
          label: l10n.logbookRowLabel(task.title, detail),
          excludeSemantics: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: TfSpacing.s3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: TfSpacing.s1),
                    child: Icon(
                      TfIcons.check,
                      size: TfIcons.dense,
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(width: TfSpacing.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TfBidiText(
                          task.title,
                          style: text.bodyLarge,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: TfSpacing.s1),
                        Text(
                          detail,
                          style: text.bodySmall?.copyWith(
                            color: c.textSecondary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
