/// The history of one goal: every record that counts, and on request the ones
/// that do not (corrected, voided), with what can be done to each.
///
/// Edit writes a correction, Reverse records a transfer that bounced, Delete
/// voids; a voided record can be restored from the audit list. Nothing is ever
/// erased.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../projects/entity_menu.dart';
import '../../tasks/form/form_labels.dart';
import '../common/finance_widgets.dart';
import '../finance_providers.dart';
import '../planning_providers.dart';
import 'contribution_form.dart' show signedMoney;
import 'goal_actions.dart';
import 'savings_model.dart';
import 'savings_providers.dart';

Future<void> showContributionHistory(
  BuildContext context, {
  required SavingsGoalRow goal,
}) {
  final l10n = context.l10n;
  return showTfPanel<void>(
    context,
    title: l10n.fsavHistoryTitle(goal.name),
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.fsavFormResize,
    compact: TfPanelCompact.fullRoute,
    builder: (_) => ContributionHistory(goalId: goal.id),
  );
}

class ContributionHistory extends ConsumerStatefulWidget {
  const ContributionHistory({super.key, required this.goalId});

  final String goalId;

  @override
  ConsumerState<ContributionHistory> createState() =>
      _ContributionHistoryState();
}

class _ContributionHistoryState extends ConsumerState<ContributionHistory> {
  late final GoalActions _actions = GoalActions(context, ref);
  bool _showAudit = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final goals = ref.watch(goalItemsProvider);
    final item = goals.value?.where((g) => g.id == widget.goalId).firstOrNull;
    final live = ref.watch(goalContributionsProvider(widget.goalId));
    final audit = ref.watch(goalAuditProvider(widget.goalId));

    if (live.hasError || goals.hasError) {
      return Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: CardError(
          message: l10n.fsavHistoryError,
          onRetry: () {
            ref.invalidate(goalContributionsProvider(widget.goalId));
            ref.invalidate(ledgerSnapshotProvider);
          },
        ),
      );
    }
    if (live.value == null || item == null) {
      return const Padding(
        padding: EdgeInsets.all(TfSpacing.s5),
        child: CardSkeleton(lines: 3),
      );
    }
    final rows = live.value!;
    final goal = item.row;
    final auditRows = audit.value ?? const <ContributionItem>[];

    return ListView(
      padding: const EdgeInsets.all(TfSpacing.s5),
      children: [
        Text(
          l10n.fsavHistorySummary(
            item.progress.saved.format(),
            item.target.format(),
          ),
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: TfSpacing.s4),
        if (rows.isEmpty)
          Text(l10n.fsavHistoryEmpty, style: theme.textTheme.bodyMedium),
        for (final r in rows)
          _RecordTile(
            key: ValueKey('record-${r.row.id}'),
            item: r,
            menu: _menu(l10n, goal, r),
          ),
        const SizedBox(height: TfSpacing.s4),
        TfButton.tertiary(
          label: _showAudit
              ? l10n.fsavAuditHide
              : l10n.fsavAuditShow(auditRows.length),
          onPressed: () => setState(() => _showAudit = !_showAudit),
        ),
        if (_showAudit) ...[
          const SizedBox(height: TfSpacing.s3),
          if (auditRows.isEmpty)
            Text(l10n.fsavAuditEmpty, style: theme.textTheme.bodyMedium),
          for (final a in auditRows)
            Padding(
              padding: const EdgeInsets.only(bottom: TfSpacing.s3),
              child: Semantics(
                container: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.fsavRecordLine(
                              dateText(context, a.row.date),
                              a.kind == ContributionKind.contribution
                                  ? l10n.fsavKindContribution
                                  : l10n.fsavKindWithdrawal,
                              a.amount.format(),
                            ),
                            style: theme.textTheme.bodyMedium,
                          ),
                          Text(
                            a.row.voidedAt != null
                                ? l10n.fsavAuditVoided
                                : l10n.fsavAuditReplaced,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                          if (a.row.voidReason != null)
                            Text(
                              l10n.fsavAuditReason(a.row.voidReason!),
                              style: theme.textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                    if (a.row.voidedAt != null)
                      TfButton.tertiary(
                        label: l10n.fsavRestore,
                        onPressed: () => _actions.unvoid(a.row),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }

  List<TfMenuEntry> _menu(
    AppLocalizations l10n,
    SavingsGoalRow goal,
    ContributionItem r,
  ) {
    final blocked = r.isReversed ? l10n.fsavRecordHasReversal : null;
    return [
      TfMenuItem(
        label: l10n.fsavMenuEdit,
        icon: TfIcons.edit,
        disabledReason: blocked,
        onSelected:
            blocked != null ? null : () => _actions.editRecord(goal, r.row),
      ),
      TfMenuItem(
        label: l10n.fsavMenuReverse,
        icon: Icons.undo,
        disabledReason: r.isReversal
            ? l10n.fsavReverseOfReversal
            : r.isReversed
                ? l10n.fsavReverseAlready
                : null,
        onSelected: r.isReversal || r.isReversed
            ? null
            : () => _actions.reverse(goal, r.row),
      ),
      const TfMenuDivider(),
      TfMenuItem(
        label: l10n.fsavMenuDeleteRecord,
        icon: TfIcons.delete,
        destructive: true,
        disabledReason: blocked,
        onSelected:
            blocked != null ? null : () => _actions.voidRow(goal, r.row),
      ),
    ];
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({super.key, required this.item, required this.menu});

  final ContributionItem item;
  final List<TfMenuEntry> menu;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final kind = item.kind == ContributionKind.contribution
        ? l10n.fsavKindContribution
        : l10n.fsavKindWithdrawal;
    final line = l10n.fsavRecordLine(
      dateText(context, item.row.date),
      kind,
      item.amount.format(),
    );
    final where = item.accountName == null
        ? l10n.fsavNoAccountRecord
        : l10n.fsavFromAccount(item.accountName!);
    final marks = [
      if (item.isCorrection) l10n.fsavMarkEdited,
      if (item.isReversal) l10n.fsavMarkReversal,
      if (item.isReversed) l10n.fsavMarkReversed,
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s3),
      child: FinanceCard(
        semanticLabel: line,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(line, style: theme.textTheme.bodyMedium),
                  Text(
                    signedMoney(
                      goalChangeOf(item.kind, item.amount),
                    ),
                    style: theme.textTheme.titleMedium,
                  ),
                  Text(
                    where,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  if (item.row.note != null && item.row.note!.isNotEmpty)
                    Text(item.row.note!, style: theme.textTheme.bodySmall),
                  if (marks.isNotEmpty)
                    Text(
                      marks.join(', '),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            EntityMenuButton(
              label: l10n.fsavRecordActions(line),
              sheetTitle: line,
              entriesBuilder: () => menu,
            ),
          ],
        ),
      ),
    );
  }
}
