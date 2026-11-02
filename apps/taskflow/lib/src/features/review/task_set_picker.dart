/// The task picker of the review and the rituals (S-05, S-31 overlays): choose
/// some of a list of open tasks.
library;

import 'package:flutter/material.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';

/// Resolves the ids chosen (in the order of [tasks]), or null when dismissed.
/// A [max] limits the selection: once reached, the other rows are disabled.
Future<List<String>?> pickTaskSet(
  BuildContext anchor, {
  required List<TaskRow> tasks,
  required Set<String> selected,
  int? max,
}) async {
  final l10n = anchor.l10n;
  final title = l10n.reviewPickTasksTitle;
  final labels = TfEntityPickerLabels(
    searchHint: l10n.tasklistPickerSearch,
    searchLabel: l10n.tasklistPickerSearchLabel,
    noResults: l10n.tasklistPickerNoResults,
    emptyOptions: l10n.reviewPickTasksEmpty,
    pickerLabel: title,
    closeLabel: l10n.commonClose,
    loadingLabel: l10n.commonLoading,
    doneLabel: l10n.tasklistPickerDone,
  );
  final result = await showTfAdaptivePicker<({List<String> ids})>(
    anchor,
    semanticLabel: title,
    closeLabel: l10n.commonClose,
    title: title,
    builder: (ctx, close) => _Panel(
      tasks: tasks,
      initial: selected,
      max: max,
      labels: labels,
      close: close,
    ),
  );
  return result?.ids;
}

class _Panel extends StatefulWidget {
  const _Panel({
    required this.tasks,
    required this.initial,
    required this.max,
    required this.labels,
    required this.close,
  });

  final List<TaskRow> tasks;
  final Set<String> initial;
  final int? max;
  final TfEntityPickerLabels labels;
  final TfPickerClose<({List<String> ids})> close;

  @override
  State<_Panel> createState() => _PanelState();
}

class _PanelState extends State<_Panel> {
  late List<String> _chosen = widget.initial.toList();

  @override
  Widget build(BuildContext context) {
    final full = widget.max != null && _chosen.length >= widget.max!;
    return TfEntityPickerPanel<String>(
      multiple: true,
      options: [
        for (final t in widget.tasks)
          TfEntityOption(
            value: t.id,
            label: t.title,
            enabled: !full || _chosen.contains(t.id),
          ),
      ],
      selected: _chosen,
      labels: widget.labels,
      onChanged: (v) => setState(() => _chosen = v),
      onDone: () => widget.close((
        ids: [
          for (final t in widget.tasks)
            if (_chosen.contains(t.id)) t.id,
        ],
      )),
    );
  }
}
