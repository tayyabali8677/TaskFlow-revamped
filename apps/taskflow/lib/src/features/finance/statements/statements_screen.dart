/// Monthly statements (S-68): one account, one month, read like a bank
/// statement. The opening balance, every row that counts in date order with
/// the balance after it, the closing balance, the totals in and out, and the
/// spending by category.
///
/// * **Reconciles.** The figures come from `StatementBuilder` over the one
///   ledger snapshot, so opening plus every change is the closing balance and
///   the closing balance is the ledger balance at the month end.
/// * **No false zero.** If the ledger cannot be read the screen says the
///   statement is unavailable; it never shows a balance it could not compute.
/// * **Corrections stay traceable.** A row that replaced another is marked
///   "edited"; rows that were voided or replaced are left out of the lines and
///   counted in a note beside a link to the audit view.
/// * **Output.** PDF and CSV of what is on screen, through the export
///   framework (progress, Cancel, one save at the end). The PDF is the print
///   layout: the basis, every line, the spending and the month against the
///   month before, in the language's digits, Naskh for Arabic and Urdu, and
///   the ISO code where the fonts have no currency sign.
/// * **Basis (P16).** "As corrected" (today's view of the month) or "As
///   recorded" (the month as it stood at its end: rows entered later left
///   out, later corrections and voids not applied and marked). The choice is
///   said in a sentence under it and in the summary's heading.
/// * **Month comparison (P16).** Opening, money in and out, closing and the
///   spending per category set against the month before, on the same basis.
/// * **Phone and desktop.** One layout of rows that stacks the description
///   over the date and balance at phone width and lays the columns out in a
///   line from 720 px.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart' show AccountRow, StatementExportIds;
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/format_scope.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../../calendar/calendar_labels.dart' show dateTimeOf;
import '../../settings/export/export_controller.dart';
import '../../settings/export/export_screen.dart'
    show ExportNoticeView, ExportRunBlock;
import '../common/finance_widgets.dart';
import '../currency_context.dart';
import '../finance_providers.dart';
import '../finance_shell_scaffold.dart';
import '../transactions/audit_view.dart' show showAuditView;
import 'statement_labels.dart';
import 'statement_providers.dart';

/// Window width from which a row is laid out in one line.
const double statementWideWidth = 720;

class StatementsScreen extends ConsumerStatefulWidget {
  const StatementsScreen({super.key, this.link});

  /// A deep link's account and month; null (or empty) keeps what was chosen.
  final FinanceStatementsRoute? link;

  @override
  ConsumerState<StatementsScreen> createState() => _StatementsScreenState();
}

class _StatementsScreenState extends ConsumerState<StatementsScreen> {
  @override
  void initState() {
    super.initState();
    _applyLink();
  }

  @override
  void didUpdateWidget(StatementsScreen old) {
    super.didUpdateWidget(old);
    if (old.link?.location != widget.link?.location) _applyLink();
  }

  /// Moves the selection to the link, after the frame: a provider may not
  /// change while the tree builds.
  void _applyLink() {
    final link = widget.link;
    if (link == null || (link.accountId == null && link.month == null)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(statementSelectionProvider.notifier)
          .open(accountId: link.accountId, month: link.month);
    });
  }

  void _export(String id, String title) {
    final l10n = context.l10n;
    final selection = ref.read(statementSelectionProvider);
    unawaited(
      ref.read(exportControllerProvider.notifier).run(
            id,
            dialogTitle: title,
            dueLabel: l10n.exportIcsDueWord,
            statementAccountId: ref.read(statementAccountIdProvider),
            statementMonth: selection.month,
            statementLabels:
                buildStatementLabels(l10n, TfFormatScope.of(context)),
            statementAsRecorded:
                ref.read(statementBasisProvider) == StatementBasis.asRecorded,
            statementRecordedAt: ref.read(statementRecordedAtProvider),
            statementMonthEnd: ref.read(statementMonthEndProvider),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final accounts = ref.watch(financeAccountsProvider);
    final view = ref.watch(statementProvider);
    final run = ref.watch(exportControllerProvider);
    final lines = view.asData?.value.statement.lines.length ?? 0;
    final busy = run.isRunning;

    Widget exportButton(String id, String label, String title) =>
        TfButton.secondary(
          key: ValueKey('statement-$id'),
          label: label,
          onPressed: busy || lines == 0 ? null : () => _export(id, title),
          disabledReason: busy
              ? l10n.exportBusyReason
              : lines == 0
                  ? l10n.exportNothingReason
                  : null,
        );

    return FinanceScaffold(
      section: FinanceSection.statements,
      actions: [
        if (view.hasValue) ...[
          exportButton(
            StatementExportIds.pdf,
            l10n.stmtExportPdf,
            l10n.stmtExportPdfTitle,
          ),
          exportButton(
            StatementExportIds.csv,
            l10n.stmtExportCsv,
            l10n.stmtExportCsvTitle,
          ),
        ],
      ],
      body: accounts.when(
        skipLoadingOnReload: true,
        loading: () => const FinanceLoading(rows: 3),
        error: (error, _) => TfErrorState.component(
          title: l10n.finLoadErrorTitle,
          message: l10n.finLoadError,
          retryLabel: l10n.finRetry,
          onRetry: () => ref.invalidate(financeAccountsProvider),
        ),
        data: (rows) => rows.isEmpty
            ? Center(
                child: TfEmptyState.firstUse(
                  icon: TfIcons.destination[TfDestination.finance]!,
                  title: l10n.stmtNoAccountsTitle,
                  message: l10n.stmtNoAccountsBody,
                  actionLabel: l10n.stmtNoAccountsAction,
                  onAction: () => const FinanceAccountsRoute().go(context),
                ),
              )
            : _Content(accounts: rows, view: view, run: run),
      ),
    );
  }
}

class _Content extends ConsumerWidget {
  const _Content({
    required this.accounts,
    required this.view,
    required this.run,
  });

  final List<AccountRow> accounts;
  final AsyncValue<StatementView> view;
  final ExportRunState run;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final selection = ref.watch(statementSelectionProvider);
    final chosen = ref.watch(statementAccountIdProvider);
    final notifier = ref.read(statementSelectionProvider.notifier);
    final ordered = [
      for (final a in accounts)
        if (!a.archived) a,
      for (final a in accounts)
        if (a.archived) a,
    ];
    // The current month, for the "This month" shortcut.
    final now = ref.watch(statementCurrentMonthProvider);
    final isNow = selection.month == now;
    final basis = ref.watch(statementBasisProvider);
    final format = TfFormatScope.of(context);
    final monthTitle = statementMonthTitle(selection.month, format);

    final controls = Wrap(
      spacing: TfSpacing.s4,
      runSpacing: TfSpacing.s3,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280, minWidth: 200),
          child: TfSelect<String>(
            key: const ValueKey('statement-account'),
            semanticLabel: l10n.stmtAccountLabel,
            sheetTitle: l10n.stmtAccountLabel,
            emptyMessage: l10n.stmtNoAccountsTitle,
            reserveErrorSpace: false,
            value: chosen,
            options: [
              for (final a in ordered)
                TfSelectOption(value: a.id, label: a.name),
            ],
            onChanged: notifier.setAccount,
          ),
        ),
        MonthBar(month: selection.month, onChanged: notifier.setMonth),
        if (!isNow)
          IntrinsicWidth(
            child: TfButton.tertiary(
              key: const ValueKey('statement-this-month'),
              label: l10n.stmtThisMonth,
              onPressed: () => notifier.setMonth(now),
            ),
          ),
      ],
    );

    final basisChoice = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: TfSegmentedControl<StatementBasis>(
              key: const ValueKey('statement-basis'),
              semanticLabel: l10n.stmtBasisLabel,
              value: basis,
              segments: [
                TfSegment(
                  value: StatementBasis.current,
                  label: l10n.stmtBasisCurrent,
                ),
                TfSegment(
                  value: StatementBasis.asRecorded,
                  label: l10n.stmtBasisRecorded,
                ),
              ],
              onChanged: ref.read(statementBasisProvider.notifier).set,
            ),
          ),
        ),
        const SizedBox(height: TfSpacing.s2),
        Text(
          basis == StatementBasis.asRecorded
              ? l10n.stmtBasisRecordedNote(monthTitle)
              : l10n.stmtBasisCurrentNote,
          key: const ValueKey('statement-basis-note'),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: TfColorSet.of(context).textSecondary,
              ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= statementWideWidth;
        return ListView(
          key: const ValueKey('statement-scroll'),
          padding: const EdgeInsets.only(bottom: TfSpacing.s8),
          children: [
            controls,
            const SizedBox(height: TfSpacing.s4),
            basisChoice,
            const SizedBox(height: TfSpacing.s4),
            if (run.isRunning) ...[
              ExportRunBlock(run: run),
              const SizedBox(height: TfSpacing.s4),
            ],
            if (run.notice != null) ...[
              ExportNoticeView(notice: run.notice!),
              const SizedBox(height: TfSpacing.s4),
            ],
            view.when(
              skipLoadingOnReload: true,
              loading: () => TfSkeletonList(
                semanticLabel: l10n.commonLoading,
                rows: 4,
                twoLines: true,
              ),
              error: (error, _) => TfErrorState.component(
                title: l10n.stmtErrorTitle,
                message: l10n.stmtErrorBody,
                retryLabel: l10n.finRetry,
                onRetry: () => ref.invalidate(ledgerSnapshotProvider),
              ),
              data: (v) => _Statement(view: v, wide: wide),
            ),
          ],
        );
      },
    );
  }
}

class _Statement extends StatelessWidget {
  const _Statement({required this.view, required this.wide});

  final StatementView view;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final s = view.statement;
    final format = TfFormatScope.of(context);
    final labels = buildStatementLabels(l10n, format);

    String category(String? id) =>
        (id == null || id.isEmpty ? null : view.categoryNames[id]) ??
        l10n.stmtUncategorised;

    final spending = [
      ...s.expenseByCategory.entries,
    ]..sort((a, b) {
        final byAmount = b.value.compareTo(a.value);
        return byAmount != 0 ? byAmount : a.key.compareTo(b.key);
      });

    Widget figure(String label, Money money, {bool lead = false}) => Semantics(
          container: true,
          label: label,
          value: moneyLabel(money, format: format),
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: c.textSecondary,
                ),
              ),
              MoneyText(
                money,
                style: lead
                    ? theme.textTheme.headlineSmall
                    : theme.textTheme.titleMedium,
              ),
            ],
          ),
        );

    final summary = FinanceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.isAsRecorded ? l10n.stmtBasisRecorded : l10n.stmtBasisCurrent,
            key: const ValueKey('statement-summary-basis'),
            style: theme.textTheme.labelMedium?.copyWith(
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: TfSpacing.s3),
          Wrap(
            key: const ValueKey('statement-summary'),
            spacing: TfSpacing.s7,
            runSpacing: TfSpacing.s4,
            children: [
              figure(l10n.stmtClosing, s.closing, lead: true),
              figure(l10n.stmtOpening, s.opening),
              figure(l10n.stmtMoneyIn, s.moneyIn),
              figure(l10n.stmtMoneyOut, s.moneyOut),
            ],
          ),
        ],
      ),
    );

    final cmp = view.comparison;
    String money(Money m) => moneyLabel(m, format: format);
    String signed(Money m) => m.isPositive ? '+${money(m)}' : money(m);
    Widget compareRow(String key, String label, String value) => Padding(
          key: ValueKey('statement-compare-$key'),
          padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TfBidiText(
                  label,
                  style: theme.textTheme.bodyMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: TfSpacing.s4),
              Expanded(
                flex: 2,
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        );
    String row(Money after, Money before) => l10n.stmtCompareRow(
        money(after), money(before), signed(after - before));
    final comparison = Column(
      key: const ValueKey('statement-compare'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.stmtCompareTitle(
              statementMonthTitle(cmp.before.month, format),
            ),
            style: theme.textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: TfSpacing.s2),
        compareRow(
          'opening',
          l10n.stmtOpening,
          row(cmp.after.opening, cmp.before.opening),
        ),
        compareRow(
          'in',
          l10n.stmtMoneyIn,
          row(cmp.after.moneyIn, cmp.before.moneyIn),
        ),
        compareRow(
          'out',
          l10n.stmtMoneyOut,
          row(cmp.after.moneyOut, cmp.before.moneyOut),
        ),
        compareRow(
          'closing',
          l10n.stmtClosing,
          row(cmp.after.closing, cmp.before.closing),
        ),
        if (cmp.categories.isNotEmpty) ...[
          const SizedBox(height: TfSpacing.s3),
          Text(
            l10n.stmtCompareCategories,
            style: theme.textTheme.bodySmall?.copyWith(
              color: c.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          for (final x in cmp.categories)
            compareRow(
              'category-${x.categoryId}',
              category(x.categoryId),
              row(x.after, x.before),
            ),
        ],
      ],
    );
    final voidedOrReplaced =
        s.audit.where((a) => a.reason != AuditReason.recordedLater).length;
    final enteredLater = s.audit.length - voidedOrReplaced;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        summary,
        const SizedBox(height: TfSpacing.s5),
        Semantics(
          header: true,
          child: Text(l10n.stmtLinesTitle, style: theme.textTheme.titleMedium),
        ),
        const SizedBox(height: TfSpacing.s2),
        if (wide) const _ColumnHeads(),
        _RowShell(
          wide: wide,
          date: format.formatDate(s.month.start),
          title: l10n.stmtOpening,
          subtitle: null,
          change: null,
          balance: s.opening,
          muted: true,
          keyName: 'statement-opening',
        ),
        if (s.lines.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: TfSpacing.s5),
            child: Column(
              key: const ValueKey('statement-empty'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.stmtEmptyTitle,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: TfSpacing.s2),
                Text(
                  l10n.stmtEmptyBody,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        for (final line in s.lines)
          _RowShell(
            wide: wide,
            keyName: 'statement-row-${line.recordId}',
            date: l10n.stmtDate(dateTimeOf(line.date)),
            title: statementLineText(line, labels).isEmpty
                ? l10n.ftxNoDescription
                : statementLineText(line, labels),
            subtitle: line.kind == LedgerRecordKind.entry
                ? category(line.categoryId)
                : null,
            change: line.change,
            balance: line.balance,
          ),
        _RowShell(
          wide: wide,
          date: format.formatDate(s.month.end),
          title: l10n.stmtClosing,
          subtitle: null,
          change: null,
          balance: s.closing,
          muted: true,
          keyName: 'statement-closing',
        ),
        if (spending.isNotEmpty) ...[
          const SizedBox(height: TfSpacing.s6),
          Semantics(
            header: true,
            child: Text(
              l10n.stmtByCategory,
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: TfSpacing.s2),
          for (final e in spending)
            Padding(
              key: ValueKey('statement-category-${e.key}'),
              padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
              child: Row(
                children: [
                  Expanded(
                    child: TfBidiText(
                      category(e.key),
                      style: theme.textTheme.bodyMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: TfSpacing.s4),
                  Flexible(child: MoneyText(e.value)),
                ],
              ),
            ),
        ],
        const SizedBox(height: TfSpacing.s6),
        comparison,
        if (voidedOrReplaced > 0) ...[
          const SizedBox(height: TfSpacing.s5),
          Text(
            l10n.stmtLeftOut(voidedOrReplaced),
            key: const ValueKey('statement-left-out'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: c.textSecondary,
            ),
          ),
        ],
        if (enteredLater > 0) ...[
          const SizedBox(height: TfSpacing.s3),
          Text(
            l10n.stmtEnteredLater(enteredLater),
            key: const ValueKey('statement-entered-later'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: c.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: TfSpacing.s3),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: IntrinsicWidth(
            child: TfButton.tertiary(
              key: const ValueKey('statement-audit'),
              label: l10n.stmtAuditLink,
              onPressed: () => showAuditView(context),
            ),
          ),
        ),
      ],
    );
  }
}

/// Column names above the rows, from the wide width.
class _ColumnHeads extends StatelessWidget {
  const _ColumnHeads();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: c.textSecondary,
          fontWeight: FontWeight.w600,
        );
    Widget head(String text, {int flex = 1, bool end = false}) => Expanded(
          flex: flex,
          child: Text(
            text,
            style: style,
            textAlign: end ? TextAlign.end : TextAlign.start,
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
      child: ExcludeSemantics(
        child: Row(
          children: [
            head(l10n.stmtColDate),
            head(l10n.stmtColDescription, flex: 3),
            head(l10n.stmtColChange, end: true),
            head(l10n.stmtColBalance, end: true),
          ],
        ),
      ),
    );
  }
}

/// One line of the statement: the opening and closing rows and every record
/// share it. One merged, named node for assistive technology.
class _RowShell extends StatelessWidget {
  const _RowShell({
    required this.wide,
    required this.keyName,
    required this.date,
    required this.title,
    required this.subtitle,
    required this.change,
    required this.balance,
    this.muted = false,
  });

  final bool wide;
  final String keyName;
  final String date;
  final String title;
  final String? subtitle;
  final Money? change;
  final Money balance;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final format = TfFormatScope.of(context);
    final titleStyle = muted
        ? theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)
        : theme.textTheme.bodyMedium;
    final quiet = theme.textTheme.bodySmall?.copyWith(color: c.textSecondary);
    final spoken = change == null
        ? l10n.stmtBalanceRowLabel(
            date,
            title,
            moneyLabel(balance, format: format),
          )
        : l10n.stmtRowLabel(
            date,
            title,
            moneyLabel(change!, format: format),
            moneyLabel(balance, format: format),
          );

    final Widget body;
    if (wide) {
      body = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(date, style: quiet)),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TfBidiText(title, style: titleStyle),
                if (subtitle != null) TfBidiText(subtitle!, style: quiet),
              ],
            ),
          ),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: change == null
                  ? const SizedBox.shrink()
                  : MoneyText(change!, signed: true),
            ),
          ),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: MoneyText(balance),
            ),
          ),
        ],
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: TfBidiText(title, style: titleStyle)),
              if (change != null) ...[
                const SizedBox(width: TfSpacing.s3),
                Flexible(child: MoneyText(change!, signed: true)),
              ],
            ],
          ),
          const SizedBox(height: TfSpacing.s1),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  subtitle == null
                      ? date
                      : l10n.stmtDateAndCategory(date, subtitle!),
                  style: quiet,
                ),
              ),
              const SizedBox(width: TfSpacing.s3),
              Flexible(child: MoneyText(balance, style: quiet)),
            ],
          ),
        ],
      );
    }

    return Semantics(
      container: true,
      label: spoken,
      excludeSemantics: true,
      child: Container(
        key: ValueKey(keyName),
        padding: const EdgeInsets.symmetric(vertical: TfSpacing.s3),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.borderDivider)),
        ),
        child: body,
      ),
    );
  }
}
