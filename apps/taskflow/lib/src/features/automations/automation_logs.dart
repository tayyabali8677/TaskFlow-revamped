/// The run log (S-82): what each rule did, to which task, and how it went,
/// newest first, with filters by rule and status, a jump to the affected task
/// (while it exists), clearing old entries and a CSV export.
///
/// Clearing keeps the last two days on purpose: the engine reads recent
/// entries to know a rule already ran for an event and to cap how often a rule
/// runs, so wiping today's would let a time-of-day rule run twice today.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../core/errors/error_reporter.dart';
import '../../core/feedback/write_failed.dart';
import '../../di/providers.dart';
import '../../di/rpg_providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../settings/data_backup/file_gateway.dart' show fileGatewayProvider;
import 'automation_data.dart';
import 'automation_labels.dart';

/// From this width a computer lays each entry out in columns.
const double logTableBreakpoint = 900;

/// The ages "clear old entries" offers; never less than two days.
const List<int> clearAges = [7, 30, 90];

class LogsTab extends ConsumerWidget {
  const LogsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final filter = ref.watch(logFilterProvider);
    final data = ref.watch(logDataProvider);
    final rules = ref.watch(rulesDataProvider).asData?.value;
    final names = {
      for (final l in rules?.lines ?? const <RuleLine>[])
        l.rule.id: l.rule.name,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Filters(rules: rules, filter: filter),
        const SizedBox(height: TfSpacing.s4),
        ErrorBoundary<LogData>(
          value: data,
          level: ErrorBoundaryLevel.component,
          reportAs: 'AutomationLogs',
          onRetry: () => ref.invalidate(logDataProvider),
          loading: (_) => TfSkeletonList(
            semanticLabel: l10n.commonLoading,
            rows: 5,
            twoLines: true,
          ),
          data: (context, d) {
            if (d.entries.isEmpty) {
              return filter.ruleId != null || filter.status != null
                  ? TfEmptyState.noResults(
                      title: l10n.autoLogsNoMatchTitle,
                      message: l10n.autoLogsNoMatchBody,
                      clearLabel: l10n.autoLogsClearFilters,
                      onClear: () =>
                          ref.read(logFilterProvider.notifier).clear(),
                    )
                  : TfEmptyState.firstUse(
                      title: l10n.autoLogsEmptyTitle,
                      message: l10n.autoLogsEmptyBody,
                      actionLabel: l10n.autoNewRule,
                      onAction: () => const RuleBuilderRoute().go(context),
                    );
            }
            return _Entries(data: d, names: names);
          },
        ),
      ],
    );
  }
}

class _Filters extends ConsumerWidget {
  const _Filters({required this.rules, required this.filter});

  final RulesData? rules;
  final LogFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final notifier = ref.read(logFilterProvider.notifier);
    final ruleOptions = <TfSelectOption<String?>>[
      TfSelectOption(value: null, label: l10n.autoLogsAllRules),
      for (final l in rules?.lines ?? const <RuleLine>[])
        TfSelectOption(value: l.rule.id, label: l.rule.name),
    ];
    return Wrap(
      spacing: TfSpacing.s4,
      runSpacing: TfSpacing.s3,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        SizedBox(
          width: 260,
          child: TfFormField(
            label: l10n.autoLogsRule,
            reserveErrorSpace: false,
            child: TfSelect<String?>(
              key: const ValueKey('log-rule'),
              semanticLabel: l10n.autoLogsRule,
              emptyMessage: l10n.autoNoOptions,
              options: ruleOptions,
              value: ruleOptions.any((o) => o.value == filter.ruleId)
                  ? filter.ruleId
                  : null,
              reserveErrorSpace: false,
              onChanged: notifier.setRule,
            ),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: TfSegmentedControl<RunStatus?>(
            key: const ValueKey('log-status'),
            semanticLabel: l10n.autoLogsStatus,
            value: filter.status,
            segments: [
              TfSegment(value: null, label: l10n.autoLogsAll),
              TfSegment(
                  value: RunStatus.success, label: l10n.autoStatusSuccess),
              TfSegment(value: RunStatus.failed, label: l10n.autoStatusFailed),
            ],
            onChanged: notifier.setStatus,
          ),
        ),
        IntrinsicWidth(
          child: TfButton.secondary(
            key: const ValueKey('log-clear'),
            label: l10n.autoLogsClear,
            onPressed: () => showClearLogsDialog(context),
          ),
        ),
        IntrinsicWidth(
          child: TfButton.secondary(
            key: const ValueKey('log-export'),
            label: l10n.autoLogsExport,
            onPressed: () => _export(context, ref),
          ),
        ),
      ],
    );
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    final gateway = ref.read(fileGatewayProvider);
    final reporter = ref.read(errorReporterProvider);
    void toast(String m, TfToastKind k) => scope?.showToast(
          TfToastData(message: m, dismissLabel: l10n.commonDismiss, kind: k),
        );
    try {
      final entries = await ref
          .read(automationLogRepositoryProvider)
          .entries(ruleId: filter.ruleId, status: filter.status);
      if (entries.isEmpty) {
        toast(l10n.autoLogsExportNothing, TfToastKind.info);
        return;
      }
      final saved = await gateway.saveFile(
        dialogTitle: l10n.autoLogsExport,
        fileName: l10n.autoLogsExportName,
        bytes: logCsv(entries, l10n),
        mimeType: 'text/csv',
      );
      if (saved) {
        toast(l10n.autoLogsExported(entries.length), TfToastKind.success);
      }
    } on Object catch (error, stack) {
      reporter.report(error, stack, where: 'automation.logs.export');
      toast(l10n.autoLogsExportFailed, TfToastKind.error);
    }
  }
}

/// The log as CSV (UTF-8, quoted fields): time, rule, status, message, task id.
/// The message is the app-language text the screen shows.
Uint8List logCsv(List<AutomationLogEntry> entries, AppLocalizations l10n) {
  String q(String s) => '"${s.replaceAll('"', '""')}"';
  final b = StringBuffer(
    '${[
      l10n.autoCsvTime,
      l10n.autoCsvRule,
      l10n.autoCsvStatus,
      l10n.autoCsvMessage,
      l10n.autoCsvTask,
    ].map(q).join(',')}\r\n',
  );
  for (final e in entries) {
    b.write(
      '${[
        DateTime.fromMillisecondsSinceEpoch(e.atMs).toIso8601String(),
        e.ruleName,
        e.status == RunStatus.success
            ? l10n.autoStatusSuccess
            : l10n.autoStatusFailed,
        logMessageText(l10n, e),
        e.taskId ?? '',
      ].map(q).join(',')}\r\n',
    );
  }
  return Uint8List.fromList(utf8.encode(b.toString()));
}

class _Entries extends StatelessWidget {
  const _Entries({required this.data, required this.names});

  final LogData data;
  final Map<String, String> names;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final wide = !tfIsTouchPlatform(context) &&
        MediaQuery.sizeOf(context).width >= logTableBreakpoint;
    return Column(
      key: const ValueKey('log-list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final e in data.entries)
          _EntryRow(
            key: ValueKey('log-${e.id}'),
            entry: e,
            taskTitle: e.taskId == null ? null : data.taskTitles[e.taskId],
            wide: wide,
          ),
        if (data.truncated)
          Padding(
            padding: const EdgeInsets.only(top: TfSpacing.s4),
            child: Text(
              l10n.autoLogsTruncated(automationLogLimit, data.total),
              key: const ValueKey('log-truncated'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: TfColorSet.of(context).textSecondary,
                  ),
            ),
          ),
      ],
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({
    super.key,
    required this.entry,
    required this.taskTitle,
    required this.wide,
  });

  final AutomationLogEntry entry;

  /// The affected task's current title, or null when it is gone (or none).
  final String? taskTitle;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final ok = entry.status == RunStatus.success;
    final at = DateTime.fromMillisecondsSinceEpoch(entry.atMs);
    final status = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          ok ? TfIcons.check : TfIcons.close,
          size: 16,
          color: ok ? c.successText : c.dangerText,
        ),
        const SizedBox(width: TfSpacing.s2),
        Text(
          ok ? l10n.autoStatusSuccess : l10n.autoStatusFailed,
          style: theme.textTheme.bodySmall?.copyWith(
            color: ok ? c.successText : c.dangerText,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
    final message =
        Text(logMessageText(l10n, entry), style: theme.textTheme.bodyMedium);
    final taskId = entry.taskId;
    final Widget? task = taskId == null
        ? null
        : taskTitle != null
            ? TfInteractive(
                key: ValueKey('log-task-$taskId'),
                onActivate: () => TaskDetailRoute(taskId).go(context),
                builder: (context, state) => Container(
                  decoration: BoxDecoration(
                    boxShadow: tfFocusRing(c, focused: state.focused),
                    borderRadius: BorderRadius.circular(TfRadius.sm),
                  ),
                  child: Text(
                    l10n.autoLogTask(taskTitle!),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: c.accentText,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              )
            : Text(
                l10n.autoLogTaskGone,
                key: ValueKey('log-task-gone-$taskId'),
                style: theme.textTheme.bodySmall?.copyWith(color: c.textMuted),
              );
    final time = Text(
      l10n.autoLogTime(at, at),
      style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
    );
    final name = Text(entry.ruleName, style: theme.textTheme.bodyMedium);
    return Semantics(
      container: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: TfSpacing.s2),
        padding: const EdgeInsets.symmetric(
          horizontal: TfSpacing.s4,
          vertical: TfSpacing.s3,
        ),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border.all(color: c.borderDivider),
          borderRadius: BorderRadius.circular(TfRadius.md),
        ),
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 150, child: time),
                  Expanded(flex: 3, child: name),
                  SizedBox(width: 140, child: status),
                  Expanded(flex: 5, child: message),
                  if (task != null) Expanded(flex: 3, child: task),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: TfSpacing.s4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [name, status],
                  ),
                  const SizedBox(height: 2),
                  message,
                  if (task != null) task,
                  time,
                ],
              ),
      ),
    );
  }
}

// ── clear old entries ───────────────────────────────────────────────────────

Future<void> showClearLogsDialog(BuildContext context) => showTfDialog<void>(
      context,
      barrierLabel: context.l10n.autoCancel,
      builder: (_) => const TfDismissOnEscape(child: _ClearDialog()),
    );

class _ClearDialog extends ConsumerStatefulWidget {
  const _ClearDialog();

  @override
  ConsumerState<_ClearDialog> createState() => _ClearDialogState();
}

class _ClearDialogState extends ConsumerState<_ClearDialog> {
  int _days = 30;
  int? _count;

  int get _beforeMs => ref
      .read(clockProvider)()
      .subtract(Duration(days: _days))
      .millisecondsSinceEpoch;

  @override
  void initState() {
    super.initState();
    _recount();
  }

  Future<void> _recount() async {
    final before = _beforeMs;
    final days = _days;
    final all = await ref.read(automationLogRepositoryProvider).entries();
    if (mounted && days == _days) {
      setState(() => _count = all.where((e) => e.atMs < before).length);
    }
  }

  Future<void> _clear() async {
    final l10n = context.l10n;
    final repo = ref.read(automationLogRepositoryProvider);
    final scope = TfOverlayScope.maybeOf(context);
    final before = _beforeMs;
    var removed = 0;
    final ok = await runWrite(
      context,
      ref,
      where: 'automation.logs.clear',
      write: () async => removed = await repo.clearBefore(before),
    );
    if (!mounted || !ok) return;
    Navigator.of(context).pop();
    scope?.showToast(
      TfToastData(
        message: l10n.autoLogsCleared(removed),
        dismissLabel: l10n.commonDismiss,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final count = _count;
    return TfDialog(
      title: l10n.autoLogsClearTitle,
      message: l10n.autoLogsClearBody,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfSegmentedControl<int>(
            key: const ValueKey('log-clear-age'),
            semanticLabel: l10n.autoLogsClearAge,
            value: _days,
            segments: [
              for (final d in clearAges)
                TfSegment(value: d, label: l10n.autoLogsClearDays(d)),
            ],
            onChanged: (d) {
              setState(() {
                _days = d;
                _count = null;
              });
              _recount();
            },
          ),
          const SizedBox(height: TfSpacing.s4),
          Text(
            count == null ? l10n.commonLoading : l10n.autoLogsClearCount(count),
            key: const ValueKey('log-clear-count'),
          ),
        ],
      ),
      actions: [
        TfButton.tertiary(
          label: l10n.autoCancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TfButton.destructive(
          key: const ValueKey('log-clear-confirm'),
          label: l10n.autoLogsClearConfirm,
          disabledReason: (count ?? 0) == 0 ? l10n.autoLogsClearNothing : null,
          onPressed: (count ?? 0) == 0 ? null : _clear,
        ),
      ],
    );
  }
}
