/// Habits (S-36): the daily habit surface.
///
/// A list of habits with today's check, current and best streak, the recent
/// completion rate and a strip of recent days. Check off today, check off or
/// remove a past day, skip a day with a reason, add, edit, archive, reorder
/// and delete. Streaks and rates are derived from the history on every read
/// (`tf_domain` habit statistics), never stored.
///
/// A check-off shows at once and, if the write fails, goes back visibly with a
/// toast (SI S-36 "Error"). Every write and its guarded Undo live in
/// `habit_actions.dart`.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/providers.dart' show todayProvider;
import '../../l10n/l10n.dart';
import '../projects/entity_menu.dart';
import '../../router/app_routes.dart';
import 'challenge_form.dart';
import 'day_dialog.dart';
import 'habit_actions.dart';
import 'habit_form.dart';
import 'habit_labels.dart';
import 'habit_model.dart';
import 'habit_row.dart';
import 'habit_widgets.dart';
import 'habits_providers.dart';

/// Widest the habits column grows.
const double _maxWidth = 1400;

class HabitsScreen extends ConsumerStatefulWidget {
  const HabitsScreen({super.key});

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  late final HabitActions _actions = HabitActions(context, ref);

  Future<void> _dayDialog(HabitRowModel model, LocalDate initial) async {
    final choice = await showDayDialog(context, model: model, initial: initial);
    if (choice == null || !mounted) return;
    await _actions.applyChoice(model, choice);
  }

  List<TfMenuEntry> _menu(
    BuildContext context,
    HabitRowModel model,
    List<HabitRowModel> all,
    int index,
  ) {
    final l10n = context.l10n;
    final ids = [for (final m in all) m.habit.id];
    return [
      TfMenuItem(
        label: l10n.habitsMenuDetail,
        icon: TfIcons.chevronRight,
        onSelected: () => HabitDetailRoute(model.habit.id).push(this.context),
      ),
      TfMenuItem(
        label: l10n.habitsMenuDay,
        icon: TfIcons.skip,
        onSelected: () => _dayDialog(model, model.today),
      ),
      TfMenuItem(
        label: l10n.habitsMenuChallenge,
        icon: TfIcons.timerStart,
        onSelected: () => openChallengeForm(this.context, habit: model.habit),
      ),
      TfMenuItem(
        label: l10n.habitsMenuEdit,
        icon: TfIcons.edit,
        onSelected: () => openHabitForm(this.context, habit: model.habit),
      ),
      TfMenuItem(
        label: l10n.habitsMenuMoveUp,
        icon: TfIcons.moveUp,
        onSelected: index == 0 ? null : () => _actions.moveBy(ids, index, -1),
      ),
      TfMenuItem(
        label: l10n.habitsMenuMoveDown,
        icon: TfIcons.moveDown,
        onSelected: index == all.length - 1
            ? null
            : () => _actions.moveBy(ids, index, 1),
      ),
      const TfMenuDivider(),
      TfMenuItem(
        label: l10n.habitsMenuArchive,
        icon: TfIcons.archive,
        onSelected: () => _actions.archive(model.habit),
      ),
      TfMenuItem(
        label: l10n.habitsMenuDelete,
        icon: TfIcons.delete,
        destructive: true,
        onSelected: () => _actions.delete(model.habit),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final board = ref.watch(habitBoardProvider);
    ref.listen(habitBoardProvider, (_, next) {
      if (next.hasValue) ref.read(pendingChecksProvider.notifier).settle();
    });
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: ListView(
          key: const ValueKey(TfDestination.habits),
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, TfSpacing.s8),
          children: [
            _Header(
              onAdd: () => openHabitForm(context),
              onRoutine: () => const RoutineRoute().go(context),
              onWellness: () => const WellnessRoute().go(context),
              onGoals: () => const GoalsRoute().go(context),
              onProgress: () => const RpgRoute().go(context),
            ),
            const SizedBox(height: TfSpacing.s5),
            board.when(
              skipLoadingOnReload: true,
              loading: () => TfSkeletonList(
                semanticLabel: l10n.commonLoading,
                rows: 4,
                twoLines: true,
              ),
              error: (error, _) => TfErrorState.component(
                title: l10n.habitsLoadErrorTitle,
                message: l10n.habitsLoadError,
                retryLabel: l10n.habitsRetry,
                onRetry: () => ref.invalidate(habitBoardProvider),
              ),
              data: (data) => data.isEmpty
                  ? _Empty(actions: _actions)
                  : _Body(
                      board: data,
                      menuFor: _menu,
                      onToggle: _actions.toggleDay,
                      onUnarchive: _actions.unarchive,
                      onDelete: _actions.delete,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.onAdd,
    required this.onRoutine,
    required this.onWellness,
    required this.onGoals,
    required this.onProgress,
  });

  final VoidCallback onAdd;
  final VoidCallback onRoutine;
  final VoidCallback onWellness;
  final VoidCallback onGoals;
  final VoidCallback onProgress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: TfSpacing.s4,
      runSpacing: TfSpacing.s3,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.habitsTitle, style: theme.textTheme.headlineLarge),
        ),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            TfButton.tertiary(
              label: l10n.habitsRoutineLink,
              onPressed: onRoutine,
            ),
            TfButton.tertiary(
              label: l10n.wellTitle,
              onPressed: onWellness,
            ),
            TfButton.tertiary(
              label: l10n.goalsTitle,
              onPressed: onGoals,
            ),
            TfButton.tertiary(
              key: const ValueKey('habits-progress'),
              label: l10n.rpgOpenFromHabits,
              onPressed: onProgress,
            ),
            TfButton.primary(label: l10n.habitsAdd, onPressed: onAdd),
          ],
        ),
      ],
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.board,
    required this.menuFor,
    required this.onToggle,
    required this.onUnarchive,
    required this.onDelete,
  });

  final HabitBoard board;
  final List<TfMenuEntry> Function(
    BuildContext context,
    HabitRowModel model,
    List<HabitRowModel> all,
    int index,
  ) menuFor;
  final Future<void> Function(HabitRowModel model, LocalDate date) onToggle;
  final Future<void> Function(HabitRow habit) onUnarchive;
  final Future<bool> Function(HabitRow habit) onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final pending = ref.watch(pendingChecksProvider);
    final showArchived = ref.watch(showArchivedHabitsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StreakNudge(board: board),
        _Summary(board: board),
        const SizedBox(height: TfSpacing.s5),
        if (board.active.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: TfSpacing.s6),
            child: Text(
              l10n.habitsAllArchived,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: c.textSecondary,
                  ),
            ),
          )
        else
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.borderDivider),
              borderRadius: BorderRadius.circular(TfRadius.lg),
            ),
            child: LayoutBuilder(
              builder: (context, box) {
                final wide = habitRowIsWide(context, box.maxWidth);
                final days = habitStripDays(box.maxWidth, wide: wide);
                return Column(
                  children: [
                    if (wide) ...[
                      HabitTableHeader(stripDays: days),
                      Divider(height: 1, color: c.borderDivider),
                    ],
                    for (var i = 0; i < board.active.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: c.borderDivider),
                      HabitRowTile(
                        key: ValueKey('habit-${board.active[i].habit.id}'),
                        model: board.active[i],
                        pending: pending,
                        width: box.maxWidth,
                        onToggle: (d) => onToggle(board.active[i], d),
                        onOpen: () => HabitDetailRoute(board.active[i].habit.id)
                            .push(context),
                        menu: EntityMenuButton(
                          label: l10n.habitsMenuLabel(
                            board.active[i].habit.name,
                          ),
                          entriesBuilder: () => menuFor(
                              context, board.active[i], board.active, i),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        if (board.archived.isNotEmpty) ...[
          const SizedBox(height: TfSpacing.s5),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TfButton.tertiary(
              label: showArchived
                  ? l10n.habitsHideArchived
                  : l10n.habitsShowArchived(board.archived.length),
              onPressed: () =>
                  ref.read(showArchivedHabitsProvider.notifier).toggle(),
            ),
          ),
          if (showArchived) ...[
            const SizedBox(height: TfSpacing.s3),
            for (final habit in board.archived)
              _ArchivedRow(
                key: ValueKey('archived-${habit.id}'),
                habit: habit,
                onUnarchive: () => onUnarchive(habit),
                onDelete: () => onDelete(habit),
              ),
          ],
        ],
      ],
    );
  }
}

/// One line of today's picture: how many due habits are done, how many
/// streaks run, how many habits are archived. No stat cards.
/// The day "Hide for today" was pressed. Not stored: tomorrow is a new day.
class StreakNudgeHidden extends Notifier<LocalDate?> {
  @override
  LocalDate? build() => null;

  void hide(LocalDate day) => state = day;
}

final streakNudgeHiddenProvider =
    NotifierProvider<StreakNudgeHidden, LocalDate?>(StreakNudgeHidden.new);

/// "Streak at risk", said as what checking it off does (P13-T03): the next
/// day number, never a countdown, a threat or a lost-streak warning. Only for
/// habits that are due today, not done or skipped, and have a run going.
/// Hidden for the rest of the day with one button.
class _StreakNudge extends ConsumerWidget {
  const _StreakNudge({required this.board});

  final HabitBoard board;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    if (ref.watch(streakNudgeHiddenProvider) == today) {
      return const SizedBox.shrink();
    }
    final atRisk = [
      for (final m in board.active)
        if (m.atRisk) m,
    ];
    if (atRisk.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final message = atRisk.length == 1
        ? l10n.habitsNudgeOne(
            atRisk.single.habit.name,
            atRisk.single.streak.current + 1,
          )
        : l10n.habitsNudgeMany(atRisk.length);
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s4),
      child: Semantics(
        liveRegion: true,
        container: true,
        child: TfBanner(
          key: const ValueKey('habits-streak-nudge'),
          message: message,
          onDismiss: () =>
              ref.read(streakNudgeHiddenProvider.notifier).hide(today),
          dismissLabel: l10n.habitsNudgeHide,
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.board});

  final HabitBoard board;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final due = board.dueToday;
    final done = board.doneToday;
    final headline = due == 0
        ? l10n.habitsSummaryNoneDue
        : l10n.habitsSummaryToday(done, due);
    final detail = [
      l10n.habitsSummaryStreaks(board.activeStreaks),
      if (board.archived.isNotEmpty)
        l10n.habitsSummaryArchived(board.archived.length),
    ].join(l10n.habitsSummarySeparator);
    return Row(
      key: const ValueKey('habits-summary'),
      children: [
        ProgressRing(
          value: due == 0 ? 0 : done / due,
          size: 48,
          stroke: 5,
        ),
        const SizedBox(width: TfSpacing.s4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(headline, style: theme.textTheme.titleMedium),
              Text(
                detail,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ArchivedRow extends StatelessWidget {
  const _ArchivedRow({
    super.key,
    required this.habit,
    required this.onUnarchive,
    required this.onDelete,
  });

  final HabitRow habit;
  final VoidCallback onUnarchive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: TfSpacing.s3,
        runSpacing: TfSpacing.s2,
        children: [
          Icon(habitIcon(habit.icon), size: TfIcons.dense),
          TfBidiText(habit.name, style: Theme.of(context).textTheme.titleSmall),
          TfButton.secondary(
            label: l10n.habitsUnarchive,
            onPressed: onUnarchive,
          ),
          TfButton.tertiary(label: l10n.habitsMenuDelete, onPressed: onDelete),
        ],
      ),
    );
  }
}

/// First use: what habits are for, and starters to add in one tap rather than
/// a bare create button (SI S-36 "Empty").
class _Empty extends StatelessWidget {
  const _Empty({required this.actions});

  final HabitActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final starters = [
      (l10n.habitsStarterWater, 'bolt'),
      (l10n.habitsStarterWalk, 'directions_walk'),
      (l10n.habitsStarterRead, 'menu_book'),
      (l10n.habitsStarterStretch, 'directions_run'),
      (l10n.habitsStarterJournal, 'edit_note'),
    ];
    return Column(
      key: const ValueKey('habits-empty'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TfEmptyState.firstUse(
          icon: TfIcons.destination[TfDestination.habits]!,
          title: l10n.habitsEmptyTitle,
          message: l10n.habitsEmptyBody,
          actionLabel: l10n.habitsAdd,
          onAction: () => openHabitForm(context),
        ),
        const SizedBox(height: TfSpacing.s5),
        Semantics(
          header: true,
          child: Text(
            l10n.habitsStartersTitle,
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
                semanticLabel: l10n.habitsStarterAdd(name),
                onPressed: () => actions.addStarter(name, icon),
              ),
          ],
        ),
      ],
    );
  }
}
