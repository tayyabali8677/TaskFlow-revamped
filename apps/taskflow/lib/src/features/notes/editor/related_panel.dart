/// What a note is connected to: notes that mention it, notes it mentions and
/// the tasks it links, each in its own section so one failing read does not
/// blank the rest (the whole panel is one provider, retried together).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import 'note_editor_providers.dart';

class RelatedPanel extends ConsumerWidget {
  const RelatedPanel({super.key, required this.noteId, this.onNavigate});

  final String noteId;

  /// Called before navigating (closes the panel that hosts this one).
  final VoidCallback? onNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final related = ref.watch(noteRelatedProvider(noteId));
    return related.when(
      skipLoadingOnReload: true,
      loading: () => SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 3),
      ),
      error: (e, _) => TfErrorState.component(
        key: const ValueKey('related-error'),
        title: l10n.neditRelatedErrorTitle,
        message: l10n.neditRelatedError,
        retryLabel: l10n.notesRetry,
        onRetry: () => ref.invalidate(noteRelatedProvider(noteId)),
      ),
      data: (r) {
        if (r.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(TfSpacing.s4),
            child: Text(
              l10n.neditRelatedEmpty,
              key: const ValueKey('related-empty'),
            ),
          );
        }
        return ListView(
          shrinkWrap: true,
          key: const ValueKey('related'),
          children: [
            _Section(
              title: l10n.neditBacklinks,
              rows: [for (final n in r.backlinks) _noteRow(context, l10n, n)],
            ),
            _Section(
              title: l10n.neditOutgoing,
              rows: [for (final n in r.outgoing) _noteRow(context, l10n, n)],
            ),
            _Section(
              title: l10n.neditLinkedTasks,
              rows: [
                for (final t in r.tasks)
                  _LinkRow(
                    title: t.title,
                    onTap: () {
                      onNavigate?.call();
                      TaskDetailRoute(t.id).go(context);
                    },
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _noteRow(BuildContext context, AppLocalizations l10n, NoteRow n) =>
      _LinkRow(
        title: n.title.trim().isEmpty ? l10n.notesUntitled : n.title,
        onTap: () {
          onNavigate?.call();
          NoteDetailRoute(n.id).go(context);
        },
      );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            TfSpacing.s3,
            TfSpacing.s4,
            TfSpacing.s3,
            TfSpacing.s2,
          ),
          child: Semantics(
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleSmall),
          ),
        ),
        ...rows,
      ],
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: TfSpacing.s3,
                vertical: TfSpacing.s2,
              ),
              child: Text(title),
            ),
          ),
        ),
      );
}
