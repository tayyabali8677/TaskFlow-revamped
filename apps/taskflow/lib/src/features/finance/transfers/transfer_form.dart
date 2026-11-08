/// The transfer form (O-18): from, to, amount, date, an optional fee and who
/// pays it, and a description.
///
/// A transfer touches up to three accounts and is written as one record, so
/// the sides cannot disagree. The same account on both sides is refused here
/// and again by the repository. Moving more than the source holds is allowed
/// and flagged (decision D-15): the preview says so, the save goes through.
///
/// Editing follows the transaction form: a change to the description alone is
/// written in place, a change to the amount, an account, the date or the fee
/// is a correction and the form says so while such a field differs.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/forms/unsaved_guard.dart';
import '../../../di/finance_providers.dart';
import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import '../../tasks/form/form_labels.dart';
import '../balance_view.dart';
import '../currency_context.dart';
import '../finance_providers.dart';
import '../money_entry.dart';
import '../money_messages.dart';
import '../transaction_form/correction_banner.dart';
import 'transfer_save.dart';
import 'transfers_model.dart';

/// What closing the transfer form produced: a transfer was written.
final class TransferFormSaved {
  const TransferFormSaved(this.saved, this.original);

  final SavedTransfer saved;

  /// The version that was edited, or null for a new transfer.
  final TransferOriginal? original;
}

/// Opens the form to create a transfer, or to correct [edit].
Future<TransferFormSaved?> openTransferForm(
  BuildContext context, {
  TransferRow? edit,
}) {
  final l10n = context.l10n;
  return showTfPanel<TransferFormSaved>(
    context,
    title: edit == null ? l10n.fxferFormTitleNew : l10n.fxferFormTitleEdit,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.fxferFormResize,
    compact: TfPanelCompact.fullRoute,
    builder: (_) => TransferForm(edit: edit),
  );
}

class TransferForm extends ConsumerStatefulWidget {
  const TransferForm({super.key, this.edit});

  final TransferRow? edit;

  @override
  ConsumerState<TransferForm> createState() => _TransferFormState();
}

class _TransferFormState extends ConsumerState<TransferForm> {
  late final TextEditingController _amount;
  late final TextEditingController _fee;
  late final TextEditingController _description;
  late final TransferOriginal? _original;

  String? _fromId;
  String? _toId;
  String? _feeAccountId;
  late LocalDate _date;

  bool _attempted = false;
  bool _saving = false;
  String? _error;

  late String _initialAmount;
  late String _initialFee;
  late String _initialDescription;
  late String? _initialFrom;
  late String? _initialTo;
  late String? _initialFeeAccount;
  late LocalDate _initialDate;

  @override
  void initState() {
    super.initState();
    final row = widget.edit;
    _original = row == null ? null : transferOriginalOf(row);
    final o = _original;
    _fromId = o?.fromId;
    _toId = o?.toId;
    _feeAccountId = o?.feeAccountId;
    _date = o?.date ?? ref.read(todayProvider);
    _amount = TextEditingController(
      text: o == null ? '' : amountFieldText(o.amount),
    );
    _fee = TextEditingController(
      text: o?.fee == null ? '' : amountFieldText(o!.fee!),
    );
    _description = TextEditingController(text: o?.description ?? '');
    _initialAmount = _amount.text;
    _initialFee = _fee.text;
    _initialDescription = _description.text;
    _initialFrom = _fromId;
    _initialTo = _toId;
    _initialFeeAccount = _feeAccountId;
    _initialDate = _date;
  }

  @override
  void dispose() {
    _amount.dispose();
    _fee.dispose();
    _description.dispose();
    super.dispose();
  }

  bool get _dirty =>
      _amount.text != _initialAmount ||
      _fee.text != _initialFee ||
      _description.text != _initialDescription ||
      _fromId != _initialFrom ||
      _toId != _initialTo ||
      _feeAccountId != _initialFeeAccount ||
      _date != _initialDate;

  AccountRow? _account(List<AccountRow> all, String? id) {
    for (final a in all) {
      if (a.id == id) return a;
    }
    return null;
  }

  Currency _currency(List<AccountRow> all) =>
      _account(all, _fromId)?.currency ?? ref.read(selectedCurrencyProvider);

  AmountEntry _amountEntry(List<AccountRow> all) =>
      parseAmountEntry(_amount.text, _currency(all));

  /// A blank fee is no fee; anything typed must be an amount of zero or more.
  AmountEntry? _feeEntry(List<AccountRow> all) {
    if (_fee.text.trim().isEmpty) return null;
    return parseAmountEntry(
      _fee.text,
      _currency(all),
      rule: AmountRule.nonNegative,
    );
  }

  TransferDraft _draft(List<AccountRow> all) {
    final amount = _amountEntry(all);
    final fee = _feeEntry(all);
    return TransferDraft(
      amount: amount is AmountOk ? amount.money : null,
      fromId: _fromId,
      toId: _toId,
      date: _date,
      fee: fee is AmountOk ? fee.money : null,
      feeAccountId: _feeAccountId,
      description: _description.text,
    );
  }

  Future<bool> _save() async {
    if (_saving) return false;
    final l10n = context.l10n;
    final accounts =
        ref.read(financeAccountsProvider).value ?? const <AccountRow>[];
    setState(() {
      _attempted = true;
      _error = null;
    });
    final amount = _amountEntry(accounts);
    final fee = _feeEntry(accounts);
    if (amount is! AmountOk ||
        fee is AmountBad ||
        _fromId == null ||
        _toId == null ||
        _fromId == _toId) {
      return false;
    }
    final repo = ref.read(transferRepositoryProvider);
    final navigator = Navigator.of(context);
    final draft = _draft(accounts);
    final original = _original;
    setState(() => _saving = true);
    final outcome = await attemptWrite<SavedTransfer>(
      ref,
      l10n,
      () => saveTransfer(repo, draft: draft, original: original),
      where: 'transfer.save',
    );
    if (!mounted) return false;
    switch (outcome) {
      case WriteDone<SavedTransfer>(:final value):
        setState(() => _saving = false);
        navigator.pop(TransferFormSaved(value, original));
        return true;
      case WriteRefused<SavedTransfer>(:final message):
        setState(() {
          _saving = false;
          _error = message;
        });
        return false;
      case WriteFailed<SavedTransfer>():
        setState(() {
          _saving = false;
          _error = l10n.errorWriteFailed;
        });
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final accounts = ref.watch(financeAccountsProvider).value ?? const [];
    final balances = ref.watch(accountBalancesProvider);

    final usable = [
      for (final a in accounts)
        if (!a.archived || a.id == _original?.fromId || a.id == _original?.toId)
          a,
    ];
    final currency = _currency(accounts);
    final fromOptions = usable;
    final toOptions = [
      for (final a in usable)
        if (a.id != _fromId && a.currency == currency) a,
    ];
    final feeOptions = [
      for (final a in usable)
        if (a.currency == currency) a,
    ];

    String label(AccountRow a) {
      if (balances.hasError) return l10n.fxferAccountOptionUnavailable(a.name);
      final b = balances.value?[a.id];
      return b == null ? a.name : l10n.fxferAccountOption(a.name, b.format());
    }

    final amountEntry = _amountEntry(accounts);
    final feeEntry = _feeEntry(accounts);
    final amountError = amountEntry is AmountBad &&
            (_attempted ||
                (amountEntry.problem != AmountProblem.empty &&
                    amountEntry.problem != AmountProblem.zero))
        ? amountProblemText(l10n, amountEntry.problem, currency)
        : null;
    final feeError = feeEntry is AmountBad
        ? amountProblemText(l10n, feeEntry.problem, currency)
        : null;
    final fromError =
        _attempted && _fromId == null ? l10n.fxferFromNeeded : null;
    final toError = _attempted && _toId == null ? l10n.fxferToNeeded : null;
    final sameError =
        _fromId != null && _fromId == _toId ? l10n.fxferSameAccount : null;

    final draft = _draft(accounts);
    final original = _original;
    final changed = original == null
        ? const <TransferField>{}
        : changedTransferFields(original, draft);
    final correcting = changed.any(transferMoneyFields.contains);

    final fromBalance =
        _fromId == null ? null : ref.watch(accountBalanceProvider(_fromId!));
    final after =
        fromBalance == null || fromBalance.hasError || fromBalance.value == null
            ? null
            : sourceBalanceAfter(
                current: fromBalance.value!,
                amount: draft.amount,
                fee: draft.positiveFee,
                fromId: _fromId,
                feeAccountId: _feeAccountId,
                original: original,
              );

    final showFeeAccount = draft.positiveFee != null;

    return UnsavedGuard(
      dirty: _dirty && !_saving,
      onSave: _save,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(TfSpacing.s5),
              children: [
                CorrectionBanner(visible: correcting),
                if (correcting) const SizedBox(height: TfSpacing.s4),
                TfFormField(
                  label: l10n.fxferFieldFrom,
                  errorText: fromError,
                  child: TfSelect<String>(
                    options: [
                      for (final a in fromOptions)
                        TfSelectOption(value: a.id, label: label(a)),
                    ],
                    value: fromOptions.any((a) => a.id == _fromId)
                        ? _fromId
                        : null,
                    semanticLabel: l10n.fxferFieldFrom,
                    sheetTitle: l10n.fxferFieldFrom,
                    hintText: l10n.fxferAccountHint,
                    emptyMessage: l10n.fxferAccountEmpty,
                    hasError: fromError != null,
                    reserveErrorSpace: false,
                    onChanged: (id) => setState(() {
                      _fromId = id;
                      final c = _account(accounts, id)?.currency;
                      // The other side and the fee account must hold the same
                      // currency; one that no longer does is cleared.
                      if (_toId == id ||
                          _account(accounts, _toId)?.currency != c) {
                        _toId = null;
                      }
                      if (_account(accounts, _feeAccountId)?.currency != c) {
                        _feeAccountId = null;
                      }
                      _error = null;
                    }),
                  ),
                ),
                if (_fromId != null && fromBalance != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: TfSpacing.s4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          after == null
                              ? l10n.fxferSourceNow
                              : l10n.fxferSourceAfter,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: TfColorSet.of(context).textSecondary,
                          ),
                        ),
                        if (after == null)
                          BalanceView(balance: fromBalance, compact: false)
                        else
                          MoneyText(
                            after,
                            style: theme.textTheme.titleMedium,
                            color: after.isNegative
                                ? TfColorSet.of(context).dangerText
                                : null,
                          ),
                        if (after != null && after.isNegative)
                          Padding(
                            padding: const EdgeInsets.only(top: TfSpacing.s2),
                            child: TfValidationMessage(
                              kind: TfValidationKind.warning,
                              message: l10n.fxferBelowZero,
                            ),
                          ),
                      ],
                    ),
                  ),
                TfFormField(
                  label: l10n.fxferFieldTo,
                  errorText: toError ?? sameError,
                  child: TfSelect<String>(
                    options: [
                      for (final a in toOptions)
                        TfSelectOption(value: a.id, label: label(a)),
                    ],
                    value: toOptions.any((a) => a.id == _toId) ? _toId : null,
                    semanticLabel: l10n.fxferFieldTo,
                    sheetTitle: l10n.fxferFieldTo,
                    hintText: l10n.fxferAccountHint,
                    emptyMessage: l10n.fxferToEmpty,
                    hasError: toError != null || sameError != null,
                    reserveErrorSpace: false,
                    onChanged: (id) => setState(() {
                      _toId = id;
                      _error = null;
                    }),
                  ),
                ),
                TfFormField(
                  label: l10n.fxferFieldAmount(currency.code),
                  errorText: amountError,
                  child: TfTextField(
                    controller: _amount,
                    semanticLabel: l10n.fxferFieldAmount(currency.code),
                    hintText: Money.zero(currency).format(withSymbol: false),
                    hasError: amountError != null,
                    reserveErrorSpace: false,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    contentDirection: true,
                    onChanged: (_) => setState(() => _error = null),
                  ),
                ),
                TfFormField(
                  label: l10n.fxferFieldDate,
                  child: TfDateField(
                    value: toTfDate(_date),
                    displayText: dateText(context, _date),
                    semanticLabel: l10n.fxferFieldDate,
                    labels: datePickerLabels(context),
                    today: tfToday(ref.read(todayProvider)),
                    reserveErrorSpace: false,
                    onChanged: (d) {
                      final next = fromTfDate(d);
                      if (next != null) setState(() => _date = next);
                    },
                  ),
                ),
                TfFormField(
                  label: l10n.fxferFieldFee(currency.code),
                  markerText: l10n.fxferOptional,
                  errorText: feeError,
                  child: TfTextField(
                    controller: _fee,
                    semanticLabel: l10n.fxferFieldFee(currency.code),
                    hintText: Money.zero(currency).format(withSymbol: false),
                    hasError: feeError != null,
                    reserveErrorSpace: false,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    contentDirection: true,
                    onChanged: (_) => setState(() => _error = null),
                  ),
                ),
                if (showFeeAccount)
                  TfFormField(
                    label: l10n.fxferFieldFeeAccount,
                    helpText: l10n.fxferFeeAccountHelp,
                    child: TfSelect<String>(
                      options: [
                        for (final a in feeOptions)
                          TfSelectOption(value: a.id, label: a.name),
                      ],
                      value: feeOptions.any(
                        (a) => a.id == (_feeAccountId ?? _fromId),
                      )
                          ? _feeAccountId ?? _fromId
                          : null,
                      semanticLabel: l10n.fxferFieldFeeAccount,
                      sheetTitle: l10n.fxferFieldFeeAccount,
                      emptyMessage: l10n.fxferAccountEmpty,
                      reserveErrorSpace: false,
                      onChanged: (id) => setState(() {
                        _feeAccountId = id;
                        _error = null;
                      }),
                    ),
                  ),
                TfFormField(
                  label: l10n.fxferFieldDescription,
                  markerText: l10n.fxferOptional,
                  child: TfTextField(
                    controller: _description,
                    semanticLabel: l10n.fxferFieldDescription,
                    reserveErrorSpace: false,
                    textInputAction: TextInputAction.done,
                    contentDirection: true,
                    onChanged: (_) => setState(() => _error = null),
                    onSubmitted: (_) => _save(),
                  ),
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TfSpacing.s5,
                TfSpacing.s3,
                TfSpacing.s5,
                0,
              ),
              child: TfValidationMessage(
                kind: TfValidationKind.error,
                message: _error!,
              ),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: TfColorSet.of(context).borderDivider),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(TfSpacing.s4),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: TfSpacing.s3,
                runSpacing: TfSpacing.s3,
                children: [
                  TfButton.secondary(
                    label: l10n.fxferCancel,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  TfButton.primary(
                    label: l10n.fxferSave,
                    onPressed: _saving ? null : () => _save(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
