/// The reading list (S-57): what to read next, how much is left, and what has
/// been read.
///
/// Counts per status double as the status filter. With no status chosen the
/// list is grouped by status (reading first); with one chosen it is flat.
/// Each part loads on its own, so totals that cannot be read do not hide the
/// items, and a row whose tags cannot be read still shows its title. On a
/// phone a row swipes to mark read or to drop it, and every swipe has the same
/// choice in the row's menu.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/platform.dart';
import '../../l10n/l10n.dart';
import '../projects/entity_style.dart';
import '../tags/tags_providers.dart';
import '../tasks/task_pickers.dart';
import 'reading_actions.dart';
import 'reading_providers.dart';

class ReadingScreen extends ConsumerStatefulWidget {
  const ReadingScreen({super.key});

  @override
  ConsumerState<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends ConsumerState<ReadingScreen> {
  late final ReadingActions _actions = ReadingActions(context, ref);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final view = ref.watch(readingViewProvider);
    final queue = ref.watch(readingQueueProvider);
    return LayoutBuilder(
      builder: (context, box) {
        final gutter = box.maxWidth < 600 ? TfSpacing.s5 : TfSpacing.s6;
        return Padding(
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: box.maxHeight * 0.45),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: TfSpacing.s4,
                        runSpacing: TfSpacing.s3,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  l10n.readingTitle,
                                  style: theme.textTheme.headlineLarge,
                                ),
                              ),
                              _QueueSummary(queue: queue),
                            ],
                          ),
                          TfButton.primary(
                            label: l10n.readingNew,
                            onPressed: _actions.add,
                          ),
                        ],
                      ),
                      const SizedBox(height: TfSpacing.s4),
                      _Filters(view: view, queue: queue.value),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: TfSpacing.s3),
              Expanded(child: _Items(view: view, actions: _actions)),
            ],
          ),
        );
      },
    );
  }
}

/// "5 items to read, about 2 h 30 min" or a calm line when it cannot be read.
class _QueueSummary extends StatelessWidget {
  const _QueueSummary({required this.queue});

  final AsyncValue<ReadingQueue> queue;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final style =
        Theme.of(context).textTheme.bodyLarge?.copyWith(color: c.textSecondary);
    return queue.when(
      skipLoadingOnReload: true,
      loading: () => const SizedBox.shrink(),
      error: (e, _) => Text(
        l10n.readingQueueUnavailable,
        key: const ValueKey('reading-queue-error'),
        style: style,
      ),
      data: (q) {
        final parts = <String>[
          l10n.readingQueueOpen(q.openItems),
          if (q.openItems > 0 && q.estimatedMinutes > 0)
            l10n.readingQueueTime(_duration(l10n, q.estimatedMinutes)),
          if (q.unestimated > 0 && q.openItems > 0)
            l10n.readingQueueUnestimated(q.unestimated),
        ];
        return Text(
          parts.join(' · '),
          key: const ValueKey('reading-queue'),
          style: style,
        );
      },
    );
  }
}

String _duration(AppLocalizations l10n, int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return l10n.readingMinutes(m);
  if (m == 0) return l10n.readingHours(h);
  return l10n.readingHoursMinutes(h, m);
}

class _Filters extends ConsumerWidget {
  const _Filters({required this.view, required this.queue});

  final ReadingView view;
  final ReadingQueue? queue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final ctl = ref.read(readingViewProvider.notifier);
    final tags = ref.watch(tagsAllProvider).value ?? const <TagRow>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: TfSpacing.s2,
          runSpacing: TfSpacing.s2,
          children: [
            TfChip.selectable(
              label: l10n.readingFilterAll,
              selected: view.status == null,
              onSelectedChanged: (_) => ctl.setStatus(null),
            ),
            for (final s in ReadingStatus.values)
              TfChip.selectable(
                label: queue == null
                    ? statusLabel(l10n, s)
                    : l10n.readingFilterStatus(
                        statusLabel(l10n, s),
                        queue!.counts[s] ?? 0,
                      ),
                selected: view.status == s,
                onSelectedChanged: (_) => ctl.setStatus(s),
              ),
          ],
        ),
        const SizedBox(height: TfSpacing.s3),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            SizedBox(
              width: 170,
              child: TfSelect<Priority?>(
                options: [
                  TfSelectOption(
                    value: null,
                    label: l10n.readingPriorityAny,
                  ),
                  for (final p in Priority.values)
                    TfSelectOption(value: p, label: priorityName(l10n, p)),
                ],
                value: view.priority,
                hintText: l10n.readingPriorityAny,
                semanticLabel: l10n.readingFilterPriority,
                sheetTitle: l10n.readingFilterPriority,
                emptyMessage: l10n.readingPriorityAny,
                reserveErrorSpace: false,
                onChanged: ctl.setPriority,
              ),
            ),
            SizedBox(
              width: 170,
              child: TfSelect<String?>(
                options: [
                  TfSelectOption(value: null, label: l10n.notesTagAll),
                  for (final t in tags)
                    TfSelectOption(value: t.id, label: t.name),
                ],
                value: view.tagId,
                hintText: l10n.notesTagAll,
                semanticLabel: l10n.readingFilterTag,
                sheetTitle: l10n.readingFilterTag,
                emptyMessage: l10n.notesTagAll,
                reserveErrorSpace: false,
                onChanged: ctl.setTag,
              ),
            ),
            SizedBox(
              width: 170,
              child: TfSelect<ReadingSort>(
                options: [
                  TfSelectOption(
                    value: ReadingSort.added,
                    label: l10n.readingSortAdded,
                  ),
                  TfSelectOption(
                    value: ReadingSort.title,
                    label: l10n.readingSortTitle,
                  ),
                  TfSelectOption(
                    value: ReadingSort.priority,
                    label: l10n.readingSortPriority,
                  ),
                  TfSelectOption(
                    value: ReadingSort.estimate,
                    label: l10n.readingSortEstimate,
                  ),
                ],
                value: view.sort,
                semanticLabel: l10n.readingSortLabel,
                sheetTitle: l10n.readingSortLabel,
                emptyMessage: l10n.readingSortLabel,
                reserveErrorSpace: false,
                onChanged: ctl.setSort,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Items extends ConsumerWidget {
  const _Items({required this.view, required this.actions});

  final ReadingView view;
  final ReadingActions actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final items = ref.watch(readingItemsProvider(view));
    final total = ref.watch(allReadingProvider).value?.length;
    return items.when(
      skipLoadingOnReload: true,
      loading: () => SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: TfSkeletonList(
          key: const ValueKey('reading-loading'),
          semanticLabel: l10n.commonLoading,
          rows: 5,
          twoLines: true,
        ),
      ),
      error: (e, _) => TfErrorState.component(
        key: const ValueKey('reading-error'),
        title: l10n.readingLoadErrorTitle,
        message: l10n.readingLoadError,
        retryLabel: l10n.notesRetry,
        onRetry: () => ref.invalidate(readingItemsProvider(view)),
      ),
      data: (rows) {
        if (rows.isEmpty) {
          return SingleChildScrollView(
            child: (total ?? 0) == 0 && !view.hasFilter
                ? TfEmptyState.firstUse(
                    icon: TfIcons.projectIcons['menu_book']!,
                    key: const ValueKey('reading-empty'),
                    title: l10n.readingEmptyTitle,
                    message: l10n.readingEmptyBody,
                    actionLabel: l10n.readingEmptyAction,
                    onAction: actions.add,
                  )
                : TfEmptyState.noResults(
                    key: const ValueKey('reading-no-results'),
                    title: l10n.readingNoResultsTitle,
                    message: l10n.readingNoResultsBody,
                    totalLabel: (total ?? 0) == 0
                        ? null
                        : l10n.readingNoResultsTotal(total!),
                    clearLabel: l10n.readingClearFilters,
                    onClear: () =>
                        ref.read(readingViewProvider.notifier).clear(),
                  ),
          );
        }
        final entries = <Object>[];
        if (view.status == null) {
          for (final s in const [
            ReadingStatus.reading,
            ReadingStatus.toRead,
            ReadingStatus.read,
            ReadingStatus.abandoned,
          ]) {
            final group = rows.where((r) => r.status == s.dbValue).toList();
            if (group.isEmpty) continue;
            entries
              ..add(s)
              ..addAll(group);
          }
        } else {
          entries.addAll(rows);
        }
        return ListView.builder(
          key: const ValueKey('reading-list'),
          padding: const EdgeInsets.only(bottom: TfSpacing.s8),
          itemCount: entries.length,
          itemBuilder: (context, i) {
            final e = entries[i];
            if (e is ReadingStatus) {
              return _GroupHeader(status: e);
            }
            final item = e as ReadingItemRow;
            return ReadingTile(
              key: ValueKey('reading-${item.id}'),
              item: item,
              actions: actions,
            );
          },
        );
      },
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.status});

  final ReadingStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        0,
        TfSpacing.s4,
        0,
        TfSpacing.s2,
      ),
      child: Semantics(
        header: true,
        child: Text(
          statusLabel(l10n, status),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  }
}

class ReadingTile extends ConsumerWidget {
  const ReadingTile({super.key, required this.item, required this.actions});

  final ReadingItemRow item;
  final ReadingActions actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final touch = ref.watch(platformKindProvider) == TfPlatformKind.android;
    final tags = ref.watch(readingTagsProvider(item.id)).value ?? const [];
    final status = ReadingStatus.fromDb(item.status);
    final validity = UrlCheck.of(item.url);
    final flag = switch (validity) {
      UrlValidity.none || UrlValidity.valid => null,
      UrlValidity.missingScheme => l10n.readingUrlMissingScheme,
      UrlValidity.unsupportedScheme => l10n.readingUrlUnsupported,
      UrlValidity.invalid => l10n.readingUrlInvalid,
    };
    final canOpen =
        validity == UrlValidity.valid || validity == UrlValidity.missingScheme;
    final host =
        validity == UrlValidity.valid ? Uri.tryParse(item.url!)?.host : null;

    final meta = <String>[
      if (host != null && host.isNotEmpty) host,
      if (item.estMinutes != null) l10n.readingMinutes(item.estMinutes!),
      if (item.priority != null) priorityName(l10n, item.priority!),
      if (item.rating != null) l10n.readingRated(item.rating!),
    ];

    Widget tile = Semantics(
      container: true,
      child: Material(
        color: Colors.transparent,
        shape: Border(bottom: BorderSide(color: c.borderDivider)),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: TfSpacing.s3,
            horizontal: TfSpacing.s2,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        decoration: status == ReadingStatus.abandoned
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    if (meta.isNotEmpty)
                      Text(
                        meta.join(' · '),
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: c.textSecondary),
                      ),
                    if (flag != null)
                      Padding(
                        padding: const EdgeInsets.only(top: TfSpacing.s1),
                        child: Text(
                          flag,
                          key: ValueKey('reading-flag-${item.id}'),
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: c.warningText),
                        ),
                      ),
                    if (tags.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: TfSpacing.s2),
                        child: Wrap(
                          spacing: TfSpacing.s2,
                          runSpacing: TfSpacing.s2,
                          children: [
                            for (final t in tags.take(3))
                              TfChip(
                                label: t.name,
                                color: entityColour(t.colour),
                                maxWidth: 120,
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (canOpen)
                TfIconButton(
                  icon: Icons.open_in_new,
                  semanticLabel: l10n.readingOpenLink(item.title),
                  onPressed: () => actions.open(item),
                ),
              Builder(
                builder: (ctx) => TfIconButton(
                  icon: TfIcons.more,
                  semanticLabel: l10n.readingMenuLabel(item.title),
                  onPressed: () => _menu(ctx, l10n, status),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (touch) {
      tile = Dismissible(
        key: ValueKey('swipe-${item.id}-${item.hlc}'),
        background: _SwipeBackground(
          label: l10n.readingSwipeRead,
          alignment: AlignmentDirectional.centerStart,
        ),
        secondaryBackground: _SwipeBackground(
          label: l10n.readingSwipeDrop,
          alignment: AlignmentDirectional.centerEnd,
        ),
        confirmDismiss: (direction) async {
          // The row stays; its place changes with the status.
          if (direction == DismissDirection.startToEnd) {
            await actions.markRead(item);
          } else {
            await actions.moveTo(item, ReadingStatus.abandoned);
          }
          return false;
        },
        child: tile,
      );
    }
    return tile;
  }

  Future<void> _menu(
    BuildContext anchor,
    AppLocalizations l10n,
    ReadingStatus status,
  ) =>
      showTfMenu(
        anchor,
        anchor: anchor,
        semanticLabel: l10n.readingMenuLabel(item.title),
        entries: [
          TfMenuItem(
            label: l10n.readingActionEdit,
            onSelected: () => actions.edit(item),
          ),
          if (status != ReadingStatus.read)
            TfMenuItem(
              label: l10n.readingActionRead,
              onSelected: () => actions.markRead(item),
            ),
          for (final s in ReadingStatus.values)
            if (s != status && s != ReadingStatus.read)
              TfMenuItem(
                label: l10n.readingActionMoveTo(statusLabel(l10n, s)),
                onSelected: () => actions.moveTo(item, s),
              ),
          const TfMenuDivider(),
          if (item.convertedTaskId == null)
            TfMenuItem(
              label: l10n.readingActionConvert,
              onSelected: () => actions.convert(item),
            )
          else
            TfMenuItem(
              label: l10n.readingActionOpenTask,
              onSelected: () => actions.openTask(item),
            ),
          const TfMenuDivider(),
          TfMenuItem(
            label: l10n.readingActionDelete,
            destructive: true,
            onSelected: () => actions.delete(item),
          ),
        ],
      );
}

class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({required this.label, required this.alignment});

  final String label;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return Container(
      color: c.surfaceSubtle,
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: TfSpacing.s5),
      child: Text(label),
    );
  }
}
