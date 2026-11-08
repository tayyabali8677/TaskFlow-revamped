/// Words for a transaction row, shared by the list, the history and the audit
/// view.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../l10n/l10n.dart';
import '../transaction_form/transaction_draft.dart';

/// The line that names a row: its description, else its category, else a
/// neutral word.
String txTitle(AppLocalizations l10n, TransactionRow row, String? category) {
  final d = row.description?.trim();
  if (d != null && d.isNotEmpty) return d;
  if (category != null && category.isNotEmpty) return category;
  return l10n.ftxNoDescription;
}

/// A short phrase for dialogs and links: "Lunch, ₨ 50.00".
String txSummary(AppLocalizations l10n, TransactionRow row, String? category) =>
    l10n.ftxRowSummary(
      txTitle(l10n, row, category),
      Money(row.amountMinor, row.currency).format(),
    );

/// The name of an entry type.
String entryTypeLabel(AppLocalizations l10n, String dbValue) =>
    dbValue == EntryType.income.dbValue
        ? l10n.ftxTypeIncome
        : l10n.ftxTypeExpense;

/// The name of a form field, for "Amount: before to after" lines.
String draftFieldLabel(AppLocalizations l10n, DraftField field) =>
    switch (field) {
      DraftField.amount => l10n.ftxFieldAmount,
      DraftField.type => l10n.ftxFieldType,
      DraftField.account => l10n.ftxFieldAccount,
      DraftField.date => l10n.ftxFieldDate,
      DraftField.category => l10n.ftxFieldCategory,
      DraftField.description => l10n.ftxFieldDescription,
    };

/// How [field] reads on [row], for the history's change lines.
String draftFieldValue(
  AppLocalizations l10n,
  DraftField field,
  TransactionRow row, {
  required Map<String, String> accountNames,
  required Map<String, String> categoryNames,
  required String Function(LocalDate) formatDate,
}) =>
    switch (field) {
      DraftField.amount => Money(row.amountMinor, row.currency).format(),
      DraftField.type => entryTypeLabel(l10n, row.entryType),
      DraftField.account => accountNames[row.accountId] ?? row.accountId,
      DraftField.date => formatDate(row.date),
      DraftField.category => row.categoryId == null
          ? l10n.ftxNoCategory
          : categoryNames[row.categoryId] ?? l10n.ftxNoCategory,
      DraftField.description => (row.description?.trim().isNotEmpty ?? false)
          ? row.description!.trim()
          : l10n.ftxNoDescription,
    };
