/// The audit view of transfers: every transfer that no longer counts, with why.
///
/// A corrected transfer and a deleted one are not in any balance, so they are
/// not in the list; here they are, with the reason and the time, and a deleted
/// one can be restored.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../tasks/form/form_labels.dart' show dateText;
import '../currency_context.dart';
import '../finance_providers.dart';
import '../finance_shell_scaffold.dart';
import 'transfer_actions.dart';
import 'transfers_providers.dart';

/// Opens the audit view.
Future<void> showTransferAudit(BuildContext context) {
  final l10n = context.l10n;
  return showTfPanel<void>(
    context,
    title: l10n.fxferAuditTitle,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.fxferAuditResize,
    compact: TfPanelCompact.fullRoute,
    builder: (_) => const TransferAuditView(),
  );
}

class TransferAuditView extends ConsumerStatefulWidget {
  const TransferAuditView({super.key});

  @override
  ConsumerState<TransferAuditView> createState() => _TransferAuditViewState();
}

class _TransferAuditViewState extends ConsumerState<TransferAuditView> {
  late final TransferActions _actions = TransferActions(context, ref);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final audit = ref.watch(auditTransfersProvider);
    final accounts = ref.watch(financeAccountsProvider).value ?? const [];
    final names = {for (final a in accounts) a.id: a.name};

    return audit.when(
      skipLoadingOnReload: true,
      loading: () => const FinanceLoading(rows: 3),
      error: (error, _) => TfErrorState.component(
        title: l10n.fxferAuditErrorTitle,
        message: l10n.fxferLoadError,
        retryLabel: l10n.fxferRetry,
        onRetry: () => ref.invalidate(auditTransfersProvider),
      ),
      data: (rows) {
        if (rows.isEmpty) {
          return Center(
            child: TfEmptyState.allDone(
              title: l10n.fxferAuditEmptyTitle,
              message: l10n.fxferAuditEmptyBody,
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(TfSpacing.s5),
          children: [
            Text(l10n.fxferAuditIntro, style: theme.textTheme.bodyMedium),
            const SizedBox(height: TfSpacing.s4),
            for (final row in rows.reversed)
              Padding(
                padding: const EdgeInsets.only(bottom: TfSpacing.s4),
                child: DecoratedBox(
                  key: ValueKey('transfer-audit-${row.id}'),
                  decoration: BoxDecoration(
                    color: c.surfaceSubtle,
                    borderRadius: BorderRadius.circular(TfRadius.lg),
                    border: Border.all(color: c.borderDivider),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(TfSpacing.s5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: TfSpacing.s3,
                          runSpacing: TfSpacing.s2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            MoneyText(
                              Money(row.amountMinor, row.currency),
                              style: theme.textTheme.titleMedium,
                              strike: true,
                              color: c.textSecondary,
                            ),
                            TfChip(
                              label: row.voidedAt != null
                                  ? l10n.fxferAuditVoided
                                  : row.supersededById != null
                                      ? l10n.fxferAuditReplaced
                                      : l10n.fxferAuditNotCounted,
                            ),
                          ],
                        ),
                        Text(
                          l10n.fxferAuditLine(
                            names[row.fromAccountId] ?? '',
                            names[row.toAccountId] ?? '',
                            dateText(context, row.date),
                          ),
                          style: theme.textTheme.bodyMedium,
                        ),
                        if (row.voidedAt != null) ...[
                          Text(
                            () {
                              final at = DateTime.fromMillisecondsSinceEpoch(
                                row.voidedAt!,
                              );
                              return l10n.fxferVoidedOn(at, at);
                            }(),
                            style: theme.textTheme.bodyMedium,
                          ),
                          if ((row.voidReason ?? '').trim().isNotEmpty)
                            Text(
                              l10n.fxferVoidReasonLine(row.voidReason!.trim()),
                              style: theme.textTheme.bodyMedium,
                            ),
                          const SizedBox(height: TfSpacing.s3),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TfButton.secondary(
                              label: l10n.fxferAuditRestore,
                              onPressed: () => _actions.unvoid(row),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
