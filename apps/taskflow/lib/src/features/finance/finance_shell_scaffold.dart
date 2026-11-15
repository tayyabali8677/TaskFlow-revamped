/// The frame every finance screen sits in (decision D-5).
///
/// Desktop and wide windows get a tab strip of the finance sections under the
/// title. Android and narrow windows get a back arrow to the Finance overview
/// instead: the overview lists the sections, so the sections are a drill-down.
/// The body scrolls on its own (a table needs a bounded height).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/platform.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import 'package:taskflow/src/core/layout/capped_header.dart';

/// The finance screens that exist. Later tasks add budgets, savings and so on.
enum FinanceSection {
  overview,
  transactions,
  accounts,
  transfers,
  budgets,
  savings,
  debts,
  receipts,
  statements,
  analytics;

  AppRoute get route => switch (this) {
        FinanceSection.overview => const FinanceRoute(),
        FinanceSection.transactions => const FinanceTransactionsRoute(),
        FinanceSection.accounts => const FinanceAccountsRoute(),
        FinanceSection.transfers => const FinanceTransfersRoute(),
        FinanceSection.budgets => const FinanceBudgetsRoute(),
        FinanceSection.savings => const FinanceSavingsRoute(),
        FinanceSection.debts => const FinanceDebtsRoute(),
        FinanceSection.receipts => const FinanceReceiptsRoute(),
        FinanceSection.statements => const FinanceStatementsRoute(),
        FinanceSection.analytics => const FinanceAnalyticsRoute(),
      };
}

/// Localised name of [section].
String financeSectionLabel(BuildContext context, FinanceSection section) {
  final l10n = context.l10n;
  return switch (section) {
    FinanceSection.overview => l10n.finSectionOverview,
    FinanceSection.transactions => l10n.finSectionTransactions,
    FinanceSection.accounts => l10n.finSectionAccounts,
    FinanceSection.transfers => l10n.finSectionTransfers,
    FinanceSection.budgets => l10n.fbudTitle,
    FinanceSection.savings => l10n.fsavTitle,
    FinanceSection.debts => l10n.fdebtTitle,
    FinanceSection.receipts => l10n.frcptTitle,
    FinanceSection.statements => l10n.stmtTitle,
    FinanceSection.analytics => l10n.fanlTitle,
  };
}

/// Widest the finance column grows.
const double financeMaxWidth = 1400;

/// Window width from which the section tabs are shown on desktop.
const double financeTabsMinWidth = 600;

class FinanceScaffold extends ConsumerWidget {
  const FinanceScaffold({
    super.key,
    required this.section,
    required this.body,
    this.actions = const [],
  });

  final FinanceSection section;

  /// Scrolls by itself.
  final Widget body;

  /// Buttons beside the title (Add, Filter).
  final List<Widget> actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    final tabs = ref.watch(platformKindProvider) == TfPlatformKind.desktop &&
        width >= financeTabsMinWidth;
    final title = financeSectionLabel(context, section);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: financeMaxWidth),
        child: Padding(
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CappedHeader(
                  child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: TfSpacing.s4,
                runSpacing: TfSpacing.s3,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!tabs && section != FinanceSection.overview) ...[
                        TfIconButton(
                          icon: TfIcons.back,
                          semanticLabel: l10n.finBackToOverview,
                          onPressed: () => const FinanceRoute().go(context),
                        ),
                        const SizedBox(width: TfSpacing.s3),
                      ],
                      Flexible(
                        child: Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: theme.textTheme.headlineLarge,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (actions.isNotEmpty)
                    Wrap(
                      spacing: TfSpacing.s3,
                      runSpacing: TfSpacing.s3,
                      children: actions,
                    ),
                ],
              )),
              if (tabs) ...[
                const SizedBox(height: TfSpacing.s4),
                TfTabs(
                  semanticLabel: l10n.finSectionsLabel,
                  selectedIndex: section.index,
                  onChanged: (i) => FinanceSection.values[i].route.go(context),
                  tabs: [
                    for (final s in FinanceSection.values)
                      TfTab(label: financeSectionLabel(context, s)),
                  ],
                ),
              ],
              const SizedBox(height: TfSpacing.s5),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

/// A skeleton list that never overflows its box: at a large text size six
/// two-line rows are taller than a short window, and a skeleton is not content
/// worth scrolling.
class FinanceLoading extends StatelessWidget {
  const FinanceLoading({super.key, this.rows = 4});

  final int rows;

  @override
  Widget build(BuildContext context) => ListView(
        physics: const NeverScrollableScrollPhysics(),
        children: [
          TfSkeletonList(
            semanticLabel: context.l10n.commonLoading,
            rows: rows,
            twoLines: true,
          ),
        ],
      );
}
