/// Categories (S-86, P7-T36): see which categories your tasks carry, rename
/// one, merge it into another, or take it off.
///
/// A category is the text you type on a task. There is no separate list, so
/// the categories that exist are the ones some task carries, and a category
/// with no task is gone. Rename, merge and remove therefore change that text
/// on the tasks that have it, in one go, with the number of tasks stated first
/// and an Undo that puts back only the tasks nobody changed since.
///
/// Priorities and statuses are listed read-only: this version keeps them as
/// fixed sets (decision P7-D2, `DEVIATIONS.md`), so there is nothing to edit.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/errors/error_boundary.dart';
import '../../../core/feedback/write_failed.dart';
import '../../../core/undo/undo_service.dart';
import '../../../di/category_providers.dart';
import '../../../l10n/l10n.dart';
import '../../projects/undo_toaster.dart';
import '../../tasks/task_pickers.dart' show statusName;
import '../settings_page.dart';
import 'categories_providers.dart';

/// The label a task list shows for a priority, in the order of the list.
String _priorityName(AppLocalizations l10n, Priority p) => switch (p) {
      Priority.veryHigh => l10n.priorityVeryHigh,
      Priority.high => l10n.priorityHigh,
      Priority.medium => l10n.priorityMedium,
      Priority.low => l10n.priorityLow,
      Priority.veryLow => l10n.priorityVeryLow,
    };

/// The reason [name] cannot be a category name, or null.
String? validateCategoryName(AppLocalizations l10n, String name) {
  final t = CategoryRepository.normalise(name);
  if (t == null) return l10n.cateditErrorRequired;
  if (t.length > CategoryRepository.maxNameLength) {
    return l10n.cateditErrorTooLong(CategoryRepository.maxNameLength);
  }
  return null;
}

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final usage = ref.watch(categoryUsageProvider);
    return SettingsPage(
      listKey: const ValueKey('categories-list'),
      title: l10n.cateditTitle,
      backLabel: l10n.cateditBack,
      children: [
        SettingsBlock(
          title: l10n.cateditListTitle,
          body: l10n.cateditListBody,
          child: ErrorBoundary<List<CategoryUsage>>(
            value: usage,
            level: ErrorBoundaryLevel.component,
            reportAs: 'CategoriesScreen',
            onRetry: () => ref.invalidate(categoryUsageProvider),
            loading: (_) =>
                TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 3),
            data: (context, list) => _CategoryList(list: list),
          ),
        ),
        SettingsBlock(
          title: l10n.cateditFixedTitle,
          body: l10n.cateditFixedBody,
          child: const _FixedSets(),
        ),
      ],
    );
  }
}

class _CategoryList extends StatelessWidget {
  const _CategoryList({required this.list});

  final List<CategoryUsage> list;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (list.isEmpty) {
      return Text(
        l10n.cateditEmpty,
        key: const ValueKey('categories-empty'),
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: TfColorSet.of(context).textSecondary,
            ),
      );
    }
    final c = TfColorSet.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.borderDivider)),
      ),
      child: Column(
        children: [
          for (final u in list)
            _CategoryRow(
              key: ValueKey('category-${u.name}'),
              usage: u,
              others: [
                for (final o in list)
                  if (o.name != u.name) o,
              ],
            ),
        ],
      ),
    );
  }
}

class _CategoryRow extends ConsumerWidget {
  const _CategoryRow({
    super.key,
    required this.usage,
    required this.others,
  });

  final CategoryUsage usage;
  final List<CategoryUsage> others;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.borderDivider)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: TfSpacing.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(usage.name, style: text.labelLarge),
            Text(
              l10n.cateditUsage(usage.total, usage.open),
              style: text.bodySmall?.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: TfSpacing.s2),
            Wrap(
              spacing: TfSpacing.s2,
              runSpacing: TfSpacing.s1,
              children: [
                IntrinsicWidth(
                  child: TfButton.tertiary(
                    key: const ValueKey('category-rename'),
                    label: l10n.cateditRename,
                    onPressed: () => _rename(context, ref),
                  ),
                ),
                IntrinsicWidth(
                  child: TfButton.tertiary(
                    key: const ValueKey('category-remove'),
                    label: l10n.cateditRemove,
                    onPressed: () => _remove(context, ref),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final repo = ref.read(categoryRepositoryProvider);
    final entered = await showTfDialog<String>(
      context,
      barrierLabel: l10n.cateditCancel,
      builder: (_) => TfDismissOnEscape(
        child: _RenameDialog(current: usage, others: others),
      ),
    );
    if (entered == null || !context.mounted) return;
    final to = CategoryRepository.normalise(entered)!;
    if (to == usage.name) return;
    BulkResult? done;
    final ok = await runWrite(
      context,
      ref,
      where: 'categories.rename',
      message: l10n.cateditWriteFailed,
      write: () async {
        final result = await repo.rename(usage.name, to);
        if (!result.isComplete) throw StateError('rename rolled back');
        done = result;
      },
    );
    final result = done;
    if (!ok || result == null) return;
    toaster.show(
      message: l10n.cateditRenamed(usage.name, to, result.updated.length),
      debugLabel: 'categories.rename',
      undo: () => _undo(repo, result),
    );
  }

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final repo = ref.read(categoryRepositoryProvider);
    final target = await showTfDialog<_RemoveChoice>(
      context,
      barrierLabel: l10n.cateditCancel,
      builder: (_) => TfDismissOnEscape(
        child: _RemoveDialog(usage: usage, others: others),
      ),
    );
    if (target == null || !context.mounted) return;
    BulkResult? done;
    final ok = await runWrite(
      context,
      ref,
      where: 'categories.remove',
      message: l10n.cateditWriteFailed,
      write: () async {
        final result = target.into == null
            ? await repo.clear(usage.name)
            : await repo.rename(usage.name, target.into!);
        if (!result.isComplete) throw StateError('remove rolled back');
        done = result;
      },
    );
    final result = done;
    if (!ok || result == null) return;
    toaster.show(
      message: target.into == null
          ? l10n.cateditRemoved(usage.name, result.updated.length)
          : l10n.cateditMerged(usage.name, target.into!, result.updated.length),
      debugLabel: 'categories.remove',
      undo: () => _undo(repo, result),
    );
  }

  /// Puts the tasks back that nobody changed since; declines when none could
  /// be put back.
  static Future<void> _undo(CategoryRepository repo, BulkResult done) async {
    final back = await repo.undo(done);
    if (!back.isComplete) throw StateError('undo rolled back');
    if (back.updated.isEmpty && back.skipped.isNotEmpty) {
      throw const UndoRefused();
    }
  }
}

/// What the remove dialog decided: [into] is the category the tasks move to,
/// or null for "no category".
final class _RemoveChoice {
  const _RemoveChoice(this.into);

  final String? into;
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.current, required this.others});

  final CategoryUsage current;
  final List<CategoryUsage> others;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _name = TextEditingController(text: widget.current.name);
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// The existing category [text] would join, ignoring case, or null.
  CategoryUsage? get _joins {
    final typed = CategoryRepository.normalise(_name.text);
    if (typed == null || typed == widget.current.name) return null;
    for (final o in widget.others) {
      if (o.name.toLowerCase() == typed.toLowerCase()) return o;
    }
    return null;
  }

  void _save() {
    final error = validateCategoryName(context.l10n, _name.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(_name.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final joins = _joins;
    return TfDialog(
      title: l10n.cateditRenameTitle(widget.current.name),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfFormField(
            label: l10n.cateditNameLabel,
            errorText: _error,
            reserveErrorSpace: false,
            child: TfTextField(
              controller: _name,
              autofocus: true,
              hasError: _error != null,
              reserveErrorSpace: false,
              semanticLabel: l10n.cateditNameLabel,
              onChanged: (_) => setState(() => _error = null),
              onSubmitted: (_) => _save(),
            ),
          ),
          if (joins != null) ...[
            const SizedBox(height: TfSpacing.s3),
            Text(
              l10n.cateditMergeNote(joins.name, joins.total),
              key: const ValueKey('category-merge-note'),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          const SizedBox(height: TfSpacing.s3),
          Text(
            l10n.cateditRenameCount(widget.current.total),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: TfColorSet.of(context).textSecondary,
                ),
          ),
        ],
      ),
      actions: [
        TfButton.tertiary(
          label: l10n.cateditCancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          key: const ValueKey('category-rename-save'),
          label: l10n.cateditSave,
          onPressed: _save,
        ),
      ],
    );
  }
}

class _RemoveDialog extends StatefulWidget {
  const _RemoveDialog({required this.usage, required this.others});

  final CategoryUsage usage;
  final List<CategoryUsage> others;

  @override
  State<_RemoveDialog> createState() => _RemoveDialogState();
}

class _RemoveDialogState extends State<_RemoveDialog> {
  /// The category the tasks move to; the empty string is "no category".
  String _into = '';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final u = widget.usage;
    return TfDialog(
      title: l10n.cateditRemoveTitle(u.name),
      message: l10n.cateditRemoveMessage(u.total),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfFormField(
            label: l10n.cateditMoveTo,
            reserveErrorSpace: false,
            child: TfSelect<String>(
              options: [
                TfSelectOption(value: '', label: l10n.cateditNoCategory),
                for (final o in widget.others)
                  TfSelectOption(value: o.name, label: o.name),
              ],
              value: _into,
              emptyMessage: l10n.cateditNoCategory,
              semanticLabel: l10n.cateditMoveTo,
              reserveErrorSpace: false,
              onChanged: (v) => setState(() => _into = v),
            ),
          ),
          const SizedBox(height: TfSpacing.s3),
          Text(
            _into.isEmpty
                ? l10n.cateditNoCategoryNote
                : l10n.cateditMergeNote(
                    _into,
                    widget.others.firstWhere((o) => o.name == _into).total,
                  ),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: TfColorSet.of(context).textSecondary,
                ),
          ),
        ],
      ),
      actions: [
        TfButton.tertiary(
          label: l10n.cateditCancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TfButton.destructive(
          key: const ValueKey('category-remove-confirm'),
          label: _into.isEmpty
              ? l10n.cateditRemoveConfirm
              : l10n.cateditMergeConfirm,
          onPressed: () => Navigator.of(context)
              .pop(_RemoveChoice(_into.isEmpty ? null : _into)),
        ),
      ],
    );
  }
}

/// The priorities and statuses, read-only (P7-D2).
class _FixedSets extends StatelessWidget {
  const _FixedSets();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final c = TfColorSet.of(context);
    Widget group(String title, List<String> names, Key key) => Column(
          key: key,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(header: true, child: Text(title, style: text.labelLarge)),
            const SizedBox(height: TfSpacing.s2),
            Wrap(
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s2,
              children: [for (final n in names) TfChip(label: n)],
            ),
          ],
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        group(
          l10n.cateditPriorities,
          [for (final p in Priority.values) _priorityName(l10n, p)],
          const ValueKey('categories-priorities'),
        ),
        const SizedBox(height: TfSpacing.s4),
        group(
          l10n.cateditStatuses,
          [for (final s in TaskStatus.values) statusName(l10n, s)],
          const ValueKey('categories-statuses'),
        ),
        const SizedBox(height: TfSpacing.s3),
        Text(
          l10n.cateditFixedNote,
          style: text.bodySmall?.copyWith(color: c.textSecondary),
        ),
      ],
    );
  }
}
