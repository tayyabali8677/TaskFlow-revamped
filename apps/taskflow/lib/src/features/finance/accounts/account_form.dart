/// The account form (O-19): name, type, currency, opening balance, colour.
///
/// The opening balance and the currency are facts about the past. They can be
/// set freely while the account has no records (the setup mistake) and are
/// locked once it has any; the form says so and points at Reconcile, which
/// records a visible adjustment instead of rewriting history (decision D-12).
/// A typed opening balance is never lost: a refused or failed save leaves the
/// form open with the text as typed.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/forms/changed_value.dart';
import '../../../core/forms/unsaved_guard.dart';
import '../../../di/finance_providers.dart';
import '../../../l10n/l10n.dart';
import '../../projects/entity_style.dart';
import '../currency_context.dart';
import '../money_entry.dart';
import '../money_messages.dart';
import 'accounts_model.dart';

/// Longest account name accepted.
const int accountNameMaxLength = 60;

/// Localised name of an account [kind].
String accountKindLabel(AppLocalizations l10n, String kind) => switch (kind) {
      'cash' => l10n.facctKindCash,
      'bank' => l10n.facctKindBank,
      'card' => l10n.facctKindCard,
      'wallet' => l10n.facctKindWallet,
      _ => kind,
    };

/// The icon of an account [kind].
IconData accountKindIcon(String kind) => switch (kind) {
      'cash' => Icons.payments_outlined,
      'bank' => Icons.account_balance_outlined,
      'card' => Icons.credit_card_outlined,
      'wallet' => Icons.account_balance_wallet_outlined,
      _ => Icons.savings_outlined,
    };

/// Opens the form to create an account, or to edit [account]. Resolves with
/// the saved row, or null.
Future<AccountRow?> openAccountForm(
  BuildContext context, {
  AccountRow? account,
  Currency? initialCurrency,
}) {
  final l10n = context.l10n;
  return showTfPanel<AccountRow>(
    context,
    title: account == null ? l10n.facctFormTitleNew : l10n.facctFormTitleEdit,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.facctFormResize,
    compact: TfPanelCompact.fullRoute,
    builder: (ctx) => AccountForm(
      account: account,
      initialCurrency: initialCurrency ?? defaultFinanceCurrency,
    ),
  );
}

class AccountForm extends ConsumerStatefulWidget {
  const AccountForm({super.key, this.account, required this.initialCurrency});

  final AccountRow? account;
  final Currency initialCurrency;

  @override
  ConsumerState<AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends ConsumerState<AccountForm> {
  late final TextEditingController _name;
  late final TextEditingController _opening;
  late String _kind;
  late Currency _currency;
  late String? _colour;
  String? _nameError;
  String? _openingError;
  String? _error;
  bool _saving = false;

  /// Records that name the account; null until counted. Edit only.
  int? _records;

  AccountRow? get _existing => widget.account;
  bool get _locked => (_records ?? 0) > 0;

  @override
  void initState() {
    super.initState();
    final a = _existing;
    _name = TextEditingController(text: a?.name ?? '');
    _currency = a?.currency ?? widget.initialCurrency;
    _opening = TextEditingController(
      text: a == null
          ? ''
          : amountFieldText(Money(a.openingBalanceMinor, a.currency)),
    );
    _kind = a?.kind ?? accountKinds.first;
    _colour = a?.colour;
    if (a != null) _countRecords(a.id);
  }

  Future<void> _countRecords(String id) async {
    try {
      final n = await ref.read(accountRepositoryProvider).rowCount(id);
      if (mounted) setState(() => _records = n);
    } on Object {
      // Unknown: treat as locked so the form never offers an edit it cannot
      // keep.
      if (mounted) setState(() => _records = 1);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _opening.dispose();
    super.dispose();
  }

  bool get _dirty {
    final a = _existing;
    final openingBefore = a == null
        ? ''
        : amountFieldText(Money(a.openingBalanceMinor, a.currency));
    return _name.text != (a?.name ?? '') ||
        _kind != (a?.kind ?? accountKinds.first) ||
        _currency != (a?.currency ?? widget.initialCurrency) ||
        _opening.text != openingBefore ||
        _colour != a?.colour;
  }

  Future<bool> _save() async {
    if (_saving) return false;
    final l10n = context.l10n;
    final name = _name.text.trim();
    final nameError = name.isEmpty ? l10n.facctNameRequired : null;
    // A blank opening balance is a zero one; anything typed must parse.
    final text = _opening.text.trim();
    final entry = text.isEmpty
        ? AmountOk(Money.zero(_currency))
        : parseAmountEntry(text, _currency, rule: AmountRule.any);
    final openingError = entry is AmountBad
        ? amountProblemText(l10n, entry.problem, _currency)
        : null;
    setState(() {
      _nameError = nameError;
      _openingError = openingError;
      _error = null;
    });
    if (nameError != null || entry is! AmountOk) return false;
    final opening = entry.money;

    final repo = ref.read(accountRepositoryProvider);
    final navigator = Navigator.of(context);
    final existing = _existing;
    setState(() => _saving = true);
    final outcome = await attemptWrite<AccountRow>(
      ref,
      l10n,
      () async {
        if (existing == null) {
          return repo.create(
            name: name,
            kind: _kind,
            openingBalance: opening,
            colour: _colour,
          );
        }
        var row = await repo.update(
          existing.id,
          name: changed(name, existing.name),
          kind: changed(_kind, existing.kind),
          colour: changed(_colour, existing.colour),
        );
        if (!_locked) {
          if (_currency != existing.currency) {
            row = await repo.setCurrency(existing.id, _currency);
          }
          if (opening.minorUnits != existing.openingBalanceMinor ||
              opening.currency != existing.currency) {
            row = await repo.setOpeningBalance(existing.id, opening);
          }
        }
        return row;
      },
      where: 'account.save',
    );
    if (!mounted) return false;
    switch (outcome) {
      case WriteDone<AccountRow>(:final value):
        setState(() => _saving = false);
        navigator.pop(value);
        return true;
      case WriteRefused<AccountRow>(:final message):
        setState(() {
          _saving = false;
          _error = message;
        });
      case WriteFailed<AccountRow>():
        setState(() {
          _saving = false;
          _error = l10n.errorWriteFailed;
        });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final editing = _existing != null;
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
                  label: l10n.facctFieldName,
                  errorText: _nameError,
                  child: TfTextField(
                    controller: _name,
                    autofocus: true,
                    semanticLabel: l10n.facctFieldName,
                    hasError: _nameError != null,
                    reserveErrorSpace: false,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(accountNameMaxLength),
                    ],
                    onChanged: (_) => setState(() => _nameError = null),
                  ),
                ),
                TfFormField(
                  label: l10n.facctFieldKind,
                  child: TfSelect<String>(
                    options: [
                      for (final k in accountKinds)
                        TfSelectOption<String>(
                          value: k,
                          label: accountKindLabel(l10n, k),
                        ),
                    ],
                    value: _kind,
                    semanticLabel: l10n.facctFieldKind,
                    sheetTitle: l10n.facctFieldKind,
                    emptyMessage: l10n.facctFieldKind,
                    reserveErrorSpace: false,
                    onChanged: (v) => setState(() => _kind = v),
                  ),
                ),
                TfFormField(
                  label: l10n.facctFieldCurrency,
                  helpText: _locked ? l10n.facctCurrencyLocked : null,
                  child: TfSelect<Currency>(
                    options: [
                      for (final c in Currency.known)
                        TfSelectOption<Currency>(
                          value: c,
                          label: '${c.code}  ${c.symbol}',
                        ),
                    ],
                    value: _currency,
                    semanticLabel: l10n.facctFieldCurrency,
                    sheetTitle: l10n.facctFieldCurrency,
                    emptyMessage: l10n.facctFieldCurrency,
                    reserveErrorSpace: false,
                    disabledReason: _locked ? l10n.facctCurrencyLocked : null,
                    onChanged: _locked
                        ? null
                        : (v) => setState(() {
                              _currency = v;
                              _openingError = null;
                            }),
                  ),
                ),
                TfFormField(
                  label: l10n.facctFieldOpening,
                  helpText:
                      _locked ? l10n.facctOpeningLocked : l10n.facctOpeningHelp,
                  errorText: _openingError,
                  child: TfTextField(
                    controller: _opening,
                    semanticLabel: l10n.facctFieldOpening,
                    hintText: Money.zero(_currency).format(withSymbol: false),
                    enabled: !_locked,
                    hasError: _openingError != null,
                    reserveErrorSpace: false,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    textInputAction: TextInputAction.done,
                    contentDirection: true,
                    onChanged: (_) => setState(() => _openingError = null),
                    onSubmitted: (_) => _save(),
                  ),
                ),
                TfFormField(
                  label: l10n.facctFieldColour,
                  markerText: l10n.facctFieldOptional,
                  child: TfColourField(
                    value: entityColour(_colour),
                    semanticLabel: l10n.facctFieldColour,
                    pickerLabel: l10n.facctFieldColour,
                    closeLabel: l10n.commonClose,
                    hintText: l10n.projectsColourNone,
                    reserveErrorSpace: false,
                    nameOf: (c) => colourName(l10n, c),
                    onChanged: (c) => setState(() => _colour = c.key),
                  ),
                ),
                if (_error != null)
                  TfValidationMessage(
                    kind: TfValidationKind.error,
                    message: _error!,
                  ),
              ],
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
                    label: l10n.facctCancel,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  TfButton.primary(
                    label: editing ? l10n.facctFormSave : l10n.facctFormCreate,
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
