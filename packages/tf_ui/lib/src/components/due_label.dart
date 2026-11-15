/// Due date display, C-65: a small calendar glyph and relative text such as
/// "Tomorrow" or "2 days overdue", with the absolute date on hover and in the
/// spoken description.
///
/// The glyph changes with the state (an overdue date gets a calendar with a
/// cross, a finished one a calendar with a tick), so state never rides on
/// colour alone. Text comes from the caller: the app owns relative-date wording
/// and locale; this widget owns how each state looks.
library;

import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import 'tooltip.dart';

/// C-65's states. The caller decides which applies from its own clock.
enum TfDueKind {
  /// No date. Draws nothing unless [TfDueLabel.text] is given ("No date").
  none,
  future,
  tomorrow,
  today,

  /// Past due and still open.
  overdue,
  completedOnTime,
  completedLate,
}

final class TfDueLabel extends StatelessWidget {
  const TfDueLabel({
    required this.kind,
    this.text,
    this.absoluteText,
    this.semanticLabel,
    this.showIcon = true,
    super.key,
  });

  final TfDueKind kind;

  /// The relative text, "Tomorrow", "In 3 days", "2 days overdue".
  final String? text;

  /// The absolute date, "Mon 2 Nov 2026": a tooltip on desktop and part of the
  /// spoken label.
  final String? absoluteText;

  /// Overrides the spoken label (default: [text] then [absoluteText]).
  final String? semanticLabel;
  final bool showIcon;

  /// The glyph for a state. Public so a list can reserve the same width.
  static IconData iconFor(TfDueKind kind) => switch (kind) {
        TfDueKind.overdue || TfDueKind.completedLate => TfIcons.overdue,
        TfDueKind.completedOnTime => TfIcons.dueDone,
        _ => TfIcons.dueDate,
      };

  Color _colour(TfColorSet c) => switch (kind) {
        TfDueKind.overdue => c.dangerText,
        TfDueKind.today => c.signalText,
        TfDueKind.tomorrow => c.textSecondary,
        TfDueKind.completedOnTime => c.successText,
        TfDueKind.completedLate => c.warningText,
        TfDueKind.future || TfDueKind.none => c.textMuted,
      };

  @override
  Widget build(BuildContext context) {
    if (kind == TfDueKind.none && text == null) return const SizedBox.shrink();
    final c = TfColorSet.of(context);
    final colour = _colour(c);
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: colour,
          fontWeight: kind == TfDueKind.overdue || kind == TfDueKind.today
              ? FontWeight.w500
              : null,
        );
    final spoken = semanticLabel ??
        [if (text != null) text, if (absoluteText != null) absoluteText]
            .join(', ');
    Widget label = Semantics(
      label: spoken,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showIcon) ...[
              Icon(iconFor(kind), size: TfIcons.inline, color: colour),
              const SizedBox(width: TfSpacing.s2),
            ],
            if (text != null)
              Flexible(
                child: Text(
                  text!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
          ],
        ),
      ),
    );
    if (absoluteText != null) {
      label = TfTooltip(message: absoluteText!, child: label);
    }
    return label;
  }
}
