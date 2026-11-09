/// One debt (S-66): its details and every repayment, with what was left after
/// each.
///
/// What is left after a repayment is derived from the repayments dated up to
/// it; nothing is stored. Edit corrects a repayment, Reverse records a payment
/// that bounced (the debt grows back), Delete voids one (what is left is
/// recomputed from the rest). Corrected and voided repayments are in a list of
/// their own, where a voided one can be restored.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../../projects/entity_menu.dart';
import '../../tasks/form/form_labels.dart';
import '../common/finance_widgets.dart';
import '../currency_context.dart';
import '../finance_providers.dart';
import '../finance_shell_scaffold.dart';
import 'debt_actions.dart';
import 'debt_menu.dart';
import 'debts_model.dart';
import '../planning_providers.dart' show debtRowsProvider;
import 'debts_providers.dart';

/// Window width from which a repayment is laid out as a table row.
const double repaymentRowWideWidth = 640;

class DebtDetailScreen extends ConsumerStatefulWidget {
  const DebtDetailScreen({super.key, required this.debtId});

  final String debtId;

  @override
  ConsumerState<DebtDetailScreen> createState() => _DebtDetailScreenState();
}

class _DebtDetailScreenState extends ConsumerState<DebtDetailScreen> {
  late final DebtActions _actions = DebtActions(context, ref);
  bool _showAudit = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final item = ref.watch(debtItemProvider(widget.debtId));
    final lines = ref.watch(repaymentLinesProvider(widget.debtId));

    return FinanceScaffold(
      section: FinanceSection.debts,
      actions: [
        TfButton.tertiary(
          label: l10n.fdebtBackToDebts,
          onPressed: () => const FinanceDebtsRoute().go(context),
        ),
      ],
      body: item.when(
        skipLoadingOnReload: true,
        loading: () => const FinanceLoading(rows: 3),
        error: (error, _) => TfErrorState.component(
          title: l10n.fdebtLoadErrorTitle,
          message: l10n.fdebtLoadError,
          retryLabel: l10n.finRetry,
          onRetry: () {
            ref.invalidate(ledgerSnapshotProvider);
            ref.invalidate(debtRowsProvider);
          },
        ),
        data: (debt) {
          if (debt == null) {
            return Center(
              child: TfEmptyState.firstUse(
                title: l10n.fdebtGoneTitle,
                message: l10n.fdebtGoneBody,
                actionLabel: l10n.fdebtBackToDebts,
                onAction: () => const FinanceDebtsRoute().go(context),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: TfSpacing.s8),
            children: [
              _Header(item: debt, actions: _actions),
              const SizedBox(height: TfSpacing.s5),
              Semantics(
                header: true,
                child: Text(
                  l10n.fdebtRepaymentsTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: TfSpacing.s3),
              _Repayments(
                debt: debt,
                lines: lines,
                actions: _actions,
                onRetry: () => ref.invalidate(ledgerSnapshotProvider),
              ),
              const SizedBox(height: TfSpacing.s5),
              _Audit(
                debt: debt,
                show: _showAudit,
                onToggle: () => setState(() => _showAudit = !_showAudit),
                actions: _actions,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.item, required this.actions});

  final DebtItem item;
  final DebtActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final p = item.position;
    final row = item.row;
    final name = (row.person == null || row.person!.trim().isEmpty)
        ? l10n.fdebtNoPerson
        : row.person!;

    Widget figure(String label, Money money) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: c.textSecondary,
              ),
            ),
            MoneyText(money, style: theme.textTheme.titleLarge),
          ],
        );

    return FinanceCard(
      key: const ValueKey('debt-header'),
      semanticLabel: l10n.fdebtCardSpoken(
        name,
        item.original.format(),
        p.remaining.format(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ),
              EntityMenuButton(
                label: l10n.fdebtCardActions(name),
                sheetTitle: name,
                entriesBuilder: () => debtMenu(context, actions, item),
              ),
            ],
          ),
          Text(
            item.isLent ? l10n.fdebtDirectionLent : l10n.fdebtDirectionBorrowed,
            style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: TfSpacing.s3),
          Wrap(
            spacing: TfSpacing.s6,
            runSpacing: TfSpacing.s3,
            children: [
              figure(l10n.fdebtFigureOriginal, item.original),
              figure(l10n.fdebtFigurePaid, p.paid),
              figure(l10n.fdebtFigureLeft, p.remaining),
            ],
          ),
          const SizedBox(height: TfSpacing.s3),
          StatusBar(
            percent: p.percentPaid,
            tone: item.settled ? StatusTone.good : StatusTone.neutral,
            semanticLabel: l10n.fdebtBarSpoken(p.percentPaid),
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(
            l10n.fdebtPaidLine(p.percentPaid, p.repaymentCount),
            style: theme.textTheme.bodySmall,
          ),
          Text(
            l10n.fdebtDateLine(dateText(context, row.date)),
            style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
          if (row.description != null && row.description!.trim().isNotEmpty)
            Text(row.description!, style: theme.textTheme.bodyMedium),
          if (item.settledWithBalance)
            Text(
              l10n.fdebtSettledForgiven(p.remaining.format()),
              style: theme.textTheme.labelLarge?.copyWith(color: c.successText),
            )
          else if (item.settled)
            Text(
              l10n.fdebtSettled,
              style: theme.textTheme.labelLarge?.copyWith(color: c.successText),
            ),
          if (p.hasOverpayment)
            Text(
              l10n.fdebtOverpaidNote(p.overpayment.format()),
              style: theme.textTheme.bodySmall?.copyWith(color: c.warningText),
            ),
          const SizedBox(height: TfSpacing.s3),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              TfButton.primary(
                label: l10n.fdebtRecordPayment,
                onPressed: () => actions.addRepayment(row),
              ),
              TfButton.secondary(
                label: row.settledAt == null
                    ? l10n.fdebtMenuSettle
                    : l10n.fdebtMenuReopen,
                onPressed: () =>
                    actions.setSettled(item, settled: row.settledAt == null),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Repayments extends StatelessWidget {
  const _Repayments({
    required this.debt,
    required this.lines,
    required this.actions,
    required this.onRetry,
  });

  final DebtItem debt;
  final AsyncValue<List<RepaymentLine>> lines;
  final DebtActions actions;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    if (lines.hasError) {
      return CardError(message: l10n.fdebtRepaymentsError, onRetry: onRetry);
    }
    final list = lines.value;
    if (list == null) return const CardSkeleton(lines: 3);
    if (list.isEmpty) {
      return Text(l10n.fdebtRepaymentsEmpty, style: theme.textTheme.bodyMedium);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= repaymentRowWideWidth;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide) const _TableHead(),
            for (final line in list)
              Padding(
                padding: const EdgeInsets.only(bottom: TfSpacing.s3),
                child: _RepaymentRow(
                  key: ValueKey('repayment-${line.row.id}'),
                  line: line,
                  wide: wide,
                  menu: _menu(context, line),
                ),
              ),
          ],
        );
      },
    );
  }

  List<TfMenuEntry> _menu(BuildContext context, RepaymentLine line) {
    final l10n = context.l10n;
    final blocked = line.isReversed ? l10n.fdebtRecordHasReversal : null;
    return [
      TfMenuItem(
        label: l10n.fdebtMenuEditPayment,
        icon: TfIcons.edit,
        disabledReason: blocked,
        onSelected: blocked != null
            ? null
            : () => actions.editRepayment(debt.row, line.row),
      ),
      TfMenuItem(
        label: l10n.fdebtMenuReverse,
        icon: Icons.undo,
        disabledReason: line.isReversal
            ? l10n.fdebtReverseOfReversal
            : line.isReversed
                ? l10n.fdebtReverseAlready
                : null,
        onSelected: line.isReversal || line.isReversed
            ? null
            : () => actions.reverse(debt, line.row),
      ),
      const TfMenuDivider(),
      TfMenuItem(
        label: l10n.fdebtMenuDeletePayment,
        icon: TfIcons.delete,
        destructive: true,
        disabledReason: blocked,
        onSelected:
            blocked != null ? null : () => actions.voidRow(debt, line.row),
      ),
    ];
  }
}

class _TableHead extends StatelessWidget {
  const _TableHead();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
          color: TfColorSet.of(context).textSecondary,
        );
    Widget cell(String text, int flex, {bool end = false}) => Expanded(
          flex: flex,
          child: Text(
            text,
            style: style,
            textAlign: end ? TextAlign.end : TextAlign.start,
          ),
        );
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        TfSpacing.s5,
        0,
        TfSpacing.s5 + 48,
        TfSpacing.s2,
      ),
      child: Row(
        children: [
          cell(l10n.fdebtColDate, 3),
          cell(l10n.fdebtColAmount, 3, end: true),
          cell(l10n.fdebtColAccount, 3),
          cell(l10n.fdebtColLeft, 3, end: true),
          cell(l10n.fdebtColNote, 4),
        ],
      ),
    );
  }
}

class _RepaymentRow extends StatelessWidget {
  const _RepaymentRow({
    super.key,
    required this.line,
    required this.wide,
    required this.menu,
  });

  final RepaymentLine line;
  final bool wide;
  final List<TfMenuEntry> menu;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final date = dateText(context, line.row.date);
    final account = line.accountName == null
        ? l10n.fdebtNoAccountRecord
        : line.accountName!;
    final marks = [
      if (line.isCorrection) l10n.fdebtMarkEdited,
      if (line.isReversal) l10n.fdebtMarkReversal,
      if (line.isReversed) l10n.fdebtMarkReversed,
    ];
    final note = line.row.note ?? '';
    final label = l10n.fdebtPaymentSpoken(
      date,
      line.amount.format(),
      line.remainingAfter.format(),
    );
    final menuButton = EntityMenuButton(
      label: l10n.fdebtRecordActions(label),
      sheetTitle: label,
      entriesBuilder: () => menu,
    );
    final sign = line.isReversal ? '-' : '';
    return FinanceCard(
      semanticLabel: label,
      child: wide
          ? Row(
              children: [
                Expanded(flex: 3, child: Text(date)),
                Expanded(
                  flex: 3,
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: MoneyText(
                      line.isReversal ? -line.amount : line.amount,
                    ),
                  ),
                ),
                Expanded(flex: 3, child: Text(account)),
                Expanded(
                  flex: 3,
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: MoneyText(line.remainingAfter),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Text(
                    [if (note.isNotEmpty) note, ...marks].join(', '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                menuButton,
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(date, style: theme.textTheme.bodyMedium),
                      Text(
                        '$sign${line.amount.format()}',
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        l10n.fdebtLeftAfter(line.remainingAfter.format()),
                        style: theme.textTheme.bodySmall,
                      ),
                      Text(
                        account,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                      if (note.isNotEmpty)
                        Text(note, style: theme.textTheme.bodySmall),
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
                menuButton,
              ],
            ),
    );
  }
}

class _Audit extends ConsumerWidget {
  const _Audit({
    required this.debt,
    required this.show,
    required this.onToggle,
    required this.actions,
  });

  final DebtItem debt;
  final bool show;
  final VoidCallback onToggle;
  final DebtActions actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final audit = ref.watch(repaymentAuditProvider(debt.id));
    final rows = audit.value ?? const <DebtRepaymentRow>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TfButton.tertiary(
            label:
                show ? l10n.fdebtAuditHide : l10n.fdebtAuditShow(rows.length),
            onPressed: onToggle,
          ),
        ),
        if (show) ...[
          if (audit.hasError)
            Text(
              l10n.fdebtRepaymentsError,
              style: theme.textTheme.bodyMedium?.copyWith(color: c.dangerText),
            )
          else if (rows.isEmpty)
            Text(l10n.fdebtAuditEmpty, style: theme.textTheme.bodyMedium),
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.only(top: TfSpacing.s3),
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
                            l10n.fdebtAuditLine(
                              dateText(context, r.date),
                              Money(r.amountMinor, r.currency).format(),
                            ),
                            style: theme.textTheme.bodyMedium,
                          ),
                          Text(
                            r.voidedAt != null
                                ? l10n.fdebtAuditVoided
                                : l10n.fdebtAuditReplaced,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                          if (r.voidReason != null)
                            Text(
                              l10n.fdebtAuditReason(r.voidReason!),
                              style: theme.textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                    if (r.voidedAt != null)
                      TfButton.tertiary(
                        label: l10n.fdebtRestore,
                        onPressed: () => actions.unvoid(r),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}
