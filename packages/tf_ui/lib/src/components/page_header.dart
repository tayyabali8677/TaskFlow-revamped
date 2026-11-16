/// The header every full-screen page shares: an optional back arrow that
/// leads, the page title as a heading, and the page's actions at the far end.
///
/// Before this there were three looks for "go back" (an arrow beside the
/// title, a text link above it, nothing) and the title sat at a different
/// indent on each. The arrow is an icon button, so it has a visible edge on
/// hover, a 48 px target on a phone and a tooltip that names where it goes
/// ([backLabel], also the spoken label). It flips with the reading direction
/// because [TfIcons.back] does.
///
/// [actions] sit at the trailing end of the title row on a wide window and
/// wrap under the title on a narrow one, so a long title never pushes a
/// button off the screen.
library;

import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import 'button.dart';

/// The back arrow of [TfPageHeader] on its own, for a detail page whose title
/// row is its own (an icon, a name, a menu) and so cannot use the header: an
/// icon button that starts the row, with the destination in its tooltip and
/// its spoken label.
final class TfBackButton extends StatelessWidget {
  const TfBackButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Align(
        alignment: AlignmentDirectional.centerStart,
        child: TfIconButton(
          icon: TfIcons.back,
          semanticLabel: label,
          tooltip: label,
          onPressed: onPressed,
        ),
      );
}

final class TfPageHeader extends StatelessWidget {
  const TfPageHeader({
    required this.title,
    this.backLabel,
    this.onBack,
    this.backKey,
    this.actions = const [],
    this.subtitle,
    this.titleStyle,
    super.key,
  }) : assert(
          (backLabel == null) == (onBack == null),
          'backLabel and onBack go together',
        );

  final String title;

  /// Names the back arrow (tooltip and spoken label). Null: no arrow.
  final String? backLabel;
  final VoidCallback? onBack;

  /// Identifies the back arrow in tests.
  final Key? backKey;

  /// Buttons at the trailing end of the title row.
  final List<Widget> actions;

  /// One quiet line under the title (a date, a count).
  final String? subtitle;

  /// Defaults to `headlineLarge`.
  final TextStyle? titleStyle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final heading = Semantics(
      header: true,
      child: Text(title, style: titleStyle ?? theme.textTheme.headlineLarge),
    );
    final titleColumn = subtitle == null
        ? heading
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              heading,
              Text(
                subtitle!,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: c.textSecondary),
              ),
            ],
          );
    final lead = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (backLabel != null) ...[
          TfBackButton(key: backKey, label: backLabel!, onPressed: onBack),
          const SizedBox(width: TfSpacing.s2),
        ],
        Flexible(child: titleColumn),
      ],
    );
    if (actions.isEmpty) return lead;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: TfSpacing.s5,
      runSpacing: TfSpacing.s3,
      children: [
        lead,
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: actions,
        ),
      ],
    );
  }
}
