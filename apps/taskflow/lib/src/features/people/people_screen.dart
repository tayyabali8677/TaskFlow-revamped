/// People (P7-T07): the single-user list of people a task can be given to
/// (D-05). Add, rename, give an avatar, delete. Deleting keeps the tasks and
/// unassigns them; the confirm says how many, and Undo links them back only
/// where the task was not changed since.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../core/errors/error_reporter.dart';
import '../../core/feedback/write_failed.dart';
import '../../core/undo/undo_service.dart';
import '../../di/p7_providers.dart';
import '../../l10n/l10n.dart';
import '../projects/undo_toaster.dart';
import '../settings/settings_page.dart';
import 'assignee_chip.dart';
import 'people_providers.dart';

const int personNameMax = 60;

String? validatePersonName(
  AppLocalizations l10n,
  String name,
  List<AssigneeRow> all, {
  String? exceptId,
}) {
  final t = name.trim();
  if (t.isEmpty) return l10n.peopleErrorNameRequired;
  if (t.length > personNameMax) {
    return l10n.peopleErrorNameTooLong(personNameMax);
  }
  for (final p in all) {
    if (p.id != exceptId && p.name.trim().toLowerCase() == t.toLowerCase()) {
      return l10n.peopleErrorNameTaken(p.name);
    }
  }
  return null;
}

class PeopleScreen extends ConsumerWidget {
  const PeopleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final people = ref.watch(peopleProvider);
    return SettingsPage(
      listKey: const ValueKey('people-list'),
      title: l10n.peopleTitle,
      backLabel: l10n.peopleBack,
      children: [
        ErrorBoundary<PeopleList>(
          value: people,
          level: ErrorBoundaryLevel.component,
          reportAs: 'PeopleScreen',
          onRetry: () => ref.invalidate(peopleProvider),
          loading: (_) =>
              TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 3),
          data: (context, list) => _Body(list: list),
        ),
      ],
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.list});

  final PeopleList list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    if (list.people.isEmpty) {
      return TfEmptyState.firstUse(
        title: l10n.peopleEmptyTitle,
        message: l10n.peopleEmptyBody,
        actionLabel: l10n.peopleAdd,
        onAction: () => showPersonDialog(context, all: list.people),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.peopleIntro, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: TfSpacing.s4),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: IntrinsicWidth(
            child: TfButton.primary(
              key: const ValueKey('people-add'),
              label: l10n.peopleAdd,
              onPressed: () => showPersonDialog(context, all: list.people),
            ),
          ),
        ),
        const SizedBox(height: TfSpacing.s4),
        for (final p in list.people)
          _PersonRow(
            key: ValueKey('person-${p.id}'),
            person: p,
            tasks: list.taskCounts[p.id] ?? 0,
            all: list.people,
          ),
      ],
    );
  }
}

class _PersonRow extends ConsumerWidget {
  const _PersonRow({
    super.key,
    required this.person,
    required this.tasks,
    required this.all,
  });

  final AssigneeRow person;
  final int tasks;
  final List<AssigneeRow> all;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final repo = ref.read(assigneeRepositoryProvider);
    final toaster = UndoToaster(context, ref);
    final count = await repo.deleteCount(person.id);
    if (!context.mounted) return;
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.peopleDeleteTitle(person.name),
      message: l10n.peopleDeleteMessage,
      confirmLabel: l10n.peopleDeleteConfirm,
      cancelLabel: l10n.peopleCancel,
      consequences: [
        TfConsequence(label: l10n.peopleDeleteUnassigned, count: '$count'),
      ],
    );
    if (!confirmed || !context.mounted) return;
    AssigneeDeletion? done;
    final ok = await runWrite(
      context,
      ref,
      where: 'people.delete',
      write: () async => done = await repo.delete(person.id),
    );
    if (!ok) return;
    final deletion = done!;
    toaster.show(
      message: l10n.peopleDeleted(person.name),
      debugLabel: 'people.delete',
      undo: () async {
        try {
          await repo.restore(person.id, deletion);
        } on Object {
          throw const UndoRefused();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: TfSpacing.s3),
      padding: const EdgeInsets.all(TfSpacing.s3),
      decoration: BoxDecoration(
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AssigneeChip(person: person),
          const SizedBox(height: TfSpacing.s1),
          Text(
            l10n.peopleTaskCount(tasks),
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: TfSpacing.s2),
          Wrap(
            spacing: TfSpacing.s1,
            children: [
              TfIconButton(
                icon: TfIcons.edit,
                semanticLabel: l10n.peopleEdit(person.name),
                onPressed: () =>
                    showPersonDialog(context, all: all, person: person),
              ),
              TfIconButton(
                icon: TfIcons.delete,
                semanticLabel: l10n.peopleDelete(person.name),
                onPressed: () => _delete(context, ref),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> showPersonDialog(
  BuildContext context, {
  required List<AssigneeRow> all,
  AssigneeRow? person,
}) =>
    showTfDialog<void>(
      context,
      barrierLabel: context.l10n.peopleCancel,
      builder: (_) => TfDismissOnEscape(
        child: _PersonDialog(all: all, person: person),
      ),
    );

class _PersonDialog extends ConsumerStatefulWidget {
  const _PersonDialog({required this.all, this.person});

  final List<AssigneeRow> all;
  final AssigneeRow? person;

  @override
  ConsumerState<_PersonDialog> createState() => _PersonDialogState();
}

class _PersonDialogState extends ConsumerState<_PersonDialog> {
  late final _name = TextEditingController(text: widget.person?.name ?? '');
  late final _avatar = TextEditingController(text: widget.person?.avatar ?? '');
  String? _error;
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _name.dispose();
    _avatar.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final problem = validatePersonName(
      l10n,
      _name.text,
      widget.all,
      exceptId: widget.person?.id,
    );
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    final repo = ref.read(assigneeRepositoryProvider);
    final reporter = ref.read(errorReporterProvider);
    final avatar = _avatar.text.trim();
    setState(() {
      _busy = true;
      _failed = false;
      _error = null;
    });
    try {
      final p = widget.person;
      if (p == null) {
        await repo.create(
          name: _name.text,
          avatar: avatar.isEmpty ? null : avatar,
        );
      } else {
        await repo.update(
          p.id,
          name: Value(_name.text),
          avatar: Value(avatar.isEmpty ? null : avatar),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on Object catch (error, stack) {
      reporter.report(error, stack, where: 'people.save');
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TfDialog(
      title: widget.person == null ? l10n.peopleAddTitle : l10n.peopleEditTitle,
      busy: _busy,
      busyLabel: l10n.peopleSaving,
      errorText: _failed ? l10n.peopleSaveFailed : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfFormField(
            label: l10n.peopleNameLabel,
            errorText: _error,
            reserveErrorSpace: false,
            child: TfTextField(
              controller: _name,
              autofocus: true,
              hasError: _error != null,
              reserveErrorSpace: false,
              semanticLabel: l10n.peopleNameLabel,
              onSubmitted: (_) => _save(),
            ),
          ),
          const SizedBox(height: TfSpacing.s4),
          TfFormField(
            label: l10n.peopleAvatarLabel,
            markerText: l10n.peopleOptional,
            helpText: l10n.peopleAvatarHelp,
            reserveErrorSpace: false,
            child: TfTextField(
              controller: _avatar,
              semanticLabel: l10n.peopleAvatarLabel,
              reserveErrorSpace: false,
              onSubmitted: (_) => _save(),
            ),
          ),
        ],
      ),
      actions: [
        TfButton.tertiary(
          label: l10n.peopleCancel,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          key: const ValueKey('person-save'),
          label: l10n.peopleSave,
          onPressed: _busy ? null : _save,
        ),
      ],
    );
  }
}
