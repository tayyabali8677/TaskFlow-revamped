/// Settings > Export your data (S-90, export part; P7-T38).
///
/// One flow for every format: pick what to export, watch real progress with a
/// count and a Cancel, then choose where to save. The file is built in memory
/// and written in one call at the end, so there is never a partial file.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_data/tf_data.dart'
    show
        ExportIds,
        ExportOverview,
        PrintExportIds,
        StatementExportIds,
        TrendExportIds;
import 'package:tf_domain/tf_domain.dart' show statementMonthTitle;
import 'package:tf_ui/tf_ui.dart';

import '../../../di/data_busy.dart';
import '../../../di/export_providers.dart';
import '../../../l10n/l10n.dart';
import '../../../l10n/format_scope.dart';
import '../../../router/app_router.dart';
import '../../../router/app_routes.dart' show FinanceStatementsRoute;
import '../../finance/statements/statement_labels.dart';
import '../../finance/statements/statement_providers.dart';
import '../../onboarding/modules.dart';
import '../../onboarding/onboarding_providers.dart';
import '../data_backup/shared_widgets.dart';
import 'export_controller.dart';
import 'print_labels.dart';

class ExportScreen extends ConsumerWidget {
  const ExportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final overview = ref.watch(exportOverviewProvider);
    final run = ref.watch(exportControllerProvider);
    final busyElsewhere = ref.watch(dataBusyProvider);
    final last = ref.watch(lastExportProvider).asData?.value;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          key: const ValueKey('export-screen'),
          padding: const EdgeInsets.all(TfSpacing.s6),
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TfButton.tertiary(
                label: l10n.dataBackupBackToSettings,
                onPressed: () =>
                    context.go(destinationPath(TfDestination.settings)),
              ),
            ),
            const SizedBox(height: TfSpacing.s3),
            Semantics(
              header: true,
              child: Text(
                l10n.exportTitle,
                style: theme.textTheme.headlineLarge,
              ),
            ),
            const SizedBox(height: TfSpacing.s3),
            Text(l10n.exportIntro, style: theme.textTheme.bodyLarge),
            if (last != null) ...[
              const SizedBox(height: TfSpacing.s2),
              Text(
                l10n.exportLast(last),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: TfSpacing.s6),
            if (run.isRunning) ...[
              ExportRunBlock(run: run),
              const SizedBox(height: TfSpacing.s5),
            ],
            if (run.notice != null) ...[
              ExportNoticeView(notice: run.notice!),
              const SizedBox(height: TfSpacing.s5),
            ],
            overview.when(
              loading: () => TfSkeleton(
                semanticLabel: l10n.exportOverviewLoading,
                child: const Column(
                  children: [
                    TfSkeletonBlock(height: 72),
                    SizedBox(height: TfSpacing.s4),
                    TfSkeletonBlock(height: 72),
                    SizedBox(height: TfSpacing.s4),
                    TfSkeletonBlock(height: 72),
                  ],
                ),
              ),
              error: (error, stack) => TfErrorState.component(
                title: l10n.exportOverviewErrorTitle,
                message: l10n.exportOverviewErrorBody,
                retryLabel: l10n.exportRetry,
                onRetry: () => ref.invalidate(exportOverviewProvider),
              ),
              data: (data) => data.total == 0
                  ? TfEmptyState.unavailable(
                      title: l10n.exportEmptyTitle,
                      message: l10n.exportEmptyBody,
                    )
                  : _Sections(
                      overview: data,
                      blocked: run.isRunning || busyElsewhere != null,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Sections extends ConsumerWidget {
  const _Sections({required this.overview, required this.blocked});

  final ExportOverview overview;
  final bool blocked;

  void _run(
    WidgetRef ref,
    BuildContext context,
    String id,
    String title, {
    bool copy = false,
  }) {
    final l10n = context.l10n;
    unawaited(
      ref.read(exportControllerProvider.notifier).run(
            id,
            dialogTitle: title,
            dueLabel: l10n.exportIcsDueWord,
            printLabels: buildPrintLabels(
              l10n,
              Localizations.localeOf(context).toLanguageTag(),
            ),
            copy: copy,
          ),
    );
  }

  /// Runs a statement output for the account and month chosen on the
  /// Statements screen.
  void _runStatement(
    WidgetRef ref,
    BuildContext context,
    String id,
    String title,
  ) {
    final l10n = context.l10n;
    final selection = ref.read(statementSelectionProvider);
    unawaited(
      ref.read(exportControllerProvider.notifier).run(
            id,
            dialogTitle: title,
            dueLabel: l10n.exportIcsDueWord,
            statementAccountId: ref.read(statementAccountIdProvider),
            statementMonth: selection.month,
            statementLabels:
                buildStatementLabels(l10n, TfFormatScope.of(context)),
            statementAsRecorded:
                ref.read(statementBasisProvider) == StatementBasis.asRecorded,
            statementRecordedAt: ref.read(statementRecordedAtProvider),
            statementMonthEnd: ref.read(statementMonthEndProvider),
          ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final choices = ref.watch(exportChoicesProvider);
    final notifier = ref.read(exportChoicesProvider.notifier);
    final financeOn = (ref.watch(moduleSelectionProvider).asData?.value ??
            ModuleSelection.all)
        .isEnabled(AppModule.finance);
    final statement = ref.watch(statementProvider).asData?.value;
    final statementLines = statement?.statement.lines.length ?? 0;
    final statementBody = statement == null
        ? l10n.stmtExportNoAccount
        : l10n.stmtExportBody(
            statement.account.name,
            statementMonthTitle(
              statement.statement.month,
              TfFormatScope.of(context),
            ),
          );

    Widget statementRow(String id, String name, String buttonLabel) {
      final disabled = blocked
          ? l10n.exportBusyReason
          : statementLines == 0
              ? l10n.exportNothingReason
              : null;
      return _ExportRow(
        key: ValueKey('export-$id'),
        title: name,
        body: statementBody,
        buttonLabel: buttonLabel,
        disabledReason: disabled,
        onPressed: disabled != null
            ? null
            : () => _runStatement(ref, context, id, name),
        extra: Align(
          alignment: AlignmentDirectional.centerStart,
          child: IntrinsicWidth(
            child: TfButton.tertiary(
              key: ValueKey('export-$id-change'),
              label: l10n.stmtExportChange,
              onPressed: () => FinanceStatementsRoute(
                accountId: ref.read(statementAccountIdProvider),
                month: ref.read(statementSelectionProvider).month,
              ).go(context),
            ),
          ),
        ),
      );
    }

    Widget csvRow(String id, String name, int count) => _ExportRow(
          key: ValueKey('export-$id'),
          title: name,
          body: l10n.exportCount(count),
          buttonLabel: l10n.exportButtonCsv(name),
          disabledReason: blocked
              ? l10n.exportBusyReason
              : count == 0
                  ? l10n.exportNothingReason
                  : null,
          onPressed:
              blocked || count == 0 ? null : () => _run(ref, context, id, name),
        );

    Widget printRow(
      String id,
      String name,
      String body,
      String buttonLabel,
      int count, {
      String? copyLabel,
    }) {
      final disabled = blocked
          ? l10n.exportBusyReason
          : count == 0
              ? l10n.exportNothingReason
              : null;
      return _ExportRow(
        key: ValueKey('export-$id'),
        title: name,
        body: body,
        buttonLabel: buttonLabel,
        disabledReason: disabled,
        onPressed: disabled != null ? null : () => _run(ref, context, id, name),
        copyLabel: copyLabel,
        onCopy: disabled != null
            ? null
            : () => _run(ref, context, id, name, copy: true),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SubHeading(l10n.exportSectionEverything),
        const SizedBox(height: TfSpacing.s3),
        _ExportRow(
          key: const ValueKey('export-${ExportIds.jsonFull}'),
          title: l10n.exportJsonTitle,
          body: l10n.exportJsonBody,
          extra: TfToggle(
            value: choices.includeDeleted,
            label: l10n.exportJsonIncludeDeleted,
            onChanged: blocked ? null : notifier.setIncludeDeleted,
          ),
          buttonLabel: l10n.exportButtonJson,
          disabledReason: blocked ? l10n.exportBusyReason : null,
          onPressed: blocked
              ? null
              : () => _run(
                    ref,
                    context,
                    ExportIds.jsonFull,
                    l10n.exportJsonTitle,
                  ),
        ),
        const GroupDivider(),
        SubHeading(l10n.exportSectionCalendar),
        const SizedBox(height: TfSpacing.s3),
        _ExportRow(
          key: const ValueKey('export-${ExportIds.icsSchedule}'),
          title: l10n.exportIcsTitle,
          body: l10n.exportIcsBody,
          countText: l10n.exportIcsCount(overview.scheduled),
          buttonLabel: l10n.exportButtonIcs,
          disabledReason: blocked
              ? l10n.exportBusyReason
              : overview.scheduled == 0
                  ? l10n.exportNothingReason
                  : null,
          onPressed: blocked || overview.scheduled == 0
              ? null
              : () => _run(
                    ref,
                    context,
                    ExportIds.icsSchedule,
                    l10n.exportIcsTitle,
                  ),
        ),
        const GroupDivider(),
        SubHeading(l10n.exportSectionSpreadsheets),
        const SizedBox(height: TfSpacing.s3),
        Text(
          l10n.exportCsvIntro,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: TfColorSet.of(context).textSecondary,
              ),
        ),
        const SizedBox(height: TfSpacing.s3),
        TfToggle(
          value: choices.csvUtf8Bom,
          label: l10n.exportCsvBom,
          onChanged: blocked ? null : notifier.setCsvUtf8Bom,
        ),
        const SizedBox(height: TfSpacing.s4),
        csvRow(ExportIds.csvTasks, l10n.exportCsvTasks, overview.tasks),
        const SizedBox(height: TfSpacing.s4),
        csvRow(
          ExportIds.csvProjects,
          l10n.exportCsvProjects,
          overview.projects,
        ),
        const SizedBox(height: TfSpacing.s4),
        csvRow(ExportIds.csvHabits, l10n.exportCsvHabits, overview.habits),
        const SizedBox(height: TfSpacing.s4),
        csvRow(ExportIds.csvNotes, l10n.exportCsvNotes, overview.notes),
        const SizedBox(height: TfSpacing.s4),
        csvRow(
          ExportIds.csvTransactions,
          l10n.exportCsvTransactions,
          overview.transactions,
        ),
        const GroupDivider(),
        SubHeading(l10n.printSection),
        const SizedBox(height: TfSpacing.s3),
        Text(
          l10n.printIntro,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: TfColorSet.of(context).textSecondary,
              ),
        ),
        const SizedBox(height: TfSpacing.s2),
        Text(
          l10n.printFontNote,
          key: const ValueKey('print-font-note'),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: TfColorSet.of(context).textSecondary,
              ),
        ),
        const SizedBox(height: TfSpacing.s4),
        printRow(
          PrintExportIds.taskPdf,
          l10n.printTasksTitle,
          l10n.printTasksBody,
          l10n.printButtonPdf,
          overview.tasks,
        ),
        const SizedBox(height: TfSpacing.s4),
        printRow(
          PrintExportIds.weekPdf,
          l10n.printWeekTitle,
          l10n.printWeekBody,
          l10n.printButtonPdf,
          overview.scheduled + overview.habits,
        ),
        const SizedBox(height: TfSpacing.s4),
        printRow(
          PrintExportIds.dashboardPdf,
          l10n.printDashboardTitle,
          l10n.printDashboardBody,
          l10n.printButtonPdf,
          overview.tasks + overview.habits,
        ),
        const SizedBox(height: TfSpacing.s4),
        printRow(
          PrintExportIds.standupText,
          l10n.printStandupTitle,
          l10n.printStandupBody,
          l10n.printButtonText,
          1,
          copyLabel: l10n.printButtonCopy,
        ),
        if (financeOn) ...[
          const GroupDivider(),
          SubHeading(l10n.stmtExportSection),
          const SizedBox(height: TfSpacing.s3),
          statementRow(
            StatementExportIds.pdf,
            l10n.stmtExportPdfTitle,
            l10n.stmtExportPdf,
          ),
          const SizedBox(height: TfSpacing.s4),
          statementRow(
            StatementExportIds.csv,
            l10n.stmtExportCsvTitle,
            l10n.stmtExportCsv,
          ),
        ],
      ],
    );
  }
}

/// One exportable thing: what it is, how much there is, and its button.
class _ExportRow extends StatelessWidget {
  const _ExportRow({
    super.key,
    required this.title,
    required this.body,
    required this.buttonLabel,
    required this.onPressed,
    this.countText,
    this.extra,
    this.disabledReason,
    this.copyLabel,
    this.onCopy,
  });

  final String title;
  final String body;
  final String? countText;
  final Widget? extra;
  final String buttonLabel;
  final VoidCallback? onPressed;
  final String? disabledReason;

  /// A second button beside the first: copy instead of save.
  final String? copyLabel;
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: c.textSecondary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.bodyLarge),
        const SizedBox(height: TfSpacing.s1),
        Text(body, style: muted),
        if (countText != null) ...[
          const SizedBox(height: TfSpacing.s1),
          Text(countText!, style: muted),
        ],
        if (extra != null) ...[
          const SizedBox(height: TfSpacing.s3),
          extra!,
        ],
        const SizedBox(height: TfSpacing.s3),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            TfButton.secondary(
              label: buttonLabel,
              onPressed: onPressed,
              disabledReason: disabledReason,
            ),
            if (copyLabel != null)
              TfButton.secondary(
                key: const ValueKey('export-copy'),
                label: copyLabel!,
                onPressed: onCopy,
                disabledReason: disabledReason,
              ),
          ],
        ),
      ],
    );
  }
}

String _exporterName(AppLocalizations l10n, String id) => switch (id) {
      ExportIds.jsonFull => l10n.exportJsonTitle,
      ExportIds.icsSchedule => l10n.exportIcsTitle,
      ExportIds.csvTasks => l10n.exportCsvTasks,
      ExportIds.csvProjects => l10n.exportCsvProjects,
      ExportIds.csvHabits => l10n.exportCsvHabits,
      ExportIds.csvNotes => l10n.exportCsvNotes,
      ExportIds.csvTransactions => l10n.exportCsvTransactions,
      PrintExportIds.taskPdf => l10n.printTasksTitle,
      PrintExportIds.weekPdf => l10n.printWeekTitle,
      PrintExportIds.dashboardPdf => l10n.printDashboardTitle,
      PrintExportIds.standupText => l10n.printStandupTitle,
      StatementExportIds.pdf => l10n.stmtExportPdfTitle,
      StatementExportIds.csv => l10n.stmtExportCsvTitle,
      TrendExportIds.csv => l10n.fanlExportTitle,
      _ => id,
    };

/// Real progress with a count and a Cancel, never an indeterminate spinner.
class ExportRunBlock extends ConsumerWidget {
  const ExportRunBlock({super.key, required this.run});

  final ExportRunState run;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final name = _exporterName(l10n, run.runningId!);
    final progress = run.progress;
    final saving = run.stage == ExportStage.saving;
    return ProgressBlock(
      key: const ValueKey('export-progress'),
      title: l10n.exportRunningTitle(name),
      caption: saving
          ? l10n.exportSavingCaption
          : progress == null
              ? l10n.exportStarting
              : l10n.exportProgressCaption(progress.done, progress.total),
      fraction: saving ? 1 : progress?.fraction,
      cancelLabel: run.canCancel ? l10n.exportCancel : null,
      onCancel: run.canCancel
          ? ref.read(exportControllerProvider.notifier).cancel
          : null,
    );
  }
}

class ExportNoticeView extends StatelessWidget {
  const ExportNoticeView({super.key, required this.notice});

  final ExportNotice notice;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return switch (notice) {
      ExportSaved(:final fileName, :final count, :final warnings) =>
        InlineNotice(
          key: const ValueKey('export-notice'),
          text: warnings.isEmpty
              ? l10n.exportSaved(fileName, count)
              : '${l10n.exportSaved(fileName, count)} '
                  '${l10n.printScriptWarning(_scriptNames(l10n, warnings))}',
        ),
      ExportCopiedNotice() => InlineNotice(
          key: const ValueKey('export-notice'),
          text: l10n.printCopied,
        ),
      ExportCancelledNotice() => InlineNotice(
          key: const ValueKey('export-notice'),
          text: l10n.exportCancelledNotice,
        ),
      ExportNothingNotice() => InlineNotice(
          key: const ValueKey('export-notice'),
          text: l10n.exportNothingNotice,
        ),
      ExportFailedNotice() => InlineNotice(
          key: const ValueKey('export-notice'),
          isError: true,
          text: l10n.exportFailedNotice,
        ),
    };
  }
}

/// `script-arabic`, `script-cjk` and `script-other` as words.
String _scriptNames(AppLocalizations l10n, List<String> warnings) => [
      for (final w in warnings)
        switch (w) {
          'script-arabic' => l10n.printScriptArabic,
          'script-cjk' => l10n.printScriptCjk,
          _ => l10n.printScriptOther,
        },
    ].join(', ');
