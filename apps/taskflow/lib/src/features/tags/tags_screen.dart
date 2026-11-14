/// Tags (S-15): every tag with its usage, inline rename, colour, merge, delete
/// and "show tasks with this tag". Near-duplicate names are refused by the
/// repository (case, spacing and Arabic/Urdu letter variants) and the message
/// says which tag it clashes with.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/shortcuts/shortcut_registry.dart';
import '../../core/errors/error_boundary.dart';
import '../../core/feedback/write_failed.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../../shell/android_shell.dart' show androidFabSize;
import '../../shell/page_column.dart';
import '../projects/entity_menu.dart';
import '../projects/entity_style.dart';
import '../projects/undo_toaster.dart';
import 'merge_tag_dialog.dart';
import 'tags_providers.dart';

/// Longest tag name accepted.
const int tagNameMaxLength = 60;

enum _Sort { name, usage }

/// A clash between a typed name and an existing tag, as a message.
class _Clash {
  const _Clash(this.message, this.existing);

  final String message;
  final TagRow? existing;
}

_Clash _describeClash(
  AppLocalizations l10n,
  TagNameTaken error,
  List<TagRow> tags,
) {
  final existing = tags.where((t) => t.id == error.existingTagId).firstOrNull;
  if (existing == null) return _Clash(l10n.tagsErrorTaken(error.name), null);
  final same =
      existing.name.trim().toLowerCase() == error.name.trim().toLowerCase();
  return _Clash(
    same
        ? l10n.tagsErrorTaken(existing.name)
        : l10n.tagsErrorSimilar(existing.name),
    existing,
  );
}

String? _validate(AppLocalizations l10n, String raw) {
  final name = raw.trim();
  if (name.isEmpty) return l10n.tagsErrorNameRequired;
  if (name.length > tagNameMaxLength) {
    return l10n.tagsErrorNameTooLong(tagNameMaxLength);
  }
  return null;
}

class TagsScreen extends ConsumerStatefulWidget {
  const TagsScreen({super.key});

  @override
  ConsumerState<TagsScreen> createState() => _TagsScreenState();
}

class _TagsScreenState extends ConsumerState<TagsScreen> {
  String _query = '';
  _Sort _sort = _Sort.name;
  String? _renaming;
  final FocusNode _createFocus = FocusNode(debugLabel: 'TagCreate');

  @override
  void dispose() {
    _createFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final width = MediaQuery.sizeOf(context).width;
    final g = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    final bottom = width < 600
        ? androidFabSize + TfSpacing.s6 + TfSpacing.s5
        : TfSpacing.s7;
    final tags = ref.watch(tagsAllProvider);
    final usage = ref.watch(tagUsageProvider).value;

    return PageColumn(
      child: ListView(
        padding: EdgeInsets.fromLTRB(g, g, g, bottom),
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: IntrinsicWidth(
                child: TfButton.tertiary(
              label: l10n.tagsBack,
              onPressed: () => goBackOr(context, const ProjectsRoute()),
            )),
          ),
          Semantics(
            header: true,
            child: Text(
              l10n.tagsTitle,
              style: Theme.of(context).textTheme.headlineLarge,
            ),
          ),
          const SizedBox(height: TfSpacing.s5),
          _CreateRow(focusNode: _createFocus),
          ErrorBoundary<List<TagRow>>(
            value: tags,
            level: ErrorBoundaryLevel.component,
            reportAs: 'TagsScreen',
            onRetry: () => ref.invalidate(tagsAllProvider),
            data: (context, all) {
              if (all.isEmpty) {
                return TfEmptyState.firstUse(
                  icon: TfIcons.tag,
                  title: l10n.tagsEmptyTitle,
                  message: l10n.tagsEmptyBody,
                  actionLabel: l10n.tagsEmptyAction,
                  onAction: () => _createFocus.requestFocus(),
                );
              }
              final needle = tfFoldText(_query.trim());
              final shown = [
                for (final t in all)
                  if (needle.isEmpty || tfFoldText(t.name).contains(needle)) t,
              ];
              if (_sort == _Sort.usage) {
                shown.sort((a, b) {
                  final d =
                      (usage?[b.id]?.tasks ?? 0) - (usage?[a.id]?.tasks ?? 0);
                  return d != 0 ? d : a.name.compareTo(b.name);
                });
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: TfSpacing.s3,
                    runSpacing: TfSpacing.s3,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: MediaQuery.sizeOf(context).width < 600
                            ? MediaQuery.sizeOf(context).width - 2 * g
                            : 280,
                        child: TfSearchField(
                          hintText: l10n.tagsSearchHint,
                          semanticLabel: l10n.tagsSearchLabel,
                          clearLabel: l10n.tagsClearSearch,
                          onChanged: (v) => setState(() => _query = v),
                          onCleared: () => setState(() => _query = ''),
                        ),
                      ),
                      SizedBox(
                          width: 220,
                          child: TfSegmentedControl<_Sort>(
                            semanticLabel: l10n.tagsSortLabel,
                            value: _sort,
                            onChanged: (v) => setState(() => _sort = v),
                            segments: [
                              TfSegment(
                                value: _Sort.name,
                                label: l10n.tagsSortName,
                              ),
                              TfSegment(
                                value: _Sort.usage,
                                label: l10n.tagsSortUsage,
                              ),
                            ],
                          )),
                    ],
                  ),
                  const SizedBox(height: TfSpacing.s4),
                  if (shown.isEmpty)
                    TfEmptyState.noResults(
                      title: l10n.tagsNoResultsTitle,
                      message: l10n.tagsNoResultsBody,
                      clearLabel: l10n.tagsNoResultsClear,
                      onClear: () => setState(() => _query = ''),
                    )
                  else
                    for (final t in shown)
                      _TagRow(
                        key: ValueKey('tag:${t.id}'),
                        tag: t,
                        all: all,
                        used: usage?[t.id]?.tasks,
                        renaming: _renaming == t.id,
                        onRename: () => setState(() => _renaming = t.id),
                        onRenameDone: () => setState(() => _renaming = null),
                      ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

// ─── Create ─────────────────────────────────────────────────────────────────

class _CreateRow extends ConsumerStatefulWidget {
  const _CreateRow({required this.focusNode});

  final FocusNode focusNode;

  @override
  ConsumerState<_CreateRow> createState() => _CreateRowState();
}

class _CreateRowState extends ConsumerState<_CreateRow> {
  final _controller = TextEditingController();
  String? _error;
  TagRow? _clashWith;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final l10n = context.l10n;
    final error = _validate(l10n, _controller.text);
    if (error != null) {
      setState(() {
        _error = error;
        _clashWith = null;
      });
      return;
    }
    final repo = ref.read(tagRepositoryProvider);
    final name = _controller.text.trim();
    final existing = ref.read(tagsAllProvider).value ?? const <TagRow>[];
    _Clash? clash;
    setState(() => _busy = true);
    final ok = await runWrite(
      context,
      ref,
      where: 'tag.create',
      write: () async {
        try {
          await repo.create(name: name);
        } on TagNameTaken catch (e) {
          clash = _describeClash(l10n, e, existing);
        }
      },
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (clash != null) {
        _error = clash!.message;
        _clashWith = clash!.existing;
      } else if (ok) {
        _controller.clear();
        _error = null;
        _clashWith = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TfTextField(
                  controller: _controller,
                  focusNode: widget.focusNode,
                  hintText: l10n.tagsAddHint,
                  semanticLabel: l10n.tagsAddLabel,
                  errorText: _error,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) {
                    if (_error != null) {
                      setState(() {
                        _error = null;
                        _clashWith = null;
                      });
                    }
                  },
                  onSubmitted: (_) => _add(),
                ),
              ),
              const SizedBox(width: TfSpacing.s3),
              // A long label (Spanish, big text) wraps inside at most 40% of
              // the row instead of pushing the field off the screen.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.4,
                ),
                child: IntrinsicWidth(
                  child: TfButton.primary(
                    label: l10n.tagsAddButton,
                    onPressed: _busy ? null : _add,
                  ),
                ),
              ),
            ],
          ),
          if (_clashWith != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: IntrinsicWidth(
                  child: TfButton.tertiary(
                label: l10n.tagsUseExisting(_clashWith!.name),
                onPressed: () {
                  _controller.clear();
                  setState(() {
                    _error = null;
                    _clashWith = null;
                  });
                },
              )),
            ),
        ],
      ),
    );
  }
}

// ─── Row ────────────────────────────────────────────────────────────────────

class _TagRow extends ConsumerWidget {
  const _TagRow({
    super.key,
    required this.tag,
    required this.all,
    required this.used,
    required this.renaming,
    required this.onRename,
    required this.onRenameDone,
  });

  final TagRow tag;
  final List<TagRow> all;
  final int? used;
  final bool renaming;
  final VoidCallback onRename;
  final VoidCallback onRenameDone;

  Future<void> _recolour(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final picked = await showTfAdaptivePicker<TfPaletteColour>(
      context,
      semanticLabel: l10n.tagsColourLabel,
      closeLabel: l10n.commonClose,
      title: l10n.tagsColourLabel,
      builder: (ctx, close) => Padding(
        padding: const EdgeInsets.all(TfSpacing.s4),
        child: TfColourPicker(
          value: TfPaletteColour.fromKey(tag.colour),
          autofocus: true,
          nameOf: (c) => colourName(l10n, c),
          onChanged: (c) => close(c),
        ),
      ),
    );
    if (picked == null || !context.mounted) return;
    final repo = ref.read(tagRepositoryProvider);
    await runWrite(
      context,
      ref,
      where: 'tag.colour',
      write: () async {
        await repo.update(tag.id, colour: Value(picked.key));
      },
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final repo = ref.read(tagRepositoryProvider);
    final tombstones = ref.read(tombstoneServiceProvider);
    final toaster = UndoToaster(context, ref);
    final counts = await repo.deleteCounts(tag.id);
    if (!context.mounted) return;
    final links = counts.byTable['task_tags'] ?? 0;
    final confirmed = await showTfDestructiveDialog(
      context,
      title: l10n.tagsDeleteTitle(tag.name),
      message: l10n.tagsDeleteMessage,
      confirmLabel: l10n.tagsDeleteConfirm,
      cancelLabel: l10n.tagsCancel,
      consequences: [
        TfConsequence(label: l10n.tagsDeleteTasks, count: '$links'),
      ],
    );
    if (!confirmed || !context.mounted) return;
    String? deleteHlc;
    final ok = await runWrite(
      context,
      ref,
      where: 'tag.delete',
      write: () async {
        deleteHlc = (await repo.delete(tag.id)).deleteHlc;
      },
    );
    if (!ok) return;
    toaster.show(
      message: l10n.tagsToastDeleted(tag.name),
      debugLabel: 'tag.delete',
      undo: guardedRestore(
        tombstones,
        'tags',
        tag.id,
        deleteHlc: deleteHlc,
      ),
    );
  }

  Future<void> _merge(BuildContext context, {String? targetId}) async {
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    final outcome = await showMergeTagDialog(
      context,
      source: tag,
      initialTargetId: targetId,
    );
    if (outcome == null) return;
    scope?.showToast(
      TfToastData(
        message: l10n.tagsToastMerged(
          outcome.source.name,
          outcome.target.name,
          outcome.result.membershipsAdded,
        ),
        dismissLabel: l10n.commonDismiss,
        kind: TfToastKind.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final colour = entityColour(tag.colour);

    if (renaming) {
      return _RenameRow(
        tag: tag,
        all: all,
        onDone: onRenameDone,
        onMerge: (targetId) {
          onRenameDone();
          _merge(context, targetId: targetId);
        },
      );
    }

    return Container(
      constraints: const BoxConstraints(minHeight: TfSize.xl),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.borderDivider)),
      ),
      padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
      child: Row(
        children: [
          ColourDot(colour: colour),
          const SizedBox(width: TfSpacing.s4),
          Expanded(
            child: Text(
              tag.name,
              style: text.bodyLarge,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: TfSpacing.s3),
          Flexible(
            child: TfLoadingValue(
              text: used == null ? null : l10n.tagsUsage(used!),
              loadingLabel: l10n.commonLoading,
              style: text.bodySmall?.copyWith(color: c.textSecondary),
            ),
          ),
          EntityMenuButton(
            label: l10n.tagsMenuLabel(tag.name),
            sheetTitle: tag.name,
            entriesBuilder: () => [
              TfMenuItem(
                label: l10n.tagsMenuRename,
                icon: TfIcons.edit,
                onSelected: onRename,
              ),
              TfMenuItem(
                label: l10n.tagsMenuColour,
                icon: TfIcons.tag,
                onSelected: () => _recolour(context, ref),
              ),
              TfMenuItem(
                label: l10n.tagsMenuShowTasks,
                icon: TfIcons.filter,
                onSelected: () => TasksRoute(tagId: tag.id).go(context),
              ),
              TfMenuItem(
                label: l10n.tagsMenuMerge,
                icon: TfIcons.merge,
                onSelected: () => _merge(context),
              ),
              const TfMenuDivider(),
              TfMenuItem(
                label: l10n.tagsMenuDelete,
                icon: TfIcons.delete,
                destructive: true,
                onSelected: () => _delete(context, ref),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RenameRow extends ConsumerStatefulWidget {
  const _RenameRow({
    required this.tag,
    required this.all,
    required this.onDone,
    required this.onMerge,
  });

  final TagRow tag;
  final List<TagRow> all;
  final VoidCallback onDone;
  final ValueChanged<String> onMerge;

  @override
  ConsumerState<_RenameRow> createState() => _RenameRowState();
}

class _RenameRowState extends ConsumerState<_RenameRow> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.tag.name);
  String? _error;
  TagRow? _clashWith;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final error = _validate(l10n, _controller.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final name = _controller.text.trim();
    if (name == widget.tag.name) {
      widget.onDone();
      return;
    }
    final repo = ref.read(tagRepositoryProvider);
    _Clash? clash;
    setState(() => _busy = true);
    final ok = await runWrite(
      context,
      ref,
      where: 'tag.rename',
      write: () async {
        try {
          await repo.rename(widget.tag.id, name);
        } on TagNameTaken catch (e) {
          clash = _describeClash(l10n, e, widget.all);
        }
      },
    );
    if (!mounted) return;
    if (clash != null) {
      setState(() {
        _busy = false;
        _error = clash!.message;
        _clashWith = clash!.existing;
      });
    } else if (ok) {
      widget.onDone();
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TfSpacing.s3),
      child: CallbackShortcuts(
        bindings: {
          for (final a in AppShortcutRegistry.escape.activators)
            a: widget.onDone,
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TfTextField(
                    controller: _controller,
                    autofocus: true,
                    semanticLabel: l10n.tagsRenameLabel(widget.tag.name),
                    errorText: _error,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) {
                      if (_error != null) {
                        setState(() {
                          _error = null;
                          _clashWith = null;
                        });
                      }
                    },
                    onSubmitted: (_) => _save(),
                  ),
                ),
                const SizedBox(width: TfSpacing.s3),
                TfButton.primary(
                  label: l10n.tagsRenameSave,
                  onPressed: _busy ? null : _save,
                ),
                const SizedBox(width: TfSpacing.s2),
                TfButton.secondary(
                  label: l10n.tagsCancel,
                  onPressed: widget.onDone,
                ),
              ],
            ),
            if (_clashWith != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: IntrinsicWidth(
                    child: TfButton.tertiary(
                  label: l10n.tagsMergeInstead(
                    widget.tag.name,
                    _clashWith!.name,
                  ),
                  onPressed: () => widget.onMerge(_clashWith!.id),
                )),
              ),
          ],
        ),
      ),
    );
  }
}
