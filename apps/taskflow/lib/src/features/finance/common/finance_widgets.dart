/// Small building blocks the finance dashboard, budgets, savings, debts and
/// receipts share: a card, its heading, an inline error that retries, a status
/// bar and the month stepper.
///
/// Nothing here computes money. A bar takes a whole percent that a calculator
/// produced; a card only frames what it is given.
library;

import 'package:flutter/material.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';

/// A framed block on a finance screen.
class FinanceCard extends StatelessWidget {
  const FinanceCard({
    super.key,
    required this.child,
    this.muted = false,
    this.semanticLabel,
  });

  final Widget child;

  /// Quieter fill: an archived or settled item.
  final bool muted;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return Semantics(
      container: true,
      label: semanticLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: muted ? c.surfaceSubtle : c.surface,
          borderRadius: BorderRadius.circular(TfRadius.lg),
          border: Border.all(color: c.borderDivider),
        ),
        child: Padding(
          padding: const EdgeInsets.all(TfSpacing.s5),
          child: child,
        ),
      ),
    );
  }
}

/// The title row of a card, with an optional action at the end.
class CardHeading extends StatelessWidget {
  const CardHeading({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s3),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: theme.textTheme.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// A card section that could not be loaded: it says so and offers a retry,
/// without disturbing the other cards.
class CardError extends StatelessWidget {
  const CardError({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, size: 18, color: c.dangerText),
            const SizedBox(width: TfSpacing.s2),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: c.dangerText,
                    ),
              ),
            ),
          ],
        ),
        const SizedBox(height: TfSpacing.s2),
        TfButton.tertiary(label: l10n.finRetry, onPressed: onRetry),
      ],
    );
  }
}

/// A few skeleton lines for a card that is still loading.
class CardSkeleton extends StatelessWidget {
  const CardSkeleton({super.key, this.lines = 2});

  final int lines;

  @override
  Widget build(BuildContext context) => TfSkeleton(
        semanticLabel: context.l10n.commonLoading,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < lines; i++) ...[
              const TfSkeletonBlock(width: 160, height: 18),
              const SizedBox(height: TfSpacing.s3),
            ],
          ],
        ),
      );
}

/// How alarming a bar is. Colour never carries the meaning alone: the text
/// beside a bar always says the state.
enum StatusTone { neutral, good, warning, danger }

/// A thin horizontal bar filled to a whole [percent] (0..100, clamped).
class StatusBar extends StatelessWidget {
  const StatusBar({
    super.key,
    required this.percent,
    required this.semanticLabel,
    this.tone = StatusTone.neutral,
  });

  final int percent;
  final String semanticLabel;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final fill = switch (tone) {
      StatusTone.neutral => c.copperFill,
      StatusTone.good => c.successFill,
      StatusTone.warning => c.warningFill,
      StatusTone.danger => c.dangerFill,
    };
    final shown = percent < 0 ? 0 : (percent > 100 ? 100 : percent);
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(TfRadius.sm),
        child: SizedBox(
          height: 8,
          child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: c.surfaceSubtle)),
              Positioned.fill(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FractionallySizedBox(
                    widthFactor: shown / 100,
                    heightFactor: 1,
                    child: ColoredBox(color: fill),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Previous / next month around the name of the month on screen.
class MonthBar extends StatelessWidget {
  const MonthBar({super.key, required this.month, required this.onChanged});

  final LocalMonth month;
  final ValueChanged<LocalMonth> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = l10n.fcomMonthName(DateTime(month.year, month.month));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TfIconButton(
          icon: TfIcons.previous,
          semanticLabel: l10n.fcomMonthPrevious,
          tooltip: l10n.fcomMonthPrevious,
          onPressed: () => onChanged(month.previous),
        ),
        Flexible(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: TfSpacing.s2),
            child: Semantics(
              liveRegion: true,
              child: Text(
                label,
                key: const ValueKey('month-label'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
        ),
        TfIconButton(
          icon: TfIcons.next,
          semanticLabel: l10n.fcomMonthNext,
          tooltip: l10n.fcomMonthNext,
          onPressed: () => onChanged(month.next),
        ),
      ],
    );
  }
}

/// Cards in one column on a phone and two from [twoColumnWidth] of available
/// width. Each card is as wide as a column, so text wraps instead of
/// overflowing.
class CardGrid extends StatelessWidget {
  const CardGrid({
    super.key,
    required this.children,
    this.twoColumnWidth = 760,
  });

  final List<Widget> children;
  final double twoColumnWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final two = constraints.maxWidth >= twoColumnWidth;
          const gap = TfSpacing.s4;
          final width =
              two ? (constraints.maxWidth - gap) / 2 : constraints.maxWidth;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final child in children)
                SizedBox(width: width, child: child),
            ],
          );
        },
      );
}
