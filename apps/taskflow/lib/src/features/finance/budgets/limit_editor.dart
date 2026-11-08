/// The limit editor (O-20): a category, a monthly limit and the point at which
/// the budget warns.
///
/// A limit belongs to one month and carries on into later months until another
/// is set, so the editor says which month it writes. Changing a limit that a
/// month only inherits writes a limit for this month and leaves the earlier
/// month as it was. A failed save keeps everything typed and says why.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/forms/unsaved_guard.dart';
import '../../../di/finance_providers.dart';
import '../../../l10n/l10n.dart';
import '../money_entry.dart';
import '../money_messages.dart';
import 'budgets_model.dart';

/// A limit was written: the row, and what the month had of its own before.
final class LimitSaved {
  const LimitSaved(this.row, this.previous);

  final BudgetLimitRow row;
  final BudgetLimitRow? previous;
}

/// Opens the editor. With [categoryId] the category is fixed (editing or
/// setting a suggested limit); otherwise [categories] are the choices.
Future<LimitSaved?> openLimitEditor(
  BuildContext context, {
  required Currency currency,
  required LocalMonth month,
  required List<FinanceCategoryRow> categories,
  String? categoryId,
  BudgetStatus? existing,
  Money? suggested,
}) {
  final l10n = context.l10n;
  return showTfPanel<LimitSaved>(
    context,
    title:
        existing == null ? l10n.fbudEditorTitleNew : l10n.fbudEditorTitleEdit,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.fbudEditorResize,
    compact: TfPanelCompact.fullRoute,
    builder: (_) => LimitEditor(
      currency: currency,
      month: month,
      categories: categories,
      categoryId: categoryId,
      existing: existing,
      suggested: suggested,
    ),
  );
}

class LimitEditor extends ConsumerStatefulWidget {
  const LimitEditor({
    super.key,
    required this.currency,
    required this.month,
    required this.categories,
    this.categoryId,
    this.existing,
    this.suggested,
  });

  final Currency currency;
  final LocalMonth month;
  final List<FinanceCategoryRow> categories;
  final String? categoryId;
  final BudgetStatus? existing;
  final Money? suggested;

  @override
  ConsumerState<LimitEditor> createState() => _LimitEditorState();
}

class _LimitEditorState extends ConsumerState<LimitEditor> {
  late final TextEditingController _limit;
  late final TextEditingController _threshold;
  String? _categoryId;
  bool _attempted = false;
  bool _saving = false;
  String? _error;
  late final String _initialLimit;
  late final String _initialThreshold;

  @override
  void initState() {
    super.initState();
    _categoryId = widget.categoryId;
    final e = widget.existing;
    final shown = e?.limit ?? widget.suggested;
    _limit = TextEditingController(
      text: shown == null ? '' : amountFieldText(shown),
    );
    _threshold = TextEditingController(
      text: '${e?.thresholdPercent ?? defaultBudgetThresholdPercent}',
    );
    _initialLimit = _limit.text;
    _initialThreshold = _threshold.text;
  }

  @override
  void dispose() {
    _limit.dispose();
    _threshold.dispose();
    super.dispose();
  }

  bool get _dirty =>
      _limit.text != _initialLimit ||
      _threshold.text != _initialThreshold ||
      _categoryId != widget.categoryId;

  Future<bool> _save() async {
    if (_saving) return false;
    final l10n = context.l10n;
    setState(() {
      _attempted = true;
      _error = null;
    });
    final amount = parseAmountEntry(_limit.text, widget.currency);
    final threshold = parseThresholdPercent(_threshold.text);
    final category = _categoryId;
    if (amount is! AmountOk || threshold == null || category == null) {
      return false;
    }
    final repo = ref.read(budgetRepositoryProvider);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    final outcome = await attemptWrite<LimitSaved>(
      ref,
      l10n,
      () async {
        final previous = await repo.find(category, widget.month);
        final row = await repo.setLimit(
          categoryId: category,
          month: widget.month,
          limit: amount.money,
          thresholdPercent: threshold,
        );
        return LimitSaved(row, previous);
      },
      where: 'budget.setLimit',
    );
    if (!mounted) return false;
    switch (outcome) {
      case WriteDone<LimitSaved>(:final value):
        setState(() => _saving = false);
        navigator.pop(value);
        return true;
      case WriteRefused<LimitSaved>(:final message):
        setState(() {
          _saving = false;
          _error = message;
        });
        return false;
      case WriteFailed<LimitSaved>():
        setState(() {
          _saving = false;
          _error = l10n.errorWriteFailed;
        });
        return false;
    }
  }

  String _categoryName(String id) {
    for (final c in widget.categories) {
      if (c.id == id) return c.name;
    }
    return context.l10n.fbudUnknownCategory;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    final currency = widget.currency;
    final month = widget.month;
    final monthName = l10n.fcomMonthName(DateTime(month.year, month.month));
    final amount = parseAmountEntry(_limit.text, currency);
    final amountError = amount is AmountBad &&
            (_attempted ||
                (amount.problem != AmountProblem.empty &&
                    amount.problem != AmountProblem.zero))
        ? amountProblemText(l10n, amount.problem, currency)
        : null;
    final thresholdError = (_attempted || _threshold.text.trim().isNotEmpty) &&
            parseThresholdPercent(_threshold.text) == null
        ? l10n.fbudThresholdInvalid
        : null;
    final categoryError =
        _attempted && _categoryId == null ? l10n.fbudCategoryNeeded : null;
    final inheritedFrom = widget.existing?.inheritedFrom;

    return UnsavedGuard(
      dirty: _dirty && !_saving,
      onSave: _save,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(TfSpacing.s5),
              children: [
                Text(
                  l10n.fbudEditorApplies(monthName),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
                if (inheritedFrom != null) ...[
                  const SizedBox(height: TfSpacing.s3),
                  TfValidationMessage(
                    kind: TfValidationKind.info,
                    message: l10n.fbudEditorInheritedNote(
                      DateTime(inheritedFrom.year, inheritedFrom.month),
                      monthName,
                    ),
                  ),
                ],
                const SizedBox(height: TfSpacing.s4),
                if (widget.categoryId != null)
                  TfFormField(
                    label: l10n.fbudFieldCategory,
                    child: Text(
                      _categoryName(widget.categoryId!),
                      style: theme.textTheme.bodyLarge,
                    ),
                  )
                else
                  TfFormField(
                    label: l10n.fbudFieldCategory,
                    errorText: categoryError,
                    child: TfSelect<String>(
                      options: [
                        for (final cat in widget.categories)
                          TfSelectOption(value: cat.id, label: cat.name),
                      ],
                      value: _categoryId,
                      semanticLabel: l10n.fbudFieldCategory,
                      sheetTitle: l10n.fbudFieldCategory,
                      hintText: l10n.fbudCategoryHint,
                      emptyMessage: l10n.fbudCategoryEmpty,
                      hasError: categoryError != null,
                      reserveErrorSpace: false,
                      onChanged: (id) => setState(() {
                        _categoryId = id;
                        _error = null;
                      }),
                    ),
                  ),
                TfFormField(
                  label: l10n.fbudFieldLimit(currency.code),
                  errorText: amountError,
                  child: TfTextField(
                    controller: _limit,
                    semanticLabel: l10n.fbudFieldLimit(currency.code),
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
                  label: l10n.fbudFieldThreshold,
                  helpText: l10n.fbudThresholdHelp,
                  errorText: thresholdError,
                  child: TfTextField(
                    controller: _threshold,
                    semanticLabel: l10n.fbudFieldThreshold,
                    hasError: thresholdError != null,
                    reserveErrorSpace: false,
                    keyboardType: TextInputType.number,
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
                    label: l10n.fbudCancel,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  TfButton.primary(
                    label: l10n.fbudSave,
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
