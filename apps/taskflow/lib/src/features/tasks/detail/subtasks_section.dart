/// Subtasks of one task, edited in place: add, rename, toggle, reorder and
/// delete, with "n of m" progress. Every write is its own repository call, so
/// one failing write never blocks the rest of the panel; a failure reverts
/// (the list renders from the live query) and says so.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/errors/error_reporter.dart';
import '../../../core/feedback/write_failed.dart';
import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import '../form/form_labels.dart' show titleFormatters;
import '../tasks_providers.dart';

/// The longest subtask title (matches the form).
const int _maxTitle = 200;

class SubtasksSection extends ConsumerStatefulWidget {
  const SubtasksSection({super.key, required this.taskId});

  final String taskId;

  @override
  ConsumerState<SubtasksSection> createState() => _SubtasksSectionState();
}

class _SubtasksSectionState extends ConsumerState<SubtasksSection> {
  final _add = TextEditingController();
  final _addFocus = FocusNode();

  @override
  void dispose() {
    _add.dispose();
    _addFocus.dispose();
    super.dispose();
  }

  SubtaskRepository get _repo => ref.read(subtaskRepositoryProvider);

  Future<void> _create(List<SubtaskRow> rows) async {
    final title = _add.text.trim();
    if (title.isEmpty) return;
    final position = rows.isEmpty ? 0 : rows.last.position + 1;
    final ok = await runWrite(
      context,
      ref,
      where: 'detail.subtask.create',
      message: context.l10n.taskdetailSubtaskFailed,
      write: () async {
        await _repo.create(
          taskId: widget.taskId,
          title:
              title.length > _maxTitle ? title.substring(0, _maxTitle) : title,
          position: position,
        );
      },
    );
    if (ok && mounted) {
      _add.clear();
      _addFocus.requestFocus();
    }
  }

  Future<void> _toggle(SubtaskRow row) => runWrite(
        context,
        ref,
        where: 'detail.subtask.toggle',
        message: context.l10n.taskdetailSubtaskFailed,
        write: () async {
          await _repo.toggle(row.id);
        },
      );

  Future<bool> _rename(SubtaskRow row, String title) => runWrite(
        context,
        ref,
        where: 'detail.subtask.rename',
        message: context.l10n.taskdetailSubtaskFailed,
        write: () async {
          await _repo.update(row.id, title: Value(title));
        },
      );

  Future<void> _delete(SubtaskRow row) => runWrite(
        context,
        ref,
        where: 'detail.subtask.delete',
        message: context.l10n.taskdetailSubtaskFailed,
        write: () async {
          await _repo.delete(row.id);
        },
      );

  Future<void> _move(List<SubtaskRow> rows, int from, int to) async {
    if (to < 0 || to >= rows.length || from == to) return;
    final ids = [for (final r in rows) r.id];
    ids.insert(to, ids.removeAt(from));
    await runWrite(
      context,
      ref,
      where: 'detail.subtask.reorder',
      message: context.l10n.taskdetailSubtaskFailed,
      write: () => _repo.reorder(widget.taskId, ids),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final async = ref.watch(subtasksOfProvider(widget.taskId));
    final rows = async.value ?? const <SubtaskRow>[];
    final done = rows.where((r) => r.done).length;

    return Column(
      key: const ValueKey('detail-subtasks'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: TfSpacing.s3,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            Semantics(
              header: true,
              child: Text(l10n.taskdetailSubtasks, style: text.titleSmall),
            ),
            if (rows.isNotEmpty)
              Text(
                l10n.taskdetailSubtaskProgress(done, rows.length),
                key: const ValueKey('detail-subtask-progress'),
                style: text.bodySmall?.copyWith(color: c.textSecondary),
              ),
          ],
        ),
        if (rows.isNotEmpty) ...[
          const SizedBox(height: TfSpacing.s3),
          _ProgressBar(value: done / rows.length),
        ],
        const SizedBox(height: TfSpacing.s3),
        if (async.hasError && rows.isEmpty)
          Text(
            l10n.taskdetailSubtasksError,
            style: text.bodySmall?.copyWith(color: c.dangerText),
          ),
        for (var i = 0; i < rows.length; i++)
          _SubtaskTile(
            key: ValueKey('subtask-${rows[i].id}'),
            row: rows[i],
            repo: _repo,
            reporter: ref.read(errorReporterProvider),
            isFirst: i == 0,
            isLast: i == rows.length - 1,
            onToggle: () => _toggle(rows[i]),
            onRename: (t) => _rename(rows[i], t),
            onDelete: () => _delete(rows[i]),
            onUp: () => _move(rows, i, i - 1),
            onDown: () => _move(rows, i, i + 1),
          ),
        const SizedBox(height: TfSpacing.s3),
        Row(
          children: [
            Expanded(
              child: TfTextField(
                key: const ValueKey('detail-subtask-add'),
                controller: _add,
                focusNode: _addFocus,
                hintText: l10n.taskdetailSubtaskHint,
                semanticLabel: l10n.taskdetailSubtaskAddLabel,
                reserveErrorSpace: false,
                inputFormatters: titleFormatters,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _create(rows),
              ),
            ),
            const SizedBox(width: TfSpacing.s3),
            TfButton.secondary(
              key: const ValueKey('detail-subtask-add-button'),
              label: l10n.taskdetailSubtaskAdd,
              onPressed: () => _create(rows),
            ),
          ],
        ),
      ],
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(TfRadius.sm),
      child: SizedBox(
        height: 6,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: c.surfaceSubtle)),
            FractionallySizedBox(
              widthFactor: value.clamp(0.0, 1.0),
              child: ColoredBox(color: c.successFill),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubtaskTile extends StatefulWidget {
  const _SubtaskTile({
    super.key,
    required this.row,
    required this.repo,
    required this.reporter,
    required this.isFirst,
    required this.isLast,
    required this.onToggle,
    required this.onRename,
    required this.onDelete,
    required this.onUp,
    required this.onDown,
  });

  final SubtaskRow row;

  /// Captured by the section: a rename still being typed when the tile goes
  /// away (the panel closes, Escape, a destination switch) is written from
  /// `dispose`, where no `ref` or context may be used.
  final SubtaskRepository repo;
  final ErrorReporter reporter;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onToggle;
  final Future<bool> Function(String title) onRename;
  final VoidCallback onDelete;
  final VoidCallback onUp;
  final VoidCallback onDown;

  @override
  State<_SubtaskTile> createState() => _SubtaskTileState();
}

class _SubtaskTileState extends State<_SubtaskTile> {
  late final TextEditingController _text =
      TextEditingController(text: widget.row.title);
  final FocusNode _focus = FocusNode();

  /// The last value sent for saving, so focus loss followed by dispose does
  /// not write it twice.
  String? _sent;
  TfOverlayController? _toasts;
  late AppLocalizations _l10n;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _commit();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _toasts = TfOverlayScope.maybeOf(context);
    _l10n = context.l10n;
  }

  @override
  void didUpdateWidget(_SubtaskTile old) {
    super.didUpdateWidget(old);
    // A change from elsewhere shows unless the person is typing here.
    if (old.row.title != widget.row.title && !_focus.hasFocus) {
      _text.text = widget.row.title;
    }
  }

  @override
  void dispose() {
    // A rename that was typed but not committed is never lost to a pop.
    final value = _text.text.trim();
    if (value.isNotEmpty && value != widget.row.title && value != _sent) {
      unawaited(
          _writeOnDispose(widget.repo, widget.reporter, widget.row.id, value));
    }
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _writeOnDispose(
    SubtaskRepository repo,
    ErrorReporter reporter,
    String id,
    String value,
  ) async {
    try {
      await repo.update(id, title: Value(value));
    } catch (error, stack) {
      reporter.report(error, stack, where: 'detail.subtask.rename.dispose');
      try {
        _toasts?.showToast(
          TfToastData(
            message: _l10n.taskdetailSubtaskFailed,
            dismissLabel: _l10n.commonDismiss,
            kind: TfToastKind.error,
          ),
        );
      } on Object {
        // The scope went away with the tile.
      }
    }
  }

  void _commit() {
    final value = _text.text.trim();
    if (value.isEmpty) {
      _text.text = widget.row.title; // a blank title is not a rename
      return;
    }
    if (value != widget.row.title && value != _sent) {
      _sent = value;
      unawaited(
        widget.onRename(value).then((ok) {
          if (!ok && _sent == value) _sent = null; // a retry may send it again
        }),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final done = widget.row.done;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
      child: Row(
        children: [
          SizedBox(
            width: TfTouchTarget.desktop,
            height: TfTouchTarget.desktop,
            child: Center(
              child: TfCheckboxBare(
                value: done,
                onChanged: (_) => widget.onToggle(),
                semanticLabel: done
                    ? l10n.taskdetailSubtaskReopen(widget.row.title)
                    : l10n.taskdetailSubtaskComplete(widget.row.title),
              ),
            ),
          ),
          Expanded(
            child: TextField(
              controller: _text,
              focusNode: _focus,
              inputFormatters: titleFormatters,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _commit(),
              style: text.bodyMedium?.copyWith(
                color: done ? c.textMuted : c.textPrimary,
                decoration: done ? TextDecoration.lineThrough : null,
              ),
              decoration: InputDecoration.collapsed(
                hintText: l10n.taskdetailSubtaskTitleLabel,
              ),
            ),
          ),
          Builder(
            builder: (ctx) => TfIconButton(
              icon: TfIcons.more,
              semanticLabel: l10n.taskdetailSubtaskMore(widget.row.title),
              onPressed: () => showTfMenu(
                ctx,
                semanticLabel: l10n.taskdetailSubtaskMenu,
                entries: [
                  TfMenuItem(
                    label: l10n.taskdetailSubtaskUp,
                    onSelected: widget.isFirst ? null : widget.onUp,
                    disabledReason: l10n.taskdetailSubtaskMoveEdge,
                  ),
                  TfMenuItem(
                    label: l10n.taskdetailSubtaskDown,
                    onSelected: widget.isLast ? null : widget.onDown,
                    disabledReason: l10n.taskdetailSubtaskMoveEdge,
                  ),
                  const TfMenuDivider(),
                  TfMenuItem(
                    label: l10n.taskdetailSubtaskDelete,
                    destructive: true,
                    onSelected: widget.onDelete,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
