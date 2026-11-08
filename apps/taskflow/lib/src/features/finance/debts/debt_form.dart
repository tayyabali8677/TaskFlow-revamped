/// The debt form (O-23): money lent to someone or borrowed from someone.
///
/// Creating a debt moves no account; only a repayment that names one does. The
/// direction and the currency are fixed once the debt exists (they decide which
/// way repayments move money). The original amount cannot be edited below what
/// has already been paid. A failed save keeps everything typed.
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
import '../money_entry.dart';
import '../money_messages.dart';

/// A debt was written. [original] is the row before an edit, or null.
final class DebtSaved {
  const DebtSaved(this.row, this.original);

  final DebtRow row;
  final DebtRow? original;
}

Future<DebtSaved?> openDebtForm(
  BuildContext context, {
  required Currency currency,
  DebtDirection direction = DebtDirection.lent,
  DebtRow? edit,
}) {
  final l10n = context.l10n;
  return showTfPanel<DebtSaved>(
    context,
    title: edit == null ? l10n.fdebtFormTitleNew : l10n.fdebtFormTitleEdit,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.fdebtFormResize,
    compact: TfPanelCompact.fullRoute,
    builder: (_) => DebtForm(
      currency: currency,
      initialDirection: direction,
      edit: edit,
    ),
  );
}

class DebtForm extends ConsumerStatefulWidget {
  const DebtForm({
    super.key,
    required this.currency,
    required this.initialDirection,
    this.edit,
  });

  final Currency currency;
  final DebtDirection initialDirection;
  final DebtRow? edit;

  @override
  ConsumerState<DebtForm> createState() => _DebtFormState();
}

class _DebtFormState extends ConsumerState<DebtForm> {
  late final TextEditingController _person;
  late final TextEditingController _amount;
  late final TextEditingController _description;
  late DebtDirection _direction;
  late LocalDate _date;
  late final String _initial;
  bool _attempted = false;
  bool _saving = false;
  String? _error;

  Currency get _currency => widget.edit?.currency ?? widget.currency;

  @override
  void initState() {
    super.initState();
    final d = widget.edit;
    _person = TextEditingController(text: d?.person ?? '');
    _amount = TextEditingController(
      text:
          d == null ? '' : amountFieldText(Money(d.originalMinor, d.currency)),
    );
    _description = TextEditingController(text: d?.description ?? '');
    _direction =
        d == null ? widget.initialDirection : DebtDirection.fromDb(d.direction);
    _date = d?.date ?? ref.read(todayProvider);
    _initial = _signature();
  }

  @override
  void dispose() {
    _person.dispose();
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  String _signature() =>
      '${_person.text}|${_amount.text}|${_description.text}|$_direction|$_date';

  bool get _dirty => _signature() != _initial;

  Future<bool> _save() async {
    if (_saving) return false;
    final l10n = context.l10n;
    setState(() {
      _attempted = true;
      _error = null;
    });
    final amount = parseAmountEntry(_amount.text, _currency);
    if (amount is! AmountOk) return false;
    final repo = ref.read(debtRepositoryProvider);
    final navigator = Navigator.of(context);
    final edit = widget.edit;
    final person = _person.text.trim().isEmpty ? null : _person.text.trim();
    final description =
        _description.text.trim().isEmpty ? null : _description.text.trim();
    final direction = _direction;
    final date = _date;
    setState(() => _saving = true);
    final outcome = await attemptWrite<DebtSaved>(
      ref,
      l10n,
      () async {
        if (edit == null) {
          final row = await repo.create(
            direction: direction,
            original: amount.money,
            date: date,
            person: person,
            description: description,
          );
          return DebtSaved(row, null);
        }
        final row = await repo.update(
          edit.id,
          person: Value(person),
          description: Value(description),
          date: Value(date),
          original: amount.money,
        );
        return DebtSaved(row, edit);
      },
      where: 'debt.save',
    );
    if (!mounted) return false;
    switch (outcome) {
      case WriteDone<DebtSaved>(:final value):
        setState(() => _saving = false);
        navigator.pop(value);
        return true;
      case WriteRefused<DebtSaved>(:final rule, :final message):
        setState(() {
          _saving = false;
          // An edit below what was paid is the only overpayment a debt form
          // can cause.
          _error = rule == LedgerRule.overpayment
              ? l10n.fdebtOriginalBelowPaid
              : message;
        });
        return false;
      case WriteFailed<DebtSaved>():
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
    final currency = _currency;
    final entry = parseAmountEntry(_amount.text, currency);
    final amountError = entry is AmountBad &&
            (_attempted ||
                (entry.problem != AmountProblem.empty &&
                    entry.problem != AmountProblem.zero))
        ? amountProblemText(l10n, entry.problem, currency)
        : null;
    final editing = widget.edit != null;

    return UnsavedGuard(
      dirty: _dirty && !_saving,
      onSave: _save,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(TfSpacing.s5),
              children: [
                TfFormField(
                  label: l10n.fdebtFieldDirection,
                  helpText:
                      editing ? l10n.fdebtDirectionLocked : l10n.fdebtNoMoney,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TfSegmentedControl<DebtDirection>(
                      semanticLabel: l10n.fdebtFieldDirection,
                      value: _direction,
                      segments: [
                        TfSegment(
                          value: DebtDirection.lent,
                          label: l10n.fdebtLentChoice,
                          enabled: !editing,
                        ),
                        TfSegment(
                          value: DebtDirection.borrowed,
                          label: l10n.fdebtBorrowedChoice,
                          enabled: !editing,
                        ),
                      ],
                      onChanged: editing
                          ? null
                          : (d) => setState(() {
                                _direction = d;
                                _error = null;
                              }),
                    ),
                  ),
                ),
                TfFormField(
                  label: _direction == DebtDirection.lent
                      ? l10n.fdebtFieldPersonLent
                      : l10n.fdebtFieldPersonBorrowed,
                  markerText: l10n.fdebtOptional,
                  child: TfTextField(
                    controller: _person,
                    semanticLabel: _direction == DebtDirection.lent
                        ? l10n.fdebtFieldPersonLent
                        : l10n.fdebtFieldPersonBorrowed,
                    reserveErrorSpace: false,
                    autofocus: true,
                    textInputAction: TextInputAction.next,
                    contentDirection: true,
                    onChanged: (_) => setState(() => _error = null),
                  ),
                ),
                TfFormField(
                  label: l10n.fdebtFieldAmount(currency.code),
                  errorText: amountError,
                  helpText: editing ? l10n.fdebtCurrencyLocked : null,
                  child: TfTextField(
                    controller: _amount,
                    semanticLabel: l10n.fdebtFieldAmount(currency.code),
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
                  label: l10n.fdebtFieldDescription,
                  markerText: l10n.fdebtOptional,
                  child: TfTextField(
                    controller: _description,
                    semanticLabel: l10n.fdebtFieldDescription,
                    reserveErrorSpace: false,
                    textInputAction: TextInputAction.done,
                    contentDirection: true,
                    onChanged: (_) => setState(() => _error = null),
                    onSubmitted: (_) => _save(),
                  ),
                ),
                Text(
                  l10n.fdebtReminderHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: c.textSecondary,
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
                    label: l10n.fdebtSave,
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
