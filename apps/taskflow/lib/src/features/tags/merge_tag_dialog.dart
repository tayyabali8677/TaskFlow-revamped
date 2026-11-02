/// Merge one tag into another (03 O-36): pick which tag survives, preview the
/// exact counts, confirm. A merge cannot be undone and the dialog says so.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_reporter.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import 'tags_providers.dart';

/// What a successful merge did, for the toast the caller shows.
class TagMergeOutcome {
  const TagMergeOutcome({
    required this.source,
    required this.target,
    required this.result,
  });

  final TagRow source;
  final TagRow target;
  final TagMergeResult result;
}

/// Opens the dialog for [source]; [initialTarget] preselects the survivor.
/// Resolves with the outcome, or null when cancelled or failed.
Future<TagMergeOutcome?> showMergeTagDialog(
  BuildContext context, {
  required TagRow source,
  String? initialTargetId,
}) {
  final l10n = context.l10n;
  return showTfDialog<TagMergeOutcome>(
    context,
    barrierLabel: l10n.tagsCancel,
    builder: (ctx) => TfDismissOnEscape(
      child: _MergeDialog(source: source, initialTargetId: initialTargetId),
    ),
  );
}

class _MergeDialog extends ConsumerStatefulWidget {
  const _MergeDialog({required this.source, this.initialTargetId});

  final TagRow source;
  final String? initialTargetId;

  @override
  ConsumerState<_MergeDialog> createState() => _MergeDialogState();
}

class _MergeDialogState extends ConsumerState<_MergeDialog> {
  String? _targetId;
  Future<TagMergeResult>? _preview;
  bool _busy = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _pick(widget.initialTargetId);
  }

  void _pick(String? id) {
    _targetId = id;
    _failed = false;
    _preview = id == null
        ? null
        : ref.read(tagRepositoryProvider).mergePreview(widget.source.id, id);
  }

  Future<void> _merge(TagRow target) async {
    final repo = ref.read(tagRepositoryProvider);
    final reporter = ref.read(errorReporterProvider);
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final result = await repo.merge(widget.source.id, target.id);
      if (!mounted) return;
      Navigator.of(context).pop(
        TagMergeOutcome(source: widget.source, target: target, result: result),
      );
    } on Object catch (error, stack) {
      reporter.report(error, stack, where: 'tag.merge');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final source = widget.source;
    final tags = ref.watch(tagsAllProvider).value ?? const <TagRow>[];
    final usage = ref.watch(tagUsageProvider).value ?? const {};
    final others = [
      for (final t in tags)
        if (t.id != source.id) t,
    ];
    final target = others.where((t) => t.id == _targetId).firstOrNull;
    final text = Theme.of(context).textTheme;

    return TfDialog(
      title: l10n.tagsMergeTitle(source.name),
      message: l10n.tagsMergeMessage(source.name),
      busy: _busy,
      busyLabel: l10n.tagsMergeBusy,
      errorText: _failed ? l10n.tagsMergeFailed : null,
      body: others.isEmpty
          ? Text(l10n.tagsMergeNoOthers, style: text.bodyMedium)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                TfFormField(
                  label: l10n.tagsMergeTargetLabel,
                  reserveErrorSpace: false,
                  child: TfSelect<String>(
                    options: [
                      for (final t in others)
                        TfSelectOption(
                          value: t.id,
                          label: l10n.tagsMergeOption(
                            t.name,
                            usage[t.id]?.tasks ?? 0,
                          ),
                        ),
                    ],
                    value: _targetId,
                    hintText: l10n.tagsMergeTargetHint,
                    semanticLabel: l10n.tagsMergeTargetLabel,
                    sheetTitle: l10n.tagsMergeTargetLabel,
                    emptyMessage: l10n.tagsMergeNoOthers,
                    reserveErrorSpace: false,
                    onChanged: _busy ? null : (v) => setState(() => _pick(v)),
                  ),
                ),
                const SizedBox(height: TfSpacing.s4),
                if (target != null)
                  FutureBuilder<TagMergeResult>(
                    future: _preview,
                    builder: (context, snap) {
                      final r = snap.data;
                      if (r == null) {
                        return const TfSkeletonLines(lines: 2);
                      }
                      return TfConsequenceList(
                        items: [
                          TfConsequence(
                            label: l10n.tagsMergeGain(target.name),
                            count: '${r.membershipsAdded}',
                          ),
                          TfConsequence(
                            label: l10n.tagsMergeAlready(target.name),
                            count: '${r.membershipsAlreadyPresent}',
                          ),
                          TfConsequence(
                            label: l10n.tagsMergeRemoved(source.name),
                            count: '1',
                          ),
                        ],
                      );
                    },
                  ),
                const SizedBox(height: TfSpacing.s3),
                Text(l10n.tagsMergeIrreversible, style: text.bodySmall),
              ],
            ),
      actions: [
        TfButton.secondary(
          label: l10n.tagsCancel,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
        TfButton.destructive(
          label: l10n.tagsMergeConfirm,
          disabledReason: target == null ? l10n.tagsMergeNeedTarget : null,
          onPressed: target == null || _busy ? null : () => _merge(target),
        ),
      ],
    );
  }
}
