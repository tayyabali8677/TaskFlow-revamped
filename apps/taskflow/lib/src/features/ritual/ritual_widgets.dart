/// Small pieces the ritual steps share.
library;

import 'package:flutter/material.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';

/// How many tasks a read-only list shows before "and N more".
const int ritualListCap = 6;

/// A quiet sentence.
class RitualNote extends StatelessWidget {
  const RitualNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: TfColorSet.of(context).textSecondary,
            ),
      );
}

/// A small heading above a list.
class RitualLabel extends StatelessWidget {
  const RitualLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: TfSpacing.s2),
        child: Semantics(
          header: true,
          child: Text(
            text,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
      );
}

/// The titles of [tasks], at most [ritualListCap].
class TaskTitles extends StatelessWidget {
  const TaskTitles({super.key, required this.tasks});

  final List<TaskRow> tasks;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final shown = tasks.take(ritualListCap).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final t in shown)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: TfSpacing.s1),
            child: Text(t.title, style: theme.textTheme.bodyLarge),
          ),
        if (tasks.length > shown.length)
          RitualNote(l10n.ritualMore(tasks.length - shown.length)),
      ],
    );
  }
}
