/// Activity log (S-78): what was created, completed, changed, deleted and
/// restored, newest first, grouped by day under sticky day headers.
///
/// Entries are written by the repository layer (`ActivityRecorder`), never by
/// a screen, and only for changes made on this device (a change that arrives
/// by sync was logged where it was made). The screen reads one range of days
/// and filters it by action, entity type and a search; each filter chip shows
/// how many entries it would show.
///
/// A row opens the thing it names while that thing exists. An entry whose row
/// was deleted since says so and does nothing, and a type this version cannot
/// look up (every entry today is a task) never claims either way.
///
/// "Clear old entries" tombstones entries from before a chosen day after a
/// confirm that says how many; it is not undoable from here.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../core/feedback/write_failed.dart';
import '../../di/providers.dart';
import '../../di/rpg_providers.dart' show activityRepositoryProvider;
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import 'activity_providers.dart';

String actionLabel(AppLocalizations l10n, ActivityAction a) => switch (a) {
      ActivityAction.created => l10n.actlogCreated,
      ActivityAction.completed => l10n.actlogCompleted,
      ActivityAction.updated => l10n.actlogUpdated,
      ActivityAction.deleted => l10n.actlogDeleted,
      ActivityAction.restored => l10n.actlogRestored,
    };

IconData actionIcon(ActivityAction a) => switch (a) {
      ActivityAction.created => TfIcons.add,
      ActivityAction.completed => TfIcons.check,
      ActivityAction.updated => TfIcons.edit,
      ActivityAction.deleted => TfIcons.delete,
      ActivityAction.restored => TfIcons.restore,
    };

String typeLabel(AppLocalizations l10n, String type) => switch (type) {
      'task' => l10n.actlogTypeTask,
      'habit' => l10n.actlogTypeHabit,
      'project' => l10n.actlogTypeProject,
      'sprint' => l10n.actlogTypeSprint,
      _ => l10n.actlogTypeOther,
    };

String rangeLabel(AppLocalizations l10n, ActivityRange r) => switch (r) {
      ActivityRange.week => l10n.actlogRange7,
      ActivityRange.month => l10n.actlogRange30,
      ActivityRange.quarter => l10n.actlogRange90,
      ActivityRange.all => l10n.actlogRangeAll,
    };

class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final view = ref.watch(activityViewProvider);
    final gutter =
        MediaQuery.sizeOf(context).width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    return ErrorBoundary<ActivityView>(
      value: view,
      reportAs: 'ActivityScreen',
      onRetry: () => ref.invalidate(activityDataProvider),
      loading: (_) => Padding(
        padding: EdgeInsets.all(gutter),
        child: TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 8),
      ),
      data: (context, v) => _Body(view: v, gutter: gutter),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.view, required this.gutter});

  final ActivityView view;
  final double gutter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final data = view.data;
    final today = ref.watch(todayProvider);
    final empty = data.entries.isEmpty;

    final slivers = <Widget>[
      SliverPadding(
        padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, TfSpacing.s4),
        sliver: SliverToBoxAdapter(child: _Header(view: view)),
      ),
      if (empty)
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: gutter),
          sliver: SliverToBoxAdapter(
            child: TfEmptyState.firstUse(
              title: l10n.actlogEmptyTitle,
              message: l10n.actlogEmptyBody,
              actionLabel: l10n.actlogEmptyAction,
              onAction: () => const TasksRoute().go(context),
            ),
          ),
        )
      else if (view.days.isEmpty)
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: gutter),
          sliver: SliverToBoxAdapter(
            child: TfEmptyState.noResults(
              title: l10n.actlogNoMatchTitle,
              message: l10n.actlogNoMatchBody,
              clearLabel: l10n.actlogClearFilters,
              onClear: () =>
                  ref.read(activityFilterProvider.notifier).clearFilters(),
            ),
          ),
        )
      else ...[
        for (final day in view.days)
          SliverMainAxisGroup(
            slivers: [
              SliverPersistentHeader(
                pinned: true,
                delegate: _DayHeader(
                  label: _dayLabel(l10n, day.date, today),
                  count: day.entries.length,
                  height: _headerHeight(context),
                  background: TfColorSet.of(context).background,
                  l10n: l10n,
                  textStyle: Theme.of(context).textTheme.titleSmall!,
                  mutedColor: TfColorSet.of(context).textSecondary,
                  borderColor: TfColorSet.of(context).borderDivider,
                  gutter: gutter,
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: gutter),
                sliver: SliverList.builder(
                  itemCount: day.entries.length,
                  itemBuilder: (context, i) => _EntryRow(
                    key: ValueKey('activity-${day.entries[i].id}'),
                    entry: day.entries[i],
                    data: data,
                  ),
                ),
              ),
            ],
          ),
        if (data.truncated)
          SliverPadding(
            padding: EdgeInsets.all(gutter),
            sliver: SliverToBoxAdapter(
              child: Text(
                l10n.actlogTruncated(activityReadLimit),
                key: const ValueKey('activity-truncated'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: TfColorSet.of(context).textSecondary,
                    ),
              ),
            ),
          ),
      ],
      SliverToBoxAdapter(child: SizedBox(height: gutter)),
    ];
    return CustomScrollView(
      key: const ValueKey('activity-scroll'),
      slivers: slivers,
    );
  }
}

/// Today, Yesterday, or the date with its weekday.
String _dayLabel(AppLocalizations l10n, LocalDate d, LocalDate today) {
  if (d == today) return l10n.actlogToday;
  if (d == today.addDays(-1)) return l10n.actlogYesterday;
  return l10n.actlogDay(DateTime(d.year, d.month, d.day));
}

double _headerHeight(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(14) * 1.4 + TfSpacing.s4 * 2;

class _DayHeader extends SliverPersistentHeaderDelegate {
  _DayHeader({
    required this.label,
    required this.count,
    required this.height,
    required this.background,
    required this.l10n,
    required this.textStyle,
    required this.mutedColor,
    required this.borderColor,
    required this.gutter,
  });

  final String label;
  final int count;
  final double height;
  final Color background;
  final AppLocalizations l10n;
  final TextStyle textStyle;
  final Color mutedColor;
  final Color borderColor;
  final double gutter;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    return Semantics(
      header: true,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: gutter),
        alignment: AlignmentDirectional.centerStart,
        decoration: BoxDecoration(
          color: background,
          border: Border(
            bottom: BorderSide(color: overlaps ? borderColor : background),
          ),
        ),
        child: Row(
          children: [
            Flexible(
              child: Text(
                label,
                style: textStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: TfSpacing.s3),
            Text(
              l10n.actlogDayCount(count),
              style: textStyle.copyWith(
                color: mutedColor,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_DayHeader old) =>
      old.label != label ||
      old.count != count ||
      old.height != height ||
      old.background != background;
}

class _Header extends ConsumerStatefulWidget {
  const _Header({required this.view});

  final ActivityView view;

  @override
  ConsumerState<_Header> createState() => _HeaderState();
}

class _HeaderState extends ConsumerState<_Header> {
  final TextEditingController _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.text = ref.read(activityFilterProvider).search;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final filter = ref.watch(activityFilterProvider);
    final notifier = ref.read(activityFilterProvider.notifier);
    final view = widget.view;
    final hasEntries = view.data.entries.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
                l10n.actlogTitle,
                style: theme.textTheme.headlineLarge,
              ),
            ),
            IntrinsicWidth(
              child: TfButton.secondary(
                key: const ValueKey('activity-clear-old'),
                label: l10n.actlogClearOld,
                onPressed: () => showClearOldDialog(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: TfSpacing.s2),
        Text(
          l10n.actlogSubtitle,
          style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: TfSpacing.s5),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: TfSegmentedControl<ActivityRange>(
            key: const ValueKey('activity-range'),
            semanticLabel: l10n.actlogRangeLabel,
            value: filter.range,
            segments: [
              for (final r in ActivityRange.values)
                TfSegment(value: r, label: rangeLabel(l10n, r)),
            ],
            onChanged: notifier.setRange,
          ),
        ),
        if (hasEntries) ...[
          const SizedBox(height: TfSpacing.s4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: TfSearchField(
              key: const ValueKey('activity-search'),
              controller: _search,
              hintText: l10n.actlogSearchHint,
              semanticLabel: l10n.actlogSearchHint,
              clearLabel: l10n.actlogSearchClear,
              onChanged: notifier.setSearch,
              onCleared: () => notifier.setSearch(''),
            ),
          ),
          const SizedBox(height: TfSpacing.s4),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              for (final a in ActivityAction.values)
                TfChip.selectable(
                  key: ValueKey('activity-action-${a.name}'),
                  label: l10n.actlogChipCount(
                    actionLabel(l10n, a),
                    view.byAction[a] ?? 0,
                  ),
                  selected: filter.actions.contains(a),
                  onSelectedChanged: (_) => notifier.toggleAction(a),
                ),
              if (view.types.length > 1)
                for (final t in view.types)
                  TfChip.selectable(
                    key: ValueKey('activity-type-$t'),
                    label: typeLabel(l10n, t),
                    selected: filter.types.contains(t),
                    onSelectedChanged: (_) => notifier.toggleType(t),
                  ),
            ],
          ),
          const SizedBox(height: TfSpacing.s4),
          Text(
            l10n.actlogTotal(view.total),
            key: const ValueKey('activity-total'),
            style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
        ],
      ],
    );
  }
}

class _EntryRow extends ConsumerWidget {
  const _EntryRow({super.key, required this.entry, required this.data});

  final ActivityLogEntry entry;
  final ActivityData data;

  /// Where a row goes: only a task has a screen today, and only while it
  /// exists.
  void Function()? _target(BuildContext context) {
    if (!data.exists(entry)) return null;
    return switch (entry.entityType) {
      'task' => () => TaskDetailRoute(entry.entityId).go(context),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final at = DateTime.fromMillisecondsSinceEpoch(entry.atMs);
    final time = l10n.actlogTime(at);
    final gone = data.canTell(entry) && !data.exists(entry);
    final name = entry.entityName.trim().isEmpty
        ? l10n.actlogUntitled
        : entry.entityName;
    final action = actionLabel(l10n, entry.action);
    final type = typeLabel(l10n, entry.entityType);
    final onTap = _target(context);
    final compact = tfIsTouchPlatform(context);
    final spoken = gone
        ? l10n.actlogSpokenGone(action, type, name, time)
        : l10n.actlogSpoken(action, type, name, time);
    return Semantics(
      container: true,
      label: spoken,
      button: onTap != null,
      child: ExcludeSemantics(
        child: TfInteractive(
          onActivate: onTap,
          canRequestFocus: onTap != null,
          builder: (context, state) => Container(
            padding: EdgeInsets.symmetric(
              vertical: compact ? TfSpacing.s3 : TfSpacing.s2,
              horizontal: TfSpacing.s2,
            ),
            decoration: BoxDecoration(
              color: state.hovered || state.focused
                  ? c.surfaceSubtle
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(TfRadius.md),
              boxShadow: tfFocusRing(c, focused: state.focused),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    actionIcon(entry.action),
                    size: 18,
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(width: TfSpacing.s4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.actlogRow(action, type),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                      Text(
                        name,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          decoration: gone ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      if (gone)
                        Text(
                          l10n.actlogGone,
                          key: ValueKey('activity-gone-${entry.id}'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: c.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: TfSpacing.s3),
                Text(
                  time,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── clear old entries ───────────────────────────────────────────────────────

Future<void> showClearOldDialog(BuildContext context) => showTfDialog<void>(
      context,
      barrierLabel: context.l10n.actlogClearCancel,
      builder: (_) => const TfDismissOnEscape(child: _ClearOldDialog()),
    );

class _ClearOldDialog extends ConsumerStatefulWidget {
  const _ClearOldDialog();

  @override
  ConsumerState<_ClearOldDialog> createState() => _ClearOldDialogState();
}

class _ClearOldDialogState extends ConsumerState<_ClearOldDialog> {
  static const List<int> _choices = [30, 90, 180, 365];
  int _days = 90;
  int? _count;

  LocalDate get _before => ref.read(todayProvider).addDays(-_days);

  @override
  void initState() {
    super.initState();
    _recount();
  }

  Future<void> _recount() async {
    final before = _before;
    final days = _days;
    final n = await ref.read(activityRepositoryProvider).countBefore(before);
    if (mounted && days == _days) setState(() => _count = n);
  }

  Future<void> _clear() async {
    final l10n = context.l10n;
    final repo = ref.read(activityRepositoryProvider);
    final scope = TfOverlayScope.maybeOf(context);
    final before = _before;
    var removed = 0;
    final ok = await runWrite(
      context,
      ref,
      where: 'activity.clear',
      write: () async => removed = await repo.clearBefore(before),
    );
    if (!mounted || !ok) return;
    Navigator.of(context).pop();
    scope?.showToast(
      TfToastData(
        message: l10n.actlogCleared(removed),
        dismissLabel: l10n.commonDismiss,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final before = _before;
    final count = _count;
    return TfDialog(
      title: l10n.actlogClearTitle,
      message: l10n.actlogClearBody,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfSegmentedControl<int>(
            key: const ValueKey('activity-clear-age'),
            semanticLabel: l10n.actlogClearAge,
            value: _days,
            segments: [
              for (final d in _choices)
                TfSegment(value: d, label: l10n.actlogClearDays(d)),
            ],
            onChanged: (d) {
              setState(() {
                _days = d;
                _count = null;
              });
              _recount();
            },
          ),
          const SizedBox(height: TfSpacing.s4),
          Text(
            count == null
                ? l10n.commonLoading
                : l10n.actlogClearCount(
                    count,
                    DateTime(before.year, before.month, before.day),
                  ),
            key: const ValueKey('activity-clear-count'),
          ),
        ],
      ),
      actions: [
        TfButton.tertiary(
          label: l10n.actlogClearCancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TfButton.destructive(
          key: const ValueKey('activity-clear-confirm'),
          label: l10n.actlogClearConfirm,
          disabledReason: (count ?? 0) == 0 ? l10n.actlogClearNothing : null,
          onPressed: (count ?? 0) == 0 ? null : _clear,
        ),
      ],
    );
  }
}
