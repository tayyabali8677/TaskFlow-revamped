/// The frame every Today v2 panel shares (P12-T01): a quiet card with a label
/// heading (Inter at label size, not the serif: docs/design/README.md) and one
/// optional link to the screen the panel summarises, plus the small loading
/// and message states the panels use.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';

class TodayPanelFrame extends StatelessWidget {
  const TodayPanelFrame({
    super.key,
    required this.title,
    required this.child,
    this.linkLabel,
    this.linkPath,
  });

  final String title;
  final Widget child;

  /// The link's words ("Open Habits"); shown with [linkPath] only.
  final String? linkLabel;
  final String? linkPath;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final label = linkLabel;
    final path = linkPath;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s1,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                if (label != null && path != null)
                  IntrinsicWidth(
                    child: TfButton.tertiary(
                      label: label,
                      onPressed: () => GoRouter.maybeOf(context)?.go(path),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: TfSpacing.s3),
            child,
          ],
        ),
      ),
    );
  }
}

/// Two still placeholder lines while a panel's data loads: no spinner, so a
/// screen of panels is not a screen of spinners, and no shimmer, so a panel
/// that waits long never keeps the frame busy.
class PanelLoading extends StatelessWidget {
  const PanelLoading({super.key});

  @override
  Widget build(BuildContext context) => TfSkeleton(
        animate: false,
        semanticLabel: context.l10n.commonLoading,
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: TfSpacing.s2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FractionallySizedBox(
                widthFactor: 0.7,
                child: TfSkeletonBlock(height: 12),
              ),
              SizedBox(height: TfSpacing.s3),
              FractionallySizedBox(
                widthFactor: 0.45,
                child: TfSkeletonBlock(height: 12),
              ),
            ],
          ),
        ),
      );
}

/// One quiet sentence, for a panel with nothing to show.
class PanelMessage extends StatelessWidget {
  const PanelMessage(this.text, {super.key, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: c.textSecondary),
        ),
        if (action != null) ...[
          const SizedBox(height: TfSpacing.s3),
          action!,
        ],
      ],
    );
  }
}

/// A thin bar for progress: the accent fill on the subtle track, rounded. A
/// value above one is drawn full.
class PanelBar extends StatelessWidget {
  const PanelBar({super.key, required this.value, this.color});

  final double value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    // Decoration: every bar sits beside (or inside a Semantics label with)
    // the same figure in words.
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(TfRadius.sm),
        child: LinearProgressIndicator(
          value: value.clamp(0.0, 1.0),
          minHeight: 6,
          color: color ?? c.accentFill,
          backgroundColor: c.surfaceSubtle,
        ),
      ),
    );
  }
}
