/// The filters of the transactions list: search, account, category, type, date
/// range, currency and (for the grouped list) how to group.
///
/// One widget for both shapes: a wrapped row of controls on a wide window and
/// a stacked column inside the filter sheet on a narrow one. Every change is
/// applied at once; there is no Apply button to forget.
library;

import 'package:flutter/material.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../tasks/form/form_labels.dart';
import 'transactions_model.dart';

/// The "all" value of the account and category selects.
const String _all = '';

/// The select value of "No category" (never a real category id).
const String _none = '-none-';

class FilterPanel extends StatelessWidget {
  const FilterPanel({
    super.key,
    required this.filter,
    required this.currency,
    required this.accounts,
    required this.categories,
    required this.today,
    required this.onChanged,
    required this.searchController,
    this.group,
    this.onGroup,
    this.stacked = false,
    this.showSearch = true,
  });

  final TxFilter filter;

  /// The currency the list shows.
  final Currency currency;
  final List<AccountRow> accounts;
  final List<FinanceCategoryRow> categories;
  final LocalDate today;
  final ValueChanged<TxFilter> onChanged;
  final TextEditingController searchController;

  /// The grouping; null hides the control (the table is flat).
  final TxGroup? group;
  final ValueChanged<TxGroup>? onGroup;

  /// A column of full-width controls (the sheet) instead of a wrapped row.
  final bool stacked;
  final bool showSearch;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final currencies = <Currency>[];
    for (final a in accounts) {
      if (!currencies.contains(a.currency)) currencies.add(a.currency);
    }

    Widget sized(Widget child, {double width = 220}) =>
        stacked ? child : SizedBox(width: width, child: child);

    final controls = <Widget>[
      if (showSearch)
        sized(
          TfSearchField(
            controller: searchController,
            clearLabel: l10n.ftxSearchClear,
            hintText: l10n.ftxSearchHint,
            semanticLabel: l10n.ftxSearchLabel,
            onChanged: (v) => onChanged(filter.withText(v)),
            onCleared: () => onChanged(filter.withText('')),
          ),
          width: 260,
        ),
      sized(
        TfFormField(
          label: l10n.ftxFilterAccount,
          reserveErrorSpace: false,
          child: TfSelect<String>(
            options: [
              TfSelectOption(value: _all, label: l10n.ftxFilterAllAccounts),
              for (final a in accounts)
                TfSelectOption(value: a.id, label: a.name),
            ],
            value: filter.accountId ?? _all,
            semanticLabel: l10n.ftxFilterAccount,
            sheetTitle: l10n.ftxFilterAccount,
            emptyMessage: l10n.ftxFilterAllAccounts,
            reserveErrorSpace: false,
            onChanged: (v) =>
                onChanged(filter.withAccount(v == _all ? null : v)),
          ),
        ),
      ),
      sized(
        TfFormField(
          label: l10n.ftxFilterCategory,
          reserveErrorSpace: false,
          child: TfSelect<String>(
            options: [
              TfSelectOption(value: _all, label: l10n.ftxFilterAllCategories),
              TfSelectOption(value: _none, label: l10n.ftxNoCategory),
              for (final c in categories)
                TfSelectOption(value: c.id, label: c.name),
            ],
            value: filter.uncategorised ? _none : filter.categoryId ?? _all,
            semanticLabel: l10n.ftxFilterCategory,
            sheetTitle: l10n.ftxFilterCategory,
            emptyMessage: l10n.ftxFilterAllCategories,
            reserveErrorSpace: false,
            onChanged: (v) => onChanged(
              v == _none
                  ? filter.withUncategorised()
                  : filter.withCategory(v == _all ? null : v),
            ),
          ),
        ),
      ),
      sized(
        TfFormField(
          label: l10n.ftxFilterType,
          reserveErrorSpace: false,
          child: TfSegmentedControl<String>(
            semanticLabel: l10n.ftxFilterType,
            value: filter.type?.dbValue ?? _all,
            onChanged: (v) => onChanged(
              filter.withType(v == _all ? null : EntryType.fromDb(v)),
            ),
            segments: [
              TfSegment(value: _all, label: l10n.ftxFilterTypeAll),
              TfSegment(
                value: EntryType.income.dbValue,
                label: l10n.ftxTypeIncome,
              ),
              TfSegment(
                value: EntryType.expense.dbValue,
                label: l10n.ftxTypeExpense,
              ),
            ],
          ),
        ),
        width: 300,
      ),
      sized(
        TfFormField(
          label: l10n.ftxFilterFrom,
          reserveErrorSpace: false,
          child: TfDateField(
            value: toTfDate(filter.from),
            displayText:
                filter.from == null ? null : dateText(context, filter.from!),
            hintText: l10n.ftxFilterAnyDate,
            semanticLabel: l10n.ftxFilterFrom,
            labels: datePickerLabels(context),
            today: tfToday(today),
            reserveErrorSpace: false,
            onChanged: (d) => onChanged(filter.withFrom(fromTfDate(d))),
          ),
        ),
        width: 180,
      ),
      sized(
        TfFormField(
          label: l10n.ftxFilterTo,
          reserveErrorSpace: false,
          child: TfDateField(
            value: toTfDate(filter.to),
            displayText:
                filter.to == null ? null : dateText(context, filter.to!),
            hintText: l10n.ftxFilterAnyDate,
            semanticLabel: l10n.ftxFilterTo,
            labels: datePickerLabels(context),
            today: tfToday(today),
            reserveErrorSpace: false,
            onChanged: (d) => onChanged(filter.withTo(fromTfDate(d))),
          ),
        ),
        width: 180,
      ),
      if (currencies.length > 1)
        sized(
          TfFormField(
            label: l10n.ftxFilterCurrency,
            reserveErrorSpace: false,
            child: TfSelect<Currency>(
              options: [
                for (final c in currencies)
                  TfSelectOption(value: c, label: c.code),
              ],
              value: currency,
              semanticLabel: l10n.ftxFilterCurrency,
              sheetTitle: l10n.ftxFilterCurrency,
              emptyMessage: l10n.ftxFilterCurrency,
              reserveErrorSpace: false,
              onChanged: (c) => onChanged(filter.withCurrency(c)),
            ),
          ),
          width: 140,
        ),
      if (group != null && onGroup != null)
        sized(
          TfFormField(
            label: l10n.ftxGroupBy,
            reserveErrorSpace: false,
            child: TfSelect<TxGroup>(
              options: [
                TfSelectOption(value: TxGroup.day, label: l10n.ftxGroupDay),
                TfSelectOption(value: TxGroup.week, label: l10n.ftxGroupWeek),
                TfSelectOption(value: TxGroup.month, label: l10n.ftxGroupMonth),
                TfSelectOption(
                  value: TxGroup.category,
                  label: l10n.ftxGroupCategory,
                ),
                TfSelectOption(value: TxGroup.none, label: l10n.ftxGroupNone),
              ],
              value: group,
              semanticLabel: l10n.ftxGroupBy,
              sheetTitle: l10n.ftxGroupBy,
              emptyMessage: l10n.ftxGroupBy,
              reserveErrorSpace: false,
              onChanged: onGroup,
            ),
          ),
          width: 160,
        ),
      if (filter.isActive)
        TfButton.tertiary(
          label: l10n.ftxFilterClear,
          onPressed: () {
            searchController.clear();
            onChanged(filter.cleared());
          },
        ),
    ];

    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final c in controls)
            Padding(
              padding: const EdgeInsets.only(bottom: TfSpacing.s4),
              child: c,
            ),
        ],
      );
    }
    return Wrap(
      spacing: TfSpacing.s4,
      runSpacing: TfSpacing.s3,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: controls,
    );
  }
}
