/// The contribution form (O-22): put money into a goal, take it out, or correct
/// a record.
///
/// A contribution is ONE record that is both the goal's progress and the
/// account's effect, so the form shows both sides before it saves ("Cash
/// -5,000, Laptop +5,000") and the confirmation after says the same. An
/// account is optional (money kept elsewhere is tracked against the goal only).
/// Spending an account below zero is warned about and allowed (D-15); taking
/// out more than the goal holds is allowed and said (decision (h)); an
/// archived goal still takes records and says so (decision (g)). A failed save
/// keeps everything typed.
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
import '../planning_providers.dart';
import 'savings_model.dart';

/// How a saved form changed the ledger.
enum ContributionPath { created, corrected, noteOnly, nothing }

/// A record was written (or the form closed with nothing to write).
final class ContributionSaved {
  const ContributionSaved({
    required this.path,
    required this.written,
    required this.original,
    required this.goal,
  });

  final ContributionPath path;

  /// The row and the overdraw warnings the repository returned. Null for
  /// [ContributionPath.noteOnly] and [ContributionPath.nothing].
  final Written<SavingsContributionRow>? written;

  /// The row before a correction or a note edit, or null for a new record.
  final SavingsContributionRow? original;
  final SavingsGoalRow goal;
}

/// A signed amount the way the confirmation writes it: a plus on a gain.
String signedMoney(Money m) => m.isPositive ? '+${m.format()}' : m.format();

Future<ContributionSaved?> openContributionForm(
  BuildContext context, {
  required SavingsGoalRow goal,
  required ContributionKind kind,
  SavingsContributionRow? edit,
}) {
  final l10n = context.l10n;
  final title = edit != null
      ? l10n.fsavContribTitleEdit
      : kind == ContributionKind.contribution
          ? l10n.fsavContribTitleAdd(goal.name)
          : l10n.fsavContribTitleWithdraw(goal.name);
  return showTfPanel<ContributionSaved>(
    context,
    title: title,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.fsavFormResize,
    compact: TfPanelCompact.fullRoute,
    builder: (_) => ContributionForm(goal: goal, kind: kind, edit: edit),
  );
}

const String _noAccount = '';

class ContributionForm extends ConsumerStatefulWidget {
  const ContributionForm({
    super.key,
    required this.goal,
    required this.kind,
    this.edit,
  });

  final SavingsGoalRow goal;
  final ContributionKind kind;
  final SavingsContributionRow? edit;

  @override
  ConsumerState<ContributionForm> createState() => _ContributionFormState();
}

class _ContributionFormState extends ConsumerState<ContributionForm> {
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late String _accountId;
  late LocalDate _date;
  late final String _initial;
  bool _attempted = false;
  bool _saving = false;
  String? _error;

  Currency get _currency => widget.goal.currency;
  ContributionKind get _kind => widget.edit == null
      ? widget.kind
      : ContributionKind.values
          .firstWhere((k) => k.dbValue == widget.edit!.kind);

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

  Future<bool> _save() async {
    if (_saving) return false;
    final l10n = context.l10n;
    setState(() {
      _attempted = true;
      _error = null;
    });
    final amount = parseAmountEntry(_amount.text, _currency);
    if (amount is! AmountOk) return false;
    final repo = ref.read(savingsRepositoryProvider);
    final navigator = Navigator.of(context);
    final goal = widget.goal;
    final edit = widget.edit;
    final account = _accountId == _noAccount ? null : _accountId;
    final note = _note.text.trim().isEmpty ? null : _note.text.trim();
    final kind = _kind;
    final date = _date;
    setState(() => _saving = true);
    final outcome = await attemptWrite<ContributionSaved>(
      ref,
      l10n,
      () async {
        if (edit == null) {
          final w = kind == ContributionKind.contribution
              ? await repo.contribute(goal.id,
                  amount: amount.money,
                  date: date,
                  accountId: account,
                  note: note)
              : await repo.withdraw(goal.id,
                  amount: amount.money,
                  date: date,
                  accountId: account,
                  note: note);
          return ContributionSaved(
            path: ContributionPath.created,
            written: w,
            original: null,
            goal: goal,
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
          );
          // `correct` keeps a note it is given as null, so a note the person
          // cleared is cleared on the replacement as a note edit.
          if (note == null && edit.note != null && w.row.note == edit.note) {
            w = Written(await repo.updateNote(w.row.id, null), w.warnings);
          }
          return ContributionSaved(
            path: ContributionPath.corrected,
            written: w,
            original: edit,
            goal: goal,
          );
        }
        if (note != edit.note) {
          await repo.updateNote(edit.id, note);
          return ContributionSaved(
            path: ContributionPath.noteOnly,
            written: null,
            original: edit,
            goal: goal,
          );
        }
        return ContributionSaved(
          path: ContributionPath.nothing,
          written: null,
          original: edit,
          goal: goal,
        );
      },
      where: 'savings.contribution.save',
    );
    if (!mounted) return false;
    switch (outcome) {
      case WriteDone<ContributionSaved>(:final value):
        setState(() => _saving = false);
        navigator.pop(value);
        return true;
      case WriteRefused<ContributionSaved>(:final message):
        setState(() {
          _saving = false;
          _error = message;
        });
        return false;
      case WriteFailed<ContributionSaved>():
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
    final goal = widget.goal;
    final edit = widget.edit;
    final currency = _currency;
    final kind = _kind;
    final accounts = ref.watch(financeAccountsProvider).value ?? const [];
    final balances = ref.watch(accountBalancesProvider);
    final goals = ref.watch(goalItemsProvider);
    final usable = [
      for (final a in accounts)
        if (a.currency == currency && (!a.archived || a.id == edit?.accountId))
          a,
    ];
    String optionLabel(AccountRow a) {
      if (balances.hasError) return l10n.fsavAccountOptionUnavailable(a.name);
      final b = balances.value?[a.id];
      return b == null ? a.name : l10n.fsavAccountOption(a.name, b.format());
    }

    final entry = parseAmountEntry(_amount.text, currency);
    final amountError = entry is AmountBad &&
            (_attempted ||
                (entry.problem != AmountProblem.empty &&
                    entry.problem != AmountProblem.zero))
        ? amountProblemText(l10n, entry.problem, currency)
        : null;

    // The preview: both sides, from figures without the record being edited.
    ContributionPreview? preview;
    AccountRow? account;
    for (final a in accounts) {
      if (a.id == _accountId) account = a;
    }
    final saved = goals.value
        ?.where((g) => g.id == goal.id)
        .map((g) => g.progress.saved)
        .firstOrNull;
    if (entry is AmountOk && saved != null) {
      var savedBefore = saved;
      Money? balanceBefore;
      if (edit != null) {
        final k = _kind;
        savedBefore =
            saved - goalChangeOf(k, Money(edit.amountMinor, edit.currency));
      }
      if (account != null && !balances.hasError) {
        balanceBefore = balances.value?[account.id];
        if (balanceBefore != null &&
            edit != null &&
            edit.accountId == account.id) {
          balanceBefore = balanceBefore -
              accountChangeOf(_kind, Money(edit.amountMinor, edit.currency));
        }
      }
      preview = previewContribution(
        kind: kind,
        amount: entry.money,
        savedBefore: savedBefore,
        accountBalanceBefore: balanceBefore,
      );
    }

    return UnsavedGuard(
      dirty: _dirty && !_saving,
      onSave: _save,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(TfSpacing.s5),
              children: [
                if (edit != null) ...[
                  TfValidationMessage(
                    kind: TfValidationKind.info,
                    message: l10n.fsavCorrectionNote,
                  ),
                  const SizedBox(height: TfSpacing.s4),
                ],
                if (goal.archived) ...[
                  TfValidationMessage(
                    kind: TfValidationKind.warning,
                    message: l10n.fsavArchivedNote(goal.name),
                  ),
                  const SizedBox(height: TfSpacing.s4),
                ],
                TfFormField(
                  label: l10n.fsavFieldAccount,
                  markerText: l10n.fsavOptional,
                  helpText: l10n.fsavAccountHelp,
                  child: TfSelect<String>(
                    options: [
                      TfSelectOption(
                        value: _noAccount,
                        label: l10n.fsavNoAccount,
                      ),
                      for (final a in usable)
                        TfSelectOption(value: a.id, label: optionLabel(a)),
                    ],
                    value: _accountId,
                    semanticLabel: l10n.fsavFieldAccount,
                    sheetTitle: l10n.fsavFieldAccount,
                    emptyMessage: l10n.fsavAccountEmpty,
                    reserveErrorSpace: false,
                    onChanged: (id) => setState(() {
                      _accountId = id;
                      _error = null;
                    }),
                  ),
                ),
                TfFormField(
                  label: l10n.fsavFieldAmount(currency.code),
                  errorText: amountError,
                  child: TfTextField(
                    controller: _amount,
                    semanticLabel: l10n.fsavFieldAmount(currency.code),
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
                  label: l10n.fsavFieldDate,
                  child: TfDateField(
                    value: toTfDate(_date),
                    displayText: dateText(context, _date),
                    semanticLabel: l10n.fsavFieldDate,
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
                  label: l10n.fsavFieldNote,
                  markerText: l10n.fsavOptional,
                  child: TfTextField(
                    controller: _note,
                    semanticLabel: l10n.fsavFieldNote,
                    reserveErrorSpace: false,
                    textInputAction: TextInputAction.done,
                    contentDirection: true,
                    onChanged: (_) => setState(() => _error = null),
                    onSubmitted: (_) => _save(),
                  ),
                ),
                const SizedBox(height: TfSpacing.s3),
                Semantics(
                  container: true,
                  child: _Preview(
                    key: const ValueKey('contribution-preview'),
                    preview: preview,
                    accountName: account?.name,
                    goalName: goal.name,
                    accountsUnavailable: balances.hasError && account != null,
                    theme: theme,
                    colors: c,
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
                    label: l10n.fsavCancel,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  TfButton.primary(
                    label: edit != null
                        ? l10n.fsavSave
                        : kind == ContributionKind.contribution
                            ? l10n.fsavContribute
                            : l10n.fsavWithdraw,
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

/// Both sides of the record, in words, and the warnings.
class _Preview extends StatelessWidget {
  const _Preview({
    super.key,
    required this.preview,
    required this.accountName,
    required this.goalName,
    required this.accountsUnavailable,
    required this.theme,
    required this.colors,
  });

  final ContributionPreview? preview;
  final String? accountName;
  final String goalName;
  final bool accountsUnavailable;
  final ThemeData theme;
  final TfColorSet colors;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = preview;
    if (p == null) {
      return Text(
        accountsUnavailable
            ? l10n.fsavPreviewUnavailable
            : l10n.fsavPreviewEmpty,
        style:
            theme.textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
      );
    }
    final lines = <String>[
      if (p.accountChange != null && accountName != null)
        l10n.fsavPreviewAccount(
          accountName!,
          signedMoney(p.accountChange!),
          p.accountAfter!.format(),
        ),
      l10n.fsavPreviewGoal(
        goalName,
        signedMoney(p.goalChange),
        p.goalAfter.format(),
      ),
      if (p.accountChange == null) l10n.fsavPreviewNoAccount,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.fsavPreviewTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: TfSpacing.s2),
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: TfSpacing.s1),
            child: Text(line, style: theme.textTheme.bodyMedium),
          ),
        if (p.belowZero && accountName != null)
          TfValidationMessage(
            kind: TfValidationKind.warning,
            message: l10n.fsavBelowZero(accountName!, p.accountAfter!.format()),
          ),
        if (p.overWithdraws)
          TfValidationMessage(
            kind: TfValidationKind.warning,
            message: l10n.fsavOverWithdraw(goalName),
          ),
      ],
    );
  }
}
