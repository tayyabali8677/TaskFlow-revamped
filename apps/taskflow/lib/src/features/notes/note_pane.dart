/// The third pane of the notes screen: the selected note.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import 'notes_providers.dart';

class NotePane extends ConsumerWidget {
  const NotePane({super.key, required this.noteId});

  final String? noteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final id = noteId;
    if (id == null) {
      return Center(
        child: Text(
          l10n.notesPaneEmpty,
          key: const ValueKey('note-pane-empty'),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(color: c.textSecondary),
        ),
      );
    }
    final note = ref.watch(noteProvider(id));
    return note.when(
      skipLoadingOnReload: true,
      loading: () => SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: TfSkeletonList(
          semanticLabel: l10n.commonLoading,
          rows: 4,
          twoLines: true,
        ),
      ),
      error: (e, _) => TfErrorState.component(
        title: l10n.notesLoadErrorTitle,
        message: l10n.notesLoadError,
        retryLabel: l10n.notesRetry,
        onRetry: () => ref.invalidate(noteProvider(id)),
      ),
      data: (n) {
        if (n == null) {
          return Center(
            child: Text(
              l10n.notesPaneGone,
              key: const ValueKey('note-pane-gone'),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: c.textSecondary,
              ),
            ),
          );
        }
        final doc = NoteDocument.tryParse(n.body, format: n.bodyFormat) ??
            NoteDocument.fromPlainText(n.body);
        return ListView(
          key: const ValueKey('note-pane'),
          children: [
            Text(
              n.title.trim().isEmpty ? l10n.notesUntitled : n.title,
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: TfSpacing.s3),
            Text(
              doc.excerpt(maxLength: 900),
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: TfSpacing.s5),
            Align(
              alignment: Alignment.centerLeft,
              child: TfButton.primary(
                label: l10n.notesPreviewOpen,
                onPressed: () => NoteDetailRoute(id).push(context),
              ),
            ),
          ],
        );
      },
    );
  }
}
