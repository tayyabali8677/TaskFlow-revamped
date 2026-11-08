/// The repayment form (O-24): a payment against a debt, with an optional
/// account, or a correction of one.
///
/// What is left is derived, never negative. A payment larger than what is left
/// is blocked with a plain message; it can be recorded as an explicit
/// overpayment (the debt shows nothing left and the extra is noted). With an
/// account, the account moves the way the debt goes: money in for a debt you
/// lent, out for one you borrowed; spending below zero is warned about and
/// allowed. A failed save keeps everything typed.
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
import '../finance_providers.dart';
import '../money_entry.dart';
import '../money_messages.dart';
import 'debts_model.dart';

/// How a saved form changed the ledger.
enum RepaymentPath { created, corrected, noteOnly, nothing }

final class RepaymentSaved {
  const RepaymentSaved({
    required this.path,
    required this.written,
    required this.original,
    required this.debt,
  });

  final RepaymentPath path;
  final Written<DebtRepaymentRow>? written;
  final DebtRepaymentRow? original;
  final DebtRow debt;
}

String signedAmount(Money m) => m.isPositive ? '+${m.format()}' : m.format();

Future<RepaymentSaved?> openRepaymentForm(
  BuildContext context, {
  required DebtRow debt,
  DebtRepaymentRow? edit,
}) {
  final l10n = context.l10n;
  return showTfPanel<RepaymentSaved>(
    context,
    title: edit == null ? l10n.fdebtRepayTitleNew : l10n.fdebtRepayTitleEdit,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.fdebtFormResize,
    compact: TfPanelCompact.fullRoute,
    builder: (_) => RepaymentForm(debt: debt, edit: edit),
  );
}

const String _noAccount = '';

class RepaymentForm extends ConsumerStatefulWidget {
  const RepaymentForm({super.key, required this.debt, this.edit});

  final DebtRow debt;
  final DebtRepaymentRow? edit;

  @override
  ConsumerState<RepaymentForm> createState() => _RepaymentFormState();
}

class _RepaymentFormState extends ConsumerState<RepaymentForm> {
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late String _accountId;
  late LocalDate _date;
  bool _allowOver = false;
  late final String _initial;
  bool _attempted = false;
  bool _saving = false;
  String? _error;

  Currency get _currency => widget.debt.currency;
  DebtDirection get _direction => DebtDirection.fromDb(widget.debt.direction);

  @override
  void initState() {
    super.initState();
    final e = widget.edit;
    _amount = TextEditingController(
      text: e == null ? '' : amountFieldText(Money(e.amountMinor, e.currency)),
    );
    _note = TextEditingController(text: e?.note ?? '');
    _accountId = e?.accountId ?? _noAccount;
    _date = e?.date ?? ref.read(todayProvider);
    _initial = _signature();
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  String _signature() => '${_amount.text}|${_note.text}|$_accountId|$_date';

  bool get _dirty => _signature() != _initial;

  Future<bool> _save(RepaymentPreview? preview) async {
    if (_saving) return false;
    final l10n = context.l10n;
    setState(() {
      _attempted = true;
      _error = null;
    });
    final amount = parseAmountEntry(_amount.text, _currency);
    if (amount is! AmountOk) return false;
    // A payment above what is left needs the explicit choice.
    if (preview != null && preview.isOverpayment && !_allowOver) {
      setState(() => _error = l10n.fdebtOverpayBlocked(
            preview.overpaidBy.format(),
            preview.remainingBefore.format(),
          ));
      return false;
    }
    final repo = ref.read(debtRepositoryProvider);
    final navigator = Navigator.of(context);
    final debt = widget.debt;
    final edit = widget.edit;
    final account = _accountId == _noAccount ? null : _accountId;
    final note = _note.text.trim().isEmpty ? null : _note.text.trim();
    final date = _date;
    final allow = _allowOver;
    setState(() => _saving = true);
    final outcome = await attemptWrite<RepaymentSaved>(
      ref,
      l10n,
      () async {
        if (edit == null) {
          final w = await repo.addRepayment(
            debt.id,
            amount: amount.money,
            date: date,
            accountId: account,
            note: note,
            allowOverpayment: allow,
          );
          return RepaymentSaved(
            path: RepaymentPath.created,
            written: w,
            original: null,
            debt: debt,
          );
        }
        final moneyChanged =
            amount.money != Money(edit.amountMinor, edit.currency) ||
                account != edit.accountId ||
                date != edit.date;
        if (moneyChanged) {
          var w = await repo.correct(
            edit.id,
            amount: amount.money,
            accountId: account,
            clearAccount: account == null,
            date: date,
            note: note,
            allowOverpayment: allow,
          );
          // `correct` keeps a note it is given as null, so a note the person
          // cleared is cleared on the replacement as a note edit.
          if (note == null && edit.note != null && w.row.note == edit.note) {
            w = Written(await repo.updateNote(w.row.id, null), w.warnings);
          }
          return RepaymentSaved(
            path: RepaymentPath.corrected,
            written: w,
            original: edit,
            debt: debt,
          );
        }
        if (note != edit.note) {
          await repo.updateNote(edit.id, note);
          return RepaymentSaved(
            path: RepaymentPath.noteOnly,
            written: null,
            original: edit,
            debt: debt,
          );
        }
        return RepaymentSaved(
          path: RepaymentPath.nothing,
          written: null,
          original: edit,
          debt: debt,
        );
      },
      where: 'debt.repayment.save',
    );
    if (!mounted) return false;
    switch (outcome) {
      case WriteDone<RepaymentSaved>(:final value):
        setState(() => _saving = false);
        navigator.pop(value);
        return true;
      case WriteRefused<RepaymentSaved>(:final message):
        setState(() {
          _saving = false;
          _error = message;
        });
        return false;
      case WriteFailed<RepaymentSaved>():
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
    final c = TfColorSet.of(context);
    final edit = widget.edit;
    final currency = _currency;
    final accounts = ref.watch(financeAccountsProvider).value ?? const [];
    final balances = ref.watch(accountBalancesProvider);
    final snapshot = ref.watch(ledgerSnapshotProvider);
    final usable = [
      for (final a in accounts)
        if (a.currency == currency && (!a.archived || a.id == edit?.accountId))
          a,
    ];
    String optionLabel(AccountRow a) {
      if (balances.hasError) return l10n.fdebtAccountOptionUnavailable(a.name);
      final b = balances.value?[a.id];
      return b == null ? a.name : l10n.fdebtAccountOption(a.name, b.format());
    }

    final entry = parseAmountEntry(_amount.text, currency);
    final amountError = entry is AmountBad &&
            (_attempted ||
                (entry.problem != AmountProblem.empty &&
                    entry.problem != AmountProblem.zero))
        ? amountProblemText(l10n, entry.problem, currency)
        : null;

    AccountRow? account;
    for (final a in accounts) {
      if (a.id == _accountId) account = a;
    }
    RepaymentPreview? preview;
    final ledger = snapshot.value?.ledger;
    if (entry is AmountOk && ledger != null) {
      final position =
          positionWithout(widget.debt, ledger, excludeId: edit?.id);
      Money? balanceBefore;
      if (account != null && !balances.hasError) {
        balanceBefore = balances.value?[account.id];
        if (balanceBefore != null &&
            edit != null &&
            edit.accountId == account.id) {
          // Take the record being corrected out of the balance first.
          final was = Money(edit.amountMinor, edit.currency);
          balanceBefore =
              balanceBefore - repaymentAccountChange(_direction, was);
        }
      }
      preview = previewRepayment(
        position: position,
        amount: entry.money,
        accountBalanceBefore: balanceBefore,
      );
    }
    final lent = _direction == DebtDirection.lent;
    final person = widget.debt.person;
    final accountLabel =
        lent ? l10n.fdebtFieldAccountIn : l10n.fdebtFieldAccountOut;

    return UnsavedGuard(
      dirty: _dirty && !_saving,
      onSave: () => _save(preview),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(TfSpacing.s5),
              children: [
                if (edit != null) ...[
                  TfValidationMessage(
                    kind: TfValidationKind.info,
                    message: l10n.fdebtCorrectionNote,
                  ),
                  const SizedBox(height: TfSpacing.s4),
                ],
                TfFormField(
                  label: accountLabel,
                  markerText: l10n.fdebtOptional,
                  helpText:
                      lent ? l10n.fdebtAccountHelpIn : l10n.fdebtAccountHelpOut,
                  child: TfSelect<String>(
                    options: [
                      TfSelectOption(
                        value: _noAccount,
                        label: l10n.fdebtNoAccount,
                      ),
                      for (final a in usable)
                        TfSelectOption(value: a.id, label: optionLabel(a)),
                    ],
                    value: _accountId,
                    semanticLabel: accountLabel,
                    sheetTitle: accountLabel,
                    emptyMessage: l10n.fdebtAccountEmpty,
                    reserveErrorSpace: false,
                    onChanged: (id) => setState(() {
                      _accountId = id;
                      _error = null;
                    }),
                  ),
                ),
                TfFormField(
                  label: l10n.fdebtFieldRepayAmount(currency.code),
                  errorText: amountError,
                  child: TfTextField(
                    controller: _amount,
                    semanticLabel: l10n.fdebtFieldRepayAmount(currency.code),
                    hintText: Money.zero(currency).format(withSymbol: false),
                    hasError: amountError != null,
                    reserveErrorSpace: false,
                    autofocus: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    contentDirection: true,
                    onChanged: (_) => setState(() => _error = null),
                  ),
                ),
                TfFormField(
                  label: l10n.fdebtFieldDate,
                  child: TfDateField(
                    value: toTfDate(_date),
                    displayText: dateText(context, _date),
                    semanticLabel: l10n.fdebtFieldDate,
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
                  label: l10n.fdebtFieldNote,
                  markerText: l10n.fdebtOptional,
                  child: TfTextField(
                    controller: _note,
                    semanticLabel: l10n.fdebtFieldNote,
                    reserveErrorSpace: false,
                    textInputAction: TextInputAction.done,
                    contentDirection: true,
                    onChanged: (_) => setState(() => _error = null),
                    onSubmitted: (_) => _save(preview),
                  ),
                ),
                const SizedBox(height: TfSpacing.s3),
                Semantics(
                  container: true,
                  child: Column(
                    key: const ValueKey('repayment-preview'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.fdebtPreviewTitle,
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: TfSpacing.s2),
                      if (preview == null)
                        Text(
                          snapshot.hasError
                              ? l10n.fdebtPreviewUnavailable
                              : l10n.fdebtPreviewEmpty,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: c.textSecondary,
                          ),
                        )
                      else ...[
                        Text(
                          l10n.fdebtPreviewRemaining(
                            person ?? l10n.fdebtNoPerson,
                            preview.remainingBefore.format(),
                            preview.remainingAfter.format(),
                          ),
                          style: theme.textTheme.bodyMedium,
                        ),
                        if (preview.accountChange != null && account != null)
                          Text(
                            l10n.fdebtPreviewAccount(
                              account.name,
                              signedAmount(preview.accountChange!),
                              preview.accountAfter!.format(),
                            ),
                            style: theme.textTheme.bodyMedium,
                          )
                        else
                          Text(
                            l10n.fdebtPreviewNoAccount,
                            style: theme.textTheme.bodyMedium,
                          ),
                        if (preview.belowZero && account != null)
                          TfValidationMessage(
                            kind: TfValidationKind.warning,
                            message: l10n.fdebtBelowZero(
                              account.name,
                              preview.accountAfter!.format(),
                            ),
                          ),
                        if (preview.isOverpayment) ...[
                          const SizedBox(height: TfSpacing.s2),
                          TfValidationMessage(
                            kind: TfValidationKind.warning,
                            message: l10n.fdebtOverpayBlocked(
                              preview.overpaidBy.format(),
                              preview.remainingBefore.format(),
                            ),
                          ),
                          const SizedBox(height: TfSpacing.s2),
                          TfCheckbox(
                            value: _allowOver,
                            label: l10n.fdebtOverpayAllow,
                            onChanged: (v) => setState(() {
                              _allowOver = v ?? false;
                              _error = null;
                            }),
                          ),
                        ],
                      ],
                    ],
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
              border: Border(top: BorderSide(color: c.borderDivider)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(TfSpacing.s4),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: TfSpacing.s3,
                runSpacing: TfSpacing.s3,
                children: [
                  TfButton.secondary(
                    label: l10n.fdebtCancel,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  TfButton.primary(
                    label:
                        edit == null ? l10n.fdebtRecordPayment : l10n.fdebtSave,
                    onPressed: _saving ? null : () => _save(preview),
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
