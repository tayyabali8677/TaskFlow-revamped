/// Picks a note or a task to link from the editor (the `[[` picker of P5-T12).
///
/// A title lookup, not the full-text index: titles that start with the typed
/// text come first. A lookup that fails shows a calm line and keeps the
/// dialog open; the document is never touched until a row is chosen.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../di/notes_providers.dart';
import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import 'note_editor_controller.dart';

/// One choice in the picker.
typedef LinkChoice = ({String id, String title});

/// Asks which [kind] to link; null when cancelled. [excludeId] is the note
/// being edited (a note does not link to itself).
Future<LinkChoice?> pickLinkTarget(
  BuildContext context, {
  required NoteCardKind kind,
  String? excludeId,
}) =>
    showTfDialog<LinkChoice>(
      context,
      builder: (ctx) => _LinkPicker(kind: kind, excludeId: excludeId),
    );

class _LinkPicker extends ConsumerStatefulWidget {
  const _LinkPicker({required this.kind, this.excludeId});

  final NoteCardKind kind;
  final String? excludeId;

  @override
  ConsumerState<_LinkPicker> createState() => _LinkPickerState();
}

class _LinkPickerState extends ConsumerState<_LinkPicker> {
  final TextEditingController _query = TextEditingController();
  List<LinkChoice> _results = const [];
  bool _loading = true;
  bool _failed = false;
  int _token = 0;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search(String text) async {
    final mine = ++_token;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final List<LinkChoice> found;
      if (widget.kind == NoteCardKind.note) {
        final rows = await ref
            .read(noteSearchRepositoryProvider)
            .pickByTitle(text, excludeId: widget.excludeId);
        found = [for (final n in rows) (id: n.id, title: n.title)];
      } else {
        final tasks = ref.read(taskRepositoryProvider);
        final rows = text.trim().isEmpty
            ? <TaskRow>[]
            : await tasks.search(text, limit: 10);
        found = [for (final t in rows) (id: t.id, title: t.title)];
      }
      if (!mounted || mine != _token) return;
      setState(() {
        _results = found;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || mine != _token) return;
      setState(() {
        _results = const [];
        _loading = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final isNote = widget.kind == NoteCardKind.note;
    final String? hint = _failed
        ? l10n.neditPickerError
        : _loading
            ? null
            : _results.isEmpty
                ? (isNote || _query.text.trim().isNotEmpty
                    ? l10n.neditPickerNone
                    : l10n.neditPickerTypeTask)
                : null;
    return TfDialog(
      title: isNote ? l10n.neditPickerTitleNote : l10n.neditPickerTitleTask,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfSearchField(
            controller: _query,
            clearLabel: l10n.notesSearchClear,
            hintText: l10n.neditPickerSearch,
            semanticLabel: l10n.neditPickerSearch,
            onChanged: _search,
            onCleared: () => _search(''),
          ),
          const SizedBox(height: TfSpacing.s3),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: hint != null
                ? Padding(
                    padding: const EdgeInsets.all(TfSpacing.s3),
                    child: Text(
                      hint,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  )
                : ListView(
                    shrinkWrap: true,
                    children: [
                      for (final r in _results)
                        _Row(
                          title: r.title.trim().isEmpty
                              ? l10n.notesUntitled
                              : r.title,
                          onTap: () => Navigator.of(context).pop(r),
                        ),
                    ],
                  ),
          ),
        ],
      ),
      actions: [
        TfButton.secondary(
          label: l10n.notesFormCancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.title, required this.onTap});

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
