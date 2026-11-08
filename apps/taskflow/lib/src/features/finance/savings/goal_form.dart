/// The goal form (O-21): a name, an emoji, a target amount and an optional
/// date to reach it by.
///
/// The currency is the one on screen for a new goal and fixed for an existing
/// one (its contributions are in it). A failed save keeps everything typed.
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

/// The most code points kept of the emoji field (a flag or a family is
/// several).
const int goalEmojiMaxLength = 12;

/// A goal was written. [original] is the row before an edit, or null.
final class GoalSaved {
  const GoalSaved(this.row, this.original);

  final SavingsGoalRow row;
  final SavingsGoalRow? original;
}

Future<GoalSaved?> openGoalForm(
  BuildContext context, {
  required Currency currency,
  SavingsGoalRow? edit,
}) {
  final l10n = context.l10n;
  return showTfPanel<GoalSaved>(
    context,
    title: edit == null ? l10n.fsavFormTitleNew : l10n.fsavFormTitleEdit,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.fsavFormResize,
    compact: TfPanelCompact.fullRoute,
    builder: (_) => GoalForm(currency: currency, edit: edit),
  );
}

class GoalForm extends ConsumerStatefulWidget {
  const GoalForm({super.key, required this.currency, this.edit});

  final Currency currency;
  final SavingsGoalRow? edit;

  @override
  ConsumerState<GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends ConsumerState<GoalForm> {
  late final TextEditingController _name;
  late final TextEditingController _emoji;
  late final TextEditingController _target;
  LocalDate? _date;
  late final LocalDate? _initialDate;
  late final String _initial;
  bool _attempted = false;
  bool _saving = false;
  String? _error;

  Currency get _currency => widget.edit?.currency ?? widget.currency;

  @override
  void initState() {
    super.initState();
    final g = widget.edit;
    _name = TextEditingController(text: g?.name ?? '');
    _emoji = TextEditingController(text: g?.emoji ?? '');
    _target = TextEditingController(
      text: g == null ? '' : amountFieldText(Money(g.targetMinor, g.currency)),
    );
    _date = g?.targetDate;
    _initialDate = _date;
    _initial = _signature();
  }

  @override
  void dispose() {
    _name.dispose();
    _emoji.dispose();
    _target.dispose();
    super.dispose();
  }

  String _signature() => '${_name.text}|${_emoji.text}|${_target.text}';

  bool get _dirty => _signature() != _initial || _date != _initialDate;

  Future<bool> _save() async {
    if (_saving) return false;
    final l10n = context.l10n;
    setState(() {
      _attempted = true;
      _error = null;
    });
    final target = parseAmountEntry(_target.text, _currency);
    final name = _name.text.trim();
    if (name.isEmpty || target is! AmountOk) return false;
    final repo = ref.read(savingsRepositoryProvider);
    final navigator = Navigator.of(context);
    final edit = widget.edit;
    final emoji = String.fromCharCodes(
      _emoji.text.trim().runes.take(goalEmojiMaxLength),
    );
    final date = _date;
    setState(() => _saving = true);
    final outcome = await attemptWrite<GoalSaved>(
      ref,
      l10n,
      () async {
        if (edit == null) {
          final row = await repo.createGoal(
            name: name,
            target: target.money,
            emoji: emoji.isEmpty ? null : emoji,
            targetDate: date,
          );
          return GoalSaved(row, null);
        }
        final row = await repo.updateGoal(
          edit.id,
          name: Value(name),
          emoji: Value(emoji.isEmpty ? null : emoji),
          target: target.money,
          targetDate: Value(date),
        );
        return GoalSaved(row, edit);
      },
      where: 'savings.goal.save',
    );
    if (!mounted) return false;
    switch (outcome) {
      case WriteDone<GoalSaved>(:final value):
        setState(() => _saving = false);
        navigator.pop(value);
        return true;
      case WriteRefused<GoalSaved>(:final message):
        setState(() {
          _saving = false;
          _error = message;
        });
        return false;
      case WriteFailed<GoalSaved>():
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
    final c = TfColorSet.of(context);
    final currency = _currency;
    final target = parseAmountEntry(_target.text, currency);
    final targetError = target is AmountBad &&
            (_attempted ||
                (target.problem != AmountProblem.empty &&
                    target.problem != AmountProblem.zero))
        ? amountProblemText(l10n, target.problem, currency)
        : null;
    final nameError =
        _attempted && _name.text.trim().isEmpty ? l10n.fsavNameNeeded : null;
    final today = ref.read(todayProvider);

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
                  label: l10n.fsavFieldName,
                  errorText: nameError,
                  child: TfTextField(
                    controller: _name,
                    semanticLabel: l10n.fsavFieldName,
                    hasError: nameError != null,
                    reserveErrorSpace: false,
                    autofocus: true,
                    textInputAction: TextInputAction.next,
                    contentDirection: true,
                    onChanged: (_) => setState(() => _error = null),
                  ),
                ),
                TfFormField(
                  label: l10n.fsavFieldEmoji,
                  markerText: l10n.fsavOptional,
                  child: TfTextField(
                    controller: _emoji,
                    semanticLabel: l10n.fsavFieldEmoji,
                    reserveErrorSpace: false,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() => _error = null),
                  ),
                ),
                TfFormField(
                  label: l10n.fsavFieldTarget(currency.code),
                  errorText: targetError,
                  child: TfTextField(
                    controller: _target,
                    semanticLabel: l10n.fsavFieldTarget(currency.code),
                    hintText: Money.zero(currency).format(withSymbol: false),
                    hasError: targetError != null,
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
                  label: l10n.fsavFieldDate,
                  markerText: l10n.fsavOptional,
                  child: TfDateField(
                    value: toTfDate(_date),
                    displayText:
                        _date == null ? null : dateText(context, _date!),
                    hintText: l10n.fsavDateHint,
                    semanticLabel: l10n.fsavFieldDate,
                    labels: datePickerLabels(context),
                    today: tfToday(today),
                    reserveErrorSpace: false,
                    onChanged: (d) => setState(() => _date = fromTfDate(d)),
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
                    label: l10n.fsavSave,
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
