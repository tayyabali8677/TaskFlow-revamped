/// The card around every chart (S-77): title, then exactly one of
/// a skeleton of the chart's own height, a plain "not enough data" statement
/// that names what is needed, a per-chart error with its own retry, or the
/// chart with its spoken summary and the same numbers as text.
///
/// The chart is drawn by a painter and hidden from the accessibility tree; the
/// summary is both its spoken label and a visible line under it, and "Show the
/// numbers" reveals every figure as rows of text, so no value lives only in a
/// shape or a colour.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../l10n/l10n.dart';

/// One row of the "numbers" table.
typedef ChartRow = ({String label, String value});

/// What a chart hands the frame once it has data.
class ChartBody {
  const ChartBody({
    required this.chart,
    required this.summary,
    required this.rows,
    this.legend = const [],
    this.height = 180,
    this.minWidth = 0,
    this.footer,
  });

  /// A body that sizes itself (a list of bars, a block of figures).
  const ChartBody.flow({
    required this.chart,
    required this.summary,
    required this.rows,
    this.legend = const [],
    this.footer,
  })  : height = null,
        minWidth = 0;

  /// The painted chart, sized by the frame.
  final Widget chart;

  /// One or two sentences: what the chart shows and its headline numbers.
  final String summary;

  /// The numbers behind the marks.
  final List<ChartRow> rows;

  /// Names of the series, each with its colour.
  final List<({String label, Color color})> legend;

  /// Null lets the chart size itself.
  final double? height;

  /// When the chart needs more width than the card has (many points), it
  /// scrolls sideways instead of shrinking.
  final double minWidth;

  /// Controls that act on the chart's data (a drill-down), under the summary
  /// and outside the chart's hidden-from-assistive-technology picture, so
  /// they are reachable like any button.
  final Widget? footer;
}

class ChartFrame<T> extends ConsumerStatefulWidget {
  const ChartFrame({
    super.key,
    required this.chartKey,
    required this.title,
    required this.needs,
    required this.value,
    required this.build,
    this.onRetry,
    this.skeletonHeight = 180,
    this.subtitle,
    this.controls,
  });

  /// Stable id for tests and the chooser, e.g. `trend`.
  final String chartKey;
  final String title;
  final String? subtitle;

  /// Already localised: what an empty chart is missing, e.g. "at least one
  /// task created in this period".
  final String needs;
  final AsyncValue<ChartResult<T>> value;
  final ChartBody Function(BuildContext context, T data) build;
  final VoidCallback? onRetry;
  final double skeletonHeight;

  /// A choice that changes what the chart shows (a month picker), between
  /// the title and the chart, shown in every state.
  final Widget? controls;

  @override
  ConsumerState<ChartFrame<T>> createState() => _ChartFrameState<T>();
}

class _ChartFrameState<T> extends ConsumerState<ChartFrame<T>> {
  bool _numbers = false;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Semantics(
      container: true,
      child: Container(
        key: ValueKey('chart-${widget.chartKey}'),
        padding: const EdgeInsets.all(TfSpacing.s5),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border.all(color: c.borderDivider),
          borderRadius: BorderRadius.circular(TfRadius.lg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(widget.title, style: theme.textTheme.titleMedium),
            ),
            if (widget.subtitle != null)
              Text(
                widget.subtitle!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: c.textSecondary,
                ),
              ),
            if (widget.controls != null) ...[
              const SizedBox(height: TfSpacing.s3),
              widget.controls!,
            ],
            const SizedBox(height: TfSpacing.s4),
            ErrorBoundary<ChartResult<T>>(
              value: widget.value,
              level: ErrorBoundaryLevel.component,
              reportAs: 'AnalyticsChart.${widget.chartKey}',
              onRetry: widget.onRetry,
              title: l10n.anlChartErrorTitle(widget.title),
              message: l10n.anlChartErrorBody,
              loading: (_) => TfSkeleton(
                semanticLabel: l10n.commonLoading,
                child: TfSkeletonBlock(height: widget.skeletonHeight),
              ),
              data: (context, result) => switch (result) {
                ChartInsufficient<T>(:final needs) => _NotEnough(
                    key: ValueKey('chart-${widget.chartKey}-needs'),
                    needs: widget.needs.isEmpty ? needs : widget.needs),
                ChartData<T>(:final data) =>
                  _data(context, widget.build(context, data)),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _data(BuildContext context, ChartBody body) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    Widget chart = body.height == null
        ? body.chart
        : SizedBox(height: body.height, child: body.chart);
    chart = Semantics(
      label: body.summary,
      image: true,
      child: ExcludeSemantics(child: chart),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            if (body.minWidth <= box.maxWidth) return chart;
            return SingleChildScrollView(
              key: ValueKey('chart-${widget.chartKey}-scroll'),
              scrollDirection: Axis.horizontal,
              child: SizedBox(width: body.minWidth, child: chart),
            );
          },
        ),
        if (body.legend.isNotEmpty) ...[
          const SizedBox(height: TfSpacing.s3),
          Wrap(
            spacing: TfSpacing.s5,
            runSpacing: TfSpacing.s2,
            children: [
              for (final l in body.legend)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: l.color,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: TfSpacing.s3),
                    Flexible(
                      child: Text(l.label, style: theme.textTheme.bodySmall),
                    ),
                  ],
                ),
            ],
          ),
        ],
        const SizedBox(height: TfSpacing.s3),
        Text(
          body.summary,
          key: ValueKey('chart-${widget.chartKey}-summary'),
          style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
        ),
        if (body.footer != null) ...[
          const SizedBox(height: TfSpacing.s3),
          body.footer!,
        ],
        if (body.rows.isNotEmpty) ...[
          const SizedBox(height: TfSpacing.s2),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: IntrinsicWidth(
              child: TfButton.tertiary(
                key: ValueKey('chart-${widget.chartKey}-numbers'),
                label: _numbers ? l10n.anlHideNumbers : l10n.anlShowNumbers,
                onPressed: () => setState(() => _numbers = !_numbers),
              ),
            ),
          ),
          if (_numbers)
            Column(
              key: ValueKey('chart-${widget.chartKey}-table'),
              children: [
                for (final r in body.rows)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child:
                              Text(r.label, style: theme.textTheme.bodySmall),
                        ),
                        const SizedBox(width: TfSpacing.s4),
                        Flexible(
                          child: Text(
                            r.value,
                            textAlign: TextAlign.end,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ],
    );
  }
}

/// The plain statement shown instead of an empty axis set.
class _NotEnough extends StatelessWidget {
  const _NotEnough({super.key, required this.needs});

  final String needs;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.anlNotEnoughTitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: TfSpacing.s2),
        Text(
          l10n.anlNotEnoughNeeds(needs),
          style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
        ),
      ],
    );
  }
}

/// A horizontal bar list: label, a bar sized to [fraction], the value as text.
/// Used where a long label would not fit under a vertical bar.
class HBarList extends StatelessWidget {
  const HBarList({super.key, required this.items, required this.color});

  final List<({String label, double fraction, String value})> items;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    return Column(
      children: [
        for (final i in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        i.label,
                        style: theme.textTheme.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: TfSpacing.s3),
                    Flexible(
                      child: Text(
                        i.value,
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: Stack(
                    children: [
                      Container(height: 8, color: c.surfaceSubtle),
                      // Fills from the start edge once, on first paint; a new
                      // value tweens from where the bar is. Reduced motion: no
                      // tween.
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          begin: 0,
                          end: i.fraction.clamp(0.0, 1.0),
                        ),
                        duration: TfMotion.of(context).base,
                        curve: TfMotion.of(context).standard,
                        builder: (context, v, _) => FractionallySizedBox(
                          alignment: AlignmentDirectional.centerStart,
                          widthFactor: v,
                          child: Container(height: 8, color: color),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
