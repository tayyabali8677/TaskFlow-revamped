/// `/daily` (S-04): finds or creates today's note and opens it in the editor.
///
/// A short hand-off, not a page of its own: while the note is found it shows a
/// quiet loading line, then replaces itself with the note's editor. If the
/// write fails it says so and offers another try. A create offers a guarded
/// Undo (see `daily_note_service.dart`).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_reporter.dart';
import '../../core/undo/undo_service.dart';
import '../../di/notes_providers.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../../shell/page_column.dart';
import '../projects/undo_toaster.dart';
import 'daily_note_service.dart';

final dailyNoteServiceProvider = Provider<DailyNoteService>(
  (ref) => DailyNoteService(
    ref.watch(noteRepositoryProvider),
    ref.watch(noteFolderRepositoryProvider),
  ),
);

class DailyNoteScreen extends ConsumerStatefulWidget {
  const DailyNoteScreen({super.key});

  @override
  ConsumerState<DailyNoteScreen> createState() => _DailyNoteScreenState();
}

class _DailyNoteScreenState extends ConsumerState<DailyNoteScreen> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  Future<void> _open() async {
    if (!mounted) return;
    setState(() => _failed = false);
    final toaster = UndoToaster(context, ref);
    final service = ref.read(dailyNoteServiceProvider);
    final l10n = context.l10n;
    final reporter = ref.read(errorReporterProvider);
    final DailyNoteOutcome outcome;
    try {
      outcome = await service.findOrCreate(ref.read(todayProvider));
    } on Object catch (error, stack) {
      reporter.report(error, stack, where: 'daily-note.open');
      if (mounted) setState(() => _failed = true);
      return;
    }
    if (outcome.created) {
      toaster.show(
        message: l10n.dnoteCreatedToast,
        debugLabel: 'daily-note.create',
        undo: UndoGuard.ifUnchanged(
          stillMatches: () => service.untouched(outcome),
          undo: () => service.undoCreate(outcome),
        ),
      );
    }
    if (!mounted) return;
    NoteDetailRoute(outcome.note.id).go(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final gutter =
        MediaQuery.sizeOf(context).width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    return PageColumn(
      child: ListView(
        key: const ValueKey('daily-note'),
        padding: EdgeInsets.all(gutter),
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.dnoteTitle,
              style: Theme.of(context).textTheme.headlineLarge,
            ),
          ),
          const SizedBox(height: TfSpacing.s5),
          if (_failed)
            TfErrorState.component(
              title: l10n.dnoteErrorTitle,
              message: l10n.dnoteError,
              retryLabel: l10n.dnoteRetry,
              onRetry: _open,
            )
          else
            TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 2),
        ],
      ),
    );
  }
}
