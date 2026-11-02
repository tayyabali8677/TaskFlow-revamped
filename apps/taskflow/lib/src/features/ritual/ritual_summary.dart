/// What a completed ritual or review holds, read back as a short summary.
///
/// The task lists are snapshots of ids: titles are read live, and a task that
/// has since been deleted is counted, not shown.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import 'ritual_providers.dart';

/// One labelled paragraph, or nothing when [text] is blank.
class SummaryText extends StatelessWidget {
  const SummaryText({super.key, required this.label, required this.text});

  final String label;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final t = text?.trim() ?? '';
    if (t.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: TfSpacing.s1),
          Text(t, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}

/// The tasks of a snapshot of [ids], titles read live.
class SummaryTasks extends ConsumerWidget {
  const SummaryTasks({super.key, required this.label, required this.ids});

  final String label;
  final List<String> ids;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ids.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final tasks = ref.watch(tasksByIdsProvider(ids.join(',')));
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: TfSpacing.s1),
          if (tasks.hasValue) ...[
            for (final t in tasks.requireValue)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: TfSpacing.s1),
                child: Text(t.title, style: theme.textTheme.bodyLarge),
              ),
            if (tasks.requireValue.length < ids.length)
              Text(
                l10n.ritualTasksGone(ids.length - tasks.requireValue.length),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: c.textSecondary,
                ),
              ),
          ] else if (tasks.hasError)
            Text(
              l10n.ritualStepDegraded,
              style: theme.textTheme.bodySmall?.copyWith(
                color: c.textSecondary,
              ),
            )
          else
            TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 1),
        ],
      ),
    );
  }
}
