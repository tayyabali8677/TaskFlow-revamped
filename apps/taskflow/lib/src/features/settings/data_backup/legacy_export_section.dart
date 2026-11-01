/// Settings > Data and backup > Export for the old app (P1-T23).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../di/data_busy.dart';
import '../../../l10n/l10n.dart';
import 'legacy_export_controller.dart';
import 'shared_widgets.dart';

class LegacyExportSection extends ConsumerWidget {
  const LegacyExportSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final view = ref.watch(legacyExportControllerProvider);
    final controller = ref.read(legacyExportControllerProvider.notifier);
    final blocked = view.busy || ref.watch(dataBusyProvider) != null;
    final notice = view.notice;

    final body = theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary);
    return Column(
      key: const ValueKey('legacy-export-section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SubHeading(l10n.legacyExportTitle),
        const SizedBox(height: TfSpacing.s3),
        Text(l10n.legacyExportIntro, style: theme.textTheme.bodyLarge),
        const SizedBox(height: TfSpacing.s3),
        InlineNotice(isError: true, text: l10n.legacyExportMergeWarning),
        const SizedBox(height: TfSpacing.s3),
        Text(l10n.legacyExportLimits, style: body),
        const SizedBox(height: TfSpacing.s5),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            TfButton.secondary(
              label: l10n.legacyExportButton,
              onPressed: blocked
                  ? null
                  : () => unawaited(controller.export(
                        compressed: false,
                        dialogTitle: l10n.legacyExportButton,
                      )),
            ),
            TfButton.tertiary(
              label: l10n.legacyExportGzipButton,
              onPressed: blocked
                  ? null
                  : () => unawaited(controller.export(
                        compressed: true,
                        dialogTitle: l10n.legacyExportGzipButton,
                      )),
            ),
          ],
        ),
        if (view.busy) ...[
          const SizedBox(height: TfSpacing.s4),
          ProgressBlock(
            title: l10n.legacyExportWorking,
            caption: l10n.legacyExportWorkingCaption,
          ),
        ],
        if (notice != null) ...[
          const SizedBox(height: TfSpacing.s4),
          InlineNotice(
            isError: notice.isError,
            text: notice.isError
                ? l10n.legacyExportFailed
                : l10n.legacyExportSaved(
                    notice.report!.counts['tasks'] ?? 0,
                    notice.report!.counts['subtasks'] ?? 0,
                    notice.report!.counts['recurringTasks'] ?? 0,
                    (notice.report!.counts['areas'] ?? 0) +
                        (notice.report!.counts['projects'] ?? 0),
                  ),
          ),
          if (!notice.isError && notice.report!.rulesWithEndCondition > 0) ...[
            const SizedBox(height: TfSpacing.s3),
            Text(
              l10n.legacyExportEndConditions(
                notice.report!.rulesWithEndCondition,
              ),
              style: body,
            ),
          ],
        ],
      ],
    );
  }
}
