/// The presentational pieces of the import flow: record counts, warnings, the
/// reconciliation table and the saved-report buttons. No state machine here.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_import/tf_import.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import 'file_gateway.dart';
import 'formatting.dart';
import 'shared_widgets.dart';

/// Display order of destination tables; anything else follows alphabetically.
const List<String> _tableOrder = [
  'areas',
  'projects',
  'tasks',
  'subtasks',
  'tags',
  'task_tags',
  'recurrence_rules',
  'recurrence_overrides',
  'habits',
  'habit_completions',
  'habit_skips',
  'accounts',
  'finance_categories',
  'transactions',
  'transfers',
];

int _orderOf(String table) {
  final i = _tableOrder.indexOf(table);
  return i < 0 ? _tableOrder.length : i;
}

/// "12 new · 3 updated · 40 unchanged" for one table.
String countsSummary(AppLocalizations l10n, ActionCounts c) {
  final created = c.created + c.adopted;
  final updated = c.updated + c.corrected;
  final skipped = c.skippedDeleted + c.conflictSkipped;
  final parts = <String>[
    if (created > 0) l10n.importCountNew(created),
    if (updated > 0) l10n.importCountUpdated(updated),
    if (c.unchanged > 0) l10n.importCountUnchanged(c.unchanged),
    if (skipped > 0) l10n.importCountSkipped(skipped),
  ];
  return parts.isEmpty ? l10n.importCountUnchanged(0) : parts.join(' · ');
}

/// One line per table: its name, then what happens to its records.
class TableCountsList extends StatelessWidget {
  const TableCountsList({super.key, required this.rows});

  /// Table name to counts. Tables with no records are not shown.
  final Map<String, ActionCounts> rows;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final names = [
      for (final e in rows.entries)
        if (e.value.total > 0) e.key,
    ]..sort((a, b) {
        final o = _orderOf(a).compareTo(_orderOf(b));
        return o != 0 ? o : a.compareTo(b);
      });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final t in names)
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: TfSpacing.s3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tableLabel(l10n, t),
                    style: theme.textTheme.bodyLarge,
                  ),
                  Text(
                    countsSummary(l10n, rows[t]!),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Warning count plus the first few messages.
///
/// The messages are produced by the importer and are English only; they name
/// records, so they are data, not interface text.
class WarningsSummary extends StatelessWidget {
  const WarningsSummary({
    super.key,
    required this.total,
    required this.warnings,
    this.shown = 5,
  });

  final int total;
  final List<MappingWarning> warnings;
  final int shown;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final list = warnings.take(shown).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.importWarningsCount(total), style: theme.textTheme.bodyLarge),
        for (final w in list)
          Padding(
            padding: const EdgeInsets.only(top: TfSpacing.s3),
            child: Text(
              w.message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.textSecondary,
              ),
            ),
          ),
        if (total > list.length)
          Padding(
            padding: const EdgeInsets.only(top: TfSpacing.s3),
            child: Text(
              l10n.importWarningsMore(total - list.length),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}

/// The finance reconciliation, one entry per account, in plain words.
///
/// The status is a glyph AND a sentence, never colour alone.
class ReconciliationList extends StatelessWidget {
  const ReconciliationList({
    super.key,
    required this.accounts,
    required this.names,
  });

  final List<AccountReconciliation> accounts;
  final Map<String, String> names;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    String money(int? minor) =>
        minor == null ? l10n.reconUnknown : formatMinor(minor);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < accounts.length; i++)
          Builder(builder: (context) {
            final a = accounts[i];
            final (tone, label) = switch (a.status) {
              AccountReconciliationStatus.match => (
                  TfStatusTone.completed,
                  l10n.reconStatusMatch,
                ),
              AccountReconciliationStatus.drift => (
                  TfStatusTone.pending,
                  l10n.reconStatusDrift,
                ),
              AccountReconciliationStatus.floatDrift => (
                  TfStatusTone.cancelled,
                  l10n.reconStatusMismatchRounding,
                ),
              AccountReconciliationStatus.mismatch => (
                  TfStatusTone.cancelled,
                  l10n.reconStatusMismatch,
                ),
            };
            final detail = a.status == AccountReconciliationStatus.drift
                ? l10n.reconDetailDrift(
                    formatMinor(a.tfMinor),
                    money(a.storedMinor),
                    money(a.recomputedMinor),
                  )
                : l10n.reconDetail(
                    formatMinor(a.tfMinor),
                    money(a.recomputedMinor),
                  );
            return MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: TfSpacing.s3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      names[a.legacyAccountId] ??
                          l10n.reconAccountFallback(i + 1),
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: TfSpacing.s2),
                    TfStatusIndicator(
                        tone: tone, label: label, showGlyph: true),
                    const SizedBox(height: TfSpacing.s2),
                    Text(
                      detail,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                    if (a.skippedRecordIds.isNotEmpty)
                      Text(
                        l10n.reconSkipped(a.skippedRecordIds.length),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

/// "Save report (JSON)" and "(text)", with the outcome shown beneath.
class SaveReportButtons extends ConsumerStatefulWidget {
  const SaveReportButtons({super.key, required this.report});

  final ImportReport report;

  @override
  ConsumerState<SaveReportButtons> createState() => _SaveReportButtonsState();
}

class _SaveReportButtonsState extends ConsumerState<SaveReportButtons> {
  bool _busy = false;
  bool? _saved;

  Future<void> _save(String extension, String mime, String content) async {
    final title = context.l10n.reportSavePickerTitle;
    final gateway = ref.read(fileGatewayProvider);
    final id = widget.report.runId;
    final short = id.length > 8 ? id.substring(0, 8) : id;
    setState(() {
      _busy = true;
      _saved = null;
    });
    bool? saved;
    try {
      final ok = await gateway.saveFile(
        dialogTitle: title,
        fileName: 'taskflow-import-report-$short.$extension',
        bytes: Uint8List.fromList(utf8.encode(content)),
        mimeType: mime,
      );
      saved = ok ? true : null; // cancelled: say nothing
    } on Object {
      saved = false;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _saved = saved;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            TfButton.secondary(
              label: l10n.reportSaveJson,
              onPressed: _busy
                  ? null
                  : () => unawaited(_save(
                        'json',
                        'application/json',
                        widget.report.toJsonString(pretty: true),
                      )),
            ),
            TfButton.secondary(
              label: l10n.reportSaveText,
              onPressed: _busy
                  ? null
                  : () => unawaited(_save(
                        'txt',
                        'text/plain',
                        widget.report.toSummaryText(),
                      )),
            ),
          ],
        ),
        if (_saved != null) ...[
          const SizedBox(height: TfSpacing.s4),
          InlineNotice(
            text: _saved! ? l10n.reportSaved : l10n.reportSaveFailed,
            isError: !_saved!,
          ),
        ],
      ],
    );
  }
}
