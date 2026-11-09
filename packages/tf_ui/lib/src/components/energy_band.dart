/// Energy zone band, C-70.
///
/// A tinted band that says how much energy a stretch of the day has. The level
/// is never carried by colour alone: a labelled band shows the energy icon and
/// a caller-supplied level label. States: peak, good, low, current
/// (highlighted edge), editing, and overlapping-conflict (danger edge).
library;

import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';

enum TfEnergyLevel { peak, good, low }

final class TfEnergyBand extends StatelessWidget {
  const TfEnergyBand({
    required this.level,
    required this.label,
    this.semanticLabel,
    this.current = false,
    this.editing = false,
    this.conflict = false,
    this.showLabel = true,
    super.key,
  });

  final TfEnergyLevel level;

  /// The level in words ("Peak energy"); never derived from the enum name.
  final String label;

  /// Full spoken description including the range; defaults to [label].
  final String? semanticLabel;

  /// The zone the clock is in now: stronger edge.
  final bool current;

  /// A zone being edited: a heavier edge.
  final bool editing;

  /// This zone overlaps another: danger edge.
  final bool conflict;

  /// Hide icon and text when the band is a thin strip behind a time grid.
  final bool showLabel;

  static Color fillFor(TfColorSet c, TfEnergyLevel level) => switch (level) {
        TfEnergyLevel.peak => c.successSoft,
        TfEnergyLevel.good => c.infoSoft,
        TfEnergyLevel.low => c.surfaceSubtle,
      };

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final style = Theme.of(context).textTheme.bodyMedium!;
    final Color edge = conflict
        ? c.dangerFill
        : current
            ? c.primary
            : editing
                ? c.borderStrong
                : c.borderDivider;
    final heavy = current || conflict || editing;
    return Semantics(
      container: true,
      label: semanticLabel ?? label,
      child: ExcludeSemantics(
        child: ClipRect(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: fillFor(c, level),
              border: BorderDirectional(
                top: BorderSide(color: edge, width: heavy ? 2 : 1),
                start:
                    heavy ? BorderSide(color: edge, width: 2) : BorderSide.none,
              ),
            ),
            child: showLabel
                ? Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: TfSpacing.s3,
                      vertical: TfSpacing.s2,
                    ),
                    child: OverflowBox(
                      alignment: AlignmentDirectional.topStart,
                      maxHeight: double.infinity,
                      child: Row(
                        children: [
                          Icon(
                            TfIcons.energy,
                            size: TfIcons.inline,
                            color: c.textSecondary,
                          ),
                          const SizedBox(width: TfSpacing.s2),
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              softWrap: false,
                              style: style.copyWith(color: c.textSecondary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}
