/// The filters of the transfers list: an account (as source, destination or
/// fee account) and a date range.
library;

import 'package:flutter/material.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../tasks/form/form_labels.dart';
import 'transfers_model.dart';

/// The "all accounts" value of the select.
const String _all = '';

class Filters extends StatelessWidget {
  const Filters({
    super.key,
    required this.filter,
    required this.accounts,
    required this.today,
    required this.onChanged,
  });

  final TransferFilter filter;
  final List<AccountRow> accounts;
  final LocalDate today;
  final ValueChanged<TransferFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget sized(Widget child, double width) => ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width), child: child);

    return Wrap(
      spacing: TfSpacing.s4,
      runSpacing: TfSpacing.s3,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        SizedBox(
          width: 240,
          child: TfFormField(
            label: l10n.fxferFilterAccount,
            reserveErrorSpace: false,
            child: TfSelect<String>(
              options: [
                TfSelectOption(value: _all, label: l10n.fxferFilterAll),
                for (final a in accounts)
                  TfSelectOption(value: a.id, label: a.name),
              ],
              value: filter.accountId ?? _all,
              semanticLabel: l10n.fxferFilterAccount,
              sheetTitle: l10n.fxferFilterAccount,
              emptyMessage: l10n.fxferFilterAll,
              reserveErrorSpace: false,
              onChanged: (v) =>
                  onChanged(filter.withAccount(v == _all ? null : v)),
            ),
          ),
        ),
        sized(
          SizedBox(
            width: 180,
            child: TfFormField(
              label: l10n.fxferFilterFrom,
              reserveErrorSpace: false,
              child: TfDateField(
                value: toTfDate(filter.from),
                displayText: filter.from == null
                    ? null
                    : dateText(context, filter.from!),
                hintText: l10n.fxferFilterAnyDate,
                semanticLabel: l10n.fxferFilterFrom,
                labels: datePickerLabels(context),
                today: tfToday(today),
                reserveErrorSpace: false,
                onChanged: (d) => onChanged(filter.withFrom(fromTfDate(d))),
              ),
            ),
          ),
          180,
        ),
        sized(
          SizedBox(
            width: 180,
            child: TfFormField(
              label: l10n.fxferFilterTo,
              reserveErrorSpace: false,
              child: TfDateField(
                value: toTfDate(filter.to),
                displayText:
                    filter.to == null ? null : dateText(context, filter.to!),
                hintText: l10n.fxferFilterAnyDate,
                semanticLabel: l10n.fxferFilterTo,
                labels: datePickerLabels(context),
                today: tfToday(today),
                reserveErrorSpace: false,
                onChanged: (d) => onChanged(filter.withTo(fromTfDate(d))),
              ),
            ),
          ),
          180,
        ),
        if (filter.isActive)
          TfButton.tertiary(
            label: l10n.fxferFilterClear,
            onPressed: () => onChanged(const TransferFilter()),
          ),
      ],
    );
  }
}
