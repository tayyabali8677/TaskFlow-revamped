/// Today on real data (S-01, reduced; app scaffold spec section 6).
///
/// Tasks due today or overdue, straight from the database and live: complete
/// one and it leaves the list. No row of identical stat cards, no quote, no
/// sparkle (docs/design/README.md "Do not copy from the images"): one lead
/// card and quiet panels around the tasks (P12, Today v2), in the layout the
/// person chose (Simple, Balanced, Full dashboard or Custom). The signature
/// detail is the short rule beside the date, drawn in the palette's signal
/// because it marks today.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../shell/android_shell.dart' show androidFabSize;
import '../../shell/page_column.dart';
import '../daily_note/daily_note_link.dart';
import '../dashboard/dashboard_board.dart';
import '../dashboard/dashboard_model.dart';
import '../onboarding/demo_banner.dart';
import '../settings/data_backup/backup_age_notice.dart';
import '../recurrence/occurrence_model.dart';
import '../recurrence/occurrence_providers.dart';
import '../recurrence/occurrence_section.dart';
import '../ritual/ritual_today_card.dart';
import '../routine/routine_mini_widget.dart';
import 'today_providers.dart';

/// Space kept below the last row on a phone so it scrolls clear of the add
/// button: its size, the scaffold's 16px margin, and a further 16px of air.
const double _fabClearance = androidFabSize + TfSpacing.s5 + TfSpacing.s5;

/// The today rule beside the date (docs/design/README.md signature detail).
const double _accentRuleWidth = 24;
const double _accentRuleHeight = 2;

/// Window width from which a task row shows its priority as a pill with the
/// level's word.
const double _pillWidth = 600;

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;

    final bottom = width < 600
        ? _fabClearance + MediaQuery.paddingOf(context).bottom
        : TfSpacing.s7;

    return PageColumn(
      maxWidth: dashboardColumnMaxWidth,
      child: ListView(
        key: const ValueKey(TfDestination.today),
        padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, bottom),
        children: [
          const _Header(),
          const SizedBox(height: TfSpacing.s5),
          const DemoDataBanner(),
          // Says how old the last backup is, only when that is worth
          // saying (P13-T03).
          const BackupAgeBanner(),
          // A preset over a stored Custom layout offers the way back.
          const TodayPresetNote(),
          // The panels of the chosen layout (P12-T06), or the widgets the
          // person arranged, in their order (P7-T29).
          const DashboardBoard(builtin: _panel, twoPane: true),
        ],
      ),
    );
  }

  /// The panels Today always had.
  static Widget _panel(BuildContext context, DashboardKind kind) =>
      switch (kind) {
        DashboardKind.quickAdd => const Padding(
            padding: EdgeInsets.only(bottom: TfSpacing.s5),
            child: _QuickAdd(),
          ),
        DashboardKind.routine => const RoutineMiniWidget(),
        DashboardKind.tasks => const _TasksPanel(),
        // Last, so it never pushes the day's tasks down (see the layout
        // tests at 360 px and 2x text).
        DashboardKind.rituals => const Padding(
            padding: EdgeInsets.only(top: TfSpacing.s6),
            child: RitualTodayCard(),
          ),
        _ => const SizedBox.shrink(),
      };
}

/// The day's tasks: overdue, due today and the occurrences of repeating
/// tasks, or the right empty state.
class _TasksPanel extends ConsumerWidget {
  const _TasksPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(todayDataProvider);
    // Occurrences of repeating tasks share the page; the page is loading until
    // both are known, so it never flashes a false "nothing due".
    final occurrences = ref.watch(occurrenceListProvider(SmartView.today));
    final hasSeries =
        ref.watch(recurrenceSeriesProvider).value?.isNotEmpty ?? false;
    return data.when(
      skipLoadingOnReload: true,
      loading: () => const _Loading(),
      error: (error, _) => const _LoadError(),
      data: (today) => !occurrences.hasValue && !occurrences.hasError
          ? const _Loading()
          : _Body(
              data: today,
              occurrences: occurrences.value ?? OccurrenceList.none,
              hasSeries: hasSeries,
            ),
    );
  }
}

/// "Today" in Tinos, then the short copper rule and the date.
class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    final date = DateTime(today.year, today.month, today.day);
    // The one true display moment: a wide window gets the large serif title.
    final wide = MediaQuery.sizeOf(context).width >= 960;

    final titleAndDate = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: TfSpacing.s5,
      runSpacing: TfSpacing.s2,
      children: [
        Semantics(
          header: true,
          child: Text(
            context.l10n.todayTitle,
            style: wide
                ? theme.textTheme.displayLarge
                : theme.textTheme.headlineLarge,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // The signature detail: marks "today", and nothing else, in the
            // palette's signal (the today label use of TOKENS section 21).
            ExcludeSemantics(
              child: Container(
                key: const ValueKey('today-rule'),
                width: _accentRuleWidth,
                height: _accentRuleHeight,
                color: TfPaletteTheme.of(context).signal.fill(c),
              ),
            ),
            const SizedBox(width: TfSpacing.s3),
            Flexible(
              child: Text(
                context.l10n.todayDate(date),
                style:
                    theme.textTheme.bodyLarge?.copyWith(color: c.textSecondary),
              ),
            ),
          ],
        ),
      ],
    );
    // On a phone the three actions are icon buttons beside the title, so the
    // header is one row. A wide window keeps the words, and so does large
    // text, where the title and three icons no longer share a phone's width.
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    if (MediaQuery.sizeOf(context).width < 600 && scale <= 1.3) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    context.l10n.todayTitle,
                    style: theme.textTheme.headlineLarge,
                  ),
                ),
                Row(
                  children: [
                    ExcludeSemantics(
                      child: Container(
                        key: const ValueKey('today-rule'),
                        width: _accentRuleWidth,
                        height: _accentRuleHeight,
                        color: TfPaletteTheme.of(context).signal.fill(c),
                      ),
                    ),
                    const SizedBox(width: TfSpacing.s3),
                    Flexible(
                      child: Text(
                        context.l10n.todayDate(date),
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: c.textSecondary),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const DailyNoteLink(compact: true),
          const TodayLayoutButton(compact: true),
          const DashboardEditToggle(compact: true),
        ],
      );
    }
    // "Customise" sits at the far end of the row, not after the date.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: TfSpacing.s5,
      runSpacing: TfSpacing.s2,
      children: [
        titleAndDate,
        const Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: TfSpacing.s2,
          children: [
            DailyNoteLink(),
            TodayLayoutButton(),
            DashboardEditToggle(),
          ],
        ),
      ],
    );
  }
}

/// One field and one button that create a task due today.
class _QuickAdd extends ConsumerStatefulWidget {
  const _QuickAdd();

  @override
  ConsumerState<_QuickAdd> createState() => _QuickAddState();
}

class _QuickAddState extends ConsumerState<_QuickAdd> {
  final _controller = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _controller.text.trim();
    if (title.isEmpty || _busy) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final failed = context.l10n.todayQuickAddFailed;
    setState(() => _busy = true);
    try {
      await ref.read(taskRepositoryProvider).create(
            title: title,
            dueDate: ref.read(todayProvider),
          );
      if (!mounted) return;
      _controller.clear();
    } on Object {
      messenger?.showSnackBar(SnackBar(content: Text(failed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TfTextField(
            controller: _controller,
            hintText: l10n.todayQuickAddHint,
            semanticLabel: l10n.todayQuickAddLabel,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
          ),
        ),
        const SizedBox(width: TfSpacing.s3),
        TfButton.primary(
          label: l10n.todayQuickAddButton,
          onPressed: _busy ? null : _submit,
        ),
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(TfSpacing.s7),
      child: Center(
        child: CircularProgressIndicator(
          semanticsLabel: context.l10n.commonLoading,
        ),
      ),
    );
  }
}

class _LoadError extends ConsumerWidget {
  const _LoadError();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return _Message(
      title: l10n.todayLoadErrorTitle,
      body: l10n.todayLoadError,
      action: TfButton.secondary(
        label: l10n.todayRetry,
        onPressed: () {
          ref
            ..invalidate(openDueTasksProvider)
            ..invalidate(completedTodayCountProvider)
            ..invalidate(hasAnyTaskProvider);
        },
      ),
    );
  }
}

/// A title, a sentence, and optionally one action: the shape shared by the
/// empty and error states.
class _Message extends StatelessWidget {
  const _Message({required this.title, required this.body, this.action});

  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TfSpacing.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.labelLarge),
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(
            body,
            style: theme.textTheme.bodyLarge?.copyWith(color: c.textSecondary),
          ),
          if (action != null) ...[
            const SizedBox(height: TfSpacing.s5),
            action!,
          ],
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.data,
    this.occurrences = OccurrenceList.none,
    this.hasSeries = false,
  });

  final TodayData data;

  /// Open occurrences of repeating tasks due today or earlier.
  final OccurrenceList occurrences;

  /// Any repeating task exists (so the page is not a first-use page).
  final bool hasSeries;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final empty = data.empty;
    if (empty != null && occurrences.isEmpty) {
      return switch (empty) {
        TodayEmpty.firstUse when hasSeries => _Message(
            title: l10n.todayEmptyNothingDueTitle,
            body: l10n.todayEmptyNothingDue,
          ),
        TodayEmpty.firstUse => _Message(
            title: l10n.todayEmptyNewTitle,
            body: l10n.todayEmptyNew,
          ),
        TodayEmpty.nothingDue => _Message(
            title: l10n.todayEmptyNothingDueTitle,
            body: l10n.todayEmptyNothingDue,
          ),
        TodayEmpty.allDone => _Message(
            title: l10n.todayAllDoneTitle,
            body: l10n.todayAllDone,
          ),
      };
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data.overdue.isNotEmpty)
          _Section(
            title: l10n.todayOverdue,
            tasks: data.overdue,
            showDueDate: true,
          ),
        if (data.overdue.isNotEmpty && data.dueToday.isNotEmpty)
          const SizedBox(height: TfSpacing.s6),
        if (data.dueToday.isNotEmpty)
          _Section(title: l10n.todayDueToday, tasks: data.dueToday),
        if (!occurrences.isEmpty) ...[
          if (data.overdue.isNotEmpty || data.dueToday.isNotEmpty)
            const SizedBox(height: TfSpacing.s6),
          OccurrenceColumn(
            title: l10n.occSectionTitle,
            items: occurrences.items,
            older: occurrences.older,
          ),
        ],
      ],
    );
  }
}

/// A section heading at label size in Inter (not serif), a quiet count, and the
/// rows.
class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.tasks,
    this.showDueDate = false,
  });

  final String title;
  final List<TaskRow> tasks;
  final bool showDueDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: TfSpacing.s3,
            children: [
              Text(
                title,
                style: theme.textTheme.labelLarge
                    ?.copyWith(color: c.textSecondary),
              ),
              Text(
                context.l10n.todayTaskCount(tasks.length),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: TfSpacing.s2),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.borderDivider)),
          ),
          child: Column(
            children: [
              for (final task in tasks)
                _TaskRow(
                  key: ValueKey(task.id),
                  task: task,
                  showDueDate: showDueDate,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TaskRow extends ConsumerStatefulWidget {
  const _TaskRow({super.key, required this.task, required this.showDueDate});

  final TaskRow task;
  final bool showDueDate;

  @override
  ConsumerState<_TaskRow> createState() => _TaskRowState();
}

class _TaskRowState extends ConsumerState<_TaskRow> {
  /// True from the tap until the write settles. The row normally disappears
  /// first, because the live query drops it. If the write fails the box
  /// visibly unchecks again (OVR 4.3).
  bool _pending = false;

  Future<void> _complete() async {
    if (_pending) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final failed = context.l10n.todayCompleteFailed;
    setState(() => _pending = true);
    try {
      await ref
          .read(taskRepositoryProvider)
          .setStatus(widget.task.id, TaskStatus.completed);
    } on Object {
      messenger?.showSnackBar(SnackBar(content: Text(failed)));
      if (mounted) setState(() => _pending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final c = TfColorSet.of(context);
    final l10n = context.l10n;
    final caption = Theme.of(context).textTheme.bodySmall;
    final projectId = task.projectId;
    final project =
        projectId == null ? null : ref.watch(projectNameProvider(projectId));
    final projectName = project?.value;
    final due = task.dueDate;

    final meta = <Widget>[
      if (task.status == TaskStatus.inProgress)
        TfStatusIndicator.pill(
          tone: TfStatusTone.inProgress,
          label: l10n.tasklistStatusInProgress,
        ),
      if (projectName != null) Text(projectName, style: caption),
      if (widget.showDueDate && due != null)
        Text(
          l10n.todayDueOn(DateTime(due.year, due.month, due.day)),
          style: caption?.copyWith(color: c.textSecondary),
        ),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.borderDivider)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TfCheckbox(
                    value: _pending,
                    label: task.title,
                    onChanged: _pending ? null : (_) => _complete(),
                  ),
                  if (meta.isNotEmpty)
                    Padding(
                      // Aligns the caption under the title, past the 20px box
                      // and its gap.
                      padding: const EdgeInsetsDirectional.only(
                        start: TfCheckbox.boxSize + TfSpacing.s3,
                        bottom: TfSpacing.s2,
                      ),
                      child: Wrap(
                        spacing: TfSpacing.s4,
                        runSpacing: TfSpacing.s1,
                        children: meta,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: TfSpacing.s3),
            Padding(
              padding: const EdgeInsets.only(top: TfSpacing.s3),
              // P12-T03: a bolder glyph with its word in a pill where the row
              // has room; the 20 px glyph alone on a narrow one (its shape
              // still carries the level).
              child: MediaQuery.sizeOf(context).width >= _pillWidth
                  ? TfPriorityIndicator.pill(
                      level: _level(task.priority),
                      label: _levelName(l10n, task.priority),
                      semanticLabel:
                          l10n.priorityLabel(_levelName(l10n, task.priority)),
                    )
                  : TfPriorityIndicator(
                      size: TfIcons.dense,
                      level: _level(task.priority),
                      semanticLabel:
                          l10n.priorityLabel(_levelName(l10n, task.priority)),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

TfPriorityLevel _level(Priority p) => switch (p) {
      Priority.veryHigh => TfPriorityLevel.veryHigh,
      Priority.high => TfPriorityLevel.high,
      Priority.medium => TfPriorityLevel.medium,
      Priority.low => TfPriorityLevel.low,
      Priority.veryLow => TfPriorityLevel.veryLow,
    };

String _levelName(AppLocalizations l10n, Priority p) => switch (p) {
      Priority.veryHigh => l10n.priorityVeryHigh,
      Priority.high => l10n.priorityHigh,
      Priority.medium => l10n.priorityMedium,
      Priority.low => l10n.priorityLow,
      Priority.veryLow => l10n.priorityVeryLow,
    };
