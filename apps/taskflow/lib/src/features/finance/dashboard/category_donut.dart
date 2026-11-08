/// Where the month's spending went: a donut, and beside it the same numbers as
/// text (category, amount, share), so the chart is never the only way to read
/// them. The donut has one spoken summary.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../common/finance_charts.dart';
import '../common/finance_widgets.dart';
import '../currency_context.dart';
import '../finance_providers.dart';
import '../planning_providers.dart';
import 'dashboard_model.dart';

class CategoryDonutCard extends ConsumerWidget {
  const CategoryDonutCard({
    super.key,
    required this.month,
    required this.currency,
  });

  final LocalMonth month;
  final Currency currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final stats =
        ref.watch(monthStatsProvider((currency: currency, month: month)));
    final categories = ref.watch(financeCategoriesProvider).value ??
        const <FinanceCategoryRow>[];
    return FinanceCard(
      key: const ValueKey('dash-spending'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeading(title: l10n.fdashSpendingTitle),
          if (stats.hasError)
            CardError(
              message: l10n.fdashSpendingUnavailable,
              onRetry: () => ref.invalidate(ledgerSnapshotProvider),
            )
          else if (stats.value == null)
            const CardSkeleton(lines: 3)
          else
            _Body(
              slices: stats.value!.slices,
              names: {for (final c in categories) c.id: c.name},
            ),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.slices, required this.names});

  final List<SpendSlice> slices;
  final Map<String, String> names;

  String _name(AppLocalizations l10n, SpendSlice s) {
    if (s.isOther) return l10n.fdashOther;
    if (s.isUncategorised) return l10n.fdashUncategorised;
    return names[s.categoryId] ?? l10n.fdashUnknownCategory;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    if (slices.isEmpty) {
      return Text(l10n.fdashSpendingNone, style: theme.textTheme.bodyMedium);
    }
    const palette = TfPaletteColour.values;
    Color colourOf(int i) => palette[i % palette.length].color;
    final spoken = l10n.fdashDonutSpoken(
      [
        for (final s in slices)
          l10n.fdashSliceSpoken(_name(l10n, s), s.percent),
      ].join(', '),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 420;
        final donut = DonutChart(
          size: 132,
          semanticLabel: spoken,
          arcs: [
            for (var i = 0; i < slices.length; i++)
              DonutArc(
                basisPoints: slices[i].shareBasisPoints,
                color: colourOf(i),
              ),
          ],
        );
        final legend = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < slices.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: TfSpacing.s2),
                child: Semantics(
                  container: true,
                  child: Row(
                    children: [
                      ExcludeSemantics(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: colourOf(i),
                            borderRadius: BorderRadius.circular(2),
                          ),
                          child: const SizedBox.square(dimension: 12),
                        ),
                      ),
                      const SizedBox(width: TfSpacing.s2),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _name(l10n, slices[i]),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium,
                            ),
                            Wrap(
                              spacing: TfSpacing.s2,
                              children: [
                                MoneyText(slices[i].total, compact: true),
                                Text(
                                  l10n.fdashPercent(slices[i].percent),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: c.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
        return wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  donut,
                  const SizedBox(width: TfSpacing.s5),
                  Expanded(child: legend),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(alignment: Alignment.center, child: donut),
                  const SizedBox(height: TfSpacing.s3),
                  legend,
                ],
              );
      },
    );
  }
}
