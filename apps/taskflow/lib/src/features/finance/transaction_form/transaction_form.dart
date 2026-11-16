/// The transaction form (S-60): type, amount, account, category, date,
/// description and receipts, with a preview of the account balance.
///
/// **Entering.** On a phone a numeric keypad replaces the system keyboard on
/// the amount field only (digits, a decimal point, backspace); everywhere the
/// same keys work from a hardware keyboard. On Windows the amount is a normal
/// field: type, Tab to the next field, Enter saves. The text becomes `Money`
/// only through `Money.parse`, so Urdu and Arabic digits work and no `double`
/// is involved.
///
/// **Editing is a correction.** A change to the category or the description
/// is written in place and looks like nothing. A change to the amount, the
/// type, the account or the date writes a new version and keeps the original in
/// history; the form says so plainly while such a field differs.
///
/// **Typed text is never lost.** A refused or failed save keeps the form open
/// with every field as typed and says why.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/shortcuts/shortcut_registry.dart';
import '../../../core/errors/error_reporter.dart';
import '../../../core/forms/unsaved_guard.dart';
import '../../../di/finance_providers.dart';
import '../../../di/platform.dart';
import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import '../../projects/entity_menu.dart';
import '../../settings/data_backup/file_gateway.dart' as gateway;
import '../../tasks/form/form_labels.dart';
import '../currency_context.dart';
import '../finance_providers.dart';
import '../money_entry.dart';
import '../money_messages.dart';
import 'amount_editor.dart';
import 'amount_keypad.dart';
import 'balance_preview.dart';
import 'correction_banner.dart';
import 'transaction_draft.dart';
import 'transaction_form_providers.dart';
import 'transaction_save.dart';

/// The largest receipt file, as the file store enforces it.
const int receiptMaxBytes = 10 * 1024 * 1024;

/// What closing the form produced.
sealed class TransactionFormOutcome {
  const TransactionFormOutcome();
}

/// A transaction was written. [original] is the version that was edited, or
/// null for a new one.
final class TransactionFormSaved extends TransactionFormOutcome {
  const TransactionFormSaved(this.saved, this.original);

  final SavedTransaction saved;
  final TransactionOriginal? original;
}

/// The person chose the Transfer tab: the caller opens the transfer form.
final class TransactionFormSwitchedToTransfer extends TransactionFormOutcome {
  const TransactionFormSwitchedToTransfer();
}

/// Opens the form. Pass [edit] to correct a transaction, [duplicateOf] to start
/// a new one from a recent one, [accountId] to preselect an account.
Future<TransactionFormOutcome?> openTransactionForm(
  BuildContext context, {
  TransactionRow? edit,
  TransactionRow? duplicateOf,
  String? accountId,
}) {
  final l10n = context.l10n;
  return showTfPanel<TransactionFormOutcome>(
    context,
    title: edit == null ? l10n.fformTitleNew : l10n.fformTitleEdit,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.fformResize,
    compact: TfPanelCompact.fullRoute,
    builder: (ctx) => TransactionForm(
      edit: edit,
      duplicateOf: duplicateOf,
      accountId: accountId,
    ),
  );
}

/// Which type tab is chosen.
enum _Kind { expense, income, transfer }

class TransactionForm extends ConsumerStatefulWidget {
  const TransactionForm({
    super.key,
    this.edit,
    this.duplicateOf,
    this.accountId,
  });

  final TransactionRow? edit;
  final TransactionRow? duplicateOf;
  final String? accountId;

  @override
  ConsumerState<TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends ConsumerState<TransactionForm> {
  late final TextEditingController _amount;
  late final TextEditingController _description;
  final FocusNode _amountFocus = FocusNode(debugLabel: 'amount');
  final FocusNode _descriptionFocus = FocusNode(debugLabel: 'description');

  late EntryType _type;
  String? _accountId;
  String? _categoryId;
  late LocalDate _date;
  final List<gateway.PickedFile> _staged = [];

  bool _attempted = false;
  bool _saving = false;
  bool _seededCategories = false;
  String? _error;

  late final TransactionOriginal? _original;
  late final String _initialAmount;
  late final String _initialDescription;
  late final EntryType _initialType;
  late String? _initialAccount;
  late String? _initialCategory;
  late final LocalDate _initialDate;

  bool get _editing => _original != null;

  @override
  void initState() {
    super.initState();
    final edit = widget.edit;
    final source = edit ?? widget.duplicateOf;
    _original = edit == null ? null : originalOfRow(edit);
    final today = ref.read(todayProvider);
    _type =
        source == null ? EntryType.expense : EntryType.fromDb(source.entryType);
    _accountId = source?.accountId ?? widget.accountId;
    _categoryId = source?.categoryId ??
        (widget.accountId == null
            ? ref.read(moneyFormMemoryProvider).categoryByType[_type]
            : null);
    _date = edit?.date ?? today;
    _amount = TextEditingController(
      text: source == null
          ? ''
          : amountFieldText(Money(source.amountMinor, source.currency)),
    );
    _description = TextEditingController(text: source?.description ?? '');
    _initialAmount = _amount.text;
    _initialDescription = _description.text;
    _initialType = _type;
    _initialAccount = _accountId;
    _initialCategory = _categoryId;
    _initialDate = _date;
    _amountFocus.addListener(_onFocus);
    _descriptionFocus.addListener(_onFocus);
  }

  @override
  void dispose() {
    _amountFocus.dispose();
    _descriptionFocus.dispose();
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  void _onFocus() => setState(() {});

  bool get _useKeypad =>
      ref.read(platformKindProvider) == TfPlatformKind.android;

  // ── derived state ────────────────────────────────────────────────────────

  List<AccountRow> _selectable(List<AccountRow> all) => [
        for (final a in all)
          if (!a.archived || a.id == _original?.accountId) a,
      ];

  AccountRow? _account(List<AccountRow> all) {
    for (final a in all) {
      if (a.id == _accountId) return a;
    }
    return null;
  }

  Currency _currency(List<AccountRow> all) =>
      _account(all)?.currency ?? ref.read(selectedCurrencyProvider);

  AmountEntry _entry(List<AccountRow> all) => parseAmountEntry(
        _amount.text,
        _currency(all),
        rule: AmountRule.positive,
      );

  TransactionDraft _draft(List<AccountRow> all) {
    final entry = _entry(all);
    return TransactionDraft(
      type: _type,
      accountId: _accountId,
      categoryId: _categoryId,
      date: _date,
      amount: entry is AmountOk ? entry.money : null,
      description: _description.text,
    );
  }

  bool get _dirty =>
      _amount.text != _initialAmount ||
      _description.text != _initialDescription ||
      _type != _initialType ||
      _accountId != _initialAccount ||
      _categoryId != _initialCategory ||
      _date != _initialDate ||
      _staged.isNotEmpty;

  // ── entering ─────────────────────────────────────────────────────────────

  void _applyKey(AmountKey key, Currency currency) {
    final editor = AmountEditor(decimals: currency.decimals);
    final text = _amount.text;
    final next = switch (key) {
      DigitKey(:final digit) => editor.digit(text, digit),
      DecimalKey() => editor.decimalPoint(text),
      BackspaceKey() => editor.backspace(text),
      ClearKey() => editor.clear(),
    };
    _amount.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    setState(() => _error = null);
  }

  KeyEventResult _onKey(KeyEvent event, Currency currency) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = amountKeyOf(event.logicalKey);
    if (key == null) return KeyEventResult.ignored;
    _applyKey(key, currency);
    return KeyEventResult.handled;
  }

  void _setKind(_Kind kind) {
    if (kind == _Kind.transfer) {
      Navigator.of(context).pop(const TransactionFormSwitchedToTransfer());
      return;
    }
    final next = kind == _Kind.income ? EntryType.income : EntryType.expense;
    if (next == _type) return;
    setState(() {
      _type = next;
      // Categories belong to one kind: a chosen one of the other kind is cleared.
      _categoryId = null;
      _error = null;
    });
  }

  Future<void> _attachReceipt() async {
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    try {
      final file = await ref.read(gateway.fileGatewayProvider).pickFile(
            dialogTitle: l10n.fformReceiptAttach,
            maxBytes: receiptMaxBytes,
          );
      if (file == null || !mounted) return;
      if (_mimeOf(file.name) == null) {
        setState(() => _error = l10n.fformReceiptWrongType);
        return;
      }
      setState(() {
        _staged.add(file);
        _error = null;
      });
    } on gateway.FileTooLargeException {
      if (mounted) setState(() => _error = l10n.fformReceiptTooLarge);
    } on Object catch (error, stack) {
      ref
          .read(errorReporterProvider)
          .report(error, stack, where: 'receipt.pick');
      scope?.showToast(
        TfToastData(
          message: l10n.errorWriteFailed,
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.error,
        ),
      );
    }
  }

  // ── saving ───────────────────────────────────────────────────────────────

  Future<bool> _save({bool another = false}) async {
    if (_saving) return false;
    final l10n = context.l10n;
    final accounts =
        ref.read(financeAccountsProvider).value ?? const <AccountRow>[];
    setState(() {
      _attempted = true;
      _error = null;
    });
    final entry = _entry(accounts);
    if (entry is! AmountOk || _accountId == null || _categoryId == null) {
      return false;
    }

    final repo = ref.read(transactionRepositoryProvider);
    final navigator = Navigator.of(context);
    final scope = TfOverlayScope.maybeOf(context);
    final draft = _draft(accounts);
    final original = _original;
    setState(() => _saving = true);
    final outcome = await attemptWrite<SavedTransaction>(
      ref,
      l10n,
      () => saveTransaction(repo, draft: draft, original: original),
      where: 'transaction.save',
    );
    if (!mounted) return false;
    switch (outcome) {
      case WriteRefused<SavedTransaction>(:final message):
        setState(() {
          _saving = false;
          _error = message;
        });
        return false;
      case WriteFailed<SavedTransaction>():
        setState(() {
          _saving = false;
          _error = l10n.errorWriteFailed;
        });
        return false;
      case WriteDone<SavedTransaction>(:final value):
        if (original == null) {
          final memory = ref.read(moneyFormMemoryProvider)
            ..accountId = _accountId;
          memory.categoryByType[_type] = _categoryId!;
        }
        await _attachStaged(value.row.id, scope);
        if (!mounted) return true;
        if (another) {
          setState(() {
            _saving = false;
            _staged.clear();
            _attempted = false;
            _amount.clear();
            _description.clear();
          });
          scope?.showToast(
            TfToastData(
              message: l10n.fformSavedAnother,
              dismissLabel: l10n.commonDismiss,
            ),
          );
          _amountFocus.requestFocus();
          return true;
        }
        setState(() => _saving = false);
        navigator.pop(TransactionFormSaved(value, original));
        return true;
    }
  }

  /// Attaches the receipts picked in the form to the saved transaction. The
  /// transaction is saved either way; a receipt that fails is said so.
  Future<void> _attachStaged(
      String transactionId, TfOverlayController? scope) async {
    if (_staged.isEmpty) return;
    final l10n = context.l10n;
    try {
      final receipts = await ref.read(receiptRepositoryProvider.future);
      for (final file in _staged) {
        await receipts.attach(
          transactionId,
          bytes: file.bytes,
          mimeType: _mimeOf(file.name)!,
        );
      }
    } on Object catch (error, stack) {
      ref
          .read(errorReporterProvider)
          .report(error, stack, where: 'receipt.attach');
      scope?.showToast(
        TfToastData(
          message: l10n.fformReceiptFailed,
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.error,
        ),
      );
    }
  }

  // ── build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final accountsAsync = ref.watch(financeAccountsProvider);
    final categoriesAsync = ref.watch(financeCategoriesProvider);
    final accounts = accountsAsync.value ?? const <AccountRow>[];
    final selectable = _selectable(accounts);

    // A form opened with no account chosen picks the only sensible one.
    if (_accountId == null && selectable.isNotEmpty && !_editing) {
      final preferred = activeAccountsIn(
        selectable,
        ref.read(selectedCurrencyProvider),
      );
      // The account used last, while it is still there (P13-T01).
      final remembered = ref.read(moneyFormMemoryProvider).accountId;
      _accountId = selectable.any((a) => a.id == remembered)
          ? remembered
          : (preferred.isNotEmpty ? preferred : selectable).first.id;
      // Choosing the default is not an edit: closing the form untouched must
      // not ask whether to discard.
      _initialAccount = _accountId;
    }

    final categories = categoriesAsync.value;
    if (categories != null && categories.isEmpty && !_seededCategories) {
      _seededCategories = true;
      unawaited(
        ref.read(financeCategoryRepositoryProvider).ensureDefaults().then(
              (_) {},
              onError: (Object e, StackTrace s) => ref
                  .read(errorReporterProvider)
                  .report(e, s, where: 'category.defaults'),
            ),
      );
    }

    final currency = _currency(accounts);
    final entry = _entry(accounts);
    final draft = _draft(accounts);
    final original = _original;
    final changed = original == null
        ? const <DraftField>{}
        : changedFields(original, draft);
    final correcting = changed.any(moneyBearingFields.contains);

    final keypadShown = _useKeypad && _amountFocus.hasFocus;

    final amountError = entry is AmountBad &&
            (_attempted ||
                (entry.problem != AmountProblem.empty &&
                    entry.problem != AmountProblem.zero))
        ? amountProblemText(l10n, entry.problem, currency)
        : null;
    final accountError =
        _attempted && _accountId == null ? l10n.fformAccountNeeded : null;
    final categoryError =
        _attempted && _categoryId == null ? l10n.fformCategoryNeeded : null;

    final balances = ref.watch(accountBalancesProvider);
    String accountLabel(AccountRow a) {
      if (balances.hasError) return l10n.fformAccountOptionUnavailable(a.name);
      final b = balances.value?[a.id];
      return b == null ? a.name : l10n.fformAccountOption(a.name, b.format());
    }

    final kindOptions = _type == EntryType.income
        ? categories?.where((c) => c.kind == 'income')
        : categories?.where((c) => c.kind == 'expense');
    final categoryList = kindOptions?.toList() ?? const <FinanceCategoryRow>[];
    // A remembered category that is gone (or of the other kind) is dropped
    // before anyone sees it, so it never rides along unseen.
    if (!_editing &&
        categories != null &&
        _categoryId != null &&
        _categoryId == _initialCategory &&
        !categoryList.any((c) => c.id == _categoryId)) {
      _categoryId = null;
      _initialCategory = null;
    }
    final frequent =
        ref.watch(frequentCategoryIdsProvider(_type)).value ?? const <String>[];
    final shortcuts = [
      for (final id in frequent)
        for (final c in categoryList)
          if (c.id == id) c,
    ];

    final body = ListView(
      padding: const EdgeInsets.all(TfSpacing.s5),
      children: [
        CorrectionBanner(visible: correcting),
        if (correcting) const SizedBox(height: TfSpacing.s4),
        if (!_editing && widget.duplicateOf == null)
          _RecentButton(onPick: _useRecent),
        TfFormField(
          label: l10n.fformKindLabel,
          child: TfSegmentedControl<_Kind>(
            semanticLabel: l10n.fformKindLabel,
            value: _type == EntryType.income ? _Kind.income : _Kind.expense,
            onChanged: _setKind,
            segments: [
              TfSegment(value: _Kind.expense, label: l10n.fformKindExpense),
              TfSegment(value: _Kind.income, label: l10n.fformKindIncome),
              TfSegment(
                value: _Kind.transfer,
                label: l10n.fformKindTransfer,
                enabled: !_editing,
                disabledReason: _editing ? l10n.fformTransferInEdit : null,
              ),
            ],
          ),
        ),
        _wrapKeys(
          currency,
          TfFormField(
            label: l10n.fformFieldAmount(currency.code),
            errorText: amountError,
            child: Row(
              children: [
                Expanded(
                  child: TfTextField(
                    controller: _amount,
                    focusNode: _amountFocus,
                    autofocus: true,
                    semanticLabel: l10n.fformFieldAmount(currency.code),
                    hintText: Money.zero(currency).format(withSymbol: false),
                    hasError: amountError != null,
                    reserveErrorSpace: false,
                    readOnly: _useKeypad,
                    keyboardType: _useKeypad
                        ? TextInputType.none
                        : const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.next,
                    contentDirection: true,
                    onChanged: (_) => setState(() => _error = null),
                    onSubmitted: (_) => _save(),
                  ),
                ),
                if (_amount.text.isNotEmpty) ...[
                  const SizedBox(width: TfSpacing.s2),
                  TfIconButton(
                    icon: TfIcons.close,
                    semanticLabel: l10n.fformClearAmount,
                    onPressed: () => _applyKey(const ClearKey(), currency),
                  ),
                ],
              ],
            ),
          ),
        ),
        TfFormField(
          label: l10n.fformFieldAccount,
          errorText: accountError,
          child: TfSelect<String>(
            options: [
              for (final a in selectable)
                TfSelectOption<String>(value: a.id, label: accountLabel(a)),
            ],
            value:
                selectable.any((a) => a.id == _accountId) ? _accountId : null,
            semanticLabel: l10n.fformFieldAccount,
            sheetTitle: l10n.fformFieldAccount,
            hintText: l10n.fformAccountHint,
            emptyMessage: l10n.fformAccountEmpty,
            hasError: accountError != null,
            reserveErrorSpace: false,
            onChanged: (id) => setState(() {
              _accountId = id;
              _error = null;
            }),
          ),
        ),
        if (_accountId != null &&
            selectable.any((a) => a.id == _accountId)) ...[
          BalancePreview(
            current: ref.watch(accountBalanceProvider(_accountId!)),
            type: _type,
            amount: entry is AmountOk ? entry.money : null,
            accountId: _accountId!,
            original: original,
          ),
          const SizedBox(height: TfSpacing.s4),
        ],
        TfFormField(
          label: l10n.fformFieldCategory,
          errorText: categoryError,
          child: TfSelect<String>(
            options: [
              for (final c in categoryList)
                TfSelectOption<String>(value: c.id, label: c.name),
            ],
            value: categoryList.any((c) => c.id == _categoryId)
                ? _categoryId
                : null,
            semanticLabel: l10n.fformFieldCategory,
            sheetTitle: l10n.fformFieldCategory,
            hintText: l10n.fformCategoryHint,
            emptyMessage: l10n.fformCategoryEmpty,
            hasError: categoryError != null,
            reserveErrorSpace: false,
            onChanged: (id) => setState(() {
              _categoryId = id;
              _error = null;
            }),
          ),
        ),
        if (shortcuts.isNotEmpty) ...[
          Text(
            l10n.fformFrequent,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: TfColorSet.of(context).textSecondary,
                ),
          ),
          const SizedBox(height: TfSpacing.s2),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              for (final c in shortcuts)
                TfChip.selectable(
                  label: c.name,
                  selected: c.id == _categoryId,
                  onSelectedChanged: (_) => setState(() {
                    _categoryId = c.id;
                    _error = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: TfSpacing.s4),
        ],
        TfFormField(
          label: l10n.fformFieldDate,
          child: TfDateField(
            value: toTfDate(_date),
            displayText: dateText(context, _date),
            semanticLabel: l10n.fformFieldDate,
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
          label: l10n.fformFieldDescription,
          markerText: l10n.fformFieldOptional,
          child: TfTextField(
            controller: _description,
            focusNode: _descriptionFocus,
            semanticLabel: l10n.fformFieldDescription,
            reserveErrorSpace: false,
            textInputAction: TextInputAction.done,
            contentDirection: true,
            onChanged: (_) => setState(() => _error = null),
            onSubmitted: (_) => _save(),
          ),
        ),
        _Receipts(
          existingFor: _editing ? _original!.id : null,
          staged: _staged,
          onAttach: _attachReceipt,
          onRemove: (f) => setState(() => _staged.remove(f)),
        ),
      ],
    );

    return UnsavedGuard(
      dirty: _dirty && !_saving,
      onSave: _save,
      child: CallbackShortcuts(
        bindings: {
          for (final a in AppShortcutRegistry.formSave.activators)
            a: () => _save(),
        },
        child: Column(
          children: [
            Expanded(child: body),
            // Pinned below the fields so a refusal is seen without scrolling.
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
            if (keypadShown)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  TfSpacing.s5,
                  TfSpacing.s3,
                  TfSpacing.s5,
                  0,
                ),
                child: AmountKeypad(
                  decimalsAllowed: currency.decimals > 0,
                  onKey: (k) => _applyKey(k, currency),
                ),
              ),
            _Footer(
              saving: _saving,
              onSave: () => _save(),
              onSaveAnother: _editing ? null : () => _save(another: true),
              onCancel: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
      ),
    );
  }

  /// Makes hardware keys edit the amount while the keypad stands in for the
  /// system keyboard.
  Widget _wrapKeys(Currency currency, Widget child) {
    if (!_useKeypad) return child;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (node, event) => _onKey(event, currency),
      child: child,
    );
  }

  void _useRecent(TransactionRow row) {
    setState(() {
      _type = EntryType.fromDb(row.entryType);
      _accountId = row.accountId;
      _categoryId = row.categoryId;
      _amount.text = amountFieldText(Money(row.amountMinor, row.currency));
      _description.text = row.description ?? '';
      _error = null;
    });
  }
}

/// The media type of a receipt file by its name, or null when it is not a
/// photo or a PDF.
String? _mimeOf(String name) {
  final dot = name.lastIndexOf('.');
  if (dot < 0) return null;
  return switch (name.substring(dot + 1).toLowerCase()) {
    'jpg' || 'jpeg' => 'image/jpeg',
    'png' => 'image/png',
    'webp' => 'image/webp',
    'heic' => 'image/heic',
    'pdf' => 'application/pdf',
    _ => null,
  };
}

class _RecentButton extends ConsumerWidget {
  const _RecentButton({required this.onPick});

  final ValueChanged<TransactionRow> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final recent = ref.watch(recentTransactionsProvider).value ?? const [];
    if (recent.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s4),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Builder(
          builder: (anchor) => TfButton.tertiary(
            label: l10n.fformRecent,
            onPressed: () => showEntityMenu(
              context,
              anchor: anchor,
              label: l10n.fformRecent,
              sheetTitle: l10n.fformRecent,
              entries: [
                for (final r in recent)
                  TfMenuItem(
                    label: l10n.fformRecentItem(
                      (r.description?.trim().isNotEmpty ?? false)
                          ? r.description!.trim()
                          : l10n.fformRecentNoDescription,
                      Money(r.amountMinor, r.currency).format(),
                    ),
                    onSelected: () => onPick(r),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Receipts extends ConsumerWidget {
  const _Receipts({
    required this.existingFor,
    required this.staged,
    required this.onAttach,
    required this.onRemove,
  });

  final String? existingFor;
  final List<gateway.PickedFile> staged;
  final VoidCallback onAttach;
  final ValueChanged<gateway.PickedFile> onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final existing = existingFor == null
        ? 0
        : ref.watch(receiptCountProvider(existingFor!)).value ?? 0;
    return TfFormField(
      label: l10n.fformReceipts,
      markerText: l10n.fformFieldOptional,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (existing > 0)
            Text(
              l10n.fformReceiptCount(existing),
              style:
                  theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
            ),
          for (final f in staged)
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.fformReceiptStaged(f.name),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                TfIconButton(
                  icon: TfIcons.close,
                  semanticLabel: l10n.fformReceiptRemove(f.name),
                  onPressed: () => onRemove(f),
                ),
              ],
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TfButton.tertiary(
              label: l10n.fformReceiptAttach,
              onPressed: onAttach,
            ),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.saving,
    required this.onSave,
    required this.onSaveAnother,
    required this.onCancel,
  });

  final bool saving;
  final VoidCallback onSave;
  final VoidCallback? onSaveAnother;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    return DecoratedBox(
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
            TfButton.secondary(label: l10n.fformCancel, onPressed: onCancel),
            if (onSaveAnother != null)
              TfButton.secondary(
                label: l10n.fformSaveAnother,
                onPressed: saving ? null : onSaveAnother,
              ),
            TfButton.primary(
              label: l10n.fformSave,
              onPressed: saving ? null : onSave,
            ),
          ],
        ),
      ),
    );
  }
}
