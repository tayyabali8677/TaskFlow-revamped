/// Assignee, votes and story points in the task detail (S-08, P7-T07).
///
/// The assignee and the story points are columns of the task, so their writes
/// go through the panel's queue ([OwnTaskWrite]) and an Undo goes through it
/// too. Votes live in their own table. Each row isolates its own errors.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../core/errors/error_reporter.dart';
import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/p7_providers.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_router.dart';
import '../projects/undo_toaster.dart';
import '../tasks/detail/own_task_write.dart';
import '../tasks/tasks_providers.dart';
import 'people_providers.dart';

/// The story point sizes the old app offered.
const List<int> storyPointSizes = [1, 2, 3, 5, 8, 13];

class TaskPeopleSection extends ConsumerWidget {
  const TaskPeopleSection({
    super.key,
    required this.taskId,
    required this.ownWrite,
  });

  final String taskId;
  final OwnTaskWrite ownWrite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Column(
      key: const ValueKey('task-people-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.peoplePanelTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: TfSpacing.s3),
        _AssigneeRow(taskId: taskId, ownWrite: ownWrite),
        const SizedBox(height: TfSpacing.s4),
        _PointsRow(taskId: taskId, ownWrite: ownWrite),
        const SizedBox(height: TfSpacing.s4),
        _VotesRow(taskId: taskId),
      ],
    );
  }
}

class _AssigneeRow extends ConsumerStatefulWidget {
  const _AssigneeRow({required this.taskId, required this.ownWrite});

  final String taskId;
  final OwnTaskWrite ownWrite;

  @override
  ConsumerState<_AssigneeRow> createState() => _AssigneeRowState();
}

class _AssigneeRowState extends ConsumerState<_AssigneeRow> {
  final _newName = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _newName.dispose();
    super.dispose();
  }

  /// Gives the task to [personId] (null: nobody) with a guarded Undo.
  Future<void> _assign(String? personId) async {
    final l10n = context.l10n;
    final repo = ref.read(assigneeRepositoryProvider);
    final tasks = ref.read(taskRepositoryProvider);
    final toaster = UndoToaster(context, ref);
    final own = widget.ownWrite;
    final id = widget.taskId;
    AssignChange? change;
    final ok = await runWrite(
      context,
      ref,
      where: 'detail.assign',
      message: l10n.peopleAssignFailed,
      write: () => own(() async {
        change = await repo.assign(id, personId);
        return change?.hlc;
      }),
    );
    final done = change;
    if (!ok || done == null) return;
    toaster.show(
      message: personId == null ? l10n.peopleUnassigned : l10n.peopleAssigned,
      debugLabel: 'detail.assign',
      undo: () async {
        var applied = false;
        await own(() async {
          applied = await repo.undoAssign(done);
          return applied ? (await tasks.find(id))?.hlc : null;
        });
        if (!applied) throw const UndoRefused();
      },
    );
  }

  Future<void> _createAndAssign(List<AssigneeRow> all) async {
    final l10n = context.l10n;
    final name = _newName.text.trim();
    if (name.isEmpty) return;
    if (all.any((p) => p.name.trim().toLowerCase() == name.toLowerCase())) {
      setState(() => _error = l10n.peopleErrorNameTaken(name));
      return;
    }
    final repo = ref.read(assigneeRepositoryProvider);
    final reporter = ref.read(errorReporterProvider);
    try {
      final person = await repo.create(name: name);
      _newName.clear();
      if (mounted) setState(() => _error = null);
      if (mounted) await _assign(person.id);
    } on Object catch (error, stack) {
      reporter.report(error, stack, where: 'detail.person.create');
      if (mounted) setState(() => _error = l10n.peopleAssignFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final people = ref.watch(peopleProvider);
    final task = ref.watch(taskByIdProvider(widget.taskId));
    return ErrorBoundary<PeopleList>(
      value: people,
      level: ErrorBoundaryLevel.component,
      reportAs: 'TaskAssigneeRow',
      onRetry: () => ref.invalidate(peopleProvider),
      loading: (_) => TfSkeletonList(
        semanticLabel: l10n.commonLoading,
        rows: 1,
      ),
      data: (context, list) {
        // A task pointing at a deleted person reads as unassigned.
        final current = list.byId(task.value?.assigneeId);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TfFormField(
              label: l10n.peopleAssigneeLabel,
              reserveErrorSpace: false,
              child: TfSelect<String>(
                key: const ValueKey('assignee-select'),
                semanticLabel: l10n.peopleAssigneeLabel,
                sheetTitle: l10n.peopleAssigneeLabel,
                emptyMessage: l10n.peopleNone,
                value: current?.id ?? '',
                options: [
                  TfSelectOption(value: '', label: l10n.peopleUnassignedOption),
                  for (final p in list.people)
                    TfSelectOption(value: p.id, label: p.name),
                ],
                onChanged: (v) => _assign(v.isEmpty ? null : v),
              ),
            ),
            const SizedBox(height: TfSpacing.s2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TfTextField(
                    key: const ValueKey('assignee-new'),
                    controller: _newName,
                    hintText: l10n.peopleNewHint,
                    semanticLabel: l10n.peopleNewHint,
                    errorText: _error,
                    reserveErrorSpace: false,
                    onSubmitted: (_) => _createAndAssign(list.people),
                  ),
                ),
                const SizedBox(width: TfSpacing.s2),
                TfButton.secondary(
                  label: l10n.peopleNewAdd,
                  onPressed: () => _createAndAssign(list.people),
                ),
              ],
            ),
            TfButton.tertiary(
              label: l10n.peopleManage,
              onPressed: () => context.go(
                '${destinationPath(TfDestination.settings)}/$peoplePath',
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PointsRow extends ConsumerWidget {
  const _PointsRow({required this.taskId, required this.ownWrite});

  final String taskId;
  final OwnTaskWrite ownWrite;

  Future<void> _set(BuildContext context, WidgetRef ref, int? points) async {
    final l10n = context.l10n;
    final repo = ref.read(sprintRepositoryProvider);
    final tasks = ref.read(taskRepositoryProvider);
    final toaster = UndoToaster(context, ref);
    ({int? previous, String hlc})? change;
    final ok = await runWrite(
      context,
      ref,
      where: 'detail.points',
      message: l10n.peoplePointsFailed,
      write: () => ownWrite(() async {
        change = await repo.setStoryPoints(taskId, points);
        return change?.hlc;
      }),
    );
    final done = change;
    if (!ok || done == null) return;
    toaster.show(
      message: points == null
          ? l10n.peoplePointsCleared
          : l10n.peoplePointsSet(points),
      debugLabel: 'detail.points',
      undo: () async {
        var applied = false;
        await ownWrite(() async {
          // Only while nobody touched the task since.
          final row = await tasks.find(taskId);
          if (row == null || row.hlc != done.hlc) return null;
          final back = await repo.setStoryPoints(taskId, done.previous);
          applied = true;
          return back?.hlc;
        });
        if (!applied) throw const UndoRefused();
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final task = ref.watch(taskByIdProvider(taskId));
    return ErrorBoundary<TaskRow?>(
      value: task,
      level: ErrorBoundaryLevel.component,
      reportAs: 'TaskPointsRow',
      onRetry: () => ref.invalidate(taskByIdProvider(taskId)),
      loading: (_) =>
          TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 1),
      data: (context, row) {
        final points = row?.storyPoints;
        final sizes = [
          ...storyPointSizes,
          if (points != null && !storyPointSizes.contains(points)) points,
        ]..sort();
        return TfFormField(
          label: l10n.peoplePointsLabel,
          reserveErrorSpace: false,
          child: TfSelect<int>(
            key: const ValueKey('points-select'),
            semanticLabel: l10n.peoplePointsLabel,
            sheetTitle: l10n.peoplePointsLabel,
            emptyMessage: l10n.peopleNone,
            value: points ?? -1,
            options: [
              TfSelectOption(value: -1, label: l10n.peoplePointsNone),
              for (final s in sizes) TfSelectOption(value: s, label: '$s'),
            ],
            onChanged: (v) => _set(context, ref, v < 0 ? null : v),
          ),
        );
      },
    );
  }
}

class _VotesRow extends ConsumerWidget {
  const _VotesRow({required this.taskId});

  final String taskId;

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool mine) async {
    final l10n = context.l10n;
    final repo = ref.read(voteRepositoryProvider);
    final toaster = UndoToaster(context, ref);
    VoteChange? change;
    final ok = await runWrite(
      context,
      ref,
      where: 'detail.vote',
      message: l10n.peopleVoteFailed,
      write: () async {
        change = mine ? await repo.remove(taskId) : await repo.add(taskId);
      },
    );
    final done = change;
    if (!ok || done == null) return;
    toaster.show(
      message: done.added ? l10n.peopleVoteAdded : l10n.peopleVoteRemoved,
      debugLabel: 'detail.vote',
      undo: () async {
        if (!await repo.undo(done)) throw const UndoRefused();
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final votes = ref.watch(taskVotesProvider(taskId));
    return ErrorBoundary<TaskVotes>(
      value: votes,
      level: ErrorBoundaryLevel.component,
      reportAs: 'TaskVotesRow',
      onRetry: () => ref.invalidate(taskVotesProvider(taskId)),
      loading: (_) =>
          TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 1),
      data: (context, v) => Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: TfSpacing.s4,
        runSpacing: TfSpacing.s2,
        children: [
          Semantics(
            label: l10n.peopleVotesCount(v.count),
            excludeSemantics: true,
            child: Text(
              l10n.peopleVotesCount(v.count),
              key: const ValueKey('votes-count'),
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
          TfButton.secondary(
            key: const ValueKey('vote-toggle'),
            label: v.mine ? l10n.peopleVoteRemove : l10n.peopleVoteAdd,
            onPressed: () => _toggle(context, ref, v.mine),
          ),
        ],
      ),
    );
  }
}
