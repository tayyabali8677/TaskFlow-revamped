/// The daily routine (S-39): a short checklist with counters, separate from
/// habits. Each day starts fresh; there is no weekly schedule and no skipping.
///
/// Check an item, step a counter or type its value, move to a past day and
/// edit it, and see the last days as a strip per item (7, 14 or 30 columns by
/// width; on a phone the list is today-focused and the strips are opt-in).
/// A change shows at once and goes back visibly, with a toast, if the write
/// fails. Streaks and completion are derived on each read.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../calendar/calendar_labels.dart' show dateTimeOf;
import '../habits/habit_labels.dart';
import '../habits/habit_widgets.dart';
import '../projects/entity_menu.dart';
import '../projects/entity_style.dart';
import 'routine_actions.dart';
import 'routine_form.dart';
import 'routine_model.dart';
import 'routine_providers.dart';
import 'routine_widgets.dart';

const double _maxWidth = 1400;
const double _wideBreakpoint = 720;
const double _streakWidth = 84;
const double _controlWidth = 280;

/// Whether a row of [width] uses the table layout at the current text size.
bool routineRowIsWide(BuildContext context, double width) {
  final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
  return width >= _wideBreakpoint && scale <= 1.35;
}

/// History columns for a row of [width]: 7, 14 or 30 (03 §6.2).
int routineHistoryDays(double width) => width >= 1300
    ? 30
    : width >= 1000
        ? 14
        : 7;

class RoutineScreen extends ConsumerStatefulWidget {
  const RoutineScreen({super.key});

  @override
  ConsumerState<RoutineScreen> createState() => _RoutineScreenState();
}

class _RoutineScreenState extends ConsumerState<RoutineScreen> {
  late final RoutineActions _actions = RoutineActions(context, ref);

  Future<void> _editValue(RoutineItemModel model) async {
    final value = await showSetValueDialog(
      context,
      name: model.item.name,
      current: _actions.shownValue(model),
      target: model.item.target,
    );
    if (value == null || !mounted) return;
    await _actions.setValue(model, value);
  }

  List<TfMenuEntry> _menu(
    BuildContext context,
    RoutineItemModel model,
    List<RoutineItemModel> all,
    int index,
  ) {
    final l10n = context.l10n;
    final ids = [for (final m in all) m.item.id];
    return [
      if (model.isCounter)
        TfMenuItem(
          label: l10n.routineMenuSetValue,
          icon: TfIcons.edit,
          onSelected: () => _editValue(model),
        ),
      TfMenuItem(
        label: l10n.routineMenuClear,
        icon: TfIcons.restore,
        onSelected: model.value == 0 ? null : () => _actions.clearValue(model),
      ),
      TfMenuItem(
        label: l10n.routineMenuEdit,
        icon: TfIcons.edit,
        onSelected: () => openRoutineItemForm(this.context, item: model.item),
      ),
      TfMenuItem(
        label: l10n.routineMenuMoveUp,
        icon: TfIcons.moveUp,
        onSelected: index == 0 ? null : () => _actions.moveBy(ids, index, -1),
      ),
      TfMenuItem(
        label: l10n.routineMenuMoveDown,
        icon: TfIcons.moveDown,
        onSelected: index == all.length - 1
            ? null
            : () => _actions.moveBy(ids, index, 1),
      ),
      const TfMenuDivider(),
      TfMenuItem(
        label: l10n.routineMenuArchive,
        icon: TfIcons.archive,
        onSelected: () => _actions.archive(model.item),
      ),
      TfMenuItem(
        label: l10n.routineMenuDelete,
        icon: TfIcons.delete,
        destructive: true,
        onSelected: () => _actions.delete(model.item),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final today = ref.watch(todayProvider);
    final date = ref.watch(routineDateProvider) ?? today;
    final board = ref.watch(routineBoardProvider(date));
    ref.listen(routineBoardProvider(date), (_, next) {
      if (next.hasValue) ref.read(pendingRoutineProvider.notifier).settle();
    });
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: ListView(
          key: const ValueKey('routine'),
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, TfSpacing.s8),
          children: [
            _Header(
              date: date,
              today: today,
              onAdd: () => openRoutineItemForm(context),
            ),
            const SizedBox(height: TfSpacing.s5),
            board.when(
              skipLoadingOnReload: true,
              loading: () => TfSkeletonList(
                semanticLabel: l10n.commonLoading,
                rows: 4,
              ),
              error: (e, _) => TfErrorState.component(
                title: l10n.routineLoadErrorTitle,
                message: l10n.routineLoadError,
                retryLabel: l10n.routineRetry,
                onRetry: () => ref.invalidate(routineBoardProvider(date)),
              ),
              data: (data) => data.isEmpty
                  ? _Empty(actions: _actions)
                  : _Body(
                      board: data,
                      today: today,
                      actions: _actions,
                      menuFor: _menu,
                      onEditValue: _editValue,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.date, required this.today, required this.onAdd});

  final LocalDate date;
  final LocalDate today;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final notifier = ref.read(routineDateProvider.notifier);
    void go(LocalDate d) => notifier.goTo(d == today ? null : d);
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
                l10n.routineTitle,
                style: theme.textTheme.headlineLarge,
              ),
            ),
            Wrap(
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s3,
              children: [
                TfButton.tertiary(
                  label: l10n.routineHabitsLink,
                  onPressed: () => const HabitsRoute().go(context),
                ),
                TfButton.primary(label: l10n.routineAdd, onPressed: onAdd),
              ],
            ),
          ],
        ),
        const SizedBox(height: TfSpacing.s4),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: TfSpacing.s2,
          children: [
            TfIconButton(
              icon: TfIcons.previous,
              semanticLabel: l10n.routinePrevDay,
              onPressed: () => go(date.addDays(-1)),
            ),
            Text(
              key: const ValueKey('routine-date'),
              l10n.routineDateLabel(dateTimeOf(date)),
              style: theme.textTheme.titleSmall,
            ),
            TfIconButton(
              icon: TfIcons.next,
              semanticLabel: l10n.routineNextDay,
              onPressed: date >= today ? null : () => go(date.addDays(1)),
            ),
            if (date != today)
              TfButton.tertiary(
                label: l10n.routineToday,
                onPressed: () => go(today),
              ),
          ],
        ),
      ],
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.board,
    required this.today,
    required this.actions,
    required this.menuFor,
    required this.onEditValue,
  });

  final RoutineBoard board;
  final LocalDate today;
  final RoutineActions actions;
  final List<TfMenuEntry> Function(
    BuildContext context,
    RoutineItemModel model,
    List<RoutineItemModel> all,
    int index,
  ) menuFor;
  final Future<void> Function(RoutineItemModel model) onEditValue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final pending = ref.watch(pendingRoutineProvider);
    final showArchived = ref.watch(showArchivedRoutineProvider);
    final showHistory = ref.watch(showRoutineHistoryProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          key: const ValueKey('routine-summary'),
          children: [
            ProgressRing(
              value: board.completion,
              size: 48,
              stroke: 5,
              color: c.accentFill,
            ),
            const SizedBox(width: TfSpacing.s4),
            Expanded(
              child: Text(
                l10n.routineSummary(board.completeCount, board.items.length),
                style: theme.textTheme.titleMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: TfSpacing.s5),
        if (board.items.isEmpty)
          Text(
            l10n.routineAllArchived,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: c.textSecondary,
            ),
          )
        else
          LayoutBuilder(
            builder: (context, box) {
              final wide = routineRowIsWide(context, box.maxWidth);
              final days = routineHistoryDays(box.maxWidth);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!wide)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TfButton.tertiary(
                        label: showHistory
                            ? l10n.routineHistoryHide
                            : l10n.routineHistoryShow,
                        onPressed: () => ref
                            .read(showRoutineHistoryProvider.notifier)
                            .toggle(),
                      ),
                    ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.surface,
                      border: Border.all(color: c.borderDivider),
                      borderRadius: BorderRadius.circular(TfRadius.lg),
                    ),
                    child: Column(
                      children: [
                        if (wide) ...[
                          _TableHeader(days: days),
                          Divider(height: 1, color: c.borderDivider),
                        ],
                        for (var i = 0; i < board.items.length; i++) ...[
                          if (i > 0) Divider(height: 1, color: c.borderDivider),
                          _ItemRow(
                            key: ValueKey('routine-${board.items[i].item.id}'),
                            model: board.items[i],
                            wide: wide,
                            historyDays: wide ? days : 7,
                            showHistory: wide || showHistory,
                            pending: pending,
                            actions: actions,
                            onEditValue: onEditValue,
                            menu: EntityMenuButton(
                              label: l10n.routineMenuLabel(
                                board.items[i].item.name,
                              ),
                              entriesBuilder: () => menuFor(
                                context,
                                board.items[i],
                                board.items,
                                i,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        if (board.archived.isNotEmpty) ...[
          const SizedBox(height: TfSpacing.s5),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TfButton.tertiary(
              label: showArchived
                  ? l10n.routineHideArchived
                  : l10n.routineShowArchived(board.archived.length),
              onPressed: () =>
                  ref.read(showArchivedRoutineProvider.notifier).toggle(),
            ),
          ),
          if (showArchived)
            for (final item in board.archived)
              Padding(
                key: ValueKey('routine-archived-${item.id}'),
                padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: TfSpacing.s3,
                  runSpacing: TfSpacing.s2,
                  children: [
                    Icon(habitIcon(item.icon), size: TfIcons.dense),
                    Text(item.name, style: theme.textTheme.titleSmall),
                    TfButton.secondary(
                      label: l10n.routineUnarchive,
                      onPressed: () => actions.unarchive(item),
                    ),
                    TfButton.tertiary(
                      label: l10n.routineMenuDelete,
                      onPressed: () => actions.delete(item),
                    ),
                  ],
                ),
              ),
        ],
      ],
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
          color: TfColorSet.of(context).textSecondary,
        );
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: TfSpacing.s5,
        vertical: TfSpacing.s3,
      ),
      child: Row(
        children: [
          SizedBox(
            width: _controlWidth,
            child: Text(l10n.routineColToday, style: style),
          ),
          Expanded(child: Text(l10n.routineColItem, style: style)),
          SizedBox(
            width: _streakWidth,
            child: Text(l10n.routineColStreak, style: style),
          ),
          SizedBox(
            width: days * 18 + (days - 1) * TfSpacing.s2,
            child: Text(l10n.routineColDays(days), style: style),
          ),
          SizedBox(
            width: TfSpacing.s3 + TfDensityScope.controlHeight(context),
          ),
        ],
      ),
    );
  }
}

class _ItemRow extends ConsumerWidget {
  const _ItemRow({
    super.key,
    required this.model,
    required this.wide,
    required this.historyDays,
    required this.showHistory,
    required this.pending,
    required this.actions,
    required this.onEditValue,
    required this.menu,
  });

  final RoutineItemModel model;
  final bool wide;
  final int historyDays;
  final bool showHistory;
  final Map<String, PendingRoutineValue> pending;
  final RoutineActions actions;
  final Future<void> Function(RoutineItemModel model) onEditValue;
  final Widget menu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final item = model.item;
    final entry = pending[routineKey(item.id, model.date)];
    final shown = entry?.value ?? model.value;
    final control = RoutineControl(
      model: model,
      shown: shown,
      pending: (entry?.inFlight ?? 0) > 0,
      onToggle: () => actions.toggle(model),
      onStep: (d) => actions.step(model, d),
      onEdit: () => onEditValue(model),
    );
    final name = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(
              habitIcon(item.icon),
              size: TfIcons.dense,
              color: entityColour(item.colour) ?? c.textSecondary,
            ),
            const SizedBox(width: TfSpacing.s3),
            Expanded(child: Text(item.name, style: theme.textTheme.titleSmall)),
          ],
        ),
        if (model.isCounter)
          Padding(
            padding: const EdgeInsets.only(top: TfSpacing.s1),
            child: Text(
              l10n.routineTargetText(item.target),
              style: theme.textTheme.bodySmall?.copyWith(
                color: c.textSecondary,
              ),
            ),
          ),
      ],
    );
    final strip = RoutineStrip(
      cells: model.history(historyDays),
      selected: dateTimeOf(model.date),
      target: item.target,
      onDay: (cell) {
        final today = ref.read(todayProvider);
        ref
            .read(routineDateProvider.notifier)
            .goTo(cell.date == today ? null : cell.date);
      },
    );

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: TfSpacing.s5,
        vertical: TfSpacing.s4,
      ),
      child: wide
          ? Row(
              children: [
                SizedBox(
                  width: _controlWidth,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: control,
                  ),
                ),
                Expanded(child: name),
                SizedBox(
                  width: _streakWidth,
                  child: Text(
                    l10n.routineStreakDays(model.streak),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                Semantics(
                  container: true,
                  label: l10n.routineStripLabel(item.name, historyDays),
                  child: strip,
                ),
                const SizedBox(width: TfSpacing.s3),
                menu,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: name),
                    menu,
                  ],
                ),
                const SizedBox(height: TfSpacing.s2),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: TfSpacing.s4,
                  children: [
                    control,
                    Text(
                      l10n.routineStreakDays(model.streak),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
                if (showHistory) ...[
                  const SizedBox(height: TfSpacing.s3),
                  Semantics(
                    container: true,
                    label: l10n.routineStripLabel(item.name, historyDays),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: strip,
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

/// First use: how the routine differs from habits, with starters.
class _Empty extends StatelessWidget {
  const _Empty({required this.actions});

  final RoutineActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final starters = [
      (l10n.routineStarterWater, 'bolt'),
      (l10n.routineStarterVitamins, 'star'),
      (l10n.routineStarterStretch, 'directions_run'),
    ];
    return Column(
      key: const ValueKey('routine-empty'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TfEmptyState.firstUse(
          icon: TfIcons.timeOfDay,
          title: l10n.routineEmptyTitle,
          message: l10n.routineEmptyBody,
          actionLabel: l10n.routineEmptyAction,
          onAction: () => openRoutineItemForm(context),
          secondaryLabel: l10n.routineEmptyHabits,
          onSecondary: () => const HabitsRoute().go(context),
        ),
        const SizedBox(height: TfSpacing.s5),
        Semantics(
          header: true,
          child: Text(
            l10n.routineStartersTitle,
            style: theme.textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: TfSpacing.s3),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            for (final (name, icon) in starters)
              // The row is already a button and the plus carries "add"
              // (P13-T06); a screen reader still hears "Add <name>".
              TfButton.secondary(
                label: name,
                icon: TfIcons.add,
                semanticLabel: l10n.routineStarterAdd(name),
                onPressed: () => actions.addStarter(name, icon),
              ),
          ],
        ),
      ],
    );
  }
}
