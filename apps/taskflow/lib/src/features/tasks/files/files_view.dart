/// The Tasks workspace in files mode (S-07 Files, EX-08): attachments of every
/// task with type filter chips and a preview panel.
///
/// States: loading (skeleton), error with retry, nothing attached at all (the
/// honest "not available yet" explanation while the data layer has no task
/// attachments), a type with no files (a filtered empty with a clear action),
/// and a file whose bytes have not arrived (pending placeholder). Wide windows
/// show the preview beside the list; narrow ones open it as a sheet.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/errors/error_boundary.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../../settings/data_backup/formatting.dart' show formatBytes;
import 'files_providers.dart';

String fileKindLabel(AppLocalizations l10n, TaskFileKind k) => switch (k) {
      TaskFileKind.image => l10n.tfilesKindImage,
      TaskFileKind.document => l10n.tfilesKindDocument,
      TaskFileKind.audio => l10n.tfilesKindAudio,
      TaskFileKind.video => l10n.tfilesKindVideo,
      TaskFileKind.other => l10n.tfilesKindOther,
    };

IconData fileKindIcon(TaskFileKind k) => switch (k) {
      TaskFileKind.image => Icons.image_outlined,
      TaskFileKind.document => Icons.description_outlined,
      TaskFileKind.audio => Icons.audio_file_outlined,
      TaskFileKind.video => Icons.video_file_outlined,
      TaskFileKind.other => Icons.insert_drive_file_outlined,
    };

class TaskFilesView extends ConsumerStatefulWidget {
  const TaskFilesView({
    super.key,
    this.header,
    this.padding = EdgeInsets.zero,
  });

  /// Smart views, filters and view switch of the screen.
  final Widget? header;
  final EdgeInsets padding;

  @override
  ConsumerState<TaskFilesView> createState() => _TaskFilesViewState();
}

class _TaskFilesViewState extends ConsumerState<TaskFilesView> {
  TaskFileKind? _kind;
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final files = ref.watch(taskFilesProvider);
    final body = ErrorBoundary<List<TaskFile>>(
      value: files,
      level: ErrorBoundaryLevel.component,
      reportAs: 'TasksFiles',
      onRetry: () => ref.invalidate(taskFilesProvider),
      loading: (_) =>
          TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 4),
      data: (context, list) => _content(context, list),
    );
    return SingleChildScrollView(
      key: const ValueKey('task-files-page'),
      padding: widget.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [if (widget.header != null) widget.header!, body],
      ),
    );
  }

  Widget _content(BuildContext context, List<TaskFile> all) {
    final l10n = context.l10n;
    if (all.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: TfSpacing.s6),
        child: TfEmptyState.unavailable(
          title: l10n.tfilesEmptyTitle,
          message: l10n.tfilesEmptyBody,
        ),
      );
    }
    final counts = <TaskFileKind, int>{};
    for (final f in all) {
      counts[f.kind] = (counts[f.kind] ?? 0) + 1;
    }
    final shown = [
      for (final f in all)
        if (_kind == null || f.kind == _kind) f,
    ];
    TaskFile? selected;
    for (final f in shown) {
      if (f.id == _selectedId) selected = f;
    }
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final list = shown.isEmpty
        ? Padding(
            padding: const EdgeInsets.symmetric(vertical: TfSpacing.s6),
            child: TfEmptyState.noResults(
              title: l10n.tfilesNoResultsTitle,
              message: l10n.tfilesNoResults(fileKindLabel(l10n, _kind!)),
              clearLabel: l10n.tfilesClearFilter,
              onClear: () => setState(() => _kind = null),
            ),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final f in shown)
                _FileRow(
                  key: ValueKey('file-${f.id}'),
                  file: f,
                  selected: f.id == _selectedId,
                  onTap: () {
                    setState(() => _selectedId = f.id);
                    if (!wide) _openSheet(context, f);
                  },
                ),
            ],
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: TfSpacing.s2,
          runSpacing: TfSpacing.s2,
          children: [
            TfChip.selectable(
              label: l10n.tfilesFilterAll(all.length),
              selected: _kind == null,
              onSelectedChanged: (_) => setState(() => _kind = null),
            ),
            for (final k in TaskFileKind.values)
              if ((counts[k] ?? 0) > 0)
                TfChip.selectable(
                  label: l10n.tfilesFilterKind(
                    fileKindLabel(l10n, k),
                    counts[k]!,
                  ),
                  selected: _kind == k,
                  onSelectedChanged: (_) =>
                      setState(() => _kind = _kind == k ? null : k),
                ),
          ],
        ),
        const SizedBox(height: TfSpacing.s4),
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: list),
              const SizedBox(width: TfSpacing.s4),
              Expanded(
                flex: 2,
                child: selected == null
                    ? Text(
                        l10n.tfilesPickOne,
                        style: Theme.of(context).textTheme.bodyMedium,
                      )
                    : FilePreview(file: selected),
              ),
            ],
          )
        else
          list,
      ],
    );
  }

  void _openSheet(BuildContext context, TaskFile f) {
    showTfSheet<void>(
      context,
      dismissLabel: context.l10n.commonClose,
      title: f.name,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(TfSpacing.s4),
        child: FilePreview(file: f),
      ),
    );
  }
}

class _FileRow extends StatelessWidget {
  const _FileRow({
    super.key,
    required this.file,
    required this.selected,
    required this.onTap,
  });

  final TaskFile file;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: selected,
      label: l10n.tfilesRowLabel(
        file.name,
        file.taskTitle,
        formatBytes(l10n, file.sizeBytes),
      ),
      child: ExcludeSemantics(
        child: TfInteractive(
          onActivate: onTap,
          expandHitArea: false,
          builder: (context, state) => Container(
            margin: const EdgeInsets.only(bottom: TfSpacing.s2),
            padding: const EdgeInsets.all(TfSpacing.s3),
            decoration: BoxDecoration(
              color: selected ? c.surfaceSubtle : c.surface,
              borderRadius: BorderRadius.circular(TfRadius.md),
              border: Border.all(
                color: selected ? c.primary : c.borderDivider,
              ),
            ),
            child: Row(
              children: [
                Icon(fileKindIcon(file.kind), color: c.textSecondary),
                const SizedBox(width: TfSpacing.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        file.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium,
                      ),
                      Text(
                        file.taskTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(color: c.textSecondary),
                      ),
                      if (file.pending) ...[
                        const SizedBox(height: TfSpacing.s1),
                        TfBadge.label(label: l10n.tfilesPendingBadge),
                      ],
                    ],
                  ),
                ),
                if (!file.pending) ...[
                  const SizedBox(width: TfSpacing.s2),
                  Text(formatBytes(l10n, file.sizeBytes),
                      style: text.bodySmall),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The preview of one file: its details, a placeholder for a pending one, and
/// a way to the task it belongs to.
class FilePreview extends StatelessWidget {
  const FilePreview({super.key, required this.file});

  final TaskFile file;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      key: const ValueKey('file-preview'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 120,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c.surfaceSubtle,
            borderRadius: BorderRadius.circular(TfRadius.md),
          ),
          child: file.pending
              ? Padding(
                  padding: const EdgeInsets.all(TfSpacing.s3),
                  child: Text(
                    l10n.tfilesPendingBody,
                    textAlign: TextAlign.center,
                    style: text.bodyMedium,
                  ),
                )
              : Icon(fileKindIcon(file.kind), size: 40, color: c.textMuted),
        ),
        const SizedBox(height: TfSpacing.s3),
        Text(file.name, style: text.titleSmall),
        Text(
          '${fileKindLabel(l10n, file.kind)} · '
          '${formatBytes(l10n, file.sizeBytes)}',
          style: text.bodySmall?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: TfSpacing.s2),
        Text(file.taskTitle, style: text.bodySmall),
        const SizedBox(height: TfSpacing.s2),
        TfButton.secondary(
          label: l10n.tfilesOpenTask,
          onPressed: () => TaskDetailRoute(file.taskId).go(context),
        ),
      ],
    );
  }
}
