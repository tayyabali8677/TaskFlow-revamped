/// Recurrence summary, C-66: a human-readable rule ("Every weekday") with the
/// next occurrence under it, in four states: active, paused, ended, and active
/// with an override on the next occurrence.
///
/// The rule text and every other string come from the caller (the domain layer
/// describes a rule; this widget only lays it out). State is carried by words
/// and a different glyph, not by colour alone.
library;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';

enum TfRecurrenceState { active, paused, ended }

final class TfRecurrenceSummary extends StatelessWidget {
  const TfRecurrenceSummary({
    required this.summary,
    this.state = TfRecurrenceState.active,
    this.stateLabel,
    this.nextText,
    this.overrideText,
    this.compact = false,
    this.semanticLabel,
    super.key,
  });

  /// "Every weekday", "Every 3 days", "Last day of each month".
  final String summary;
  final TfRecurrenceState state;

  /// "Paused" or "Ended": required wording for those states, so the state is
  /// readable without colour.
  final String? stateLabel;

  /// "Next: Mon 2 Nov".
  final String? nextText;

  /// The next occurrence is changed: "Moved to Wed 4 Nov".
  final String? overrideText;

  /// One line: no next/override lines (for a list row).
  final bool compact;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final inactive = state != TfRecurrenceState.active;
    final primary = inactive ? c.textMuted : c.textPrimary;
    final icon = switch (state) {
      TfRecurrenceState.active => TfIcons.recurring,
      TfRecurrenceState.paused => Symbols.pause_circle,
      TfRecurrenceState.ended => Symbols.event_busy,
    };
    final lines = [
      if (stateLabel != null && inactive) stateLabel!,
      if (!compact && nextText != null) nextText!,
      if (!compact && overrideText != null) overrideText!,
    ];
    final spoken = semanticLabel ?? [summary, ...lines].join(', ');

    return Semantics(
      label: spoken,
      child: ExcludeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(icon, size: TfIcons.inline, color: primary),
            ),
            const SizedBox(width: TfSpacing.s3),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    summary,
                    maxLines: compact ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(
                      color: primary,
                      decoration: state == TfRecurrenceState.ended
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  if (stateLabel != null && inactive)
                    Text(
                      stateLabel!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall,
                    ),
                  if (!compact && nextText != null && !inactive)
                    Text(
                      nextText!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall,
                    ),
                  if (!compact && overrideText != null && !inactive)
                    Text(
                      overrideText!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: c.infoText),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
