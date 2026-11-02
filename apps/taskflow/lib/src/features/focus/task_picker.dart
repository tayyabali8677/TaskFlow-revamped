/// The task a focus session is for: a searchable picker over open tasks, with
/// "no task" as the free session.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import 'focus_stats_providers.dart';

class FocusTaskPicker extends ConsumerWidget {
  const FocusTaskPicker({
    super.key,
    required this.taskId,
    required this.taskTitle,
    required this.onChanged,
  });

  /// The chosen task, or null for a free session.
  final String? taskId;

  /// Its title, kept so a task that is not among the open ones (it was
  /// completed since) still shows by name.
  final String? taskTitle;

  /// Called with the task's id and title, or two nulls for none.
  final void Function(String? id, String? title) onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final candidates = ref.watch(focusCandidatesProvider);
    final rows = candidates.value ?? const [];
    final options = <TfEntityOption<String>>[
      for (final t in rows) TfEntityOption(value: t.id, label: t.title),
    ];
    final chosen = taskId;
    if (chosen != null && options.every((o) => o.value != chosen)) {
      options.insert(
        0,
        TfEntityOption(value: chosen, label: taskTitle ?? l10n.focusTaskHint),
      );
    }
    final titles = {for (final o in options) o.value: o.label};
    return TfFormField(
      label: l10n.focusTaskLabel,
      reserveErrorSpace: false,
      child: TfEntityPicker<String>.single(
        key: const ValueKey('focus-task-picker'),
        options: options,
        value: chosen,
        loading: candidates.isLoading && !candidates.hasValue,
        reserveErrorSpace: false,
        semanticLabel: l10n.focusTaskLabel,
        hintText: l10n.focusTaskHint,
        labels: TfEntityPickerLabels(
          searchHint: l10n.focusPickerSearch,
          searchLabel: l10n.focusPickerSearchLabel,
          noResults: l10n.focusPickerNoResults,
          emptyOptions: l10n.focusPickerEmpty,
          pickerLabel: l10n.focusTaskLabel,
          closeLabel: l10n.commonClose,
          loadingLabel: l10n.commonLoading,
          doneLabel: l10n.focusPickerDone,
          clearLabel: l10n.focusPickerClear,
        ),
        onChanged: (id) => onChanged(id, id == null ? null : titles[id]),
      ),
    );
  }
}
