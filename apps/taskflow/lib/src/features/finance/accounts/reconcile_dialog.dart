/// Reconcile (S-61): compare the balance the ledger computes with the balance
/// the bank or wallet states.
///
/// The difference is reported, never absorbed. If there is one, the person may
/// record it as an adjustment: an ordinary dated transaction with the reason
/// they give, which stays visible and correctable like any other (the
/// account's opening balance is not rewritten). Nothing is written until they
/// press the button.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../di/finance_providers.dart';
import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import '../balance_view.dart';
import '../finance_providers.dart';
import '../money_entry.dart';
import '../money_messages.dart';

/// Opens the dialog for [account]. Resolves with the adjustment recorded, or
/// null when nothing was written.
Future<Money?> showReconcileDialog(BuildContext context, AccountRow account) =>
    showTfDialog<Money>(
      context,
      barrierDismissible: true,
      barrierLabel: context.l10n.commonClose,
      builder: (_) => _ReconcileDialog(account: account),
    );

class _ReconcileDialog extends ConsumerStatefulWidget {
  const _ReconcileDialog({required this.account});

  final AccountRow account;

  @override
  ConsumerState<_ReconcileDialog> createState() => _ReconcileDialogState();
}

class _ReconcileDialogState extends ConsumerState<_ReconcileDialog> {
  final _stated = TextEditingController();
  late final TextEditingController _reason;
  bool _reasonTouched = false;
  String? _statedError;
  String? _reasonError;
  String? _error;
  bool _busy = false;

  Currency get _currency => widget.account.currency;

  @override
  void initState() {
    super.initState();
    _reason = TextEditingController();
  }

  @override
  void dispose() {
    _stated.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _record(Money difference) async {
    if (_busy) return;
    final l10n = context.l10n;
    final reason = _reason.text.trim();
    if (reason.isEmpty) {
      setState(() => _reasonError = l10n.facctReconcileReasonRequired);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final repo = ref.read(transactionRepositoryProvider);
    final today = ref.read(todayProvider);
    final navigator = Navigator.of(context);
    final outcome = await attemptWrite<TransactionRow>(
      ref,
      l10n,
      () => repo.createAdjustment(
        accountId: widget.account.id,
        delta: difference,
        date: today,
        reason: reason,
      ),
      where: 'account.reconcile',
    );
    if (!mounted) return;
    switch (outcome) {
      case WriteDone<TransactionRow>():
        navigator.pop(difference);
      case WriteRefused<TransactionRow>(:final message):
        setState(() {
          _busy = false;
          _error = message;
        });
      case WriteFailed<TransactionRow>():
        setState(() {
          _busy = false;
          _error = l10n.errorWriteFailed;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final balance = ref.watch(accountBalanceProvider(widget.account.id));
    final typed = _stated.text.trim();
    final entry = typed.isEmpty
        ? null
        : parseAmountEntry(typed, _currency, rule: AmountRule.any);
    final computed = balance.hasError ? null : balance.value;
    final result = entry is AmountOk && computed != null
        ? AccountReconciliation.compare(computed, entry.money)
        : null;
    final difference = result?.difference;

    Widget? outcomeLine;
    if (balance.hasError) {
      outcomeLine = TfValidationMessage(
        kind: TfValidationKind.error,
        message: l10n.facctReconcileUnavailable,
      );
    } else if (result != null) {
      outcomeLine = result.isReconciled
          ? TfValidationMessage(
              kind: TfValidationKind.success,
              message: l10n.facctReconcileMatches,
            )
          : TfValidationMessage(
              kind: TfValidationKind.warning,
              message: result.difference.isPositive
                  ? l10n.facctReconcileLower(result.difference.abs.format())
                  : l10n.facctReconcileHigher(result.difference.abs.format()),
            );
    }

    return TfDialog(
      title: l10n.facctReconcileTitle(widget.account.name),
      message: l10n.facctReconcileIntro,
      busy: _busy,
      busyLabel: l10n.commonLoading,
      errorText: _error,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.facctReconcileComputed,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              BalanceView(balance: balance, compact: false),
            ],
          ),
          const SizedBox(height: TfSpacing.s4),
          TfFormField(
            label: l10n.facctReconcileField,
            errorText: _statedError,
            child: TfTextField(
              controller: _stated,
              autofocus: true,
              semanticLabel: l10n.facctReconcileField,
              hintText: Money.zero(_currency).format(withSymbol: false),
              hasError: _statedError != null,
              reserveErrorSpace: false,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              contentDirection: true,
              onChanged: (_) => setState(() {
                final text = _stated.text.trim();
                final e = text.isEmpty
                    ? null
                    : parseAmountEntry(text, _currency, rule: AmountRule.any);
                _statedError = e is AmountBad
                    ? amountProblemText(l10n, e.problem, _currency)
                    : null;
                if (!_reasonTouched) {
                  _reason.text = l10n.facctReconcileReasonDefault;
                }
              }),
            ),
          ),
          if (outcomeLine != null) outcomeLine,
          if (difference != null && !difference.isZero) ...[
            const SizedBox(height: TfSpacing.s4),
            TfFormField(
              label: l10n.facctReconcileReason,
              errorText: _reasonError,
              child: TfTextField(
                controller: _reason,
                semanticLabel: l10n.facctReconcileReason,
                hasError: _reasonError != null,
                reserveErrorSpace: false,
                onChanged: (_) => setState(() {
                  _reasonTouched = true;
                  _reasonError = null;
                }),
                onSubmitted: (_) => _record(difference),
              ),
            ),
          ],
        ],
      ),
      actions: [
        TfButton.secondary(
          label: l10n.facctReconcileClose,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
        if (difference != null && !difference.isZero)
          TfButton.primary(
            label: l10n.facctReconcileRecord,
            onPressed: _busy ? null : () => _record(difference),
          ),
      ],
    );
  }
}
