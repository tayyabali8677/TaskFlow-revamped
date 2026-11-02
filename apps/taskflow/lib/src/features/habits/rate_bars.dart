/// Bars of completion rate by week or month (S-37), and the wrapper that keeps
/// one broken chart from taking the screen with it.
library;

import 'package:flutter/material.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';

/// One bar: a short [label] under it, a spoken [semantics] sentence and the
/// period's counts.
@immutable
class RateBar {
  const RateBar({
    required this.label,
    required this.semantics,
    required this.stats,
  });

  final String label;
  final String semantics;
  final PeriodStats stats;
}

const double _barArea = 96;

/// A row of bars, tallest at 100%. A period with nothing to count draws an
/// empty slot, not a zero-height bar that reads as 0%.
class RateBars extends StatelessWidget {
  const RateBars({super.key, required this.bars});

  final List<RateBar> bars;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
          color: c.textSecondary,
        );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final bar in bars)
          Expanded(
            child: Semantics(
              container: true,
              excludeSemantics: true,
              label: bar.semantics,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: _barArea,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: bar.stats.hasData
                            ? FractionallySizedBox(
                                heightFactor: bar.stats.rate.clamp(0.04, 1),
                                child: DecoratedBox(
                                  key: ValueKey('bar-${bar.label}'),
                                  decoration: BoxDecoration(
                                    color: c.successFill,
                                    borderRadius: BorderRadius.circular(
                                      TfRadius.sm,
                                    ),
                                  ),
                                  child: const SizedBox(width: double.infinity),
                                ),
                              )
                            : DecoratedBox(
                                decoration: BoxDecoration(
                                  border: Border(
                                    top: BorderSide(color: c.borderDivider),
                                  ),
                                ),
                                child: const SizedBox(width: double.infinity),
                              ),
                      ),
                    ),
                    const SizedBox(height: TfSpacing.s2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(bar.label, style: style),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Runs [build]; if it throws, shows a small error with a retry instead of
/// the chart (SI S-37: per-chart error isolation). Other sections of the
/// screen are unaffected.
class IsolatedSection extends StatefulWidget {
  const IsolatedSection({super.key, required this.build, this.onError});

  final Widget Function() build;

  /// Called with the error, so it can be reported.
  final void Function(Object error, StackTrace stack)? onError;

  @override
  State<IsolatedSection> createState() => _IsolatedSectionState();
}

class _IsolatedSectionState extends State<IsolatedSection> {
  @override
  Widget build(BuildContext context) {
    try {
      return widget.build();
    } catch (error, stack) {
      widget.onError?.call(error, stack);
      final l10n = context.l10n;
      return TfErrorState.component(
        title: l10n.habitdChartError,
        retryLabel: l10n.habitdRetry,
        onRetry: () => setState(() {}),
      );
    }
  }
}
