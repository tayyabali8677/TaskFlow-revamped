/// One recorded focus session as a list row: who it was for, when and for how
/// long, and a delete button. Shared by today's list and the history.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart' show FocusSessionRow;
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import 'focus_actions.dart';
import 'focus_labels.dart';

class FocusSessionTile extends ConsumerWidget {
  const FocusSessionTile({super.key, required this.row});

  final FocusSessionRow row;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final title = focusSessionTitle(l10n, row);
    final line = focusSessionLine(l10n, row);
    return Padding(
      key: ValueKey('focus-session-${row.id}'),
      padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Semantics(
              container: true,
              label: row.completed
                  ? '$title, $line'
                  : '$title, $line, ${l10n.focusSessionStopped}',
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge,
                  ),
                  Text(
                    row.completed ? line : '$line, ${l10n.focusSessionStopped}',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: c.textSecondary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: TfSpacing.s3),
          TfIconButton(
            icon: TfIcons.delete,
            semanticLabel: l10n.focusSessionDelete(title),
            tooltip: l10n.focusSessionDelete(title),
            onPressed: () => deleteFocusSession(context, ref, row),
          ),
        ],
      ),
    );
  }
}
